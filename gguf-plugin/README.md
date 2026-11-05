# vLLM GGUF Quantization Plugin

This plugin provides out-of-tree GGUF quantization support for vLLM after
in-tree support deprecation
([vllm-project/vllm#39583](https://github.com/vllm-project/vllm/issues/39583)).

## Installation

### Prerequisites

- CUDA toolkit or ROCm toolkit

We recommend [uv](https://docs.astral.sh/uv/) for package management. If you
don't have it installed:

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

### From Source

1. Clone this repository:

   ```bash
   git clone https://github.com/vllm-project/vllm-gguf-plugin
   cd vllm-gguf-plugin
   ```

2. If vLLM is not already installed, install it first:

   ```bash
   uv pip install vllm --torch-backend=auto
   ```

3. Build and install the plugin against the PyTorch installation used by
   vLLM:

   ```bash
   uv pip install -e . --no-build-isolation
   ```

   Disabling build isolation ensures that the CUDA extension is compiled
   against the same PyTorch installation used by vLLM at runtime.

## Development

After completing the editable source installation above, install and run the
development tooling:

```bash
uv pip install -e .[dev] --torch-backend=auto
pre-commit install
pre-commit run --all-files
```

The same hooks also run in GitHub Actions on every push and pull request.

## Usage

```bash
vllm serve Qwen/Qwen3-0.6B-GGUF:Q8_0 --tokenizer Qwen/Qwen3-0.6B
```

Qwen 3.5 MTP speculative decoding loads the `nextn` block embedded in the same
GGUF; it does not download separate Hugging Face MTP weights:

```bash
vllm serve unsloth/Qwen3.5-4B-MTP-GGUF:Q4_K_M \
  --tokenizer Qwen/Qwen3.5-4B \
  --speculative-config '{"method":"mtp","num_speculative_tokens":1}'
```

For a GGUF without a `nextn` block, omit `--speculative-config`; the backbone
loads normally without MTP.

## Loading defaults

The plugin reuses read-only GGUF indexes and resident file-cache pages.
Supported single-rank Qwen4Exp backbone loads on ROCm use direct expert loading
by default. No extra loader option is required.
Unsupported models and parallel configurations use the normal expert loader.
Set `--model-loader-extra-config '{"mmap_gpu":false}'` to disable direct copies.

See [GGUF loading](docs/loading.md) for options, memory bounds, and test commands.

## Experimental gfx90a IQ4_NL routed W2

The optional consumer is not part of a normal ROCm build. Build it explicitly
with the same ROCm root that PyTorch uses:

```bash
ROCM_HOME=/opt/rocm-7.2.1 \
VLLM_GGUF_BUILD_IQ4NL_M1_BF16=1 \
uv pip install -e . --no-build-isolation
```

A normal ROCm build omits this optional extension and keeps the existing GGUF
backend. Set `VLLM_GGUF_BUILD_IQ4NL_M1_BF16=0` to request that build explicitly.
The build flag accepts `1/true/yes/on` and `0/false/no/off`. Invalid values stop
the build. This build flag does not change the runtime flag.

The consumer build uses the resolved PyTorch `ROCM_HOME` for both extensions and
the strict device compiler. `ROCM_HOME` and `ROCM_PATH`, when set, must resolve
to the same directory. The build reports that directory. A missing root, missing
tool, body mismatch, or loader ABI mismatch stops the requested build. The build
does not replace a failed consumer with an unchecked object.

`VLLM_GGUF_IQ4NL_M1_BF16=1` opts into the installed BF16 consumer for logical
one-token/top-k-10 routed W2 only. The runtime default is **0**
(reference/rollback). The native backend switch must also remain enabled.
Unsupported inputs and an unavailable optional implementation keep the existing
dispatch. Invalid Boolean values fail at import. Shared experts, PLE, other
quants and other logical M values are not selected.

The consumer reads unchanged interleaved GGUF bytes: 18 bytes per 32 weights,
360 bytes per K=640 row, stored byte factor 1.000000. It accepts contiguous
BF16 `[10,640]` activations, uint8 `[512,2560,360]` weights and int32 `[1,10]`
route IDs on one gfx90a device. Output is BF16 `[10,2560]` before the existing
routing-weight multiplication and MoE reduction. Negative-ID clamping keeps
`VLLM_GGUF_MOE_CLAMP_IDS` semantics; raw invalid IDs produce zeros.

Requested consumer builds compile the device source in isolation with strict
FP32 denormal handling and contraction disabled. They validate the AMD
heterogeneous system architecture ABI, load mappings, dynamic entry, executed
body, descriptor, and metadata. They then
embed the code object in a separate host extension. No runtime compiler,
external artifact path, repack, or preparation kernel is needed. Weight
finalization resolves the module before graph capture. A codegen or loader ABI
change fails the requested build and requires full independent kernel review.
The object check permits the path-derived HIP CUID, its correct lookup-table
entries, and nonallocated comment and static-table bookkeeping to differ.
The check does not permit a different function, descriptor, load map, or target.
The module cache lasts for the process and supports at most 128 device ordinals.
Device reset and arbitrary HIP context replacement are not supported.

Run the build and wrapper regression tests with GPU devices hidden. The build
suite compiles the accepted source when the ROCm tools are present. It does not
execute the device object. For a no-device-contact CPU test, use a native
device-open deny guard as well as a Python HIP initialization guard. Fake CUDA
tensors can query the native driver even when Torch reports HIP uninitialized.

The accepted arithmetic repair is substantial: it uses two complementary
exponent channels (80 rather than 40 BF16 MFMA instructions), 41 rather than
34 VGPRs, and a 17,848-byte rather than 5,704-byte symbol. The channels are
internal arithmetic, not an activation repack. The supported numerical domain
is finite BF16 inputs/finite binary16 scales without overflowing contributing
arithmetic; signed-zero summation signs are not promised. Standalone kernel
review does not establish engine verification, production approval or a shipped
default. Independent integration review remains required.

## Tested model coverage

The plugin uses vLLM's model implementations and a generic GGUF weight
adapter, so model compatibility is broader than a fixed allowlist. The models
below are covered by the repository's generation tests and are the best-known
starting points:

| Modality | Model family | Tested GGUF quantization |
| --- | --- | --- |
| Text | Qwen 2.5 | Q6_K |
| Text | Qwen 3 | Q8_0 |
| Text | Phi 3.5 | IQ4_XS |
| Text | GPT-2 | Q4_K_M |
| Text | StableLM | Q4_K_M |
| Text | Gemma 3 | Q4_0 |
| Text | OLMoE | Q4_0 |
| Vision-language | Gemma 3 | Q4_0 backbone with F16 projector |
| Vision-language | Gemma 4 | Q4_K_M backbone with BF16 projector |
| Vision-language | Qwen 3.5 | Q4_K_M backbone with BF16 projector |
| Vision-language | Qwen 3.6 | UD-IQ2_XXS backbone with BF16 projector |
| Image generation | Z-Image-Turbo | Q4_0 |
| Image generation | FLUX.2-klein | Q8_0 |

Other vLLM-supported architectures may work when their GGUF tensor names map
to the corresponding Hugging Face model. A model appearing in vLLM's general
supported-model list does not by itself guarantee GGUF compatibility. When
reporting an unsupported model, include the model repository, quantization,
plugin and vLLM versions, and the complete weight-mapping error.
