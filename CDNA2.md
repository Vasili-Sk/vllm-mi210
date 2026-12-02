# vLLM CDNA2 release tree

This repository is the source tree for the combined CDNA2 engine for MI210
(gfx90a).

## Components

- `vllm/` contains the vLLM Python source.
- `csrc/rocm/` contains the vLLM ROCm native source.
- `csrc/rocm/qwen4_exp/` contains the integrated Qwen4Exp QSA kernels.
- `gguf-plugin/` contains the GGUF plugin source.
- `gguf-plugin/gguf-py/` contains the GGUF reader source that supports Swift
  `Q2_0` type 42. No PyPI `gguf` package understands that type.
- `gguf-plugin/vllm_gguf_plugin/csrc/gguf/*.hsaco` contains the sealed, verified
  device code objects (see Sealed code objects).
- `scripts/` contains the setup, development, and benchmark commands.

The build compiles the native code from this tree. It does not copy native
libraries from another environment.

## Install

One command, on a fresh machine:

```bash
./scripts/setup-cdna2.sh [--venv PATH] [--rocm /opt/rocm-<ver>] [--jobs N]
```

The script:

1. preflight: ROCm 7.2.x, MI-series GPU visible, python 3.12, disk space;
2. creates the venv (bootstraps pip when `python3.12-venv` is absent);
3. installs the pinned dependency sets `requirements/build/rocm.txt` and
   `requirements/rocm.txt` (torch and triton come from the AMD wheel index);
4. installs the vLLM core with `pip install -e . --no-build-isolation`
   (`VLLM_TARGET_DEVICE=rocm`, `PYTORCH_ROCM_ARCH=gfx90a`);
5. installs the plugin with `pip install -e gguf-plugin`, then force-installs
   the bundled `gguf-plugin/gguf-py` so it wins over any PyPI `gguf`;
6. copies the AITER gfx942 attention configs to the gfx90a folder;
7. verifies: bundled reader (`Q2_0 == 42`), core Qwen4Exp kernels, plugin
   native modules live (no reference dispatch), star flags on.

Every failure names its step. `aiter` is not on PyPI; the verified stack uses an
aiter gfx90a wheel built with `PYTORCH_ROCM_ARCH=gfx90a`. vLLM serves without
it, on non-AITER attention paths.

Useful options:

- `--base-venv PATH` reuse a venv that already has the dependencies;
- `--fake-deps` test mode: copy the reference venv `REF_VENV` (default
  `~/venvs/vllm-cdna2-base`) instead of downloading dependencies;
- `KEEP_PROXY=1` keep proxy variables for pip (the script unsets them by
  default).

## Development environment

Update a static development environment from this tree without a rebuild of the
dependencies:

```bash
./scripts/update-cdna2-dev-env.sh --recreate   # first time
./scripts/update-cdna2-dev-env.sh              # Python source only
./scripts/update-cdna2-dev-env.sh --native-all # after native source changes
```

The development environment is `~/venvs/vllm-cdna2-dev`. `BASE_VENV` selects the
reference environment it copies from.

## Sealed code objects

Some promoted gfx90a kernels ship as **compiled code objects**, not as assembly
listings:

| object | role |
|---|---|
| `iq4_nl_m1.hsaco` | IQ4_NL routed MoE M=1 consumer (c195) |
| `iq4_nl_dense_c257.hsaco` | IQ4_NL dense M=1 consumer (c252) |
| `iq4_nl_m1_ed2sw.hsaco` | IQ4_NL star decode arm (Q505 `ED2sw`, slc/glc policy words in machine code) |
| `q8_0_gatefused_q326.hsaco` | Q8_0 gate-fused consumer (q294) |

Policy:

- the sealed source (`.cu`, or the hand-patched listing where no source exists)
  stays in the tree, and its SHA stays gated: provenance only;
- the build reads the shipped `.hsaco`, checks its whole-file SHA, then runs the
  structural checks (`.text` SHA, symbol, body SHA, resource record), then
  embeds it into the host source;
- a SHA or body mismatch stops the build with `FULL quant verification
  required`. A verifier must re-measure the kernel before a new object ships;
- no device toolchain is needed for these objects at install time.

## Benchmark

Run the IQ3_S 2,048-token prefill and 512-token generation benchmark:

```bash
~/mi210_lock --note cdna2-2k512 ./scripts/bench-iq3s-2k-512.sh
```

That script is author-machine bound: it needs `~/mi210_lock` and
`~/scratch/env.sh`.
