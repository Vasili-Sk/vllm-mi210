# C264 IQ4_NL dense shared-expert down integration

> **Build note (2026-12-03):** the shipped artifact for this kernel is now the
> compiled object `vllm_gguf_plugin/csrc/gguf/iq4_nl_dense_c257.hsaco`. The
> assembly listing `iq4_nl_dense_c257.s` and the install-time clang/ld.lld step
> are removed; `iq4nl_build.py` verifies the shipped object (whole-file SHA plus
> the promoted-artifact check) and embeds it. The text below describes the
> original C264 build path.

## Assignment and result

C264 extended the existing optional IQ4_NL routed-W2 package with QuantDB R610's native dense shared-expert down kernel for the exact logical operation M=1, K=640, N=2560. Acceptance required an installed-wheel path with no runtime compiler or external artifact, exact guarded dispatch and fallback preservation, short GPU correctness/graph/real-payload gates, matched-empty body rate at least 400.594 GB/s, and a normal graph-mode engine result of at least 35.00 tok/s.

**Result:** implementation and the assigned gates pass. The installed-wheel arm measured **36.215298 tok/s** in `FULL_DECODE_ONLY` graph mode versus **35.504481 tok/s** for the unchanged base start under the same contract and thermal range. This one-start-per-arm observation is a descriptive **+0.710817 tok/s (+2.002%)**, not a statistically established speedup.

## Mechanism and dispatch contract

- Native GGUF IQ4_NL type 20 bytes are consumed directly: 18 B/32 weights, 360 B/row, 921,600 stored weight bytes, byte factor **1.000000**.
- BF16 X and BF16 Y; FP32 accumulation; no repack, activation quantization, producer kernel, or format change.
- Dense dispatch is restricted to gfx90a, one device, W `uint8 [2560,360]` stride `[360,1]`, X `bfloat16 [1,640]` stride `[640,1]`, row 2560, quant type 20, required alignment, and non-overlap.
- All unsupported shapes, dtypes, devices, strides, quant types, and rows retain the existing engine path.
- Existing C195 routed-W2 registration and dispatch remain separate and intact.
- Weight finalization calls `iq4nl.prepare`, resolving both embedded modules before CUDA/HIP graph capture. Capture-time preparation is rejected by the host adapter.

## Artifact, build, and package identity

- Dense source SHA-256: `8612e74b2c49f2bbab17caf6ce4886c446e46933ef4bc1dcc7bc3ee2178ea397`.
- Rebuilt dense HSACO SHA-256: `c9475ae6167a0bdc72e0b3fa62ad5def41d9c96ccab7e9a7e7e2af0da62bf066`.
- Rebuilt HSACO is byte-identical to the promoted C257 artifact.
- Native wheel: `vllm_gguf_plugin-0.0.5-cp310-abi3-linux_x86_64.whl`.
- Wheel SHA-256: `5c63d0325a44d3add01e9f366b6518cef960969662d15325bb468c1d5bff3d29`.
- Wheel contains `_C_gguf.abi3.so`, `_C_iq4nl.abi3.so`, and the dense assembly source. It contains no external `.hsaco`; the exact object is embedded in `_C_iq4nl`.
- A separate sdist includes `vllm_gguf_plugin/csrc/gguf/iq4_nl_dense_c257.s`.

Compiler: ROCm 7.2.1 AMD clang 22.0.0git, revision `f58b06dce1f9c15707c5f808fd002e18c2accf7e`.

Strict device build:

```text
hipcc -O3 -ffp-contract=off -std=c++17 --offload-arch=gfx90a --cuda-device-only -S iq4_nl_m1.cu
clang -target amdgcn-amd-amdhsa -mcpu=gfx90a -c iq4_nl_dense_c257.s
ld.lld -shared iq4_nl_dense_c257.o -o iq4_nl_dense_c257.hsaco
```

Promoted symbol and resources:

- symbol `c252_iq4nl_dense_p027`; grid 640; block 64; Wave64;
- 83 VGPR, 60 SGPR, 0 AGPR, 0 LDS, no private segment or spills;
- register limit `floor(512 / round8(83)) = 5` waves/SIMD; grid supply is about 1.538 waves/SIMD average;
- static symbol census: 80 BF16 MFMA, 4 `ds_bpermute_b32`, 10 `global_load_dwordx4`, 22 `s_nop`, one `s_endpgm`.

## Correctness and graph results

The installed wheel was used for all integration GPU checks.

Eight independent-reference strata passed at seeds 264610 through 264617:

| stratum | scale class | changed BF16 vs rounded exact | six-launch deterministic | wrong-layout changed |
| --- | --- | ---: | --- | ---: |
| ordinary | normal | 0 | yes | 2559 |
| cancellation | normal | 0 | yes | 2072 |
| heavy | normal | 1 | yes | 2557 |
| denormal activation | normal | 0 | yes | 2559 |
| ordinary | binary16 subnormal | 0 | yes | 2557 |
| denormal activation | binary16 subnormal | 0 | yes | 2119 |
| BF16 tiny | normal | 0 | yes | 2557 |
| mixed | binary16 subnormal | 0 | yes | 2559 |

For every stratum, nibble-plane corruption, zeroed scales, activation-window corruption, and unmatched block-order permutation changed outputs. The matched W/X block permutation remained exact against its independently decoded order-matched reference. The original engine operation was also run on identical inputs; its expected Q8_1 producer path differed from the native-BF16 candidate and was recorded separately rather than used as an equality oracle.

Graph preparation/replay passed:

- module preparation occurred before capture;
- six graph replays were identical;
- graph output equaled eager output;
- no runtime compiler or external HSACO path was used.

Bounded real tensor check:

- shard: `Swift-Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00002-of-00002.gguf`;
- tensor payload: `blk.46.ffn_down_shexp.weight`;
- bounded `os.pread`: 921,600 B at offset 36,711,509,056; the full 38.8 GB shard was not read;
- payload SHA-256: `faa4d1fd809307cd0df49f7bb82326d73e0975bdc54977faee68d8db74f16309`;
- candidate versus rounded exact: **0/2560 changed**;
- six-launch determinism: pass;
- wrong-layout control: **2558/2560 changed**;
- all outputs finite.

## Timing and thermal state

### Matched-empty direct kernel measurement

Three fresh processes, seven randomized duplicate pairs per process, 64 disjoint subject planes per window. Each subject window reads 58,982,400 unique stored weight bytes, **7.03125x** the 8 MiB L2. All measured boundaries reported sclk 1700 MHz. Hottest HBM stack was 46 C at process start and 47 C at process end in all three processes (cool state).

| metric | result |
| --- | ---: |
| pooled cold launch-excluded body median | **2.255031 us** |
| cold body min / max / mean / sample SD | 2.232531 / 2.283773 / 2.256754 / 0.012840 us |
| warm launch-excluded body median | **1.760023 us** |
| matched empty median | **2.052527 us** |
| cold total launch median (body + matched empty) | **4.306313 us** |
| warm total launch median (body + matched empty) | **3.812547 us** |
| stored-weight rate from cold body | **408.686 GB/s** |
| required rate | 400.594 GB/s |
| margin | **+8.092 GB/s (+2.020%)** |
| negative cold pairs | 0/21 |

The byte factor is **1.000000**. At the measured cool state, the zero-intercept 1,506 GB/s stored-weight transfer reference is 0.611952 us. The measured cold body is 1.643079 us above that reference, or 27.137% of the reference-floor attainment (`floor/measured`). This is a small-launch, launch-excluded differential result; the provisional 10.438160 us finite-launch intercept is intentionally not applied after matched-empty subtraction.

### Actual rocprofv3 kernel trace

An actual installed-wheel trace exercised all four classified paths. Median device durations under tracing were:

| path | count | median |
| --- | ---: | ---: |
| original Q8_1 activation producer | 3 | 3.200 us |
| original IQ4_NL dense consumer | 3 | 7.040 us |
| new BF16-MFMA dense consumer | 3 | 4.320 us |
| native IQ4_NL routed-W2 consumer | 3 | 29.920 us |

These profiler-perturbed values identify and separate kernel types; they are not substituted for matched-empty timing.

## Normal graph-mode engine benchmark

Both starts used the same model, tokenizer, prompt SHA, max sequence count 1, 2048-token prefill, two 512-token decode requests, `cudagraph_mode=FULL_DECODE_ONLY`, capture size 1, and `enforce_eager=False`.

| arm | decode median | hottest HBM start/end | sclk start/end |
| --- | ---: | ---: | ---: |
| unchanged base | **35.504481 tok/s** | 48 C / 63 C | 1700 / 1700 MHz |
| installed dense package | **36.215298 tok/s** | 48 C / 63 C | 1700 / 1700 MHz |

Descriptive paired delta: **+0.710817 tok/s (+2.002%)**. Both arms exceed the required 35.00 tok/s. Because this pass contains one fresh process per arm rather than a randomized three-process cohort, it does **not** establish or claim a statistically verified engine speedup.

## Actual validation commands

```bash
python -m pytest -q -p no:cacheprovider \
  tests/test_iq4nl_kernel_timing.py tests/test_iq4nl_m1.py tests/test_iq4nl_build.py
```

Result: `159 passed, 1 skipped`.

```bash
PYTORCH_ROCM_ARCH=gfx90a MAX_JOBS=8 \
python setup.py build_ext --build-temp ~/scratch/C264/build-gfx90a/temp \
  --build-lib ~/scratch/C264/build-gfx90a/lib
```

Both `_C_gguf` and `_C_iq4nl` compiled and linked. The strict dense object rebuilt byte-identically.

```bash
python setup.py build_ext ... bdist_wheel ...
python -m pip install --no-deps --target ~/scratch/C264/wheel-install <native-wheel>
```

Package inspection confirmed both native extensions, the dense source, and no external HSACO.

```bash
~/mi210_lock --note C264-IQ4NL-DENSE \
  python tools/iq4nl_gpu_acceptance.py correctness ...
~/mi210_lock --note C264-IQ4NL-DENSE \
  python tools/iq4nl_gpu_acceptance.py graph ...
~/mi210_lock --note C264-IQ4NL-DENSE \
  python tools/iq4nl_gpu_acceptance.py real --model <shard> ...
```

```bash
# Three fresh matched-empty processes used the C257 graph-differential method,
# 64 disjoint planes, 7 randomized reps each.
~/mi210_lock --note C264-IQ4NL-DENSE-DIFF-P<n> python timing_pair.py ...
```

```bash
~/mi210_lock --note C264-IQ4NL-DENSE-TRACE-ALL \
  rocprofv3 --kernel-trace -f csv -- python tools/iq4nl_trace_probe.py \
  --include-routed --repeats 3 ...
python tools/iq4nl_kernel_timing.py --require-all <kernel-trace.csv>
```

```bash
~/mi210_lock --note C264-IQ4NL-DENSE-ENGINE2 env \
  IQ4NL_WHEEL_TARGET=~/scratch/C264/wheel-install \
  bash tools/run_iq4nl_engine_graph.sh arm <result> C264-engine-arm2 1665
~/mi210_lock --note C264-IQ4NL-DENSE-ENGINE-BASE \
  bash tools/run_iq4nl_engine_graph.sh base <result> C264-engine-base1 1666
```

## Changed files

- `MANIFEST.in`
- `iq4nl_build.py`
- `vllm_gguf_plugin/csrc/gguf/iq4_nl_dense_c257.s` (new)
- `vllm_gguf_plugin/csrc/iq4nl_host.cpp`
- `vllm_gguf_plugin/iq4nl.py`
- `vllm_gguf_plugin/ops.py`
- `vllm_gguf_plugin/quantization/linear.py`
- `tests/test_iq4nl_m1.py`
- `tests/test_iq4nl_build.py`
- `tests/test_iq4nl_kernel_timing.py` (new)
- `tools/iq4nl_kernel_timing.py` (new)
- `tools/iq4nl_gpu_acceptance.py` (new)
- `tools/iq4nl_trace_probe.py` (new)
- `tools/mi210_window_telemetry.py` (new)
- `tools/run_iq4nl_engine_graph.sh` (new)
- `C264-IQ4NL-DENSE-INTEGRATION.md` (new)

## Failed or rejected attempts

- A first unrestricted extension build exceeded the earlier runner window while compiling all architectures. Restricting `PYTORCH_ROCM_ARCH=gfx90a` completed both extensions.
- Combining `bdist_wheel` and `sdist` in one setup invocation intentionally disabled extensions because `sdist` was present in `sys.argv`, producing a pure wheel. Separate native-wheel and sdist invocations passed package checks.
- The first acceptance-harness decoder omitted a scale reshape; the independent decoder was fixed and rerun from the beginning.
- The first matched-permutation check incorrectly applied a raw-FP64 relative-error threshold to BF16-rounded output. The corrected gate compares against an independently decoded, order-matched BF16 reference.
- A Python-issued multi-launch differential had host submission gaps and negative pairs; it was rejected. Pre-instantiated HIP graph differential timing produced 0/21 negative cold pairs and the accepted 408.686 GB/s result.
- One engine attempt used an obsolete scratch Python without a valid venv prefix and exited before server/GPU work. The development venv plus installed-wheel overlay completed normally.
- The initial base benchmark waited behind an authorized lock holder and timed out without starting; it was later rerun unchanged and completed. No foreign job was stopped.

## Open risks and next experiment

- The one-start-per-arm engine pair is descriptive only. The highest-value follow-up is a predeclared randomized three-fresh-process base/arm graph-mode cohort with duplicate controls and the same 48–63 C thermal stratum.
- Profiler timings are observer-perturbed; matched-empty timing remains the kernel body acceptance evidence.
- No claim is made for other shapes, M values, quant types, devices, tensor layouts, or multi-request concurrency.

## Evidence locations

- Build/package logs and artifacts: `~/scratch/C264/build-gfx90a/`, `~/scratch/C264/wheel-native/`, `~/scratch/C264/wheel-install/`.
- Correctness, graph, real-payload outputs: `~/scratch/C264/gpu/`.
- Three-process matched-empty raw data: `~/scratch/C264/diff-timing/raw/`.
- Full four-type rocprof trace: `~/scratch/C264/trace-all/`.
- Engine base/arm results and telemetry: `~/scratch/C264/engine/`.

No Git write, staging, commit, promotion, or publication action was performed.
