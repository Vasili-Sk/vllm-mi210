// Q350 -- two KD-R-04d / GAP-5 levers on the lane-best IQ4_XS decode q341_ns8d,
// as a 2x2 factorial.
//
// LEVER 1 (KD-R-04d, index relabeling). The instrument (instrument/, Task 1)
// measured the executed codebook gather of q341_ns8d over REAL IQ4_XS code
// bytes: mean per-event maximum lanes per bank 6.257497, median 6, p90 8, p99
// 10, max 21, mean LDS phase cycles 10.2975 against a 2-cycle Wave64-b32 floor.
// The gather is conflicted: 5.15x its own array floor.
//
// The unconstrained optimum (any partition of the 256 code bytes into 32 banks
// of 8) reaches 5.4165 / 9.5624 (-13.44 % / -7.14 %). That perm is NOT
// computable from the index, so it cannot be used at read time. The cheap
// family perm(x) = x ^ (x>>s) ^ (x>>t) reaches 5.4315 / 9.5837 (-13.20 % /
// -6.93 %) at s=1, t=4 -- 98 % of the unconstrained gain for 6 VALU per weight
// word.
//
// The affine family perm(x) = (a*x+b) mod 256, a odd, is EXACTLY invariant (all
// metrics bit-identical to identity): perm(x)&31 = (a*x+b) mod 32 is an affine
// bijection on the 32 banks, so it permutes the per-bank multiset and cannot
// move the maximum. Measured, not assumed.
//
// The perm is applied to BOTH sides: the table build stores the value of index
// i at slot perm(i), the read looks up perm(byte). No stored byte changes: byte
// factor 1.000000, producer not_needed.
//
// LEVER 2 (GAP 5, the per-workgroup table fill). The control fills lookup[256]
// cooperatively across the two wavefronts of the workgroup -- wavefront 0
// writes indices 0..63 and 128..191, wavefront 1 writes 64..127 and 192..255 --
// so every lane needs slots written by the OTHER wavefront and a workgroup
// s_barrier is mandatory. This arm has every wavefront write the WHOLE table
// itself (4 dwords per lane, identical values), so each wavefront's reads
// depend only on its own writes, which the per-wavefront lgkmcnt dependency
// already orders. Two wavefronts writing the same dword the same value is a
// benign write-write race: no read-modify-write, dword-granular writes,
// identical data. The workgroup barrier at the top of the kernel is gone.
//
// ARMS (all block 128, grid 64, 8 rows/workgroup, nbg 1 -- the lane-best
// geometry):
//   q350_ctrl    q341_ns8d verbatim, the in-process control
//   q350_p14     perm = x^(x>>1)^(x>>4)
//   q350_wf      per-wavefront full fill, no top barrier
//   q350_p14wf   both
//   q350_p14nc   NEGATIVE CONTROL: permuted READ against the UNPERMUTED table.
//   Must change the answer.
#include <hip/hip_runtime.h>
#include <hip/hip_fp16.h>
#include <stdint.h>
#include <string.h>

using u8 = uint8_t;
using u16 = uint16_t;
using u32 = uint32_t;
using f32 = float;
using f32x4 = __attribute__((ext_vector_type(4))) float;
using u32x4 = __attribute__((ext_vector_type(4))) uint32_t;
using u32x2 = __attribute__((ext_vector_type(2))) uint32_t;
using i16x4 = __attribute__((ext_vector_type(4))) int16_t;

struct __attribute__((packed)) block_iq4_xs {
  __half d;
  u16 scales_h;
  u8 scales_l[4];
  u8 qs[128];
};
static_assert(sizeof(block_iq4_xs) == 136, "native IQ4_XS block size");

struct __attribute__((aligned(8))) Bf16CodebookArg {
  u16 value[16];
};

// the relabeling, per byte. Bijective on 0..255: bits 5..7 are untouched, bits
// 0..2 are x[i]^x[i+1]^x[i+4], recoverable from the top down. Verified over all
// 256 values in the harness.
static __device__ __forceinline__ u32 perm8(const u32 x) {
  return x ^ (x >> 1) ^ (x >> 4);
}
// the same map applied to all four bytes of a word at once, byte-local (masks
// stop the shifts crossing a byte boundary).
static __device__ __forceinline__ u32 perm_word(const u32 w) {
  return w ^ ((w >> 1) & 0x7f7f7f7fu) ^ ((w >> 4) & 0x0f0f0f0fu);
}

static __device__ __forceinline__ i16x4 pack_bf16x4(u32 a, u32 b) {
  const u32x2 words = {a, b};
  i16x4 result;
  __builtin_memcpy(&result, &words, sizeof(result));
  return result;
}

static __device__ __forceinline__ int signed_scale6w(u32 sh, u32 sl,
                                                     int index) {
  const u32 low = (sl >> (4 * index)) & 15u;
  const u32 high = (sh >> (2 * index)) & 3u;
  return static_cast<int>(low | (high << 4)) - 32;
}

static __device__ __forceinline__ u16 f32_to_bf16_rne(f32 value) {
  u32 bits;
  __builtin_memcpy(&bits, &value, sizeof(bits));
  const u32 exponent = bits & 0x7f800000u;
  const u32 fraction = bits & 0x007fffffu;
  if (exponent == 0x7f800000u && fraction != 0)
    return static_cast<u16>((bits >> 16) | 0x0040u);
  bits += 0x7fffu + ((bits >> 16) & 1u);
  return static_cast<u16>(bits >> 16);
}

static __device__ __forceinline__ u32x4 canonical_x8(const u16* activation,
                                                     int group64, int index) {
  const int q = 32 * (index >> 5) + 4 * ((index >> 3) & 3);
  const u32x2 first =
      *reinterpret_cast<const u32x2*>(activation + group64 * 64 + q);
  const u32x2 second =
      *reinterpret_cast<const u32x2*>(activation + group64 * 64 + q + 16);
  return {(first[0] & 0xffffu) | (second[0] << 16),
          (first[0] >> 16) | (second[0] & 0xffff0000u),
          (first[1] & 0xffffu) | (second[1] << 16),
          (first[1] >> 16) | (second[1] & 0xffff0000u)};
}

static __device__ __forceinline__ u32x4 load_qs16at(const block_iq4_xs* block,
                                                    int off) {
  u32x4 value;
  __builtin_memcpy(&value, block->qs + off, sizeof(value));
  return value;
}

static __device__ __forceinline__ f32 tree16(const f32* s) {
  f32 a[16];
#pragma unroll
  for (int i = 0; i < 16; ++i) a[i] = s[i];
#pragma unroll
  for (int m = 1; m < 16; m <<= 1)
#pragma unroll
    for (int i = 0; i < 16; i += 2 * m) a[i] += a[i + m];
  return a[0];
}

template <int NWF, int SUBS, int PERM>
static __device__ __forceinline__ void body_nosplit_dist(const u8* weights,
                                                         const u16* activation,
                                                         u16* output,
                                                         const u32* lookup) {
  static_assert(2 * SUBS == 10,
                "SUBS sub-slots must cover all 10 blocks of the row");
  const int thread = static_cast<int>(threadIdx.x);
  const int wave = thread >> 6;
  const int lane = thread & 63;
  const int g = lane >> 2;
  const int c = lane & 3;
  const int rows = 4 * NWF;
  const int row = static_cast<int>(blockIdx.x) * rows + wave * 4 + c;

  u32 hw0[SUBS], hw1[SUBS];
  u32x4 q[SUBS];
#pragma unroll
  for (int j = 0; j < SUBS; ++j) {
    const block_iq4_xs* blk = reinterpret_cast<const block_iq4_xs*>(weights) +
                              static_cast<size_t>(row) * 10 +
                              (2 * j + (g >> 3));
    __builtin_memcpy(&hw0[j], reinterpret_cast<const u8*>(blk), 4);
    __builtin_memcpy(&hw1[j], reinterpret_cast<const u8*>(blk) + 4, 4);
    q[j] = load_qs16at(blk, 16 * (g & 7));
  }
  __builtin_amdgcn_sched_barrier(0);

  f32x4 acc[SUBS];
#pragma unroll
  for (int j = 0; j < SUBS; ++j) acc[j] = {0, 0, 0, 0};
#pragma unroll
  for (int j = 0; j < SUBS; ++j) {
    const int s = g & 7;
    const int group64 = 4 * (2 * j + (g >> 3)) + (s >> 1);
    const int ibase = 32 * (s & 1);
#pragma unroll
    for (int w = 0; w < 4; ++w) {
      const u32x4 x = canonical_x8(activation, group64, ibase + 8 * w);
      const u32 pw = PERM ? perm_word(q[j][w]) : q[j][w];
      const u32 d0 = lookup[__builtin_amdgcn_ubfe(pw, 0, 8)];
      const u32 d1 = lookup[__builtin_amdgcn_ubfe(pw, 8, 8)];
      const u32 d2 = lookup[__builtin_amdgcn_ubfe(pw, 16, 8)];
      const u32 d3 = lookup[__builtin_amdgcn_ubfe(pw, 24, 8)];
      acc[j] = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(
          pack_bf16x4(d0, d1), pack_bf16x4(x[0], x[1]), acc[j], 0, 0, 0);
      acc[j] = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(
          pack_bf16x4(d2, d3), pack_bf16x4(x[2], x[3]), acc[j], 0, 0, 0);
    }
  }

  f32 partial[SUBS];
#pragma unroll
  for (int j = 0; j < SUBS; ++j) {
    // hw0[j] packs the sub-slot's IQ4_XS scale pair: the low 16 bits are
    // `scales_l` (binary16 super-block scale d), the high 16 bits are
    // `scales_h` (the 6-bit per-block scales, 4 per u16). The row is loaded as
    // u32 quads for vector width, so the packed pair is what the load hands
    // us: recover `scales_h` by the shift.
    const f32 dsc = __half2float(*reinterpret_cast<const __half*>(&hw0[j]));
    partial[j] = dsc *
                 static_cast<f32>(
                     signed_scale6w((hw0[j] >> 16) & 0xffffu, hw1[j], g & 7)) *
                 acc[j][c];
  }

  __shared__ f32 red2[4 * NWF][81];
  __shared__ f32 blkv[4 * NWF][17];
#pragma unroll
  for (int j = 0; j < SUBS; ++j) red2[wave * 4 + c][16 * j + g] = partial[j];
  __syncthreads();

  if (thread < 10 * rows) {
    const int rl = thread / 10;
    const int b = thread - 10 * rl;
    f32 lanev[4];
#pragma unroll
    for (int e = 0; e < 4; ++e)
      lanev[e] = red2[rl][8 * b + e] + red2[rl][8 * b + 4 + e];
    blkv[rl][b] = ((lanev[0] + lanev[1]) + (lanev[2] + lanev[3]));
  }
  __syncthreads();

  if (thread < rows) {
    const int rl = thread;
    f32 leaves[16];
#pragma unroll
    for (int b = 0; b < 10; ++b) leaves[b] = blkv[rl][b];
#pragma unroll
    for (int b = 10; b < 16; ++b) leaves[b] = 0.0f;
    output[static_cast<int>(blockIdx.x) * rows + rl] =
        f32_to_bf16_rne(tree16(leaves));
  }
}

// PERM  = 0 identity table, 1 permuted table.
// WFILL = 0 cooperative fill + workgroup barrier (the control), 1 per-wavefront
// full fill, no barrier. NC    = 1 -> permuted READ against the UNPERMUTED
// table (negative control, must be wrong).
#define DEF(NAME, NWF, SUBS, PERM, WFILL, NC)                                 \
  extern "C" __global__ __launch_bounds__(64 * NWF) void NAME(                \
      const u8* weights, const u16* activation, u16* output,                  \
      Bf16CodebookArg codebook, f32* part, u32* cnt, int nbg) {               \
    __shared__ __align__(16) u32 lookup[256];                                 \
    const int thread = static_cast<int>(threadIdx.x);                         \
    if (WFILL) {                                                              \
      const int lane = thread & 63;                                           \
      _Pragma("unroll") for (int k = 0; k < 4; ++k) {                         \
        const int index = lane + 64 * k;                                      \
        const u32 v = static_cast<u32>(codebook.value[index & 15]) |          \
                      (static_cast<u32>(codebook.value[index >> 4]) << 16);   \
        lookup[(NC || !(PERM)) ? index : perm8(static_cast<u32>(index))] = v; \
      }                                                                       \
    } else {                                                                  \
      for (int index = thread; index < 256; index += 64 * NWF)                \
        lookup[(NC || !(PERM)) ? index : perm8(static_cast<u32>(index))] =    \
            static_cast<u32>(codebook.value[index & 15]) |                    \
            (static_cast<u32>(codebook.value[index >> 4]) << 16);             \
      __syncthreads();                                                        \
    }                                                                         \
    body_nosplit_dist<NWF, SUBS, PERM>(weights, activation, output, lookup);  \
    (void)part;                                                               \
    (void)cnt;                                                                \
    (void)nbg;                                                                \
  }

DEF(q350_ctrl, 2, 5, 0, 0, 0)   // control = q341_ns8d verbatim
DEF(q350_p14, 2, 5, 1, 0, 0)    // relabeled index space only
DEF(q350_wf, 2, 5, 0, 1, 0)     // per-wavefront fill, top barrier removed
DEF(q350_p14wf, 2, 5, 1, 1, 0)  // both
DEF(q350_p14nc, 2, 5, 1, 0,
    1)  // NEGATIVE CONTROL: permuted read, unpermuted table

// ATTRIBUTION CONTROLS. Same per-wavefront fill as q350_wf, with the workgroup
// barrier put back (q350_wf2) and left out (q350_wf2n). If wf2 lands on the
// control, the whole q350_wf win is the barrier. If wf2 lands on wf, the win is
// the fill shape and the barrier is free.
#define DEF2(NAME, NWF, SUBS, PERM, KEEPBAR)                                 \
  extern "C" __global__ __launch_bounds__(64 * NWF) void NAME(               \
      const u8* weights, const u16* activation, u16* output,                 \
      Bf16CodebookArg codebook, f32* part, u32* cnt, int nbg) {              \
    __shared__ __align__(16) u32 lookup[256];                                \
    const int lane = static_cast<int>(threadIdx.x) & 63;                     \
    _Pragma("unroll") for (int k = 0; k < 4; ++k) {                          \
      const int index = lane + 64 * k;                                       \
      lookup[index] = static_cast<u32>(codebook.value[index & 15]) |         \
                      (static_cast<u32>(codebook.value[index >> 4]) << 16);  \
    }                                                                        \
    if (KEEPBAR) __syncthreads();                                            \
    body_nosplit_dist<NWF, SUBS, PERM>(weights, activation, output, lookup); \
    (void)part;                                                              \
    (void)cnt;                                                               \
    (void)nbg;                                                               \
  }

DEF2(q350_wf2, 2, 5, 0, 1)  // per-wavefront fill, barrier KEPT
DEF2(q350_wf2n, 2, 5, 0,
     0)  // per-wavefront fill, barrier GONE (must equal q350_wf)
