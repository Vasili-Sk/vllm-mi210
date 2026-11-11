// SPDX-License-Identifier: Apache-2.0
#include <ATen/cuda/CUDAContext.h>
#include <hip/hip_runtime.h>
#include <torch/extension.h>

#include <cfloat>
#include <cstdint>

namespace {
constexpr int kExperts = 512;
constexpr int kTopK = 10;
constexpr int kWaveSize = 64;
constexpr int kValuesPerLane = 8;

__device__ __forceinline__ std::uint32_t bf16_rank(std::uint16_t bits) {
  if ((bits & 0x7fffu) == 0) bits = 0;
  if ((bits & 0x7f80u) == 0x7f80u && (bits & 0x007fu) != 0) return 1;
  const std::uint32_t ordered = (bits & 0x8000u) ? (static_cast<std::uint32_t>(~bits) & 0xffffu) : static_cast<std::uint32_t>(bits ^ 0x8000u);
  if (bits == 0xff80u) return 0;
  return ordered - 0x7fu + 2u;
}

__device__ __forceinline__ float rank_to_float(std::uint32_t rank) {
  if (rank == 0) return -INFINITY;
  if (rank == 1) return -FLT_MAX;
  const std::uint32_t ordered = rank + 0x7fu - 2u;
  const std::uint16_t bits = (ordered & 0x8000u) ? static_cast<std::uint16_t>(ordered ^ 0x8000u) : static_cast<std::uint16_t>(~ordered);
  return __uint_as_float(static_cast<std::uint32_t>(bits) << 16);
}

__device__ __forceinline__ std::uint32_t packed_key(std::uint16_t bits, int expert) {
  return (bf16_rank(bits) << 9) | static_cast<std::uint32_t>(kExperts - 1 - expert);
}

__device__ __forceinline__ void sort_pair_desc(std::uint32_t& first, std::uint32_t& second) {
  const std::uint32_t high = first > second ? first : second;
  const std::uint32_t low = first > second ? second : first;
  first = high;
  second = low;
}

__device__ __forceinline__ void sort8_desc(std::uint32_t& k0, std::uint32_t& k1, std::uint32_t& k2, std::uint32_t& k3, std::uint32_t& k4, std::uint32_t& k5, std::uint32_t& k6, std::uint32_t& k7) {
  sort_pair_desc(k0, k1); sort_pair_desc(k2, k3);
  sort_pair_desc(k4, k5); sort_pair_desc(k6, k7);
  sort_pair_desc(k0, k2); sort_pair_desc(k1, k3);
  sort_pair_desc(k4, k6); sort_pair_desc(k5, k7);
  sort_pair_desc(k1, k2); sort_pair_desc(k5, k6);
  sort_pair_desc(k0, k4); sort_pair_desc(k3, k7);
  sort_pair_desc(k1, k5); sort_pair_desc(k2, k6);
  sort_pair_desc(k1, k4); sort_pair_desc(k3, k6);
  sort_pair_desc(k2, k4); sort_pair_desc(k3, k5);
  sort_pair_desc(k3, k4);
}

__device__ __forceinline__ float lane0_broadcast(float value) {
  const std::uint32_t bits = static_cast<std::uint32_t>(__builtin_amdgcn_ds_bpermute(0u, static_cast<int>(__float_as_uint(value))));
  return __uint_as_float(bits);
}

template <int RowsPerBlock>
__global__ __launch_bounds__(kWaveSize * RowsPerBlock) void top10_kernel(const std::uint16_t* logits, float* weights, std::int32_t* ids, int rows) {
#if defined(__gfx90a__)
  const int lane = threadIdx.x & (kWaveSize - 1);
  const int wave = threadIdx.x / kWaveSize;
  const int row = static_cast<int>(blockIdx.x) * RowsPerBlock + wave;
  if (row >= rows) return;

  const uint4 packed = reinterpret_cast<const uint4*>(logits + static_cast<std::int64_t>(row) * kExperts)[lane];
  const int expert0 = lane * kValuesPerLane;
  std::uint32_t k0 = packed_key(static_cast<std::uint16_t>(packed.x), expert0 + 0);
  std::uint32_t k1 = packed_key(static_cast<std::uint16_t>(packed.x >> 16), expert0 + 1);
  std::uint32_t k2 = packed_key(static_cast<std::uint16_t>(packed.y), expert0 + 2);
  std::uint32_t k3 = packed_key(static_cast<std::uint16_t>(packed.y >> 16), expert0 + 3);
  std::uint32_t k4 = packed_key(static_cast<std::uint16_t>(packed.z), expert0 + 4);
  std::uint32_t k5 = packed_key(static_cast<std::uint16_t>(packed.z >> 16), expert0 + 5);
  std::uint32_t k6 = packed_key(static_cast<std::uint16_t>(packed.w), expert0 + 6);
  std::uint32_t k7 = packed_key(static_cast<std::uint16_t>(packed.w >> 16), expert0 + 7);
  sort8_desc(k0, k1, k2, k3, k4, k5, k6, k7);

  std::uint32_t selected_key = 0;
#pragma unroll
  for (int slot = 0; slot < kTopK; ++slot) {
    std::uint32_t best_key = k0;
#pragma unroll
    for (int mask = kWaveSize / 2; mask > 0; mask >>= 1) {
      const std::uint32_t other = __shfl_xor(best_key, mask, kWaveSize);
      best_key = other > best_key ? other : best_key;
    }
    if (lane == slot) selected_key = best_key;
    const int best_expert = kExperts - 1 - static_cast<int>(best_key & (kExperts - 1));
    if (best_expert / kValuesPerLane == lane) {
      k0 = k1; k1 = k2; k2 = k3; k3 = k4;
      k4 = k5; k5 = k6; k6 = k7; k7 = 0;
    }
  }

  const float selected_value = rank_to_float(selected_key >> 9);
  const float maximum = lane0_broadcast(selected_value);
  const float exponent = lane < kTopK ? expf(selected_value - maximum) : 0.0f;
  float denominator = exponent;
#pragma unroll
  for (int mask = 8; mask > 0; mask >>= 1) denominator += __shfl_xor(denominator, mask, kWaveSize);

  if (lane < kTopK) {
    const int output = row * kTopK + lane;
    ids[output] = kExperts - 1 - static_cast<int>(selected_key & (kExperts - 1));
    weights[output] = exponent / denominator;
  }
#endif
}

template <int RowsPerBlock>
void launch(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) {
  TORCH_CHECK(logits.is_cuda() && logits.is_contiguous() && logits.dim() == 2 && logits.size(1) == kExperts && logits.scalar_type() == torch::kBFloat16, "logits must be contiguous CUDA BF16 [M,512]");
  TORCH_CHECK(weights.is_cuda() && weights.is_contiguous() && weights.dim() == 2 && weights.size(0) == logits.size(0) && weights.size(1) == kTopK && weights.scalar_type() == torch::kFloat32, "weights must be contiguous CUDA FP32 [M,10]");
  TORCH_CHECK(ids.is_cuda() && ids.is_contiguous() && ids.dim() == 2 && ids.size(0) == logits.size(0) && ids.size(1) == kTopK && ids.scalar_type() == torch::kInt32, "ids must be contiguous CUDA INT32 [M,10]");
  TORCH_CHECK(logits.size(0) > 0 && logits.size(0) <= INT32_MAX, "M must be in [1, INT32_MAX]");
  const int rows = static_cast<int>(logits.size(0));
  const hipStream_t stream = at::cuda::getCurrentCUDAStream().stream();
  hipLaunchKernelGGL((top10_kernel<RowsPerBlock>), dim3((rows + RowsPerBlock - 1) / RowsPerBlock), dim3(kWaveSize * RowsPerBlock), 0, stream, reinterpret_cast<const std::uint16_t*>(logits.data_ptr()), weights.data_ptr<float>(), ids.data_ptr<std::int32_t>(), rows);
  TORCH_CHECK(hipGetLastError() == hipSuccess, "promoted top-10 launch failed");
}

int closest_anchor(int rows) {
  if (rows <= 2) return 1;
  if (rows <= 6) return 4;
  if (rows <= 11) return 8;
  if (rows <= 263) return 15;
  if (rows <= 576) return 512;
  if (rows <= 720) return 640;
  if (rows <= 1424) return 800;
  if (rows <= 3072) return 2048;
  if (rows <= 6144) return 4097;
  return 8192;
}

int rows_per_block_for_anchor(int anchor) {
  if (anchor == 512 || anchor == 640 || anchor == 2048) return 2;
  if (anchor == 800 || anchor == 4097) return 8;
  return 1;
}

void top10_rpb1_out(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) { launch<1>(logits, weights, ids); }
void top10_rpb2_out(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) { launch<2>(logits, weights, ids); }
void top10_rpb4_out(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) { launch<4>(logits, weights, ids); }
void top10_rpb8_out(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) { launch<8>(logits, weights, ids); }
void top10_rpb16_out(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) { launch<16>(logits, weights, ids); }
void top10_auto_out(torch::Tensor logits, torch::Tensor weights, torch::Tensor ids) {
  const int anchor = closest_anchor(static_cast<int>(logits.size(0)));
  const int rows_per_block = rows_per_block_for_anchor(anchor);
  if (rows_per_block == 2) return launch<2>(logits, weights, ids);
  if (rows_per_block == 8) return launch<8>(logits, weights, ids);
  launch<1>(logits, weights, ids);
}
}  // namespace

PYBIND11_MODULE(TORCH_EXTENSION_NAME, module) {
  module.def("top10_rpb1_out", &top10_rpb1_out);
  module.def("top10_rpb2_out", &top10_rpb2_out);
  module.def("top10_rpb4_out", &top10_rpb4_out);
  module.def("top10_rpb8_out", &top10_rpb8_out);
  module.def("top10_rpb16_out", &top10_rpb16_out);
  module.def("top10_auto_out", &top10_auto_out);
  module.def("closest_anchor", &closest_anchor);
  module.def("rows_per_block_for_anchor", &rows_per_block_for_anchor);
}
