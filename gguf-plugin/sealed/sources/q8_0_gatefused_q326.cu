#include <cstdint>
#include <hip/hip_runtime.h>
#include <hip/hip_fp16.h>
typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32;
typedef short  __attribute__((__vector_size__(8)))  v4s;
typedef float  __attribute__((__vector_size__(16))) v4f;

#ifndef NTHR
#define NTHR 128
#endif
#ifndef RPB
#define RPB 4
#endif
#ifndef M
#define M 1
#endif
#ifndef PIPE
#define PIPE 0
#endif
#ifndef ABL_CODES
#define ABL_CODES 0
#endif
#ifndef ABL_ACT
#define ABL_ACT 0
#endif
#ifndef ABL_SCALE
#define ABL_SCALE 0
#endif
#ifndef ABL_MFMA
#define ABL_MFMA 0
#endif
#ifndef ABL_RED
#define ABL_RED 0
#endif
#ifndef BROKEN
#define BROKEN 0
#endif
#ifndef SPLITCOST
#define SPLITCOST 0
#endif
// INPLACE — the VQ155 defect fix. The packed scale plane (SCP) is a REPACK the engine cannot
// produce: the stored Q8_0 block keeps its binary16 scale at block offset 0, inside the 34-byte
// block, and every arm in the Q276/Q277 family reads SCP and NEVER touches those two bytes. VQ155
// poisoned all 102,400 stored scale bytes on R521 and 0 of 2,560 output bits changed. So
// `non_repack`/`producer=not_needed` were FALSE labels on every arm of this family: the byte ledger
// was arithmetically right (1,638,400 + 102,400 = 1,740,800 = canonical, byte factor 1.000000) and
// the label was wrong. A byte factor of 1.000000 does not certify a layout.
//   INPLACE=1  the scale-loader loop reads the binary16 scale IN PLACE out of the stored 34-byte
//              block and writes it into the SAME LDS scale slot the packed plane used. Instruction
//              count, LDS layout, LDS reads, compute, reduction, store: all identical to P4s. Only
//              the scale SOURCE changes: SCP[row*SBPR + dd] (a dword holding two f16, half picked by
//              parity) becomes W + row*ROWB + 34*(NBW*w + dd) (a ushort, the block's own scale).
//              The block index is the SAME block the code channel reads for that slot, proved in the
//              addressing note below.
//   INPLACE=2  no LDS scale slots at all: each lane loads its OWN two scales per sub-chunk (the Cx
//              block scale and the Dx block scale) into registers, issued in the staging window
//              before the barrier so their latency is hidden under it. LDS drops 320 B.
// Donor for the in-place addressing: kernels/q8_0-f16x4-q259.cu, the SCALE PRE-PASS at line 226
// (binary16 block scales LDS -> DSH[bb*RPB + j], consumed as __half2float(*(const half*)&s16)).
// Copied: the addressing (block offset 0, binary16, __half2float). Not copied: the kernel.
#ifndef INPLACE
#define INPLACE 3
#endif
// ---- JOB 2: skeleton switches. STRUCTURAL PROBES, not promotable arms: each one breaks the data
// flow (a barrier that is load-bearing, an LDS round trip, a butterfly reduction) while keeping every
// destination register defined and the address streams intact, so the arm still launches and the
// delta against the same source rebuilt with the switch off IS the price of that piece of structure.
//   SK_BAR    drop the launch-start staging barrier (the activation plane is cross-lane, so the
//             arm's output is garbage; the timing is the measurement).
//   SK_LDSRT  the activation plane is consumed from REGISTERS: each lane loads its own 16 B of x and
//             feeds the MFMA B operand from those registers. No ds_write/ds_read on the activation
//             path, no LDS activation region. Pairing is broken (the MFMA B fragment is no longer the
//             cross-lane fragment), so output is garbage; the byte stream is the same 16 B/lane.
//   SK_RED    drop the butterfly (2 DPP + 2 adds) and the RED round trip; the consumer lanes store
//             their own lane sum. Second barrier kept.
//   SK_LOOP   force the sub-chunk body to a fixed-trip-count straight-line form. At NC=1 the body is
//             ALREADY straight-line (the #pragma unroll fully unrolls a compile-time trip count), so
//             this switch is a NO-OP at P4s geometry and that IS the measurement: loop control
//             contributes zero instructions to the P4s body by construction.
//   SK_LDSAL  allocate ZERO LDS: every ds_read reads a zero-size segment (returns 0). Occupancy is
//             untouched (1728 B gives 37 WG/CU from LDS, 16 from the 2048-thread cap, so LDS is not
//             the binding term at this size), so the delta is LDS traffic + LDS allocation, not waves.
#ifndef SK_BAR
#define SK_BAR 0
#endif
#ifndef SK_LDSRT
#define SK_LDSRT 0
#endif
#ifndef DPPTADD
#define DPPTADD 0
#endif
#ifndef SK_RED
#define SK_RED 0
#endif
#ifndef SK_LOOP
#define SK_LOOP 0
#endif
#ifndef SK_LDSAL
#define SK_LDSAL 0
#endif
#ifndef SK_EMPTY
#define SK_EMPTY 0
#endif
// ---- JOB 1 (Q277, 2026-11-02): HOIST THE FIRST CODE-LOAD CHUNK ABOVE THE STAGING BARRIER --------
// VQ156's cycle budget on the P4sc body: HBM 1,163 / VALU 1,383 / LDS 695 / SALU 340 / MFMA 36 =
// 3,617 ns of legs against a measured 3,066 ns body and a max leg of 1,383 ns. The legs sum ABOVE
// the total, so they overlap; the residual above the max leg is EXPOSED cold-HBM latency.
// The executed P4sc .text puts the four weight-stream requests (global_load_dword, 
// global_load_dwordx4, 2 x global_load_ushort) at 0x19F4..0x1A14, i.e. AFTER the staging s_barrier at
// 0x19F0, and none of them depends on anything the barrier publishes. Their cold-HBM latency is
// therefore paid AFTER the wavefront has already spent the activation staging + rendezvous: the two
// latencies are SERIAL. Hoisting the issue site above the barrier makes them concurrent.
//   HOIST=1  LOAD_CHUNK(0) issued immediately BEFORE the staging s_barrier (after the activation
//            ds_write). Lead time = the barrier rendezvous skew only.
//   HOIST=2  LOAD_CHUNK(0) issued after the activation global load is ISSUED (not consumed), so the
//            activation is the oldest request and the ds_write's s_waitcnt vmcnt(N) waits for the
//            activation ONLY (N = 4 outstanding code/scale loads). The code requests then stay in
//            flight across the barrier: the wavefront pays max(lat_activation, lat_codes), not the
//            sum, and the ds_write is not delayed by the code stream.
//   HOIST=3  LOAD_CHUNK(0) issued at the very top, BEFORE the activation load. The activation is the
//            newest request, so the ds_write's wait is vmcnt(0) and the staging path now also waits
//            for the code stream. Same concurrency, one extra serialisation on the LDS write.
// All three keep INPLACE=3 semantics (the binary16 block scale is read out of the stored 34-byte
// block, no packed plane, no repack) and keep the scale loads riding the SAME request window as the
// code loads of the same sub-chunk, which is what made P4sc the winner.
#ifndef HOIST
#define HOIST 0
#endif
// ---- Q280: THE ACTIVATION DTYPE SWITCH -------------------------------------------------------
// ACTBF16=1  XF is a BF16 bit-pattern buffer. The staged activation plane dword is the loaded
//   dword: the pair (x[2i], x[2i+1]) of bf16 values is already the v4s B-fragment half that
//   v_mfma_f32_4x4x4bf16_1k consumes. The f16p2bf16p chain (2 x v_cvt_f32_f16 + the RNE
//   bit-extract/add/merge) disappears from the launch-start staging.
// ACTBF16=0  the subject's binary16 activation path, verbatim.
#ifndef ACTBF16
#define ACTBF16 1
#endif

// ==== Q322: FUSE THE MoE SHARED-EXPERT GATE SCALING INTO THE EPILOGUE ==========================
// The served engine (private runtime 35511006bb, VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE=1) runs, per
// MoE layer, the shared down projection (THIS kernel, served shape M=1 K=640 N=2560, the tensor
// blk.47.ffn_down_shexp.weight = mlp.shared_expert.down_proj) and then a SEPARATE launch,
// _rocm_C.qwen4_exp_native_shared_scale, whose whole body is
//     g = 1.0f/(1.0f + expf(-gate[0]));            // gate[0] = the fp32 shared-gate scalar
//     out[i] = bf16(g * fp32(shared[i]));          // shared[i] = the bf16 THIS kernel stored
// (csrc/rocm/qwen4_exp/router_shared_gate.cu :: shared_scale_native.)
// The gate scalar is element 512 of the (1,513) fp32 score vector qwen4_exp_router_shared_gate
// produces (native_router_shared_gate.py returns scores[:, :512], scores[:, 512:]) - TWO STAGES
// EARLIER in the same decode stream, so by the time this epilogue runs the 4-byte scalar is L2-hot.
//   GATE=0  the promoted star, verbatim (null control: SAME kernarg list, gate never read).
//   GATE=1  FUSED, CONCURRENT SITE: the gate request is issued immediately after the activation
//           requests are ISSUED (not consumed), by the four consumer lanes of wavefront 0 only, so
//           the scalar round trip overlaps the activation's. g computed at the store.
//   GATE=2  FUSED, LATE SITE: the gate request sits at the consume site - round trip exposed.
//   GATE=3  FUSED with a PRE-SIGMOIDED PRODUCER: the slot value IS g - ONE fp32 multiply, zero
//           transcendentals. Prices the transcendental leg of the epilogue.
//   GATE=4  FUSED, SERIAL SITE: the gate request is issued BEFORE the activation requests, so the
//           scalar drain (lgkmcnt(0)) runs in SERIES with the activation's round trip.
// ---- Q326 additions (work item 527): the three gate-evaluation mechanisms ---------------------
//   GATE=5  HOISTED IEEE: same serial site, but sigmoid(x) is evaluated ONCE, out of the plane loop,
//           inside the wavefront-0 consumer block. The chain is loop-invariant; this makes the
//           hoist explicit instead of relying on LLVM, and predicates it to one wavefront.
//   GATE=6  HOISTED RCP: same, with the reciprocal taken by v_rcp_f32 (max relative error 2^-22.5,
//           four orders of magnitude below the 8-bit bf16 store's own 2^-8 rounding) instead of the
//           13-instruction IEEE divide chain.
//   GATE=7  PRE-SIGMOID PRODUCER: the router emits the finished gate scalar, so the slot value IS g.
//           Zero transcendentals in the consumer; one fp32 multiply per output plane.
#ifndef GATE
#define GATE 0
#endif
// v_pk_mul_f32: ONE instruction, TWO fp32 products (gfx90a V_PK_MUL_F32; dst/src0 are 64-bit
// register pairs). dst[i] = src0[i] * src1[i] for i in 0,1: each half is an ordinary IEEE-754 fp32
// multiply with the same operands and the same rounding as the scalar v_mul_f32, so packing a
// plane pair is bit-identical to two scalar multiplies.
__device__ __forceinline__ float2 pk_mul_f32(float2 a, float2 b){
    float2 r;
    asm volatile("v_pk_mul_f32 %0, %1, %2"
                 : "=v"(*(double*)&r) : "v"(*(double*)&a), "v"(*(double*)&b));
    return r;
}
#ifndef GATEIDX
#define GATEIDX 512
#endif

#define K     640
#define NW    (NTHR/64)
#define NS    (K/64)                  // 10
#define NSL   (NS/NW)                 // 5  (NW=2)
#define SBPR  ((K/32)/2)              // 10 packed scale dwords per row
#define NBLK_ (K/32)                  // 20 Q8_0 blocks per row
#define ROWB  (NBLK_*34)              // 680 stored bytes per row
#define NBW   (NBLK_/NW)              // 10 blocks per wavefront
#define XLDW  (NSL*32)                // 160 dwords = 640 B activation plane per wavefront
#define SDLW  (RPB*SBPR)              // RPB*10 dwords of PACKED scale plane per wavefront
#define SDLWI (RPB*NBLK_)             // RPB*20 dwords of IN-PLACE (one scale per slot) per wavefront
#define NC    (RPB/4)                 // sub-chunks of 4 rows

static_assert(NS % NW == 0, "NW must divide NS");
static_assert(RPB % 4 == 0, "RPB must be a multiple of 4");
static_assert(NBW % 2 == 0, "NBW must be even (the 16B/4B code split assumes it)");

__device__ __forceinline__ u32 pkbf_exact(float a, float b){   // int8 -> bf16 is exact: truncate
    return (__float_as_uint(a) >> 16) | (__float_as_uint(b) & 0xFFFF0000u);
}
__device__ __forceinline__ u32 f16p2bf16p(u32 p){
    u32 lo = p & 0xFFFFu, hi = p >> 16;
    float fl = __half2float(*(const half*)&lo), fh = __half2float(*(const half*)&hi);
    u32 bl = __float_as_uint(fl), bh = __float_as_uint(fh);
    bl += ((bl >> 16) & 1u) + 0x7FFFu;
    bh += ((bh >> 16) & 1u) + 0x7FFFu;
    return (bl >> 16) | (bh & 0xFFFF0000u);
}
__device__ __forceinline__ void dec4(u32 U, u32 &lo, u32 &hi){
    lo = pkbf_exact((float)(int)(int8_t)(U & 0xFFu),       (float)(int)(int8_t)((U>>8)  & 0xFFu));
    hi = pkbf_exact((float)(int)(int8_t)((U>>16) & 0xFFu), (float)(int)(int8_t)( U>>24 ));
}
__device__ __forceinline__ float dpp_row_shr4(float v){
    float r; asm volatile("s_nop 2\n\tv_mov_b32_dpp %0, %1, row_shr:4 row_mask:15 bank_mask:15 bound_ctrl:1"
                          : "=v"(r) : "v"(v)); return r; }
__device__ __forceinline__ float dpp_row_shr8(float v){
    float r; asm volatile("s_nop 2\n\tv_mov_b32_dpp %0, %1, row_shr:8 row_mask:15 bank_mask:15 bound_ctrl:1"
                          : "=v"(r) : "v"(v)); return r; }
// D2: the FUSED form. v_add_f32_dpp dst, src, src, row_shr:N does the cross-lane move AND the add
// in one instruction, so the pair (v_mov_b32_dpp + v_add_f32_e32) collapses to one VALU slot.
// bound_ctrl:1 zeroes the source for lanes below the shift, so lanes 0..3 (resp. 0..7) of each
// 16-lane row add 0 -- identical semantics to `v += dpp_row_shrN(v)`.
// The s_nop 2 stays: it is the DPP write->read guard for the NEXT DPP in the chain, not for this one.
__device__ __forceinline__ float dpp_add_row_shr4(float v){
    float r; asm volatile("s_nop 2\n\tv_add_f32_dpp %0, %1, %1, row_shr:4 row_mask:15 bank_mask:15 bound_ctrl:1"
                          : "=v"(r) : "v"(v)); return r; }
__device__ __forceinline__ float dpp_add_row_shr8(float v){
    float r; asm volatile("s_nop 2\n\tv_add_f32_dpp %0, %1, %1, row_shr:8 row_mask:15 bank_mask:15 bound_ctrl:1"
                          : "=v"(r) : "v"(v)); return r; }

extern "C" __global__ void __launch_bounds__(NTHR, 1)
q294(const u8* __restrict__ W, const u16* __restrict__ XF,
     u16* __restrict__ out, int rows, const float* __restrict__ GATEP){
    const float* const __restrict__ SC = nullptr;
    const u32* const __restrict__ SCP = nullptr;
    const int routes = 1, nblk1 = 0, nchunk = 0;
#if SK_EMPTY
    // JOB 2 launch instrument: the pure launch/dispatch skeleton at the subject's exact geometry
    // (grid 640, block 128, LDS 1728, same cadence). Nothing is read, nothing is written. The LDS
    // allocation is kept (a dynamic allocation is requested by the launcher, not emitted by the body,
    // so an empty body carries the same per-workgroup LDS reservation).
    if (rows < 0 && threadIdx.x == 0) { extern __shared__ __attribute__((aligned(16))) u8 SM0[]; SM0[0] = 1; }
    return;
#endif
    const int T = (int)threadIdx.x;
    const int L = T & 63, w = T >> 6;

    // ---- Q322: THE GATE REQUEST. GATE=4 issues it at the SERIAL SITE (before the activation).
    // Q326 keeps the serial site for every fused arm: it is the site Q322 measured free at M=1.
    // Q326 PER-PLANE INDEXING: the served score vector is (tokens, 513) and the shared gate of token
    // t is element 512 of row t. Plane m is token m, so plane m's gate is GATEIDX + m*513. At M=1
    // this is exactly the served slot 512; at M>1 it is the per-token generalisation, NOT one gate
    // reused across tokens. The loads are issued together at the serial site, so they pipeline.
    float gs[M];
#if GATE == 9 || GATE == 11
    // PREDICATED SERIAL SITE: only wavefront 0 issues the gate requests. The consumer block is
    // wavefront 0, so wavefront 1's requests are pure cost. Halves the gate request count.
    if (w == 0) {
        #pragma unroll
        for (int m = 0; m < M; ++m) gs[m] = GATEP[GATEIDX + m*513]; }
#elif GATE >= 4
    #pragma unroll
    for (int m = 0; m < M; ++m) gs[m] = GATEP[GATEIDX + m*513];
#elif GATE >= 1
    gs[0] = 0.0f;
#endif
    const int e = L & 3, g = L >> 2;
    const int b = (int)blockIdx.x;
    const int route = b & 3;
    // group jg covers RPB*4 consecutive rows; route picks the RPB-row stripe inside it.
    // A workgroup group covers 16*NC = 4*RPB consecutive rows. Inside the group the row offset is
    //   route + 4*e + 16*c   (route 0..3, e 0..3, c 0..NC-1)
    // which is a bijection onto 0..4*RPB-1: route+4e fills 0..15 and 16c steps one 16-row slab per
    // sub-chunk. NOTE: the stride is 16, NOT RPB - the first build used RPB*c and mis-mapped every
    // sub-chunk above the first (and, for NC=5, walked off the end of the group entirely).
    const int rowb  = (16*NC)*(b >> 2) + route;

    extern __shared__ __attribute__((aligned(16))) u8 SMEM[];
    // ---- Q297 M-PLANE EXTENSION ---------------------------------------------------------------
    // The promoted D1 build is M=1: ONE activation plane of K bf16 values, ONE output plane.
    // Q294's source carried two `(M == 4)` guards and a `SC = nullptr` scale pointer, so -DM=2/3
    // compiled to M=1 semantics with a dead define and -DM=4 dereferenced null. Q297 replaces that
    // scaffolding with a real plane loop over m = 0..M-1:
    //   * the LDS activation region is M planes wide, plane m at XLD + m*(NW*XLDW);
    //   * the RED reduction region is M planes wide, plane m at RED + m*(NW*4*RPB);
    //   * the store writes out[m*rows + row].
    // The WEIGHT path is untouched: LOAD_CHUNK, the code/scale addressing, the MFMA fragment map,
    // the butterfly and the RED round trip are the promoted D1 source, byte for byte. One weight
    // fetch therefore serves all M activation planes, which is the whole point of M>1.
    // At M=1 every new index is the constant 0, so the M=1 build must fold back to D1 exactly.
    const u16* const Xp = XF;                                       // plane 0 base; stride K
    u32*   const XLD = (u32*)(SMEM);
    u32*   const SDL = (u32*)(SMEM + (size_t)(SK_LDSRT ? 0 : M*NW*XLDW*4));
    // The RED base moves up when a region is removed, so an arm that drops the LDS activation plane
    // and/or the LDS scale plane really shrinks its LDS allocation.
    float* const RED = (float*)(SMEM + (size_t)(SK_LDSRT ? 0 : M*NW*XLDW*4)
                                     + (size_t)(INPLACE>=2 ? 0 : (INPLACE==1 ? NW*SDLWI*4 : NW*SDLW*4)));
    const u32 XPS = (u32)(NW*XLDW);          // LDS dwords per activation plane  (160 at NW=2)
    const u32 RPS = (u32)(NW*4*RPB);         // RED floats  per output plane      (32 at NW=2,RPB=4)
    const u32 abase = (u32)w*XLDW;

    // The sub-chunk buffers are declared here, not at the compute site, so a HOIST arm can issue
    // sub-chunk 0's loads in the staging window and consume them after the barrier.
    uint4 Cx[NC]; u32 Dx[NC];
    u32 sC[NC], sD[NC]; sC[0] = 0u; sD[0] = 0u;   // hoisted here: LOAD_CHUNK(0) writes them
    // The code/scale request macro. Defined at the top of the body so a HOIST arm can issue
    // sub-chunk 0's requests in the staging window; the compute site is unchanged.
    // Sub-chunk c covers row slots (e, c) -> row rowb + 4e + 16c. Per lane per sub-chunk the code
    // channel is ONE 16-B request (16 codes, blocks 10w + (g>>1)) plus ONE 4-B request (block
    // 10w + 8 + (g>>3)); INPLACE==3 adds the two binary16 block scales of those same two blocks.
    #define LOAD_CHUNK(c) do {                                                              \
        const size_t rw = (size_t)(rowb + 4*e + 16*(c))*ROWB;                                \
        Cx[c] = (ABL_CODES) ? make_uint4(0u,0u,0u,0u)                                        \
              : *(const uint4*)(const void*)(W + rw + 34*(NBW*w + (g>>1)) + 2 + 16*(g&1));     \
        Dx[c] = (ABL_CODES) ? 0u                                                            \
              : *(const u32*)(const void*)(W + rw + 34*(NBW*w + 8 + (g>>3)) + 2 + 4*(g&7));    \
        if (INPLACE == 3) {                                                                      \
            sC[c] = (u32)*(const u16*)(const void*)(W + rw + 34*(NBW*w + (g>>1)));                 \
            sD[c] = (u32)*(const u16*)(const void*)(W + rw + 34*(NBW*w + 8 + (g>>3)));             \
        }                                                                                        \
    } while (0)
#if HOIST == 3
    // HOIST=3: the code/scale requests are the FIRST memory operations of the kernel.
    LOAD_CHUNK(0);
#endif

    // ---- launch-start staging: activation plane + packed scale plane, ONE barrier ----------------
    // The activation plane IS cross-lane (a lane's MFMA B operand reads pairs produced by other
    // lanes), so this barrier is load-bearing and stays. The weight path never touches it.
    uint4 s4[M];
    #pragma unroll
    for (int m = 0; m < M; ++m) s4[m] = make_uint4(0u,0u,0u,0u);
    u32 XR[10]; XR[0]=0u; XR[9]=0u;
#if SK_LDSRT
    // JOB 2 structural probe: the activation reaches the MFMA B operand through REGISTERS. Each lane
    // loads the 10 activation dwords its own B fragments would have read, straight from the global
    // activation plane, in the staging window. The LDS activation region is never written and never
    // read. The (row,k) pairing is NOT the MFMA B-fragment pairing, so the output is garbage; the
    // byte stream is the same activation plane, 40 B/lane instead of 16 B/lane on 40 of 64 lanes.
    { const u32* Xw = (const u32*)Xp;
      const uint4 a0 = *(const uint4*)(Xw + abase + 8u*(u32)g);
      const uint4 a1 = *(const uint4*)(Xw + abase + 8u*(u32)g + 4u);
      XR[0]=a0.x; XR[1]=a0.y; XR[2]=a0.z; XR[3]=a0.w;
      XR[4]=a1.x; XR[5]=a1.y; XR[6]=a1.z; XR[7]=a1.w;
      const u32* t = Xw + abase + 128u + 2u*(u32)g;
      XR[8]=t[0]; XR[9]=t[1]; }
#else
#if !ABL_ACT
    #pragma unroll
    for (int m = 0; m < M; ++m)
        if (L < 8*NSL) s4[m] = ((const uint4*)Xp)[(size_t)(8*NSL)*w + L + (size_t)m*(K/8)];
#if GATE == 1 || GATE == 3
    // CONCURRENT SITE: every activation request of this wavefront is already in flight, so the
    // gate's scalar round trip overlaps them. Consumer-predicated: 4 lanes of wavefront 0 =>
    // ONE 4-byte broadcast request per workgroup.
    if (w == 0 && (L & 15) >= 12) gs = GATEP[GATEIDX];
#endif
#if HOIST == 2
    // the barrier. The staging LDS write is not delayed by the cold code stream.
    // waits on vmcnt(N) with N = the 4 code/scale requests, which stay in flight across
    // HOIST=2: the activation request is the OLDEST, so the ds_write that consumes it
    LOAD_CHUNK(0);
#endif
#endif
#endif
    // Scale plane: RPB rows per wavefront. Row slot ep (0..RPB-1) maps to the same row the code
    // channel will read for (e = ep&3, c = ep>>2): rowb + 4*(ep&3) + 16*(ep>>2)... generalised:
    //   row(row slot ep) = rowb + 4*(ep & 3) + (RPB*4/4)*(ep >> 2) = rowb + 4*(ep&3) + RPB*(ep>>2)
    // RPB*SBPR scale dwords per wavefront: 40 for RPB=4 (one per lane, as the subject), 80 for
    // RPB=8, 160 for RPB=16, 200 for RPB=20. A Wave64 has only 64 lanes, so above RPB=6 a lane
    // must take MORE THAN ONE slot. The first build issued a single slot per lane and silently left
    // (RPB*SBPR - 64) slots of the plane unwritten - the gate caught it as exactly the c>0 fraction:
    // 1280/2560 wrong at NC=2, 1920/2560 at NC=4. Slot ep maps to row offset 4*(ep&3) + 16*(ep>>2),
    // the same (e, c) -> row law the code channel uses.
#if INPLACE < 2
    #pragma unroll
    for (int i = L; i < (INPLACE == 1 ? RPB*NBW : RPB*SBPR); i += 64) {
#if INPLACE == 1
        const int ep = i / NBW, dd = i % NBW;
#else
        const int ep = i / SBPR, dd = i % SBPR;
#endif
        const int rr = 4*(ep & 3) + 16*(ep >> 2);
#if INPLACE == 1
        // ONE SCALE PER SLOT. The packed plane packs two binary16 scales into one dword (dword dd of
        // a row = blocks 2dd and 2dd+1, half selected by parity), so an in-place loader that keeps the
        // packed slot layout must read TWO binary16 per slot and repack them: 80 ushort loads per
        // wavefront for 40 slots. Reading one scale per slot and indexing by BLOCK is one load per
        // slot (80 slots, 80 loads) and deletes the parity half-select from the compute. Slot
        // (ep, bb) of wavefront w is block NBW*w + bb of row rowb + 4*(ep&3) + 16*(ep>>2) - the same
        // (e,c) -> row law the code channel uses, and the block law is LOAD_CHUNK's: the Cx channel
        // serves block 10w + (g>>1), the Dx channel block 10w + 8 + (g>>3), NBW*w = 10w.
        SDL[w*SDLWI + ep*NBLK_ + dd] = (u32)*(const u16*)(const void*)
            (W + (size_t)(rowb + rr)*ROWB + 34*(NBW*w + dd));
#else
        SDL[w*SDLW + i] = SCP[(size_t)(rowb + rr)*SBPR + dd];
#endif
    }
#endif
// INPLACE==3 issues the SAME two per-lane scale loads INSIDE the code-load macro, i.e. AFTER the
    // code loads of the same sub-chunk, so they land on sectors the code loads are fetching at the
    // same moment (L1-resident) instead of being cold misses issued in the staging window.
#if INPLACE == 2
    // Register form: the two scales this lane consumes for every sub-chunk, issued in the SAME
    // staging window as the activation load, so their HBM latency is hidden under the barrier that
    // the activation plane already forces. No LDS scale slots, no ds_write, no ds_read.
    #pragma unroll
    for (int c = 0; c < NC; ++c) {
        const size_t rw = (size_t)(rowb + 4*e + 16*c)*ROWB;
        sC[c] = (u32)*(const u16*)(const void*)(W + rw + 34*(NBW*w + (g>>1)));
        sD[c] = (u32)*(const u16*)(const void*)(W + rw + 34*(NBW*w + 8 + (g>>3)));
    }
#endif
    #pragma unroll
    for (int m = 0; m < M; ++m) if (L < 8*NSL) {
        u32* d = XLD + (size_t)m*XPS + abase + 4*L;
#if ABL_ACT || SK_LDSRT
        d[0] = 0u; d[1] = 0u; d[2] = 0u; d[3] = 0u;
#elif ACTBF16
        // RAW COPY. s4[m] is the 16 B the wavefront's lane L fetched with ONE global_load_dwordx4
        // from the bf16 activation buffer; each dword is two bf16 values in the exact register
        // layout the LDS activation plane has always used (dword m <-> activation pair m).
        d[0] = s4[m].x; d[1] = s4[m].y; d[2] = s4[m].z; d[3] = s4[m].w;
#else
        d[0] = f16p2bf16p(s4[m].x); d[1] = f16p2bf16p(s4[m].y);
        d[2] = f16p2bf16p(s4[m].z); d[3] = f16p2bf16p(s4[m].w);
#endif
    }
#if !SK_BAR
#if HOIST == 1
    // before the rendezvous, so their lead time is the barrier rendezvous skew only.
    // HOIST=1: the code/scale requests are issued after the activation ds_write and
    LOAD_CHUNK(0);
#endif
    __syncthreads();
#endif

    // ---- the pipelined weight stream -------------------------------------------------------------
    // Sub-chunk c covers row slots (e, c) -> row rowb + 4e + RPB*c. Per lane per sub-chunk the code
    // channel is ONE 16-B request (16 codes = half a Q8_0 block, blocks 8w .. 8w+7 via g>>1) plus ONE
    // 4-B request (block 8+8w .. via g>>3). Bytes per lane per sub-chunk = 20, identical to C1.
    // Scale-plane slot for sub-chunk c, row slot e is ep = e + 4c (the loader stores row offset
    // 4*(ep&3) + 16*(ep>>2) at slot ep, and sub-chunk c reads row offset 4e + 16c - the same law).
    // The first build kept sbase at slot e for every c: for c>=1 that is the WRONG row's scale, and
    // for w=1 it walks past the end of the wavefront's slice (gate: nonfinite=1280 at NC=2,
    // 1920 at NC=4 - exactly the c>0 rows).
    const u32 sbase0 = (u32)w*(INPLACE==1?SDLWI:SDLW) + (u32)e*(INPLACE==1?NBLK_:SBPR);
    const int hA = (g>>1)&1, hB = (g>>3)&1;
    (void)SCP;
    const u32 mG = abase + 8u*(u32)g;                         // activation pair base, 16-code group
    const u32 mD = abase + 128u + 2u*(u32)g;                  // activation pair base, tail

    float vs[M*NC];

    // The 16-code group's four steps all share ONE scale, so they accumulate into one v4f chain and
    // the group contributes scale * acc[e]. (The 4x4x4 accumulator fact: with a lane's own four
    // values in both A and B, all four accumulator registers hold the SAME dot product - the register
    // index selects an (i,j) output slot, not a k term - so the chain must take acc[e], and summing
    // the four registers would multiply the group by 4.)

    #define COMPUTE_CHUNK(c,mm) do {                                                          \
        v4f accA = {0.f,0.f,0.f,0.f}, accB = {0.f,0.f,0.f,0.f};                              \
        const u32* U = (const u32*)&Cx[c];                                                    \
        _Pragma("unroll")                                                                   \
        for (int q = 0; q < 4; ++q) {                                                         \
            u32 lo, hi; dec4(U[q], lo, hi);                                                   \
            v4s A; u32* pA = (u32*)&A; pA[0] = lo; pA[1] = hi;                                \
            v4s Bv; u32* pB = (u32*)&Bv;                                                      \
            pB[0] = (ABL_MFMA) ? 0u : (SK_LDSRT ? XR[2*q]   : XLD[(mm)*XPS + mG + 2u*(u32)q]);  \
            pB[1] = (ABL_MFMA) ? 0u : (SK_LDSRT ? XR[2*q+1] : XLD[(mm)*XPS + mG + 2u*(u32)q+1u]);\
            accA = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(A, Bv, accA, 0, 0, 0);               \
        }                                                                                     \
        { u32 lo, hi; dec4(Dx[c], lo, hi);                                                    \
          v4s A; u32* pA = (u32*)&A; pA[0] = lo; pA[1] = hi;                                  \
          v4s Bv; u32* pB = (u32*)&Bv;                                                        \
          pB[0] = (ABL_MFMA) ? 0u : (SK_LDSRT ? XR[8]      : XLD[(mm)*XPS + mD]);               \
          pB[1] = (ABL_MFMA) ? 0u : (SK_LDSRT ? XR[9]      : XLD[(mm)*XPS + mD+1u]);            \
          accB = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(A, Bv, accB, 0, 0, 0); }               \
        const u32 sbc = sbase0 + (u32)(4*(c))*(INPLACE==1?NBLK_:SBPR);                          \
        const u32 dA = (ABL_SCALE) ? 0x00010001u :                                             \
            (INPLACE >= 2 ? sC[c] : (INPLACE == 1 ? SDL[sbc + (u32)(g>>1)]                      \
                                                  : SDL[sbc + 5u*(u32)w + (u32)(g>>2)]));       \
        const u32 dB = (ABL_SCALE) ? 0x00010001u :                                             \
            (INPLACE >= 2 ? sD[c] : (INPLACE == 1 ? SDL[sbc + 8u + (u32)(g>>3)]                 \
                                                  : SDL[sbc + 5u*(u32)w + 4u]));                \
        const u16 sA = (INPLACE >= 1) ? (u16)(dA & 0xFFFFu) : (hA ? (u16)(dA >> 16) : (u16)(dA & 0xFFFFu)); \
        const u16 sB = (INPLACE >= 1) ? (u16)(dB & 0xFFFFu) : (hB ? (u16)(dB >> 16) : (u16)(dB & 0xFFFFu)); \
        vs[(mm)*NC + (c)]  = __half2float(*(const half*)&sA) * accA[e];                        \
        vs[(mm)*NC + (c)] += __half2float(*(const half*)&sB) * accB[e];                        \
        vs[(mm)*NC + (c)] += spl;                                                             \
    } while (0)

    // ---- SPLITCOST: price the 2-slice int8 split before committing to the arm -------------------
    // Job 3's arithmetic: Q8_0 weights are ALREADY int8, so only the activation splits. A bf16
    // significand is 8 bits; two int8 slices sharing a per-block exponent carry 14, so the split is
    // lossless. The budget is the dequant leg (140 ns) + one bf16 MFMA pass (83.1 ns) = 223.1 ns
    // against 2 dp4a passes at 63.14 TOPS = 103.8 ns, i.e. 119.3 ns of net saving. The split is
    // per-workgroup in-kernel (no repack, no producer, no pre-pass), so its VALU cost lands on the
    // critical path and must be measured, not assumed. This block performs exactly the split that arm
    // would do - per-element exponent max, h = rint(v), l = rint((v-h)*128) - on the 14 activation
    // elements this lane actually consumes, and folds the result into the output scaled by 2^-30 so
    // the compiler cannot eliminate it. The delta against the same arm without it IS the price.
    float spl = 0.f;
#if SPLITCOST
    {   u32 emx = 0u;
        #pragma unroll
        for (int j = 0; j < 7; ++j) {                    // 7 dwords = 14 bf16 elements
            const u32 d = XLD[mG + (u32)j];
            emx = max(emx, (d & 0x7F800000u) >> 23);
            emx = max(emx, (d >> 16) & 0x7F80u);
        }
        {   const u32 d = XLD[mD];
            emx = max(emx, (d & 0x7F800000u) >> 23);
            emx = max(emx, (d >> 16) & 0x7F80u); }
        const float sc = __uint_as_float((emx - 120u) << 23);        // 2^(emax - 7)
        #pragma unroll
        for (int j = 0; j < 7; ++j) {
            const u32 d = XLD[mG + (u32)j];
            const float a0 = __uint_as_float(d << 16);
            const float a1 = __uint_as_float(d & 0xFFFF0000u);
            const float v0 = a0 * sc, v1 = a1 * sc;
            const float h0 = rintf(v0), h1 = rintf(v1);
            spl += h0 + h1 + (rintf((v0 - h0) * 128.f) + rintf((v1 - h1) * 128.f)) * (1.f/128.f);
        }
        {   const u32 d = XLD[mD];
            const float a0 = __uint_as_float(d << 16), a1 = __uint_as_float(d & 0xFFFF0000u);
            const float v0 = a0 * sc, v1 = a1 * sc;
            const float h0 = rintf(v0), h1 = rintf(v1);
            spl += h0 + h1 + (rintf((v0 - h0) * 128.f) + rintf((v1 - h1) * 128.f)) * (1.f/128.f); }
        spl *= 1.f/1073741824.f;                         // 2^-30: live, below bf16 output resolution
    }
#endif

#if PIPE == 2
    // ILP-MATCHED DEEP ISSUE. Issue ALL NC sub-chunk loads before ANY compute, so the wavefront
    // carries NC x 20 B = 80 B per lane in flight at grid 160 - the SAME 1.64 MB chip-wide that
    // grid 640 carries with one 20 B load per lane across 4x the wavefronts. This is the arm the
    // occupancy argument actually needs: the machine's law is that the saturating quantity is BYTES
    // IN FLIGHT, not wavefronts per CU (4 wf/CU at ILP 4 and 8 wf/CU at ILP 2 carry the identical
    // 1,703,936 B and measure the identical rate). The first sweep cut the grid while holding ILP at
    // 1, so it cut the in-flight bytes by the same factor as the waves and the +68..100 % ramp on
    // bytes in flight swamped the thing being tested. PIPE=2 holds that quantity constant.
    #pragma unroll
    for (int c = 0; c < NC; ++c) LOAD_CHUNK(c);
    #pragma unroll
    for (int m = 0; m < M; ++m)
    #pragma unroll
    for (int c = 0; c < NC; ++c) COMPUTE_CHUNK(c, m);
#elif PIPE
    // SOFTWARE PIPELINE: load c, then for each c issue load(c+1) BEFORE compute(c) so the global
    // request for c+1 is in flight across c's whole MFMA chain.
    LOAD_CHUNK(0);
    #pragma unroll
    for (int c = 0; c < NC; ++c) {
        if (c + 1 < NC) LOAD_CHUNK(c + 1);
        #pragma unroll
        for (int m = 0; m < M; ++m) COMPUTE_CHUNK(c, m);
    }
#else
    // SERIAL control: load then compute, sub-chunk by sub-chunk. Same bytes, same MFMAs, same LDS,
    // same barrier - only the issue order relative to the compute differs.
    // A HOIST arm has ALREADY issued sub-chunk 0's requests in the staging window; re-issuing them
    // here would double the code/scale byte stream, so sub-chunk 0 is compute-only under HOIST.
    // (At the P4sc geometry NC = 1, so this collapses to COMPUTE_CHUNK(0) alone.)
#if HOIST
    #pragma unroll
    for (int m = 0; m < M; ++m) COMPUTE_CHUNK(0, m);
    #pragma unroll
    for (int c = 1; c < NC; ++c) { LOAD_CHUNK(c);
        #pragma unroll
        for (int m = 0; m < M; ++m) COMPUTE_CHUNK(c, m); }
#else
    #pragma unroll
    for (int c = 0; c < NC; ++c) { LOAD_CHUNK(c);
        #pragma unroll
        for (int m = 0; m < M; ++m) COMPUTE_CHUNK(c, m); }
#endif
#endif
    #undef LOAD_CHUNK
    #undef COMPUTE_CHUNK

    // ---- reduction: one RED slot per (wavefront, row slot), summed over wavefronts and rr --------
#if !ABL_RED
    #pragma unroll
    for (int m = 0; m < M; ++m)
    #pragma unroll
    for (int c = 0; c < NC; ++c) {
        float v = vs[m*NC + c];
#if !SK_RED
#if DPPTADD
        v = dpp_add_row_shr4(v);
        v = dpp_add_row_shr8(v);
#else
        v += dpp_row_shr4(v);
        v += dpp_row_shr8(v);
#endif
#endif
        // The bf16 activation carries NO quantization scale: the promoted D1 build reads the engine's
        // bf16 plane raw, so the Q294 `SC[route]` factor is 1.0 for every plane. The Q294 source
        // guarded that with `(M == 4) ? SC[route] : 1.0f` on a `SC = nullptr` pointer, which is the
        // null deref that made -DM=4 unrunnable. Q297 drops the factor for every M.
        if ((L & 15) >= 12) RED[(size_t)m*RPS + w*(4*RPB) + (L>>4)*RPB + (e + 4*c)] = v;
    }
    __syncthreads();
    // ONE consumer per output row, exactly as the subject (which uses `w == 0 && (L&12)==12`: four
    // lanes of wavefront 0, one per row). Here the 16 producer lanes of wavefront 0 enumerate
    //   j = 4*(L>>4) + (L&3)  in  0..15,
    // stepping by 16 for RPB > 16, and j is exactly the RED row-slot index (j = e + 4c), so
    //   c = j>>2, e2 = j&3,  row = rowb + 4*e2 + 16*c.
    // For NC=1 this collapses to the subject's four lanes bit for bit. The first build enumerated
    // ci = w*16 + (L>>4) with c = ci>>2, which for NC=2 reaches only ci in {0,1} -> c = 0 -> four
    // rows per block -> the gate's "rows-written = 1280/2560".
    if (w == 0 && (L & 15) >= 12) {
      // ---- Q326: THE GATE FACTORS, EVALUATED ONCE. This block is predicated to wavefront 0, so the
      // chain is issued by ONE wavefront per workgroup and, being outside the plane loop, ONCE per
      // workgroup -- not once per plane per wavefront.
      float gsc[M];
      #pragma unroll
      for (int m = 0; m < M; ++m) {
#if GATE == 5
          gsc[m] = 1.0f / (1.0f + __expf(-gs[m]));
#elif GATE == 6
          gsc[m] = __builtin_amdgcn_rcpf(1.0f + __expf(-gs[m]));
#elif GATE == 7 || GATE == 9
          gsc[m] = gs[m];                         // the producer pre-sigmoided: the slot IS g
#elif GATE == 10 || GATE == 11
          gsc[m] = gs[m];                         // presig, and the multiplies go packed
#else
          gsc[m] = 1.0f;
#endif
      }
#if GATE == 10 || GATE == 11
      // ---- Q326 PACKED MULTIPLY. v_pk_mul_f32 (gfx90a V_PK_MUL_F32) computes TWO fp32 products in
      // ONE VALU slot from a register pair. The consumer holds one accumulator per plane, so plane
      // pairs pack naturally: M multiplies become ceil(M/2). Exact: each product is a single fp32
      // multiply of the same two operands, in the same order, as the scalar form.
      { float redv[M]; int rowv[M];
        #pragma unroll
        for (int m = 0; m < M; ++m) {
            const int j = 4*(L >> 4) + (L & 3);
            const int c = j >> 2, e2 = j & 3;
            float red = 0.f;
            #pragma unroll
            for (int ww = 0; ww < NW; ++ww)
                #pragma unroll
                for (int rr = 0; rr < 4; ++rr) red += RED[(size_t)m*RPS + ww*(4*RPB) + rr*RPB + j];
#if BROKEN
            red *= 1.05f;
#endif
            redv[m] = red; rowv[m] = rowb + 4*e2 + 16*c;
        }
        #pragma unroll
        for (int m = 0; m+1 < M; m += 2) {
            float2 r = pk_mul_f32(make_float2(redv[m], redv[m+1]), make_float2(gsc[m], gsc[m+1]));
            { const u32 fa = __float_as_uint(r.x), fb = __float_as_uint(r.y);
              if (rowv[m]   < 2560) out[(size_t)m*rows + rowv[m]]
                  = (u16)((fa + 0x7FFFu + ((fa>>16)&1u)) >> 16);
              if (rowv[m+1] < 2560) out[(size_t)(m+1)*rows + rowv[m+1]]
                  = (u16)((fb + 0x7FFFu + ((fb>>16)&1u)) >> 16); } }
        if (M & 1) { const int m = M-1; const float r = redv[m] * gsc[m];
            const u32 fa = __float_as_uint(r);
            if (rowv[m] < 2560) out[(size_t)m*rows + rowv[m]] = (u16)((fa + 0x7FFFu + ((fa>>16)&1u)) >> 16); }
      }
#else
      #pragma unroll
      for (int m = 0; m < M; ++m)
      for (int j = 4*(L >> 4) + (L & 3); j < RPB; j += 16) {
        const int c = j >> 2, e2 = j & 3;
        float red = 0.f;
        #pragma unroll
        for (int ww = 0; ww < NW; ++ww)
            #pragma unroll
            for (int rr = 0; rr < 4; ++rr) red += RED[(size_t)m*RPS + ww*(4*RPB) + rr*RPB + j];
        const int row = rowb + 4*e2 + 16*c;
#if BROKEN
        red *= 1.05f;     // POSITIVE CONTROL: deliberate 5% error at the single common store
#endif
#if GATE == 2
        if (w == 0 && (L & 15) >= 12) gs = GATEP[GATEIDX];   // LATE SITE: round trip exposed here
#endif
#if GATE >= 1
#if GATE == 3
        const float gsc3 = gs[0];                // producer pre-sigmoided: one multiply, no MUFU
        red *= gsc3;
#elif GATE >= 5
        red *= gsc[m];                           // Q326: ONE evaluation, ONE multiply per plane
#else
        red *= 1.0f / (1.0f + __expf(-gs[m]));   // the Q322/Q324 form: chain INSIDE the plane loop
#endif
#endif
        if (row < 2560) { const u32 fb = __float_as_uint(red);
            out[(size_t)m*rows + row] = (u16)((fb + 0x7FFFu + ((fb>>16)&1u)) >> 16); }
      }
#endif
    }
    __syncthreads();
#endif
}
