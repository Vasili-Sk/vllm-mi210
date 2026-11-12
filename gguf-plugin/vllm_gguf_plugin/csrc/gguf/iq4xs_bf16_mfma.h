// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: Copyright contributors to the vLLM project
//
// Q361 — adapter surface for the promoted IQ4_XS BF16-MFMA decode consumer.
//
// Subject kernel: kernels/iq4_xs-bf16x4-q350.cu, star R728, symbol `q350_wf`.
// Verified geometry: M=1, K=2560, N=512, grid 64, block 128 (8 rows per
// workgroup), non-repack, native GGUF type-23 bytes, byte factor 1.000000,
// producer not_needed.
//
// Everything that touches the device lives in iq4xs_bf16_mfma.cu so the
// dispatch site in gguf_kernel.cu stays a single readable guard. The stream
// type is spelled from the platform header directly, so this header needs no
// hipify rewrite.
#pragma once

#include <cstdint>

#if defined(USE_ROCM)
  #include <hip/hip_runtime.h>
#else
  #include <cuda_runtime.h>
#endif

namespace q361_iq4xs {

#if defined(USE_ROCM)
using Stream = hipStream_t;
#else
using Stream = cudaStream_t;
#endif

// Flag `VLLM_GGUF_IQ4XS_BF16_MFMA`, parsed once per process at the first launch
// decision. Accepted values match the plugin's Python `boolean_setting`:
// "1"/"true" enable, "0"/"false" disable, absent enables (default ON).
// Anything else raises.
bool flag_enabled();

// True when the device of `device_index` is gfx90a. Cached per device.
bool arch_supported(int32_t device_index);

// Launch `q350_wf` over `n_rows` rows (n_rows % 8 == 0) on `stream`.
// `weights` is the native GGUF type-23 plane (n_rows * 1360 bytes),
// `activation` is one raw BF16 row of 2560 elements, `output` is n_rows BF16.
void launch_bf16_mfma(const void* weights, const void* activation, void* output,
                      int64_t n_rows, Stream stream);

// One-time diagnostics, used for the dispatch census. Each site logs at most
// once per process (the engaged counter reports the first, the 43rd and the
// 172nd call).
void log_engaged(int64_t n_rows);
void log_fallback(const char* reason);

}  // namespace q361_iq4xs
