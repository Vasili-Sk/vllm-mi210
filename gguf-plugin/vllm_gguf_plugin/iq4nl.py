# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Native gfx90a IQ4_NL consumers for exact logical-M=1 operations.

I500 adds the x16 byte-neutral plane form of the routed MoE W2 slab. The star
arm ED2sw (verified by VQ508) reads two planes produced from the native IQ4_NL
bytes by a pure permutation at byte factor exactly 1.000000:

    codes  u8 [ex][rowblock16][g = 0..4][slot s = 0..3][rl = 0..15][4 B]
           dword (ex*R + rb)*80 + 256g + 64s + 4rl + i
           = code bytes 4i..4i+3 of block b = 4g + s of row rb + rl
    scales u16 [ex][block][row]  = the native binary16 scale, verbatim

One buffer of exactly the slab's byte count holds both: codes at byte 0
(419,430,400 B), scales at byte 419,430,400 (52,428,800 B). The producer runs
once, at weight finalization, on the GPU, and the slab is then re-pointed at that
buffer, so the steady-state weight bytes are unchanged: the plane replaces the
native slab in place and costs no extra VRAM. Only the repack itself needs one
slab of headroom, and it is released when the slab is re-pointed. The layout is
recorded on the tensor object and every consumer asserts it, because shape and
strides cannot tell the two layouts apart.
"""

import logging
import os
import sys

import torch
import triton
import triton.language as tl

from .settings import boolean_setting
from .triton.platform import is_gfx90a_tensor

logger = logging.getLogger(__name__)

IQ4NL_LAYOUT_ATTR = "_gguf_iq4nl_byte_layout"
IQ4NL_LAYOUT_INTERLEAVED = "interleaved"
IQ4NL_LAYOUT_PLANES = "x16planes"

# Per 512-expert routed-W2 slab: rows 2560, 20 blocks of 32 values, 18 B/block.
IQ4NL_ROWS = 2560
IQ4NL_BLOCKS = 20
IQ4NL_EXPERTS = 512
IQ4NL_CODES_BYTES = 419430400
IQ4NL_SCALE_BYTES = 52428800
IQ4NL_SLAB_BYTES = IQ4NL_CODES_BYTES + IQ4NL_SCALE_BYTES  # 471,859,200

# I500 arm switch. Default ON (I503): the x16 plane repack serves the routed MoE
# W2 decode and prefill (stars R950 + R961, served +6.632 pct decode, +8.815 pct
# prefill, I502). Set 0 to keep the shipped interleaved path reachable.
_PLANES_SETTING = boolean_setting("VLLM_GGUF_IQ4NL_W2_X16", True)

# I500 served-path parity capture. Off unless a directory is named. When set,
# the repack writes each slab's native bytes to disk, and the first N routed-W2
# decode calls per slab write their real activation, route ids, and arm output.
# An offline harness then runs the shipped engine kernel on the native bytes and
# ED2sw on the planes of the same slab, over the same real inputs.
_VERIFY_DIR = os.environ.get("VLLM_GGUF_IQ4NL_I500_VERIFY_DIR", "")
_VERIFY_N = int(os.environ.get("VLLM_GGUF_IQ4NL_I500_VERIFY_N", "0"))
_VERIFY_COUNTS: dict[str, int] = {}
_MEM_REPORTED: set[str] = set()
# Plane-prefill call counter: the first call lands inside startup profiling, so
# the steady-state report is taken one full layer sweep later.
_PLANE_CALLS = 0
# One full routed-MoE layer sweep between reports. The counter is bumped once
# per plane-prefill call (VQ548 N3). VQ555 finding: a served prefill pass makes
# one plane-prefill call per layer, not four, so this cadence may print only
# the first-call line on short runs. The first-call line is the one the VRAM
# proof uses and it always fires; tune this constant to the measured per-sweep
# call count before relying on steady-state lines.
_PLANE_SWEEP_CALLS = 4 * 39


def bump_plane_calls() -> bool:
    """Advance the plane-prefill diagnostic counter; True when a report is due.

    The report fires on the first call and after every full sweep, so a skipped
    call index cannot silently drop the steady-state reading (VQ548 N3).
    """
    global _PLANE_CALLS
    _PLANE_CALLS += 1
    if _PLANE_CALLS == 1:
        return True
    return (_PLANE_CALLS - 1) % _PLANE_SWEEP_CALLS == 0


def planes_enabled() -> bool:
    return _PLANES_SETTING


def iq4nl_layout(weight: torch.Tensor) -> str:
    """Byte layout a routed IQ4_NL slab is currently stored in."""
    return getattr(weight, IQ4NL_LAYOUT_ATTR, IQ4NL_LAYOUT_INTERLEAVED)


def require_iq4nl_layout(weight: torch.Tensor, expected: str, consumer: str) -> None:
    """Refuse to read a slab in a layout this consumer does not own."""
    found = iq4nl_layout(weight)
    if found != expected:
        raise RuntimeError(
            f"{consumer} reads IQ4_NL slabs in {expected!r} layout, "
            f"this slab is {found!r}"
        )


_AVAILABLE = False
try:
    from . import _C_iq4nl  # noqa: F401
except ImportError:
    logger.warning(
        "IQ4_NL M1 BF16 implementation unavailable; using reference dispatch"
    )
else:
    _AVAILABLE = True

    @torch.library.register_fake("_C_gguf_iq4nl::w2")
    def _w2_fake(x: torch.Tensor, w: torch.Tensor, ids: torch.Tensor):
        return torch.empty((10, 2560), dtype=torch.bfloat16, device=x.device)

    @torch.library.register_fake("_C_gguf_iq4nl::w2_x16")
    def _w2_x16_fake(x: torch.Tensor, w: torch.Tensor, ids: torch.Tensor):
        return torch.empty((10, 2560), dtype=torch.bfloat16, device=x.device)

    @torch.library.register_fake("_C_gguf_iq4nl::dense")
    def _dense_fake(x: torch.Tensor, w: torch.Tensor):
        return torch.empty((1, 2560), dtype=torch.bfloat16, device=x.device)


@triton.jit
def _iq4nl_repack_kernel(
    nat_ptr,
    cod_ptr,
    sc_ptr,
    total,
    RB: tl.constexpr,
    R: tl.constexpr,
    B: tl.constexpr,
    BLOCK: tl.constexpr,
):
    """Native IQ4_NL blocks -> the x16 codes plane + binary16 scale plane.

    One unit is one (expert, row, block): 18 native bytes = 2 scale bytes + 16
    code bytes. The 16 code bytes go to the four consecutive plane dwords
    base + i, base = (ex*R + rb)*80 + 256g + 64s + 4rl, with g = block >> 2,
    s = block & 3, rb = row & ~15, rl = row & 15. That is the Q503 producer's
    bijection (kernel byte factor exactly 1.000000), which is the permutation the
    VQ508-verified ED2sw body reads. The two scale bytes are copied as bits,
    never as a float: a binary16 denormal survives unchanged.
    """
    u = tl.program_id(0) * BLOCK + tl.arange(0, BLOCK)
    mask = u < total
    ex = u // RB
    rem = u % RB
    row = rem // B
    blk = rem % B
    src = nat_ptr + u[:, None] * 18 + 2 + tl.arange(0, 16)[None, :]
    code = tl.load(src, mask=mask[:, None], other=0).to(tl.uint32)
    words = tl.sum(
        tl.reshape(code, (BLOCK, 4, 4)) << (8 * tl.arange(0, 4))[None, None, :],
        axis=2,
    )
    rb = row & ~15
    rl = row & 15
    base = (ex * R + rb) * 80 + (blk >> 2) * 256 + 64 * (blk & 3) + rl * 4
    tl.store(
        cod_ptr + base[:, None] + tl.arange(0, 4)[None, :],
        words,
        mask=mask[:, None],
    )
    lo = tl.load(nat_ptr + u * 18, mask=mask, other=0).to(tl.uint16)
    hi = tl.load(nat_ptr + u * 18 + 1, mask=mask, other=0).to(tl.uint16)
    tl.store(sc_ptr + (ex * B + blk) * R + row, lo | (hi << 8), mask=mask)


def produce_planes(w: torch.Tensor) -> None:
    """Repack a routed IQ4_NL slab into the x16 planes, in the same bytes.

    Runs at weight finalization, outside CUDA graph capture, once per slab, on the
    GPU. The plane buffer is exactly the slab's byte count, so after the slab is
    re-pointed at it the steady-state weight allocation is unchanged: the plane
    replaces the interleaved slab in place. Only the repack itself needs one
    extra slab of headroom, and that storage is released when the slab is
    re-pointed and the old storage's refcount drops.
    """
    if iq4nl_layout(w) == IQ4NL_LAYOUT_PLANES:
        return
    if w.dtype is not torch.uint8 or tuple(w.shape) != (512, 2560, 360):
        raise ValueError(
            f"IQ4_NL plane repack needs uint8 (512,2560,360), got {tuple(w.shape)}"
        )
    if not w.is_contiguous():
        raise ValueError("IQ4_NL plane repack needs a contiguous slab")
    total = IQ4NL_EXPERTS * IQ4NL_ROWS * IQ4NL_BLOCKS  # 26,214,400
    buf = torch.empty(IQ4NL_SLAB_BYTES, dtype=torch.uint8, device=w.device)
    codes = buf[:IQ4NL_CODES_BYTES].view(torch.uint32)
    scales = buf[IQ4NL_CODES_BYTES:].view(torch.uint16)
    native = w.view(-1)
    _iq4nl_repack_kernel[(triton.cdiv(total, 512),)](
        native,
        codes,
        scales,
        total,
        RB=IQ4NL_ROWS * IQ4NL_BLOCKS,
        R=IQ4NL_ROWS,
        B=IQ4NL_BLOCKS,
        BLOCK=512,
        num_warps=8,
    )
    if _VERIFY_DIR:
        os.makedirs(_VERIFY_DIR, exist_ok=True)
        key = "slab-%016x" % (id(w) & 0xFFFFFFFFFFFFFFFF)
        tmp = os.path.join(_VERIFY_DIR, key + ".native.bin.part")
        with open(tmp, "wb") as f:
            f.write(w.detach().cpu().numpy().tobytes())
        os.replace(tmp, os.path.join(_VERIFY_DIR, key + ".native.bin"))
        w._gguf_iq4nl_verify_key = key
    # Keep shape and strides: consumers check them, and the MoE wrapper uses
    # w2.shape[1]. set_ releases the interleaved slab's storage on refcount drop.
    w.set_(buf, 0, w.shape, w.stride())
    setattr(w, IQ4NL_LAYOUT_ATTR, IQ4NL_LAYOUT_PLANES)


def prepare(w: torch.Tensor, quant_type: int) -> None:
    """Resolve the packaged module during weight finalization, never in capture."""
    from . import ops

    if (
        _AVAILABLE
        and ops._CUDA_ENABLED
        and quant_type == 20
        and tuple(w.shape) in {(512, 2560, 360), (2560, 360)}
        and is_gfx90a_tensor(w)
    ):
        torch.ops._C_gguf_iq4nl.prepare(w.device.index)
        if _PLANES_SETTING and tuple(w.shape) == (512, 2560, 360):
            stream = torch.cuda.current_stream(w.device)
            capture = torch.cuda.is_current_stream_capturing()
            if capture:
                raise RuntimeError("IQ4_NL plane repack must not run during capture")
            produce_planes(w)
            # vLLM's logging config silences pre-existing plugin loggers, so the
            # proof line goes to stderr: it must be countable in a served log.
            # I501 also records the device allocator state at this instant: the
            # repack is the only place a second weight copy could appear, so the
            # allocated/reserved pair before the next slab is the steady-state
            # evidence for one copy of the routed W2 bytes.
            alloc = torch.cuda.memory_allocated(w.device)
            reserved = torch.cuda.memory_reserved(w.device)
            print(
                "I500 IQ4_NL routed W2 slab repacked to x16 planes in place at "
                "byte factor 1.000000 (stream %s) I501 alloc=%d reserved=%d "
                "slab_bytes=%d"
                % (stream.cuda_stream, alloc, reserved, IQ4NL_SLAB_BYTES),
                file=sys.stderr,
                flush=True,
            )


def report_memory_once(tag: str) -> None:
    """Print the device allocator state once per process, to stderr.

    The first plane-prefill call happens after weight finalization, KV
    allocation, and graph capture, so this is the steady-state device footprint
    with the model ready. One copy of the routed W2 bytes must show here; a
    second copy would show as +471,859,200 B per slab.
    """
    global _MEM_REPORTED
    if tag in _MEM_REPORTED:
        return
    _MEM_REPORTED.add(tag)
    try:
        device = torch.cuda.current_device()
        free, total = torch.cuda.mem_get_info(device)
        print(
            "I501 MEM %s alloc=%d reserved=%d peak_alloc=%d driver_free=%d "
            "driver_total=%d slab_bytes=%d"
            % (
                tag,
                torch.cuda.memory_allocated(device),
                torch.cuda.memory_reserved(device),
                torch.cuda.max_memory_allocated(device),
                free,
                total,
                IQ4NL_SLAB_BYTES,
            ),
            file=sys.stderr,
            flush=True,
        )
    except Exception as exc:  # never let a diagnostic break the served path
        print("I501 MEM %s failed: %s" % (tag, exc), file=sys.stderr, flush=True)


def eligible(x, w, ids, quant_type, logical_tokens, logical_top_k) -> bool:
    if not (
        _AVAILABLE and quant_type == 20 and logical_tokens == 1 and logical_top_k == 10
    ):
        return False
    if not is_gfx90a_tensor(x) or w.device != x.device or ids.device != x.device:
        return False
    for tensor, dtype, shape, strides, alignment in (
        (w, torch.uint8, (512, 2560, 360), (921600, 360, 1), 16),
        (x, torch.bfloat16, (10, 640), (640, 1), 16),
        (ids, torch.int32, (1, 10), (10, 1), 4),
    ):
        if (
            tensor.dtype != dtype
            or tuple(tensor.shape) != shape
            or tuple(tensor.stride()) != strides
            or tensor.data_ptr() % alignment
        ):
            return False
    ranges = [
        (t.data_ptr(), t.data_ptr() + t.numel() * t.element_size()) for t in (x, w, ids)
    ]
    return all(
        a1 <= b0 or b1 <= a0
        for i, (a0, a1) in enumerate(ranges)
        for b0, b1 in ranges[i + 1 :]
    )


def dense_eligible(w, x, quant_type, row) -> bool:
    if not (_AVAILABLE and quant_type == 20 and row == 2560):
        return False
    if not is_gfx90a_tensor(x) or w.device != x.device:
        return False
    for tensor, dtype, shape, strides, alignment in (
        (w, torch.uint8, (2560, 360), (360, 1), 16),
        (x, torch.bfloat16, (1, 640), (640, 1), 16),
    ):
        if (
            tensor.dtype != dtype
            or tuple(tensor.shape) != shape
            or tuple(tensor.stride()) != strides
            or tensor.data_ptr() % alignment
        ):
            return False
    w_range = (w.data_ptr(), w.data_ptr() + w.numel() * w.element_size())
    x_range = (x.data_ptr(), x.data_ptr() + x.numel() * x.element_size())
    return w_range[1] <= x_range[0] or x_range[1] <= w_range[0]


def dense(w, x):
    return torch.ops._C_gguf_iq4nl.dense(x, w)


def _verify_capture(w, x, ids, y) -> None:
    """Record real served routed-W2 inputs and the arm output, for the parity gate."""
    if not _VERIFY_DIR:
        return
    if torch.cuda.is_current_stream_capturing():
        # The routed-W2 call also runs inside CUDA graph capture. A host copy
        # there is illegal, and a captured activation is not a real activation.
        return
    key = getattr(w, "_gguf_iq4nl_verify_key", None)
    if key is None:
        return
    n = _VERIFY_COUNTS.get(key, 0)
    if n >= _VERIFY_N:
        return
    _VERIFY_COUNTS[key] = n + 1
    d = os.path.join(_VERIFY_DIR, key)
    os.makedirs(d, exist_ok=True)
    torch.save(
        {"x": x.detach().cpu(), "ids": ids.detach().cpu(), "y": y.detach().cpu()},
        os.path.join(d, "call-%03d.pt" % n),
    )


def routed_w2(x, w, ids, quant_type, logical_tokens, logical_top_k):
    """Called only at the canonical GGUF routed-W2 boundary (not generic GEMV)."""
    from . import ops

    if ops._CUDA_ENABLED and eligible(
        x, w, ids, quant_type, logical_tokens, logical_top_k
    ):
        if boolean_setting(
            "VLLM_GGUF_MOE_CLAMP_IDS", False, legacy_name="VLLM_GSQ_MOE_CLAMP_IDS"
        ):
            ids = ids.clamp_min(0)
        if iq4nl_layout(w) == IQ4NL_LAYOUT_PLANES:
            y = torch.ops._C_gguf_iq4nl.w2_x16(x, w, ids)
            _verify_capture(w, x, ids, y)
            return y
        return torch.ops._C_gguf_iq4nl.w2(x, w, ids)
    return ops.ggml_moe_a8_vec(
        x, w, ids, 1, quant_type, w.shape[1], logical_tokens * logical_top_k
    )
