// SPDX-License-Identifier: Apache-2.0
// Q8_0 shared-expert down projection with the shared-expert gate fused into the
// epilogue, for the exact served M=1 decode shape K=640, N=2560 on gfx90a.
//
// The packaged device object is the promoted, independently verified code
// object R725 (arm R1: -DM=1 -DGATE=6 -DINPLACE=3 -DACTBF16=1 -DNTHR=128
// -DRPB=4), rebuilt at build time from the promoted assembly and pinned by
// SHA-256 in q80gf_build.py.  The object is embedded verbatim; nothing here
// recompiles it.
//
// Promoted kernel contract (extern "C" __global__ q294):
//   const u8*  W     stored GGUF Q8_0 bytes, row-major, 20 blocks x 34 B per
//   row,
//                    2-byte binary16 block scale then 32 int8 codes per block.
//                    Read exactly as the engine writes them: byte
//                    factor 1.000000, no repack, no producer.
//   const u16* XF    the bf16 activation plane, K = 640 elements (one token
//   row). u16*       out   the bf16 output plane, `rows` elements per plane.
//   int        rows  the output row stride, N = 2560.
//   const float* GATEP the base of the (1,513) FP32 router/shared score buffer.
//                    The promoted body reads GATEP[GATEIDX] with GATEIDX = 512.
//
// M>1 is out of scope for this object.  The promoted source keeps its plane
// loop intact, so M>1 needs only the defines changed (-DM=<M>) plus a fresh
// verified code object per M, and the launcher must then supply: M activation
// planes of K elements at XF + m*K (the body's own plane stride), M output
// planes of `rows` elements at out + m*rows, and a per-token gate at GATEIDX +
// m*513, i.e. an (M,513) FP32 score buffer whose row m carries token m's shared
// scalar at element 512.  The launch geometry (grid 640, block 128, LDS 1,792
// B) is the M=1 geometry; the M>1 arms of the source carry a wider LDS
// activation region (M * NW * XLDW dwords) and require their own resource
// record.
//
// Graph contract: the module is resolved in prepare(), which refuses to run
// inside capture.  The launch uses the current HIP stream only, allocates only
// the output tensor the engine allocates for the path it replaces, and performs
// no host synchronisation, no readback and no device-wide operation.

#include <Python.h>
#include <hip/hip_runtime.h>
#include <torch/csrc/stable/library.h>
#include <torch/csrc/stable/ops.h>
#include <torch/csrc/stable/tensor.h>
#include <array>
#include <cstdint>
#include <cstring>
#include <mutex>
#include "q80gf_object.h"

using torch::headeronly::ScalarType;
using torch::stable::Tensor;
using torch::stable::accelerator::DeviceGuard;

namespace {

constexpr int64_t kGateIndex = 512;       // GATEIDX of the promoted arm
constexpr int64_t kScoreColumns = 513;    // (M,513) score row width
constexpr int64_t kGateElementBytes = 4;  // FP32
constexpr unsigned kGridX = 640;
constexpr unsigned kBlockX = 128;
constexpr unsigned kDynamicSharedBytes = 1792;

void checked(hipError_t error) {
  STD_TORCH_CHECK(error == hipSuccess,
                  "Q8_0 gate fusion HIP: ", hipGetErrorString(error));
}

struct Module {
  hipModule_t object = nullptr;
  hipFunction_t function = nullptr;
};
std::array<Module, 128> modules;
std::mutex module_mutex;

uintptr_t address(void* pointer) {
  return reinterpret_cast<uintptr_t>(pointer);
}

void prepare(int64_t device) {
  STD_TORCH_CHECK(device >= 0 && device < 128,
                  "Q8_0 gate fusion invalid device");
  const DeviceGuard guard(device);
  // The capture check runs before the prepared short-circuit, so a capture-time
  // call is refused whether or not the module was already resolved.
  void* raw_stream = nullptr;
  TORCH_ERROR_CODE_CHECK(
      aoti_torch_get_current_cuda_stream(device, &raw_stream));
  hipStreamCaptureStatus status;
  checked(hipStreamIsCapturing(static_cast<hipStream_t>(raw_stream), &status));
  STD_TORCH_CHECK(status == hipStreamCaptureStatusNone,
                  "Q8_0 gate fusion must be prepared before capture");
  std::lock_guard<std::mutex> lock(module_mutex);
  auto& state = modules[device];
  if (state.function) return;
  hipDeviceProp_t properties;
  checked(hipGetDeviceProperties(&properties, device));
  STD_TORCH_CHECK(std::strncmp(properties.gcnArchName, "gfx90a", 6) == 0 &&
                      (properties.gcnArchName[6] == ':' ||
                       properties.gcnArchName[6] == '\0'),
                  "Q8_0 gate fusion requires gfx90a");
  checked(hipModuleLoadData(&state.object, q80gf_object));
  const auto error =
      hipModuleGetFunction(&state.function, state.object, "q294");
  if (error != hipSuccess) {
    // Best effort: a failed unload must not mask the lookup failure below, and
    // state is reset here so a later prepare() reloads rather than
    // short-circuiting on a null function with a live object.
    (void)hipModuleUnload(state.object);
    state = {};
    checked(error);
  }
}

void metadata(const Tensor& tensor, ScalarType type,
              std::initializer_list<int64_t> shape,
              std::initializer_list<int64_t> strides) {
  STD_TORCH_CHECK(tensor.device().type() == torch::headeronly::DeviceType::CUDA,
                  "Q8_0 gate fusion requires GPU tensors");
  STD_TORCH_CHECK(tensor.scalar_type() == type &&
                      tensor.dim() == static_cast<int64_t>(shape.size()),
                  "Q8_0 gate fusion dtype/rank mismatch");
  size_t dim = 0;
  for (auto size : shape) {
    STD_TORCH_CHECK(tensor.sizes()[dim++] == size,
                    "Q8_0 gate fusion shape mismatch");
  }
  dim = 0;
  for (auto stride : strides) {
    STD_TORCH_CHECK(tensor.stride(dim++) == stride,
                    "Q8_0 gate fusion stride mismatch");
  }
}

Tensor down_proj_gate(Tensor x, Tensor w, Tensor gate, int64_t gate_offset) {
  // Stored Q8_0 weight: 2,560 rows of 20 blocks x 34 B = 680 B.
  metadata(w, ScalarType::Byte, {2560, 680}, {680, 1});
  // One bf16 activation plane of K = 640 values.
  metadata(x, ScalarType::BFloat16, {1, 640}, {640, 1});
  // The FP32 shared-gate scalar view, shape (1,1).
  metadata(gate, ScalarType::Float, {1, 1}, {kScoreColumns, 1});
  STD_TORCH_CHECK(
      gate_offset == kGateIndex,
      "Q8_0 gate fusion gate index must be the promoted GATEIDX 512");
  const int device = x.get_device_index();
  STD_TORCH_CHECK(device >= 0 && device < static_cast<int>(modules.size()),
                  "Q8_0 gate fusion invalid device");
  STD_TORCH_CHECK(
      w.get_device_index() == device && gate.get_device_index() == device,
      "Q8_0 gate fusion tensors must share a device");
  const DeviceGuard guard(device);
  void* wp = w.data_ptr();
  void* xp = x.data_ptr();
  void* gp = gate.data_ptr();
  STD_TORCH_CHECK(address(wp) % 16 == 0 && address(xp) % 16 == 0 &&
                      address(gp) % kGateElementBytes == 0,
                  "Q8_0 gate fusion alignment mismatch");
  // The gate pointer the promoted body receives is the base of the (1,513)
  // score buffer: gate.data_ptr() - gate_offset elements.  The promoted body
  // then reads base[GATEIDX], which is the same address the unfused
  // shared_scale_native kernel reads as gate[0].  The (1,1) shape with the
  // (513,1) stride is what proves the view sits in a 513-wide FP32 score row;
  // the Python guard additionally proves storage_offset == 512 and that the
  // storage covers element 512, which the stable Tensor API cannot read here.
  const auto base =
      address(gp) - static_cast<uintptr_t>(gate_offset * kGateElementBytes);
  STD_TORCH_CHECK(base % kGateElementBytes == 0,
                  "Q8_0 gate fusion gate base is not FP32 aligned");
  const size_t weight_bytes = 2560 * 680;
  const size_t activation_bytes = 1280;
  STD_TORCH_CHECK(address(wp) + weight_bytes <= address(xp) ||
                      address(xp) + activation_bytes <= address(wp),
                  "Q8_0 gate fusion overlapping inputs");

  hipFunction_t function = nullptr;
  {
    std::lock_guard<std::mutex> lock(module_mutex);
    function = modules[device].function;
  }
  STD_TORCH_CHECK(function,
                  "Q8_0 gate fusion module not prepared before execution");

  Tensor y = torch::stable::new_empty(w, {1, 2560}, ScalarType::BFloat16);
  void* yp = y.data_ptr();
  // `rows` is the output row stride, N = 2,560.  The promoted M=1 body writes
  // one plane of 2,560 elements and never loads kernarg offset 0x18, so this
  // slot is marshalled only to satisfy the promoted .amdhsa_kernarg_size 40.
  int rows = 2560;
  // The promoted body indexes GATEP[GATEIDX]. It receives the BASE of the
  // (1,513) score buffer, so its verified index 512 lands on the same FP32
  // element that the unfused shared_scale_native kernel reads as gate[0].
  const void* gatep = reinterpret_cast<const void*>(base);
  const void* args[] = {&wp, &xp, &yp, &rows, &gatep};
  void* raw_stream = nullptr;
  TORCH_ERROR_CODE_CHECK(
      aoti_torch_get_current_cuda_stream(device, &raw_stream));
  checked(hipModuleLaunchKernel(
      function, kGridX, 1, 1, kBlockX, 1, 1, kDynamicSharedBytes,
      static_cast<hipStream_t>(raw_stream), const_cast<void**>(args), nullptr));
  return y;
}

}  // namespace

STABLE_TORCH_LIBRARY(_C_gguf_q80gf, ops) {
  ops.def("prepare(int device) -> ()");
  ops.def(
      "down_proj_gate(Tensor X, Tensor W, Tensor gate, int gate_offset) -> "
      "Tensor");
}
STABLE_TORCH_LIBRARY_IMPL(_C_gguf_q80gf, CompositeExplicitAutograd, ops) {
  ops.impl("prepare", TORCH_BOX(&prepare));
}
STABLE_TORCH_LIBRARY_IMPL(_C_gguf_q80gf, CUDA, ops) {
  ops.impl("down_proj_gate", TORCH_BOX(&down_proj_gate));
}
static struct PyModuleDef module_def = {
    PyModuleDef_HEAD_INIT, "_C_q80gf", nullptr, -1, nullptr,
};
extern "C" PyObject* PyInit__C_q80gf(void) {
  return PyModule_Create(&module_def);
}
