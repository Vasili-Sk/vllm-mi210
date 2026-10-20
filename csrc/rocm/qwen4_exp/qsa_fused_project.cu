// SPDX-License-Identifier: Apache-2.0
// Fused Qwen4Exp QSA projection, query RMSNorm, and one-dimensional RoPE.
// The query RMSNorm result is stored as BF16 before RoPE reloads it.
// Raw key rows 512 through 639 keep the exact projection result.

#include <torch/all.h>
#include <ATen/cuda/CUDAContext.h>
#include <c10/cuda/CUDAGuard.h>

#include <hip/hip_bfloat16.h>
#include <hip/hip_runtime.h>
#include <cstdint>
#include <string>

namespace qsa_fused_project {
constexpr int LDS_SIZE = 64 * 1024;

template <typename T>
__device__ __forceinline__ T loadnt(T* address) {
  return __builtin_nontemporal_load(address);
}

__device__ __forceinline__ uint32_t min__(uint32_t left, uint32_t right) {
  return left < right ? left : right;
}
constexpr int kK = 2560;
constexpr int kM = 640;
constexpr int kQueryRows = 512;
constexpr int kHeadWidth = 128;
constexpr int kCuCount = 104;
constexpr int kActiveWaves = 4;
constexpr int kCacheRows = 262144;
constexpr int kCacheWidth = 64;
constexpr float kEpsilon = 1.0e-6f;
constexpr unsigned long long kWaveMask = 0xffffffffffffffffull;
using Bf16 = __hip_bfloat16;
union F32Bits { float f; uint32_t u; };
union Bf16Bits { Bf16 value; uint16_t bits; };

__device__ __forceinline__ float exact_bpermute(float value, uint32_t byte_index) {
  const F32Bits source{.f = value};
  return F32Bits{.u = static_cast<uint32_t>(
      __builtin_amdgcn_ds_bpermute(byte_index, source.u))}.f;
}

__device__ __forceinline__ float finite_dpp_sum(float value, int lane) {
  value += exact_bpermute(value, static_cast<uint32_t>((lane + 32) << 2));
  value += exact_bpermute(value, static_cast<uint32_t>((lane + 16) << 2));
  const F32Bits s8{.u = static_cast<uint32_t>(__builtin_amdgcn_mov_dpp(
      F32Bits{.f = value}.u, 0x108, 0xf, 0xf, true))};
  value += s8.f;
  const F32Bits s4{.u = static_cast<uint32_t>(__builtin_amdgcn_mov_dpp(
      F32Bits{.f = value}.u, 0x104, 0xf, 0xf, true))};
  value += s4.f;
  const F32Bits s2{.u = static_cast<uint32_t>(__builtin_amdgcn_mov_dpp(
      F32Bits{.f = value}.u, 0x102, 0xf, 0xf, true))};
  value += s2.f;
  const F32Bits s1{.u = static_cast<uint32_t>(__builtin_amdgcn_mov_dpp(
      F32Bits{.f = value}.u, 0x101, 0xf, 0xf, true))};
  value += s1.f;
  return exact_bpermute(value, 0);
}

__device__ __forceinline__ float fallback_wave_sum(float value) {
#pragma unroll
  for (int offset = 32; offset > 0; offset >>= 1)
    value += __shfl_down_sync(kWaveMask, value, offset, 64);
  return __shfl_sync(kWaveMask, value, 0, 64);
}

__device__ __forceinline__ Bf16 exact_bf16(float value) {
  const F32Bits source{.f = value};
  const uint32_t rounded = source.u + 0x7fffu + ((source.u >> 16) & 1u);
  const uint32_t payload_bit = static_cast<uint32_t>((source.u & 0xffffu) != 0) << 16;
  const uint32_t special = source.u | payload_bit;
  const uint32_t selected = (source.u & 0x7f800000u) == 0x7f800000u ? special : rounded;
  return Bf16Bits{.bits = static_cast<uint16_t>(selected >> 16)}.value;
}

// Canonicalize every NaN result to positive BF16 0x7fc0.
// Finite values and infinities use round-to-nearest-even at each BF16 boundary.
__device__ __forceinline__ Bf16 rope_bf16(float value) {
  const F32Bits source{.f = value};
  const bool nan = (source.u & 0x7f800000u) == 0x7f800000u &&
                   (source.u & 0x007fffffu) != 0;
  if (nan) return Bf16Bits{.bits = 0x7fc0u}.value;
  const uint32_t rounded = source.u + 0x7fffu + ((source.u >> 16) & 1u);
  return Bf16Bits{.bits = static_cast<uint16_t>(rounded >> 16)}.value;
}

__device__ __forceinline__ Bf16 finish(float x, float inv, float gamma) {
  return exact_bf16(x * inv * gamma);
}

template <bool CAPTURE_BOUNDARY>
__global__ void __launch_bounds__(16 * 64)
qsa_fused_project_kernel(const int K, const int Kbp, const int Kap, const int M,
    const Bf16 *__restrict__ B, const Bf16 *__restrict__ A,
    Bf16 *C, const float *__restrict__ gamma, uint32_t *counters,
    const int64_t *__restrict__ position, const Bf16 *__restrict__ cache,
    Bf16 *boundary) {
  constexpr int THRDS = 64;
  constexpr int YTILE = 2;
  constexpr int WvPrGrp = 16;
  constexpr int A_CHUNK = 8;
  constexpr int UNRL = 2;
  using scalar8 = __attribute__((__vector_size__((A_CHUNK / 2) * sizeof(float)))) float;
  using half4 = __attribute__((__vector_size__((A_CHUNK / 2) * sizeof(__bf16)))) __bf16;
  union bigType {
    Bf16 h[A_CHUNK]; float f[A_CHUNK / 2]; float2 f2[A_CHUNK / 4];
    double d[A_CHUNK / 4]; half4 h4[A_CHUNK / 4]; scalar8 h8;
  };
  __shared__ Bf16 s[LDS_SIZE / 2];
  for (uint32_t k = (threadIdx.y * THRDS + threadIdx.x) * A_CHUNK;
       k < static_cast<uint32_t>(Kap); k += THRDS * WvPrGrp * A_CHUNK)
    *((bigType *)(&s[k])) = *((const bigType *)(&A[k]));
  __syncthreads();
  if (threadIdx.y >= kActiveWaves) return;
  uint32_t m = (blockIdx.x * kActiveWaves + threadIdx.y) * YTILE;
  while (m < static_cast<uint32_t>(M)) {
    float sum[YTILE] = {};
    const uint32_t paired_end = static_cast<uint32_t>(K - THRDS * A_CHUNK);
    for (uint32_t k1 = 0; k1 < paired_end; k1 += THRDS * A_CHUNK * UNRL) {
      bigType bigA[UNRL] = {};
      bigType bigB[YTILE][UNRL];
#pragma unroll
      for (uint32_t k2 = 0; k2 < UNRL; ++k2) {
        const uint32_t k_ = k1 + k2 * THRDS * A_CHUNK + threadIdx.x * A_CHUNK;
        const Bf16 *B_ = &B[k_];
        for (int y = 0; y < YTILE; ++y)
          bigB[y][k2].h8 = loadnt((scalar8 *)(&B_[min__(y + m, M - 1) * Kbp]));
      }
#pragma unroll
      for (uint32_t k2 = 0; k2 < UNRL; ++k2) {
        const uint32_t k_ = k1 + k2 * THRDS * A_CHUNK + threadIdx.x * A_CHUNK;
        bigA[k2] = *((const bigType *)(&s[k_]));
      }
#pragma unroll
      for (uint32_t k2 = 0; k2 < UNRL; ++k2)
        for (int y = 0; y < YTILE; ++y)
#pragma unroll
          for (uint32_t b = 0; b < A_CHUNK / 2; ++b) {
            const float2 products = __bfloat1622float2(
                *((__hip_bfloat162 *)(&bigA[k2].f[b]))) *
                __bfloat1622float2(*((__hip_bfloat162 *)(&bigB[y][k2].f[b])));
            sum[y] += products.x + products.y;
          }
    }
    {
      const uint32_t tail_k = static_cast<uint32_t>(K - THRDS * A_CHUNK);
      const uint32_t k_ = tail_k + threadIdx.x * A_CHUNK;
      bigType bigA = *((const bigType *)(&s[k_]));
      bigType bigB[YTILE];
      const Bf16 *B_ = &B[k_];
      for (int y = 0; y < YTILE; ++y)
        bigB[y].h8 = loadnt((scalar8 *)(&B_[min__(y + m, M - 1) * Kbp]));
      for (int y = 0; y < YTILE; ++y)
#pragma unroll
        for (uint32_t b = 0; b < A_CHUNK / 2; ++b) {
          const float2 products = __bfloat1622float2(
              *((__hip_bfloat162 *)(&bigA.f[b]))) *
              __bfloat1622float2(*((__hip_bfloat162 *)(&bigB[y].f[b])));
          sum[y] += products.x + products.y;
        }
    }
    __builtin_amdgcn_sched_barrier(0);
    for (int y = 0; y < YTILE; ++y) {
      sum[y] += __builtin_amdgcn_mov_dpp(sum[y], 0x118, 0xf, 0xf, 1);
      sum[y] += __builtin_amdgcn_mov_dpp(sum[y], 0x114, 0xf, 0xf, 1);
      sum[y] += __builtin_amdgcn_mov_dpp(sum[y], 0x112, 0xf, 0xf, 1);
      sum[y] += __builtin_amdgcn_mov_dpp(sum[y], 0x111, 0xf, 0xf, 1);
      sum[y] += __builtin_amdgcn_mov_dpp(sum[y], 0x142, 0xf, 0xf, 1);
      sum[y] += __builtin_amdgcn_mov_dpp(sum[y], 0x143, 0xf, 0xf, 1);
    }
    if (threadIdx.x == 63) {
      C[m] = __float2bfloat16(sum[0]);
      C[m + 1] = __float2bfloat16(sum[1]);
    }

    uint32_t old_count = 0;
    if (m < kQueryRows && threadIdx.x == 63)
      old_count = __hip_atomic_fetch_add(&counters[m / kHeadWidth], 1u,
                                         __ATOMIC_RELEASE,
                                         __HIP_MEMORY_SCOPE_AGENT);
    old_count = __shfl_sync(kWaveMask, old_count, 63, 64);
    if (m < kQueryRows && old_count == 63u) {
      const int head = static_cast<int>(m / kHeadWidth);
      const int lane = static_cast<int>(threadIdx.x);
      (void)__hip_atomic_load(&counters[head], __ATOMIC_ACQUIRE,
                              __HIP_MEMORY_SCOPE_AGENT);
      const int base = head * kHeadWidth;
      const float x0 = static_cast<float>(C[base + lane]);
      const float x1 = static_cast<float>(C[base + lane + 64]);
      float norm_sum = __builtin_fmaf(x0, x0, x1 * x1);
      const bool nonfinite = (F32Bits{.f = norm_sum}.u & 0x7f800000u) == 0x7f800000u;
      if (__ballot_sync(kWaveMask, nonfinite) == 0)
        norm_sum = finite_dpp_sum(norm_sum, lane);
      else
        norm_sum = fallback_wave_sum(norm_sum);
      const float inv = rsqrtf(norm_sum * 0.0078125f + kEpsilon);
      const Bf16 n0 = finish(x0, inv, gamma[lane]);
      const Bf16 n1 = finish(x1, inv, gamma[lane + 64]);
      C[base + lane] = n0;
      C[base + lane + 64] = n1;
      if constexpr (CAPTURE_BOUNDARY) {
        boundary[base + lane] = n0;
        boundary[base + lane + 64] = n1;
      }
      // This store/reload boundary is the accepted BF16 RMSNorm boundary.
      __syncwarp(kWaveMask);
      const int64_t pos = position[0];
      if (lane < 32 && pos >= 0 && pos < kCacheRows) {
        const float a = static_cast<float>(C[base + lane]);
        const float b = static_cast<float>(C[base + lane + 32]);
        const float cosine = static_cast<float>(cache[pos * kCacheWidth + lane]);
        const float sine = static_cast<float>(cache[pos * kCacheWidth + 32 + lane]);
        const Bf16 ac = rope_bf16(a * cosine);
        const Bf16 bs = rope_bf16(b * sine);
        const Bf16 bc = rope_bf16(b * cosine);
        const Bf16 as = rope_bf16(a * sine);
        C[base + lane] = rope_bf16(static_cast<float>(ac) - static_cast<float>(bs));
        C[base + lane + 32] = rope_bf16(static_cast<float>(bc) + static_cast<float>(as));
      }
      __syncwarp(kWaveMask);
      if (lane == 63)
        __hip_atomic_store(&counters[head], 0u, __ATOMIC_RELEASE,
                           __HIP_MEMORY_SCOPE_AGENT);
    }
    m += kCuCount * kActiveWaves * YTILE;
  }
}

}  // namespace qsa_fused_project

torch::Tensor qwen4_exp_qsa_project(
    const torch::Tensor& weight, const torch::Tensor& activation,
    const torch::Tensor& gamma, const torch::Tensor& position,
    const torch::Tensor& cache) {
  using namespace qsa_fused_project;
  TORCH_CHECK(weight.is_cuda() && activation.is_cuda() && gamma.is_cuda() &&
              position.is_cuda() && cache.is_cuda(),
              "QSA fused projection requires GPU tensors");
  TORCH_CHECK(weight.scalar_type() == at::kBFloat16 &&
              activation.scalar_type() == at::kBFloat16 &&
              gamma.scalar_type() == at::kFloat &&
              position.scalar_type() == at::kLong &&
              cache.scalar_type() == at::kBFloat16,
              "QSA fused projection tensor dtype mismatch");
  TORCH_CHECK(weight.sizes() == at::IntArrayRef({640, 2560}) &&
              activation.sizes() == at::IntArrayRef({1, 2560}) &&
              gamma.sizes() == at::IntArrayRef({128}) &&
              position.sizes() == at::IntArrayRef({1}) &&
              cache.sizes() == at::IntArrayRef({262144, 64}),
              "QSA fused projection tensor shape mismatch");
  TORCH_CHECK(weight.is_contiguous() && activation.is_contiguous() &&
              gamma.is_contiguous() && position.is_contiguous() &&
              cache.is_contiguous(),
              "QSA fused projection requires contiguous tensors");
  const auto device = weight.device();
  TORCH_CHECK(activation.device() == device && gamma.device() == device &&
              position.device() == device && cache.device() == device,
              "QSA fused projection tensors must share one device");
  c10::cuda::CUDAGuard guard(device);
  const std::string architecture =
      at::cuda::getCurrentDeviceProperties()->gcnArchName;
  TORCH_CHECK(architecture.rfind("gfx90a", 0) == 0,
              "QSA fused projection requires gfx90a");

  auto output = torch::empty({kM}, activation.options());
  auto counters = torch::zeros(
      {4}, torch::TensorOptions().dtype(torch::kInt32).device(device));
  const hipStream_t stream = at::cuda::getCurrentCUDAStream().stream();
  hipLaunchKernelGGL((qsa_fused_project_kernel<false>), dim3(kCuCount),
      dim3(64, 16), 0, stream, kK, kK, kK, kM,
      reinterpret_cast<const Bf16*>(weight.data_ptr()),
      reinterpret_cast<const Bf16*>(activation.data_ptr()),
      reinterpret_cast<Bf16*>(output.data_ptr()),
      reinterpret_cast<const float*>(gamma.data_ptr()),
      reinterpret_cast<uint32_t*>(counters.data_ptr()),
      reinterpret_cast<const int64_t*>(position.data_ptr()),
      reinterpret_cast<const Bf16*>(cache.data_ptr()),
      static_cast<Bf16*>(nullptr));
  TORCH_CHECK(hipGetLastError() == hipSuccess,
              "QSA fused projection kernel launch failed");
  return output;
}
