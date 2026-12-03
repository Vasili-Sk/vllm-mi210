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
- `gguf-plugin/sealed/` contains the sealed device sources and the promoted
  assembly patch editors (see Sealed device code).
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

## Sealed device code

No binary and no assembly listing is committed. Every promoted gfx90a kernel is
rebuilt on the build machine, from a source in this tree, by
`gguf-plugin/sealed_build.py`, and then embedded into the host source.

| object | sealed source | pipeline |
|---|---|---|
| `iq4_nl_m1` | `csrc/gguf/iq4_nl_m1.cu` | compile |
| `iq4_nl_dense_c257` | `sealed/sources/iq4_nl_dense_p027.cu` + `iq4_nl_dense_pipe.cu` | compile with `-mllvm -amdgpu-mfma-vgpr-form`, then the three C257 prepass editors |
| `iq4_nl_m1_ed2sw` | `csrc/gguf/iq4_nl_m1_ed2sw.cu` | compile, rename the ED2 body, then the Q505 policy editors (`slc` on the code-plane loads, `glc` on the store) |
| `q8_0_gatefused_q326` | `sealed/sources/q8_0_gatefused_q326.cu` | compile with the star arm defines, link `--build-id=none` |

Why an assembly pass exists: clang/LLVM exposes no cache-policy builtin and no
gfx90a target feature for a plain `global_load` / `global_store` — the builtin
name is an undeclared identifier and `-target-feature help` lists no glc/slc
entry. The policy bits (`glc` = bit 16, `slc` = bit 17) are therefore set as
assembler modifiers on the emitted assembly and the listing is reassembled.
`sealed_build.py` automates that, and a patch that matches no instruction fails
the build instead of emitting a null arm.

A source-level route exists for **buffer** accesses: the raw-buffer builtins take
a constant policy argument (`1` = glc, `2` = slc, `3` = both), measured on this
toolchain:

```c
__amdgpu_buffer_rsrc_t r = __builtin_amdgcn_make_buffer_rsrc(p, 4, 0xFFFFFFFFull, 0);
u32x4 v = __builtin_amdgcn_raw_buffer_load_b128(r, off, 0, 2);  // buffer_load_dwordx4 … slc
__builtin_amdgcn_raw_buffer_store_b16(v.x, r, off, 0, 1);       // buffer_store_short … glc
```

That is not a drop-in for the promoted objects: they stream the code plane with
`global_load_dwordx4` and store with `global_store_short_d16_hi`. Buffer
accesses take an SGPR resource descriptor and a 32-bit offset, so the machine
code, the register allocation and the schedule all change. A buffer-builtin arm
is a new kernel: it must be measured against the star and verified before it can
replace it. New kernels should use the builtins and carry no patch step.

The gate is the executed payload: `.text` size and SHA256, the kernel symbol,
and for ED2sw also the body SHA and the resource record. The whole-file SHA of
an ELF is not a gate, because linker metadata is not reproducible between
runs while the payload is. A mismatch stops the build and a verifier must
re-measure the kernel before the constants change.

A separately shipped object package may supply the binaries: set
`CDNA2_OBJECT_DIR=/path`, and the same payload gate applies to it.

Because the build compiles device code, the install needs the ROCm device
toolchain: `ROCM_PATH`, `hipcc`, `clang`, and `ld.lld`.

## Benchmark

Run the IQ3_S 2,048-token prefill and 512-token generation benchmark:

```bash
~/mi210_lock --note cdna2-2k512 ./scripts/bench-iq3s-2k-512.sh
```

That script is author-machine bound: it needs `~/mi210_lock` and
`~/scratch/env.sh`.
