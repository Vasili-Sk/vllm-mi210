// C195 work 433: NEW UNVERIFIED native IQ4_NL logical-M=1 routed W2.
// Raw ABI only; no registration. Grid (40,1,10), block (256,1,1), gfx90a.
// W [512,2560,360] uint8, X [10,640] BF16, IDs [1,10] int32,
// Y [10,2560] BF16. Nonaliasing. Invalid IDs zero before W/X reads.
// BF16_1K MFMA flushes subnormals irrespective of metadata denorm modes.
// Split activation exponents: E>=8 has lattice quantum >=2^-126;
// E<8 is exactly raised by 2^16 and has quantum >=2^-117. Integer IQ4_NL
// codebook products and FP32-rounded sums stay on these lattices. Neither
// MFMA channel can consume a BF16 subnormal or produce a nonzero FP32
// subnormal. Undo scaling with denormal-preserving FP32, combine, then apply
// the native binary16 scale. No activation/weight repack or extra kernel.
// Native block b always pairs canonical X[route,32*b+k], k=0..31.
#include <cstdint>
#include <hip/hip_runtime.h>
#include <hip/hip_bfloat16.h>
#include <hip/hip_fp16.h>
namespace c195 {
using u8 = uint8_t;
using u16 = uint16_t;
using u32 = uint32_t;
using f32x4 = float __attribute__((ext_vector_type(4)));
using i16x4 = int16_t __attribute__((ext_vector_type(4)));
using u32x2 = u32 __attribute__((ext_vector_type(2)));
using u32x4 = u32 __attribute__((ext_vector_type(4)));
template <class D, class S>
__device__ __forceinline__ D bc(S x) {
  static_assert(sizeof(D) == sizeof(S));
  D y;
  __builtin_memcpy(&y, &x, sizeof(y));
  return y;
}
__device__ __forceinline__ i16x4 op4(u16 a, u16 b, u16 c, u16 d) {
  u32x2 x = {u32(a) | (u32(b) << 16), u32(c) | (u32(d) << 16)};
  return bc<i16x4>(x);
}
struct bf4 {
  u32 a, b;
};
template <int HIGH>
__device__ __forceinline__ bf4 decode4(u32 c) {
  u32 idx;
  if constexpr (HIGH)
    idx = (c >> 4) & 0x0f0f0f0fu;
  else
    idx = c & 0x0f0f0f0fu;
  const u32 sel7 = idx & 0x07070707u;
  const u32 pick = 0x03020100u | ((idx & 0x08080808u) >> 1);
  const u32 nlo = __builtin_amdgcn_perm(0x20b00c44u, 0x82a6d0feu, sel7);
  const u32 plo = __builtin_amdgcn_perm(0xe2b28a54u, 0x18c85080u, sel7);
  const u32 lo = __builtin_amdgcn_perm(plo, nlo, pick);
  const u32 nhi = __builtin_amdgcn_perm(0xc1c1c2c2u, 0xc2c2c2c2u, sel7);
  const u32 phi = __builtin_amdgcn_perm(0x42424242u, 0x4241413fu, sel7);
  const u32 hi = __builtin_amdgcn_perm(phi, nhi, pick);
  return {__builtin_amdgcn_perm(hi, lo, 0x05010400u),
          __builtin_amdgcn_perm(hi, lo, 0x07030602u)};
}
// Every finite BF16 bit pattern is preserved exactly across the two parts.
// FP32 multiply sees even the smallest BF16 input (2^-133); compile without
// fast-math and with FP32 denorm mode 3. Conversion truncation is exact here.
__device__ __forceinline__ u16 tiny(u16 a) {
  if ((a & 0x7f80u) >= 0x0400u) return 0;
  const float raised = bc<float>(u32(a) << 16) * 0x1p16f;
  return u16(bc<u32>(raised) >> 16);
}
__device__ __forceinline__ u16 ordinary(u16 a) {
  return (a & 0x7f80u) >= 0x0400u ? a : 0;
}
__device__ __forceinline__ float dot(const u8* __restrict__ b,
                                     const hip_bfloat16* __restrict__ x) {
  u16 dbits;
  u32x4 packed;
  __builtin_memcpy(&dbits, b, 2);
  __builtin_memcpy(&packed, b + 2, 16);
  f32x4 normal = {0, 0, 0, 0}, small = {0, 0, 0, 0};
#pragma unroll
  for (int part = 0; part < 2; ++part) {
#pragma unroll
    for (int g = 0; g < 4; ++g) {
      bf4 q;
      if (part == 0)
        q = decode4<0>(packed[g]);
      else
        q = decode4<1>(packed[g]);
      u32x2 wv = {q.a, q.b};
      const int k0 = part * 16 + 4 * g;
      u16 a = x[k0].data, b0 = x[k0 + 1].data, c = x[k0 + 2].data,
          d = x[k0 + 3].data;
      const i16x4 hi = op4(ordinary(a), ordinary(b0), ordinary(c), ordinary(d));
      const i16x4 lo = op4(tiny(a), tiny(b0), tiny(c), tiny(d));
      __builtin_amdgcn_sched_barrier(0);
      normal = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wv), hi, normal,
                                                      0, 0, 0);
      small = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(wv), lo, small,
                                                     0, 0, 0);
      __builtin_amdgcn_sched_barrier(0);
    }
  }
  const int slot = threadIdx.x & 3;
  const float restored = small[slot] * 0x1p-16f;
  const float combined = normal[slot] + restored;
  const float s = __half2float(__ushort_as_half(dbits));
  return s * combined;
}
__device__ __forceinline__ float red8(float v, int L) {
  u32 s = bc<u32>(v);
#pragma unroll
  for (int m = 4; m >= 1; m >>= 1)
    s = bc<u32>(bc<float>(s) + bc<float>((u32)__builtin_amdgcn_ds_bpermute(
                                   (L ^ m) << 2, (int)s)));
  return bc<float>(s);
}
}  // namespace c195
extern "C" __global__ __launch_bounds__(256, 8) void c195_iq4nl_m1_w2(
    const uint8_t* __restrict__ w, const hip_bfloat16* __restrict__ X,
    hip_bfloat16* __restrict__ Y, const int32_t* __restrict__ ids) {
  using namespace c195;
  __shared__ __align__(16) u32x4 xvec[80];
  const int wf = threadIdx.x >> 6, L = threadIdx.x & 63;
  const int route = int(blockIdx.z), ex = ids[route];
  const int dr = L >> 3, db = L & 7;
  const int row0 = int(blockIdx.x) * 64 + (2 * wf) * 8 + dr, row1 = row0 + 8;
  if (ex < 0 || ex >= 512) {
    if (db == 0) {
      Y[(size_t)route * 2560 + row0] = hip_bfloat16(0.0f);
      Y[(size_t)route * 2560 + row1] = hip_bfloat16(0.0f);
    }
    return;
  }
  if (threadIdx.x < 80)
    xvec[threadIdx.x] =
        reinterpret_cast<const u32x4*>(X + (size_t)route * 640)[threadIdx.x];
  __syncthreads();
  const hip_bfloat16* xs = reinterpret_cast<const hip_bfloat16*>(xvec);
  float f0 = 0, f1 = 0;
  const u8* p0 = w + ((size_t)ex * 2560 + row0) * 360;
  const u8* p1 = w + ((size_t)ex * 2560 + row1) * 360;
  f0 += dot(p0 + (size_t)db * 18, xs + (size_t)db * 32);
  f0 += dot(p0 + (size_t)(8 + db) * 18, xs + (size_t)(8 + db) * 32);
  f1 += dot(p1 + (size_t)db * 18, xs + (size_t)db * 32);
  f1 += dot(p1 + (size_t)(8 + db) * 18, xs + (size_t)(8 + db) * 32);
  const bool hi = db >= 4;
  const int ib = 16 + (db & 3);
  const float tail =
      dot((hi ? p1 : p0) + (size_t)ib * 18, xs + (size_t)ib * 32);
  if (hi)
    f1 += tail;
  else
    f0 += tail;
  const float s0 = red8(f0, L), s1 = red8(f1, L);
  if (db == 0) {
    Y[(size_t)route * 2560 + row0] = hip_bfloat16(s0);
    Y[(size_t)route * 2560 + row1] = hip_bfloat16(s1);
  }
}
