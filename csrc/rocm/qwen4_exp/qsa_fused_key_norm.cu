// SPDX-License-Identifier: Apache-2.0
// Fused Qwen4Exp compressed-key RMSNorm and one-dimensional RoPE.
#include <torch/all.h>
#include <ATen/cuda/CUDAContext.h>
#include <c10/cuda/CUDAGuard.h>

#include <hip/hip_bfloat16.h>
#include <hip/hip_runtime.h>
#include <cstddef>
#include <cstdint>
#include <string>

namespace qsa_fused_key_norm {
using Bf16 = hip_bfloat16;
constexpr float kEpsilon = 1.0e-6f;
constexpr int kCacheRows = 262144;
constexpr int kCacheWidth = 64;
constexpr unsigned long long kWaveMask = ~0ull;
union F32Bits { float f; uint32_t u; };
union Bf16Bits { Bf16 value; uint16_t bits; };

__device__ __forceinline__ float exact_bpermute(float value, uint32_t index) {
  return F32Bits{.u = static_cast<uint32_t>(
      __builtin_amdgcn_ds_bpermute(index, F32Bits{.f = value}.u))}.f;
}

#define DEFINE_DPP(name, shift)                                               \
  __device__ __forceinline__ float name(float value) {                        \
    float dpp_sum, other, accepted_sum;                                        \
    asm volatile("s_nop 1\n\tv_add_f32 %0, %1, %2 row_shl:" #shift          \
                 " row_mask:0xf bank_mask:0xf bound_ctrl:1"                  \
                 : "=v"(dpp_sum) : "v"(value), "v"(value));                \
    asm volatile("v_mov_b32 %0, %1 row_shl:" #shift                          \
                 " row_mask:0xf bank_mask:0xf bound_ctrl:1\n\ts_nop 1"      \
                 : "=v"(other) : "v"(value));                               \
    asm volatile("v_add_f32_e32 %0, %1, %2\n\ts_nop 1"                      \
                 : "=v"(accepted_sum) : "v"(value), "v"(other));           \
    const bool special =                                                        \
        ((F32Bits{.f = value}.u | F32Bits{.f = other}.u) & 0x7f800000u) ==     \
        0x7f800000u;                                                            \
    return special ? accepted_sum : dpp_sum;                                    \
  }
DEFINE_DPP(dpp8, 8)
DEFINE_DPP(dpp4, 4)
DEFINE_DPP(dpp2, 2)
DEFINE_DPP(dpp1, 1)
#undef DEFINE_DPP

__device__ __forceinline__ float exact_sum(float value, int lane) {
  value += exact_bpermute(value, static_cast<uint32_t>((lane + 32) << 2));
  value += exact_bpermute(value, static_cast<uint32_t>((lane + 16) << 2));
  value = dpp8(value);
  value = dpp4(value);
  value = dpp2(value);
  value = dpp1(value);
  return exact_bpermute(value, 0);
}

__device__ __forceinline__ float fallback_sum(float value) {
#pragma unroll
  for (int offset = 32; offset > 0; offset >>= 1)
    value += __shfl_down_sync(kWaveMask, value, offset, 64);
  return __shfl_sync(kWaveMask, value, 0, 64);
}

__device__ __forceinline__ Bf16 exact_bf16(float value) {
  const F32Bits source{.f = value};
  const uint32_t rounded = source.u + 0x7fffu + ((source.u >> 16) & 1u);
  const uint32_t special = source.u + ((source.u & 0xffffu) != 0 ? 0x10000u : 0u);
  const uint32_t selected =
      (source.u & 0x7f800000u) == 0x7f800000u ? special : rounded;
  return Bf16Bits{.bits = static_cast<uint16_t>(selected >> 16)}.value;
}

__device__ __forceinline__ Bf16 rope_bf16(float value) {
  const F32Bits source{.f = value};
  const bool nan = (source.u & 0x7f800000u) == 0x7f800000u &&
                   (source.u & 0x007fffffu) != 0;
  if (nan) return Bf16Bits{.bits = 0x7fc0u}.value;
  const uint32_t rounded = source.u + 0x7fffu + ((source.u >> 16) & 1u);
  return Bf16Bits{.bits = static_cast<uint16_t>(rounded >> 16)}.value;
}

extern "C" __global__ __launch_bounds__(64)
void qsa_fused_key_norm_kernel(const Bf16 *__restrict__ input,
                              const float *__restrict__ gamma,
                              const int64_t *__restrict__ position,
                              const Bf16 *__restrict__ cache,
                              Bf16 *__restrict__ output,
                              Bf16 *__restrict__ boundary) {
  const int lane = static_cast<int>(threadIdx.x);
  const int64_t selected_position = position[0];
  // This uniform guard rejects the work item before any cache index is formed.
  // It remains active when a captured graph replays with updated position data.
  if (selected_position < 0 || selected_position >= kCacheRows) return;

  const float x0 = static_cast<float>(input[lane]);
  const float x1 = static_cast<float>(input[lane + 64]);
  float sum = __builtin_fmaf(x0, x0, x1 * x1);
  const bool nonfinite =
      (F32Bits{.f = sum}.u & 0x7f800000u) == 0x7f800000u;
  sum = __ballot_sync(kWaveMask, nonfinite) ? fallback_sum(sum)
                                            : exact_sum(sum, lane);
  const float inv = rsqrtf(sum * (1.0f / 128.0f) + kEpsilon);
  const Bf16 a = exact_bf16(x0 * inv * gamma[lane]);
  const Bf16 b = exact_bf16(x1 * inv * gamma[lane + 64]);
  if (boundary) {
    boundary[lane] = a;
    boundary[lane + 64] = b;
  }
  output[lane + 64] = b;
  const float partner = exact_bpermute(
      static_cast<float>(a), static_cast<uint32_t>(((lane & 31) + 32) << 2));
  if (lane < 32) {
    const Bf16 *row = cache + selected_position * kCacheWidth;
    const float cosine = static_cast<float>(row[lane]);
    const float sine = static_cast<float>(row[32 + lane]);
    const float u = static_cast<float>(a);
    const float v = partner;
    const Bf16 uc = rope_bf16(u * cosine);
    const Bf16 vs = rope_bf16(v * sine);
    const Bf16 vc = rope_bf16(v * cosine);
    const Bf16 us = rope_bf16(u * sine);
    output[lane] = rope_bf16(static_cast<float>(uc) - static_cast<float>(vs));
    output[lane + 32] =
        rope_bf16(static_cast<float>(vc) + static_cast<float>(us));
  }
}

}  // namespace qsa_fused_key_norm

torch::Tensor qwen4_exp_qsa_normalize_key(
    const torch::Tensor& input, const torch::Tensor& gamma,
    const torch::Tensor& position, const torch::Tensor& cache) {
  using namespace qsa_fused_key_norm;
  TORCH_CHECK(input.is_cuda() && gamma.is_cuda() && position.is_cuda() &&
              cache.is_cuda(),
              "QSA fused key normalization requires GPU tensors");
  TORCH_CHECK(input.scalar_type() == at::kBFloat16 &&
              gamma.scalar_type() == at::kFloat &&
              position.scalar_type() == at::kLong &&
              cache.scalar_type() == at::kBFloat16,
              "QSA fused key normalization tensor dtype mismatch");
  TORCH_CHECK(input.sizes() == at::IntArrayRef({1, 128}) &&
              gamma.sizes() == at::IntArrayRef({128}) &&
              position.sizes() == at::IntArrayRef({1}) &&
              cache.sizes() == at::IntArrayRef({262144, 64}),
              "QSA fused key normalization tensor shape mismatch");
  TORCH_CHECK(input.is_contiguous() && gamma.is_contiguous() &&
              cache.is_contiguous() && position.stride(0) > 0,
              "QSA fused key normalization tensor stride mismatch");
  const auto device = input.device();
  TORCH_CHECK(gamma.device() == device && position.device() == device &&
              cache.device() == device,
              "QSA fused key normalization tensors must share one device");
  c10::cuda::CUDAGuard guard(device);
  const std::string architecture =
      at::cuda::getCurrentDeviceProperties()->gcnArchName;
  TORCH_CHECK(architecture.rfind("gfx90a", 0) == 0,
              "QSA fused key normalization requires gfx90a");

  auto output = torch::empty({128}, input.options());
  const hipStream_t stream = at::cuda::getCurrentCUDAStream().stream();
  hipLaunchKernelGGL(qsa_fused_key_norm_kernel, dim3(1), dim3(64), 0,
                     stream,
                     reinterpret_cast<const Bf16*>(input.data_ptr()),
                     reinterpret_cast<const float*>(gamma.data_ptr()),
                     reinterpret_cast<const int64_t*>(position.data_ptr()),
                     reinterpret_cast<const Bf16*>(cache.data_ptr()),
                     reinterpret_cast<Bf16*>(output.data_ptr()),
                     static_cast<Bf16*>(nullptr));
  TORCH_CHECK(hipGetLastError() == hipSuccess,
              "QSA fused key normalization kernel launch failed");
  return output;
}
