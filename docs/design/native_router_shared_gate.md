# Native router/shared gate

## Status

This integration is enabled by default in this CDNA2 fork.
The tensor, execution and hook guards below still apply.
The implementation does not replace functions at run time.

Set `VLLM_ROCM_NATIVE_ROUTER_SHARED_GATE=0` to use the original path.
Set it to `1` to restore guarded native selection.
A missing native op causes selection to use the original path.
Change this flag only before graph capture.
Captured graphs require a new capture to change the selected path.

The operator approved a launch-supply exception for the reviewed scaling helper.
It covers the 2560-element helper with grid 10 and block 256 only.
It does not change the general launch-supply rule or approve other kernels.

## Tensor contract

| Item | Contract |
| --- | --- |
| Device | ROCm gfx90a |
| Activation | BF16, contiguous, shape `(1, 2560)` |
| Router weight | BF16, contiguous, shape `(512, 2560)` |
| Shared-gate weight | BF16, contiguous, shape `(1, 2560)` |
| Input pointer alignment | 16 bytes |
| Combined result | FP32, shape `(1, 513)` |
| Shared-expert output | BF16, shape `(1, 2560)` |
| Weight layout | Existing stored runtime layout; byte factor `1.000000` |

The producer reads both weight tensors without a repack.
It returns 512 router scores and one scalar score.
The router and shared-expert consumers receive views of that result.
The shared scalar stays FP32 through sigmoid and multiplication.
The scaling kernel stores BF16 only after multiplication.
Each call owns its result.
The feature adds no prefix cache, pointer cache, or current-output registry.
It reads the current module weights on every call.
Replacing captured weight storage requires graph recapture.

## Selection limits

Selection requires an explicit decode phase from model runner V2.
The active forward context supplies the execution configuration.
No ambient construction-time configuration is required.
One-token prefill, unknown phase and missing execution configuration use the
original path.
Uniform one-token decode capture uses its uniform-token descriptor.
It does not require an optional maximum-query-length field.
Supported graph configurations are eager and `FULL_DECODE_ONLY`.
Only single-rank execution with non-overlapped shared experts is supported.
The router and shared experts must read the same activation address.
Both gate modules must be bias-free unquantized `ReplicatedLinear` modules.
The shared layer must be `Qwen2MoeMLP`, including its Qwen3Next alias.
Local router-gate hooks and global module hooks use the original path.
The shared wrapper and every module in its subtree must have no local hooks.
A shared child hook can change the input before the original scalar gate reads it.
The original path preserves these hooks and computes the gate after that change.
Adding or removing hooks on a captured graph requires a new capture.

DBO, EPLB, LoRA, speculative decoding, sequence parallelism, input/output
transforms, batch-invariant mode, autocast, and selected non-auto linear
backends use the original path.
Strided, misaligned, wrong-type, wrong-shape, and wrong-device inputs use
the original path.
This feature does not change the PLE interface or the upstream QSA/GDN fixes.

## Precision limits

The operator accepted the documented BF16 input-subnormal and tiny-product
losses for this candidate.
This exception does not establish full-domain exactness.
FP32 router scores can break ties that the original BF16 result retained.
The selected experts can therefore change.
Broad behavior and complete-chain speed tests remain required.

The CPU suite checks selection, result delivery, fallback, and local lifetime.
It does not execute the native GPU kernels.
Native syntax checks do not replace a linked build or GPU execution.
A changed final artifact needs a fresh independent review.
