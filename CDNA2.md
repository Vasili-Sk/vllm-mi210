# vLLM CDNA2 release tree

This repository is the source tree for the combined CDNA2 release.

## Components

- `vllm/` contains the vLLM Python source.
- `csrc/rocm/` contains the vLLM ROCm native source.
- `csrc/rocm/qwen4_exp/` contains the integrated Qwen4Exp QSA kernels.
- `gguf-plugin/` contains the GGUF plugin source.
- `gguf-plugin/gguf-py/` contains the GGUF reader source that supports Swift `Q2_0` type 42.
- `scripts/` contains the local build and wheel test commands.

The build does not copy native libraries from an installed environment. It compiles the native code from this tree.

## Build

Build the gfx90a vLLM wheel:

```bash
./scripts/build-cdna2-wheel.sh
```

Build the GGUF reader and GGUF plugin wheels:

```bash
./scripts/build-cdna2-gguf-plugin.sh
```

The scripts write all wheels and temporary build data under `~/scratch/`. They remove generated build directories from the source tree.

Install the matched wheels into the stable base environment:

```bash
./scripts/install-cdna2-base.sh
```

The stable environment is `~/venvs/vllm-cdna2-base`. The installer records the source commit and wheel hashes in `CDNA2-MANIFEST.txt`.

Create or update the static development environment without a wheel build:

```bash
./scripts/update-cdna2-dev-env.sh --recreate
./scripts/update-cdna2-dev-env.sh
```

The development environment is `~/venvs/vllm-cdna2-dev`. The default update copies Python source only. Use `--native-core`, `--native-plugin`, or `--native-all` only after native source changes.

## Test

Test QSA operator registration and deterministic execution on the MI210:

```bash
./scripts/test-qsa-wheel.sh
```

Test installation and import of the combined wheel set:

```bash
./scripts/test-gguf-plugin-wheels.sh
```

Test the real Qwen4Exp GGUF PLE descriptor and bounded row reads:

```bash
./scripts/test-qwen4exp-gguf-ple.sh
```

The QSA test uses `~/mi210_lock`. The test does not use the tracked legacy QSA shared libraries.

Run the IQ3_S 2,048-token prefill and 512-token generation benchmark:

```bash
~/mi210_lock --note cdna2-2k512 ./scripts/bench-iq3s-2k-512.sh
```

## Release set

A release has three wheels:

1. The vLLM wheel.
2. The bundled `gguf` wheel.
3. The `vllm-gguf-plugin` wheel.

Keep these wheels at matching source commits. Do not treat an installed environment as source.
