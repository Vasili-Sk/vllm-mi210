// SPDX-License-Identifier: Apache-2.0
#include <Python.h>
#include <hip/hip_runtime.h>
#include <torch/csrc/stable/library.h>
#include <torch/csrc/stable/ops.h>
#include <torch/csrc/stable/tensor.h>
#include <array>
#include <cstdint>
#include <cstring>
#include <mutex>
#include <utility>
#include "iq4nl_object.h"
#include "iq4nl_dense_object.h"

using torch::headeronly::ScalarType;
using torch::stable::Tensor;
using torch::stable::accelerator::DeviceGuard;

namespace {
void checked(hipError_t error) {
  STD_TORCH_CHECK(error == hipSuccess,
                  "IQ4_NL HIP: ", hipGetErrorString(error));
}
struct Module {
  hipModule_t routed_object = nullptr;
  hipFunction_t routed_function = nullptr;
  hipModule_t dense_object = nullptr;
  hipFunction_t dense_function = nullptr;
};
std::array<Module, 128> modules;
std::mutex module_mutex;

void reset(Module& state) {
  if (state.dense_object) checked(hipModuleUnload(state.dense_object));
  if (state.routed_object) checked(hipModuleUnload(state.routed_object));
  state = {};
}

void prepare(int64_t device) {
  STD_TORCH_CHECK(device >= 0 && device < 128, "IQ4_NL invalid device");
  const DeviceGuard guard(device);
  std::lock_guard<std::mutex> lock(module_mutex);
  auto& state = modules[device];
  if (state.routed_function && state.dense_function) return;
  hipDeviceProp_t properties;
  checked(hipGetDeviceProperties(&properties, device));
  STD_TORCH_CHECK(std::strncmp(properties.gcnArchName, "gfx90a", 6) == 0 &&
                      (properties.gcnArchName[6] == ':' ||
                       properties.gcnArchName[6] == '\0'),
                  "IQ4_NL requires gfx90a");
  void* raw_stream = nullptr;
  TORCH_ERROR_CODE_CHECK(
      aoti_torch_get_current_cuda_stream(device, &raw_stream));
  hipStreamCaptureStatus status;
  checked(hipStreamIsCapturing(static_cast<hipStream_t>(raw_stream), &status));
  STD_TORCH_CHECK(status == hipStreamCaptureStatusNone,
                  "IQ4_NL must be prepared before capture");

  auto error = hipModuleLoadData(&state.routed_object, iq4nl_object);
  if (error == hipSuccess) {
    error = hipModuleGetFunction(&state.routed_function, state.routed_object,
                                 "c195_iq4nl_m1_w2");
  }
  if (error == hipSuccess) {
    error = hipModuleLoadData(&state.dense_object, iq4nl_dense_object);
  }
  if (error == hipSuccess) {
    error = hipModuleGetFunction(&state.dense_function, state.dense_object,
                                 "c252_iq4nl_dense_p027");
  }
  if (error != hipSuccess) {
    reset(state);
    checked(error);
  }
}

void metadata(const Tensor& tensor, ScalarType type,
              std::initializer_list<int64_t> shape,
              std::initializer_list<int64_t> strides) {
  STD_TORCH_CHECK(tensor.device().type() == torch::headeronly::DeviceType::CUDA,
                  "IQ4_NL requires GPU tensors");
  STD_TORCH_CHECK(tensor.scalar_type() == type &&
                      tensor.dim() == static_cast<int64_t>(shape.size()),
                  "IQ4_NL dtype/rank mismatch");
  size_t dim = 0;
  for (auto size : shape) {
    STD_TORCH_CHECK(tensor.sizes()[dim++] == size, "IQ4_NL shape mismatch");
  }
  dim = 0;
  for (auto stride : strides) {
    STD_TORCH_CHECK(tensor.stride(dim++) == stride, "IQ4_NL stride mismatch");
  }
}

uintptr_t address(void* pointer) {
  return reinterpret_cast<uintptr_t>(pointer);
}

void nonoverlapping(std::initializer_list<std::pair<void*, uintptr_t>> ranges) {
  std::array<std::pair<uintptr_t, uintptr_t>, 3> bounded{};
  size_t count = 0;
  for (auto [pointer, bytes] : ranges) {
    bounded[count++] = {address(pointer), bytes};
  }
  for (size_t i = 0; i < count; ++i) {
    for (size_t j = i + 1; j < count; ++j) {
      const auto [a, a_bytes] = bounded[i];
      const auto [b, b_bytes] = bounded[j];
      STD_TORCH_CHECK(a + a_bytes <= b || b + b_bytes <= a,
                      "IQ4_NL overlapping inputs");
    }
  }
}

hipFunction_t prepared_function(int device, bool dense) {
  std::lock_guard<std::mutex> lock(module_mutex);
  STD_TORCH_CHECK(device >= 0 && device < 128,
                  "IQ4_NL invalid execution device");
  hipFunction_t function =
      dense ? modules[device].dense_function : modules[device].routed_function;
  STD_TORCH_CHECK(function, "IQ4_NL module not prepared before execution");
  return function;
}

Tensor run_w2(Tensor x, Tensor w, Tensor ids) {
  metadata(w, ScalarType::Byte, {512, 2560, 360}, {921600, 360, 1});
  metadata(x, ScalarType::BFloat16, {10, 640}, {640, 1});
  metadata(ids, ScalarType::Int, {1, 10}, {10, 1});
  int device = x.get_device_index();
  STD_TORCH_CHECK(
      w.get_device_index() == device && ids.get_device_index() == device,
      "IQ4_NL tensors must share a device");
  const DeviceGuard guard(device);
  void* wp = w.data_ptr();
  void* xp = x.data_ptr();
  void* ip = ids.data_ptr();
  STD_TORCH_CHECK(
      address(wp) % 16 == 0 && address(xp) % 16 == 0 && address(ip) % 4 == 0,
      "IQ4_NL alignment mismatch");
  nonoverlapping({{wp, 471859200}, {xp, 12800}, {ip, 40}});
  hipFunction_t function = prepared_function(device, false);
  Tensor y = torch::stable::new_empty(w, {10, 2560}, ScalarType::BFloat16);
  void* yp = y.data_ptr();
  void* raw_stream = nullptr;
  TORCH_ERROR_CODE_CHECK(
      aoti_torch_get_current_cuda_stream(device, &raw_stream));
  void* args[] = {&wp, &xp, &yp, &ip};
  checked(hipModuleLaunchKernel(function, 40, 1, 10, 256, 1, 1, 0,
                                static_cast<hipStream_t>(raw_stream), args,
                                nullptr));
  return y;
}

Tensor run_dense(Tensor x, Tensor w) {
  metadata(w, ScalarType::Byte, {2560, 360}, {360, 1});
  metadata(x, ScalarType::BFloat16, {1, 640}, {640, 1});
  int device = x.get_device_index();
  STD_TORCH_CHECK(w.get_device_index() == device,
                  "IQ4_NL tensors must share a device");
  const DeviceGuard guard(device);
  void* wp = w.data_ptr();
  void* xp = x.data_ptr();
  STD_TORCH_CHECK(address(wp) % 16 == 0 && address(xp) % 16 == 0,
                  "IQ4_NL alignment mismatch");
  nonoverlapping({{wp, 921600}, {xp, 1280}});
  hipFunction_t function = prepared_function(device, true);
  Tensor y = torch::stable::new_empty(w, {1, 2560}, ScalarType::BFloat16);
  void* yp = y.data_ptr();
  void* raw_stream = nullptr;
  TORCH_ERROR_CODE_CHECK(
      aoti_torch_get_current_cuda_stream(device, &raw_stream));
  void* args[] = {&wp, &xp, &yp};
  checked(hipModuleLaunchKernel(function, 640, 1, 1, 64, 1, 1, 0,
                                static_cast<hipStream_t>(raw_stream), args,
                                nullptr));
  return y;
}
}  // namespace

STABLE_TORCH_LIBRARY(_C_gguf_iq4nl, ops) {
  ops.def("prepare(int device) -> ()");
  ops.def("w2(Tensor X, Tensor W, Tensor ids) -> Tensor");
  ops.def("dense(Tensor X, Tensor W) -> Tensor");
}
STABLE_TORCH_LIBRARY_IMPL(_C_gguf_iq4nl, CompositeExplicitAutograd, ops) {
  ops.impl("prepare", TORCH_BOX(&prepare));
}
STABLE_TORCH_LIBRARY_IMPL(_C_gguf_iq4nl, CUDA, ops) {
  ops.impl("w2", TORCH_BOX(&run_w2));
  ops.impl("dense", TORCH_BOX(&run_dense));
}
static struct PyModuleDef module_def = {
    PyModuleDef_HEAD_INIT, "_C_iq4nl", nullptr, -1, nullptr,
};
extern "C" PyObject* PyInit__C_iq4nl(void) {
  return PyModule_Create(&module_def);
}
