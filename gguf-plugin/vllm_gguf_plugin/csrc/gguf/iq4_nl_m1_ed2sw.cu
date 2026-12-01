// Q505 — IQ4_NL routed MoE W2 at the SERVED CONTRACT: the ED combination arm.
// Grid (40,1,10) x 256, Wave64, one launch per layer per token. route =
// blockIdx.z, ex = ids[route].
//
// ED  = Q503 E1's x16-plane schedule (the byte-neutral x16-packed code plane;
// see Q503 REPORT §2)
//     + Q503 D's activations-in-VGPR staging (the lane's activation windows are
//     read from LDS ONCE,
//       before the event loop, and kept in per-lane VGPRs; no in-loop
//       activation ds_read).
// ED2 = ED with the code-plane loads piped 2 events ahead of their consumer
// (ILP 2).
//
// The x16 code plane (byte factor exactly 1.000000, a pure permutation of the
// native code bytes):
//   xc[ex][rowblock16][g = 0..4][L = 0..63][4 B] = the 16 CODE BYTES of block b
//   = 4g + (L>>4) of row (rowblock16 + (L&15)).  Wavefront wf owns rows rowbase
//   + wf*16 .. +15; at event g its 64 lanes read the 16 B at xc + (ex*rows +
//   rowbase + wf*16)*320 + 1024g + 16L = 1,024 CONTIGUOUS bytes, sector
//   factor 1.000000.  Five events = 5,120 B = 16 rows x 320 B.
//
// In the x16 layout the lane owns ONE whole block per event (b = 4g + s, s =
// L>>4), so its 8 activation windows are the contiguous range 8b..8b+7 = 64
// contiguous bytes = 4 ds_read_b128, and its ONE block scale serves the whole
// event.  ED stages those 4 u32x4 per event (20 u32x4 = 80 dwords per lane)
// into VGPRs before the loop.
//
// MATRIX GEOMETRY (unchanged from Q503): for v_mfma_f32_4x4x4bf16_1k the lane
// map is C[e,L] = dot(A[4(L>>2)+e], B[L]); A carries the activations and must
// be IDENTICAL across the four lanes of a group, so one 4-code dot per lane per
// MFMA stands: 40 MFMA and 320 v_perm_b32 per lane.
//
// SCALE PATH: verbatim engine order (iq4_nl_m1.cu:101): read the u16 scale,
// __half2float(__ushort_as_half(ds)), multiply the FP32 result AFTER the
// matrix.  Subnormal binary16 scales survive verbatim.  Subnormal ACTIVATIONS
// are out of scope by owner ruling.
//
// ACCUMULATION ORDER: identical to Q503 E1 (4 independent chains of 2 MFMA per
// block, summed, then one scale multiply per event, split across two
// accumulators by event parity).
#include <cstdint>
#include <hip/hip_runtime.h>
#include <hip/hip_bfloat16.h>
#include <hip/hip_fp16.h>

using u8 = uint8_t;
using u16 = uint16_t;
using u32 = uint32_t;
using i16x4 = int16_t __attribute__((ext_vector_type(4)));
using u32x2 = u32 __attribute__((ext_vector_type(2)));
using u32x4 = u32 __attribute__((ext_vector_type(4)));
using f32x4 = float __attribute__((ext_vector_type(4)));

template <class D, class S>
__device__ __forceinline__ D bc(S x) {
  D y;
  __builtin_memcpy(&y, &x, sizeof(y));
  return y;
}

__device__ __forceinline__ u32 q505_vgpr(u32 k) {
  u32 r;
  asm("v_mov_b32 %0, %1" : "=v"(r) : "s"(k));
  return r;
}
struct q505_pools {
  u32 n0, n1, p0, p1, h0, h1, q0, q1;
};
__device__ __forceinline__ q505_pools q505_mk(u32 magic) {
  q505_pools P;
  P.n0 = q505_vgpr(magic | 0x20b00c44u);
  P.n1 = q505_vgpr(magic | 0x82a6d0feu);
  P.p0 = q505_vgpr(magic | 0xe2b28a54u);
  P.p1 = q505_vgpr(magic | 0x18c85080u);
  P.h0 = q505_vgpr(magic | 0xc1c1c2c2u);
  P.h1 = q505_vgpr(magic | 0xc2c2c2c2u);
  P.q0 = q505_vgpr(magic | 0x42424242u);
  P.q1 = q505_vgpr(magic | 0x4241413fu);
  return P;
}
__device__ __forceinline__ u32x2 q505_d4(u32 idx, const q505_pools& P) {
  const u32 sel7 = idx & 0x07070707u;
  const u32 pick = 0x03020100u | ((idx & 0x08080808u) >> 1);
  const u32 nlo = __builtin_amdgcn_perm(P.n0, P.n1, sel7);
  const u32 plo = __builtin_amdgcn_perm(P.p0, P.p1, sel7);
  const u32 lo = __builtin_amdgcn_perm(plo, nlo, pick);
  const u32 nhi = __builtin_amdgcn_perm(P.h0, P.h1, sel7);
  const u32 phi = __builtin_amdgcn_perm(P.q0, P.q1, sel7);
  const u32 hi = __builtin_amdgcn_perm(phi, nhi, pick);
  return {__builtin_amdgcn_perm(hi, lo, 0x05010400u),
          __builtin_amdgcn_perm(hi, lo, 0x07030602u)};
}
__device__ __forceinline__ float q505_red4(float v, int L) {
  float s = v;
  s += bc<float>((u32)__builtin_amdgcn_ds_swizzle((int)bc<u32>(s), 0x401f));
  s += bc<float>(
      (u32)__builtin_amdgcn_ds_bpermute((L ^ 32) << 2, (int)bc<u32>(s)));
  return s;
}

struct __attribute__((aligned(16))) q505_shared_t {
  u32x4 xvec[80];
  u16 sc[20][64];
};

__device__ __forceinline__ void q505_stage(q505_shared_t& sh, int tid, int NW,
                                           int ex, int bx,
                                           const u16* __restrict__ ws,
                                           const hip_bfloat16* __restrict__ X,
                                           int route, int rows) {
  if (tid < 80) {
    const u32x4* xg = reinterpret_cast<const u32x4*>(X + (size_t)route * 640);
    sh.xvec[tid] = xg[tid];
  }
  if (tid < 128) {
    const int per = NW * 8;
    const int nd = 20 * per;
    const u32* __restrict__ w32 =
        reinterpret_cast<const u32*>(__builtin_assume_aligned(ws, 4)) +
        (size_t)ex * ((size_t)10 * (size_t)rows) + (size_t)bx * (size_t)per;
    u32* __restrict__ s32 = reinterpret_cast<u32*>(&sh.sc[0][0]);
    const int d = tid & (per - 1);
#pragma unroll
    for (int i = tid; i < nd; i += 128) {
      const int b = i / per;
      s32[(size_t)b * 32u + (size_t)d] =
          w32[(size_t)b * ((size_t)rows >> 1) + (size_t)d];
    }
  }
}

// Decode of one event from STAGED activation windows: 8 four-code dots of one
// block, 4 chains of 2.
__device__ __forceinline__ float q505_decode_event(const u32* cc,
                                                   const u32x4* av,
                                                   const q505_pools& P) {
  f32x4 d[4] = {{0.f, 0.f, 0.f, 0.f},
                {0.f, 0.f, 0.f, 0.f},
                {0.f, 0.f, 0.f, 0.f},
                {0.f, 0.f, 0.f, 0.f}};
#pragma unroll
  for (int h = 0; h < 2; ++h) {
    const u32x4 A0 = av[2 * h + 0];
    const u32x4 A1 = av[2 * h + 1];
    const u32x2 av2[4] = {
        {A0.x, A0.y}, {A0.z, A0.w}, {A1.x, A1.y}, {A1.z, A1.w}};
#pragma unroll
    for (int i = 0; i < 4; ++i) {
      const u32 idx = h ? ((cc[i] >> 4) & 0x0f0f0f0fu) : (cc[i] & 0x0f0f0f0fu);
      const u32x2 wa = q505_d4(idx, P);
      f32x4& dd = d[2 * h + (i >> 1)];
      dd = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(bc<i16x4>(av2[i]),
                                                  bc<i16x4>(wa), dd, 0, 0, 0);
    }
  }
  return ((d[0][0] + d[1][0]) + (d[2][0] + d[3][0]));
}

// ILP = 1: serial schedule, the code load for event g issued immediately before
// its consumer. ILP = 2: two code loads in flight; the load for event g+2 is
// issued when event g is consumed.
template <int ILP>
__device__ __forceinline__ void q505_ED_body(const u8* __restrict__ wc,
                                             const u16* __restrict__ ws,
                                             const hip_bfloat16* __restrict__ X,
                                             hip_bfloat16* __restrict__ Y,
                                             const int* __restrict__ ids,
                                             int rows, int experts, u32 magic) {
  __shared__ q505_shared_t sh;
  const int tid = (int)threadIdx.x;
  const int wf = tid >> 6, L = tid & 63;
  const int route = (int)blockIdx.z;
  const int ex = ids[route];
  if (ex < 0 || ex >= experts) return;
  q505_stage(sh, tid, 4, ex, (int)blockIdx.x, ws, X, route, rows);
  __syncthreads();

  const int s = L >> 4, rl = L & 15;
  const int rowbase = (int)blockIdx.x * 64 + wf * 16;
  const int row = rowbase + rl;
  const u8* cb =
      wc + ((size_t)ex * rows + (size_t)rowbase) * 320 + (size_t)L * 16;
  const u32x4* xv = reinterpret_cast<const u32x4*>(&sh.xvec[0]);

  // ---- the one activation stage: 5 events x 4 u32x4 = 80 dwords per lane,
  // compile-time indices ---
  u32x4 av[5][4];
#pragma unroll
  for (int g = 0; g < 5; ++g) {
    const int b = 4 * g + s;
#pragma unroll
    for (int j = 0; j < 4; ++j) __builtin_memcpy(&av[g][j], xv + 4 * b + j, 16);
  }

  const q505_pools P = q505_mk(magic);
  float acc0 = 0.f, acc1 = 0.f;
  u32x4 c[5];
#pragma unroll
  for (int i = 0; i < ILP - 1 && i < 5; ++i)
    __builtin_memcpy(&c[i], cb + (size_t)i * 1024, 16);
#pragma unroll
  for (int g = 0; g < 5; ++g) {
    // ILP 1: the load for event g is issued immediately before its consumer
    // (the E1 schedule). ILP 2: the load for event g+1 is issued before event g
    // is consumed -> 2 requests in flight.
    if (g + ILP - 1 < 5)
      __builtin_memcpy(&c[g + ILP - 1], cb + (size_t)(g + ILP - 1) * 1024, 16);
    const int b = 4 * g + s;
    const float part =
        q505_decode_event(reinterpret_cast<const u32*>(&c[g]), av[g], P);
    const u16 ds = sh.sc[b][wf * 16 + rl];
    const float sc = __half2float(__ushort_as_half(ds));
    if (g & 1)
      acc1 += sc * part;
    else
      acc0 += sc * part;
  }
  const float v = q505_red4(acc0 + acc1, L);
  if (s == 0 && row < rows) Y[(size_t)route * rows + row] = hip_bfloat16(v);
}

#define Q505_E(KNAME, ILP)                                                 \
  extern "C" __global__ __launch_bounds__(256) void KNAME(                 \
      const u8* __restrict__ wc, const u16* __restrict__ ws,               \
      const hip_bfloat16* __restrict__ X, hip_bfloat16* __restrict__ Y,    \
      const int* __restrict__ ids, int topk, int k, int rows, int experts, \
      u32 magic) {                                                         \
    (void)topk;                                                            \
    (void)k;                                                               \
    q505_ED_body<ILP>(wc, ws, X, Y, ids, rows, experts, magic);            \
  }

Q505_E(q505_ED, 1)
Q505_E(q505_ED2, 2)

// The same body compiled with __launch_bounds__(256, 4) — a register cap that
// holds 4 wavefronts per workgroup x 4 blocks per CU = 16 wavefronts per CU —
// comes out at 62 VGPR / 0 AGPR, and only 6 of the 20 activation ds_read_b128
// sit before the first MFMA: the cap makes LLVM sink most of the staged reads
// back into the loop. The uncapped ED / ED2 above are the staged-in-registers
// arms.
extern "C" __global__ __launch_bounds__(256, 4) void q505_EDc(
    const u8* __restrict__ wc, const u16* __restrict__ ws,
    const hip_bfloat16* __restrict__ X, hip_bfloat16* __restrict__ Y,
    const int* __restrict__ ids, int topk, int k, int rows, int experts,
    u32 magic) {
  (void)topk;
  (void)k;
  q505_ED_body<1>(wc, ws, X, Y, ids, rows, experts, magic);
}

extern "C" __global__ __launch_bounds__(256) void q505_nul() {}
