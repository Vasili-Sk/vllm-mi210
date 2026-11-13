// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: Copyright contributors to the vLLM project
//
// Q361 — host adapter for the promoted IQ4_XS BF16-MFMA decode consumer.
//
// The device body is the accepted Q350 source, included here so that the kernel
// definition and its launch live in one translation unit. Two edits have been
// made to it, and each was proved not to touch the shipped kernel's machine
// code:
//   1. reformatted to the repository's .clang-format (clang-format 21.1.2, the
//      pre-commit-pinned version) with one explanatory comment added;
//   2. the six non-shipped Q350 arms removed — the 2x2 factorial controls
//      (q350_ctrl, q350_p14, q350_p14wf), the negative control (q350_p14nc),
//      and the two attribution controls (q350_wf2, q350_wf2n). They are the
//      measurement apparatus of the Q350 study, not the product, and the engine
//      launches only q350_wf.
// In both cases the .text of q350_wf, extracted from a code object built from
// the edited source, is byte-identical to the registered artifact
// kernels/iq4_xs-bf16x4-q350.hsaco: 4,632 B, SHA-256
// 1a8f059e2768ae37cad54d5c0ffd4aed3730e0dcd9f57caeaeedbb5b9d1b8a9f.
// Source lineage:
// 77dc7f68586d582d22d7cbf01acb394c0b29f7887adbe7c5641df6ef368d4f20 (verified,
// 255 lines) ->
// f118f6f0fbfbd4fc45ae5ce05e2b43f25fd1b27ade63a96b97acf0bb87b1478b (formatted,
// 297 lines) ->
// eb630d725c81a77e6a1edb142610d25c8524469649ef79586dc59242da92100c (arms
// stripped, 273 lines). Any edit to that file must re-extract q350_wf's .text
// and re-prove that equality before this SHA moves.
#include "iq4xs_bf16_mfma.h"

#include <torch/csrc/stable/ops.h>

#include <algorithm>
#include <atomic>
#include <cctype>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>

#include "iq4_xs_bf16_mfma_q350.cu"

namespace q361_iq4xs {
namespace {

// Geometry of the accepted star R728: NWF = 2 wavefronts, 4 rows per wavefront.
constexpr int kRowsPerWorkgroup = 8;
constexpr int kWorkgroupThreads = 128;
constexpr int64_t kBlocksPerRow = 10;  // K = 2560 = 10 * QK_K
constexpr int64_t kKElements = 2560;
constexpr int64_t kRowBytes = kBlocksPerRow * 136;  // 1360 B, native IQ4_XS

// The IQ4_XS codebook (kvalues_iq4nl) as BF16 bit patterns — the exact 16 words
// the verified Q350/Q354/Q355 harness passed to q350_wf (q334_correct.cpp:19).
constexpr uint16_t kVerifiedCodebookWords[16] = {
    0xc2fe, 0xc2d0, 0xc2a6, 0xc282, 0xc244, 0xc20c, 0xc1b0, 0xc120,
    0x3f80, 0x4150, 0x41c8, 0x4218, 0x4254, 0x428a, 0x42b2, 0x42e2,
};

constexpr int8_t kCodebookValues[16] = {
    -127, -104, -83, -65, -49, -35, -22, -10, 1, 13, 25, 38, 53, 69, 89, 113};

// Round-to-nearest-even f32 -> BF16 bits, matching the kernel's own store path.
uint16_t bf16_bits_rne(float value) {
  uint32_t bits;
  std::memcpy(&bits, &value, sizeof(bits));
  bits += 0x7fffu + ((bits >> 16) & 1u);
  return static_cast<uint16_t>(bits >> 16);
}

std::string normalized(const char* raw) {
  std::string out(raw);
  out.erase(0, out.find_first_not_of(" \t\n\r"));
  const size_t last = out.find_last_not_of(" \t\n\r");
  if (last != std::string::npos) out.erase(last + 1);
  std::transform(out.begin(), out.end(), out.begin(), [](unsigned char c) {
    return static_cast<char>(std::tolower(c));
  });
  return out;
}

}  // namespace

bool flag_enabled() {
  // Read once per process, at the first launch decision. Under FULL_DECODE_ONLY
  // the first decision happens during warm-up/capture, so the value is baked
  // into the captured graph and replay never re-reads the environment.
  static const int state = []() {
    const char* raw = std::getenv("VLLM_GGUF_IQ4XS_BF16_MFMA");
    if (raw == nullptr) return 1;
    const std::string value = normalized(raw);
    if (value == "1" || value == "true") return 1;
    if (value == "0" || value == "false") return 0;
    STD_TORCH_CHECK(
        false, "VLLM_GGUF_IQ4XS_BF16_MFMA must be 0, 1, false, or true, got '",
        raw, "'");
    return 0;
  }();
  return state == 1;
}

bool arch_supported(int32_t device_index) {
  static std::mutex mutex;
  static bool checked[64] = {false};
  static bool supported[64] = {false};
  if (device_index < 0 || device_index >= 64) return false;
  std::lock_guard<std::mutex> lock(mutex);
  if (checked[device_index]) return supported[device_index];
  checked[device_index] = true;
  hipDeviceProp_t properties;
  if (hipGetDeviceProperties(&properties, device_index) != hipSuccess)
    return false;
  supported[device_index] =
      std::strncmp(properties.gcnArchName, "gfx90a", 6) == 0 &&
      (properties.gcnArchName[6] == ':' || properties.gcnArchName[6] == '\0');
  return supported[device_index];
}

namespace {

// The IQ4_XS codebook as a by-value kernel argument, built once per process.
//
// `Bf16CodebookArg` is passed by value (32 bytes, 8-aligned), so the codebook
// bytes are recorded inside the graph node's kernel parameters at capture time.
// There is no device allocation and no host-to-device copy on any launch,
// per-launch or replayed.
const Bf16CodebookArg& codebook_arg() {
  static const Bf16CodebookArg codebook = []() {
    Bf16CodebookArg cb{};
    for (int i = 0; i < 16; ++i) {
      cb.value[i] = bf16_bits_rne(static_cast<float>(kCodebookValues[i]));
      STD_TORCH_CHECK(cb.value[i] == kVerifiedCodebookWords[i],
                      "IQ4_XS BF16-MFMA codebook word ", i, " is ", cb.value[i],
                      ", expected ", kVerifiedCodebookWords[i],
                      " (the verified Q350 harness constant)");
    }
    return cb;
  }();
  return codebook;
}

}  // namespace

void launch_bf16_mfma(const void* weights, const void* activation, void* output,
                      int64_t n_rows, Stream stream) {
  const dim3 grid(static_cast<unsigned>(n_rows / kRowsPerWorkgroup), 1, 1);
  const dim3 block(kWorkgroupThreads, 1, 1);
  q350_wf<<<grid, block, 0, stream>>>(
      static_cast<const u8*>(weights), static_cast<const u16*>(activation),
      static_cast<u16*>(output), codebook_arg(),
      /*part=*/nullptr, /*cnt=*/nullptr, /*nbg=*/0);
  const hipError_t error = hipGetLastError();
  STD_TORCH_CHECK(error == hipSuccess,
                  "IQ4_XS BF16-MFMA launch failed: ", hipGetErrorString(error));
}

void log_engaged(int64_t n_rows) {
  static std::atomic<long long> engaged{0};
  const long long count = engaged.fetch_add(1, std::memory_order_relaxed) + 1;
  if (count == 1 || count == 43 || count == 172) {
    std::fprintf(
        stderr,
        "[Q361] IQ4_XS BF16-MFMA dispatch engaged: q350_wf grid=%lld block=128 "
        "(rows/wg=8, K=2560, native type-23 bytes, no Q8_1 quantize) "
        "count=%lld\n",
        static_cast<long long>(n_rows / kRowsPerWorkgroup), count);
    std::fflush(stderr);
  }
}

// Log each distinct fallback reason at most once per process. `reason` is
// always a string literal, so the de-duplication table may hold the pointers.
void log_fallback(const char* reason) {
  static std::mutex mutex;
  static const char* reasons[16];
  static int count = 0;
  std::lock_guard<std::mutex> lock(mutex);
  for (int i = 0; i < count; ++i) {
    if (reasons[i] == reason || std::strcmp(reasons[i], reason) == 0) return;
  }
  if (count < 16) {
    reasons[count++] = reason;
    std::fprintf(stderr,
                 "[Q361] IQ4_XS BF16-MFMA not used (%s): keeping the shipped "
                 "mul_mat_vec_q iq4_xs consumer\n",
                 reason);
    std::fflush(stderr);
  }
}

}  // namespace q361_iq4xs
