// SPDX-License-Identifier: Apache-2.0
// Native BF16 router and shared gate. Keep both scores in FP32.
#include <torch/all.h>
#include <ATen/cuda/CUDAContext.h>
#include <c10/cuda/CUDAGuard.h>
#include <hip/hip_bfloat16.h>
#include <hip/hip_runtime.h>
#include <cstdint>
#include <string>

namespace {
using u16 = uint16_t;
using u32 = uint32_t;
using v4s = short __attribute__((vector_size(8)));
using v4f = float __attribute__((vector_size(16)));
using words4 = u32 __attribute__((vector_size(16)));
struct __attribute__((packed)) Native16 {
  words4 value;
};

__device__ __forceinline__ words4 native16(const u16* p) {
  return reinterpret_cast<const Native16*>(p)->value;
}
__device__ __forceinline__ v4s fragment(words4 p, int half) {
  union {
    u32 words[2];
    v4s bf16;
  } r;
  r.words[0] = p[2 * half];
  r.words[1] = p[2 * half + 1];
  return r.bf16;
}

__global__ __launch_bounds__(64) void router_shared_native(
    const u16* __restrict__ router, const u16* __restrict__ shared,
    const u16* __restrict__ x, float* __restrict__ out) {
#if defined(__gfx90a__)
  const unsigned row = blockIdx.x, lane = threadIdx.x, e = lane & 3;
  const u16* weight = row < 512 ? router + row * 2560 : shared;
  words4 weights[5], inputs[5];
  #pragma unroll
  for (unsigned c = 0; c < 5; ++c) {
    const unsigned k = 512 * c + 8 * lane;
    weights[c] = native16(weight + k);
    inputs[c] = native16(x + k);
  }
  v4f acc_a = {0, 0, 0, 0}, acc_b = {0, 0, 0, 0};
  #pragma unroll
  for (unsigned c = 0; c < 4; ++c) {
  #pragma unroll
    for (int q = 0; q < 2; ++q) {
      acc_a = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(
          fragment(weights[c], q), fragment(inputs[c], q), acc_a, 0, 0, 0);
    }
  }
  #pragma unroll
  for (int q = 0; q < 2; ++q) {
    acc_b = __builtin_amdgcn_mfma_f32_4x4x4bf16_1k(
        fragment(weights[4], q), fragment(inputs[4], q), acc_b, 0, 0, 0);
  }
  float value = acc_a[e] + acc_b[e];
  #pragma unroll
  for (int mask = 32; mask > 0; mask >>= 1) {
    value += __shfl_down(value, mask, 64);
  }
  if (lane == 0) out[row] = value;
#endif
}

__global__ __launch_bounds__(256) void shared_scale_native(
    const float* gate, const hip_bfloat16* shared, hip_bfloat16* output) {
  const unsigned i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < 2560) {
    const float scale = 1.0f / (1.0f + expf(-gate[0]));
    output[i] = hip_bfloat16(scale * static_cast<float>(shared[i]));
  }
}

void check_tensor(const torch::Tensor& tensor, at::ScalarType dtype,
                  at::IntArrayRef shape, const c10::Device& device) {
  TORCH_CHECK(tensor.is_cuda() && tensor.device() == device,
              "Native router/shared gate requires one CUDA device");
  TORCH_CHECK(tensor.scalar_type() == dtype && tensor.sizes() == shape &&
                  tensor.is_contiguous(),
              "Unsupported native router/shared gate tensor contract");
  TORCH_CHECK(reinterpret_cast<uintptr_t>(tensor.data_ptr()) % 16 == 0,
              "Native router/shared gate requires 16-byte input alignment");
}

void check_architecture() {
  const std::string arch = at::cuda::getCurrentDeviceProperties()->gcnArchName;
  TORCH_CHECK(arch.rfind("gfx90a", 0) == 0,
              "Native router/shared gate supports gfx90a only");
}
}  // namespace

torch::Tensor qwen4_exp_router_shared_gate(torch::Tensor router,
                                           torch::Tensor shared,
                                           torch::Tensor activation) {
  const auto device = activation.device();
  check_tensor(activation, at::kBFloat16, {1, 2560}, device);
  check_tensor(router, at::kBFloat16, {512, 2560}, device);
  check_tensor(shared, at::kBFloat16, {1, 2560}, device);
  const c10::cuda::CUDAGuard guard(device);
  check_architecture();
  auto output = torch::empty({1, 513}, activation.options().dtype(at::kFloat));
  const hipStream_t stream = at::cuda::getCurrentCUDAStream().stream();
  hipLaunchKernelGGL(router_shared_native, dim3(513), dim3(64), 0, stream,
                     reinterpret_cast<const u16*>(router.data_ptr()),
                     reinterpret_cast<const u16*>(shared.data_ptr()),
                     reinterpret_cast<const u16*>(activation.data_ptr()),
                     output.data_ptr<float>());
  TORCH_CHECK(hipGetLastError() == hipSuccess,
              "Native router/shared gate launch failed");
  return output;
}

torch::Tensor qwen4_exp_native_shared_scale(torch::Tensor shared,
                                            torch::Tensor gate) {
  const auto device = shared.device();
  check_tensor(shared, at::kBFloat16, {1, 2560}, device);
  // The scalar view starts at FP32 element 512 and remains 16-byte aligned.
  check_tensor(gate, at::kFloat, {1, 1}, device);
  const c10::cuda::CUDAGuard guard(device);
  check_architecture();
  auto output = torch::empty_like(shared);
  const hipStream_t stream = at::cuda::getCurrentCUDAStream().stream();
  hipLaunchKernelGGL(shared_scale_native, dim3(10), dim3(256), 0, stream,
                     gate.data_ptr<float>(),
                     reinterpret_cast<const hip_bfloat16*>(shared.data_ptr()),
                     reinterpret_cast<hip_bfloat16*>(output.data_ptr()));
  TORCH_CHECK(hipGetLastError() == hipSuccess,
              "Native shared scaling launch failed");
  return output;
}
