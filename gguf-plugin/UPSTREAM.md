# GGUF plugin source

This directory contains the GGUF plugin package for this engine.

The initial source comes from `vllm-project/vllm-gguf-plugin` commit `e2b8ad532b8b5ea175100202c30430c1d2b5e6a8`.

Keep the package boundary separate from the core vLLM package. Put GGUF loading, GGUF quantization, and GGUF kernels here. Put model execution interfaces in core vLLM.

Do not commit built extensions, runtime overlays, copied environments, or experiment patches. Add production changes as normal source modules and tests.
