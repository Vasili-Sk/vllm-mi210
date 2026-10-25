#!/usr/bin/env python3
"""Measure one exact 2,048-token prompt and 512 generated tokens."""

from __future__ import annotations

import argparse
import hashlib
import json
import random
import statistics
import time
import urllib.request
from pathlib import Path

BASE_IDS = [20206, 440, 6681, 25, 9956, 35442]
PROMPT_IDS = (BASE_IDS * ((2048 + len(BASE_IDS) - 1) // len(BASE_IDS)))[:2048]
EXPECTED_HASH = "34767a7bb4b31506fdbef647508ca0ff3e515098e6f961cba51f2169825b1914"


def random_prompt(seed: int, vocab_size: int, length: int = 2048) -> list[int]:
    """Return one fresh prompt of `length` ids drawn uniformly from [0, vocab_size).

    A periodic prompt reuses the same n-gram keys, so the PLE/engram lookup set
    stays tiny. A random prompt makes almost every n-gram key new, which is what
    the engram byte source has to serve.
    """
    rng = random.Random(seed)
    return [rng.randrange(vocab_size) for _ in range(length)]


def canonical_hash(value: object) -> str:
    data = json.dumps(value, sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(data).hexdigest()


def request(
    port: int,
    model: str,
    max_tokens: int,
    request_id: str,
    prompt_ids: list[int],
) -> dict:
    body = {
        "model": model,
        "prompt": prompt_ids,
        "max_tokens": max_tokens,
        "temperature": 0.0,
        "seed": 815512,
        "ignore_eos": True,
        "stream": True,
        "stream_options": {"include_usage": True},
        "request_id": request_id,
    }
    http_request = urllib.request.Request(
        f"http://127.0.0.1:{port}/v1/completions",
        json.dumps(body).encode(),
        {"Content-Type": "application/json"},
    )
    start_ns = time.perf_counter_ns()
    token_times: list[int] = []
    usage = None
    finish_reason = None
    with urllib.request.urlopen(http_request, timeout=900) as response:
        status = response.status
        for raw in response:
            line = raw.decode().strip()
            if not line.startswith("data: "):
                continue
            payload = line[6:]
            if payload == "[DONE]":
                break
            item = json.loads(payload)
            if item.get("usage") is not None:
                usage = item["usage"]
            choices = item.get("choices") or []
            if not choices:
                continue
            choice = choices[0]
            if choice.get("finish_reason") is not None:
                finish_reason = choice["finish_reason"]
            if choice.get("text", ""):
                token_times.append(time.perf_counter_ns())
    done_ns = time.perf_counter_ns()
    if usage is None:
        raise RuntimeError("response did not include usage")
    prompt_tokens = int(usage["prompt_tokens"])
    completion_tokens = int(usage["completion_tokens"])
    if prompt_tokens != 2048 or completion_tokens != max_tokens:
        raise RuntimeError(f"unexpected usage: {usage}")
    if finish_reason != "length" or not token_times:
        raise RuntimeError(
            f"incomplete response: finish={finish_reason}, chunks={len(token_times)}"
        )
    ttft_s = (token_times[0] - start_ns) / 1e9
    decode_s = (token_times[-1] - token_times[0]) / 1e9
    return {
        "http_status": status,
        "prompt_token_ids_sha256": canonical_hash(prompt_ids),
        "usage": usage,
        "finish_reason": finish_reason,
        "stream_text_chunks": len(token_times),
        "ttft_s": ttft_s,
        "prefill_tokens_per_second": prompt_tokens / ttft_s,
        "decode_elapsed_s": decode_s,
        "generation_tokens_per_second": (completion_tokens - 1) / decode_s,
        "total_wall_s": (done_ns - start_ns) / 1e9,
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=1561)
    parser.add_argument("--model", default="qwen38-gsq-rco-iq3s")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--repetitions", type=int, default=2)
    parser.add_argument("--prompt-mode", choices=("periodic", "random"),
                        default="periodic")
    parser.add_argument("--prompt-seed", type=int, default=20261025)
    parser.add_argument("--vocab-size", type=int, default=248044)
    args = parser.parse_args()

    if args.prompt_mode == "periodic":
        prompt_hash = canonical_hash(PROMPT_IDS)
        if prompt_hash != EXPECTED_HASH:
            raise RuntimeError(f"prompt hash mismatch: {prompt_hash}")
        prompts = [PROMPT_IDS] * (args.repetitions + 1)
    else:
        prompts = [
            random_prompt(args.prompt_seed + index, args.vocab_size)
            for index in range(args.repetitions + 1)
        ]
        prompt_hash = "per-request-random"

    warmup = request(args.port, args.model, 8, "cdna2-2k512-warmup", prompts[0])
    runs = [
        request(args.port, args.model, 512, f"cdna2-2k512-{index}",
                prompts[index + 1])
        for index in range(args.repetitions)
    ]
    result = {
        "prompt_mode": args.prompt_mode,
        "prompt_seed": args.prompt_seed if args.prompt_mode == "random" else None,
        "prompt_token_ids_sha256": prompt_hash,
        "warmup": warmup,
        "runs": runs,
        "median_prefill_tokens_per_second": statistics.median(
            run["prefill_tokens_per_second"] for run in runs
        ),
        "median_generation_tokens_per_second": statistics.median(
            run["generation_tokens_per_second"] for run in runs
        ),
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(json.dumps(result, sort_keys=True))


if __name__ == "__main__":
    main()
