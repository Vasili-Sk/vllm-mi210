# IQ3_S Q2_0 packed-path test

## Question

Does `VLLM_GGUF_MOE_Q2_PACK=1` restore the earlier 39 tok/s decode rate?

## Method

Both runs used the same source, static development environment, model, prompt hash, and API configuration.

- Runtime: `~/venvs/vllm-cdna2-dev`.
- Source identity in the environment: `8ddcfa1ee451e74d9a5779d414e2253a0e62c88f`.
- Model: Swift 1.5 Qwen3.8-Flash-Next GSQ-RCO IQ3_S.
- Input: 2,048 tokens.
- Output: 512 tokens.
- Batch size: 1.
- MTP: disabled.
- Decode graph mode: `FULL_DECODE_ONLY`.
- Prefix caching: disabled.
- Each arm used one 8-token warm-up and two measured 512-token requests.
- Each server ran under `~/mi210_lock`.

The OFF arm set `VLLM_GGUF_MOE_Q2_PACK=0`. The ON arm set `VLLM_GGUF_MOE_Q2_PACK=1`. The plugin reads this setting at Q2_0 dispatch and selects `_ggml_moe_q2_0_packed` when it is enabled.

## Result

| Q2_0 packed path | Median prefill rate | Median generation rate |
|---|---:|---:|
| OFF | 153.010 tok/s | 36.460 tok/s |
| ON | 154.143 tok/s | **36.914 tok/s** |
| Change | +0.741% | **+1.245%** |

The packed path gained 0.454 tok/s. It did not restore the earlier 39 tok/s result.

The ON arm remained 6.766% below the unverified 39.593 tok/s historical observation. The unverified historical Phase 15 pool was 39.099 tok/s.

## Evidence status

No historical 39 tok/s end-to-end result received an independent verifier review.

The Phase 15 39.077–39.151 tok/s run states that no separate verifier was used. The IQ4_NL-W2 report states `READY FOR INDEPENDENT VERIFICATION` and says that no verifier reran the package.

The C180 39.488 tok/s result is excluded. The two earlier observations do not depend on C180. They predate C180. C180 instead used the IQ4_NL-W2 overlay as its baseline.

## Verdict

`VLLM_GGUF_MOE_Q2_PACK=1` helps this build. It explains only part of the difference from the unverified historical observations. Keep the result as a positive lead. Do not attribute the remaining gap to Q2_0 packing.

This was a descriptive two-process A/B. It was not a randomized multi-process acceptance test. No separate verifier was used.

## Evidence

- OFF: `bench/results/cdna2-iq3s-2k512.json`
- ON: `bench/results/cdna2-iq3s-2k512-q2pack.json`
- Historical 8K result: `~/mi210_work/vllm/agent-md/IQ3S-FLAGS-8K512-2026-10-18.md`
- Historical 2K result: `~/mi210_work/vllm/evidence/manual-iq4nl-w2-prefill-opt-2026-10-19/REPORT.md`
