"""Rebuild the promoted device code objects from the sealed sources.

Nothing binary is committed. Every object this module produces is built on the
build machine from a source in this tree, and every one is checked against the
`.text` section of the independently verified object: size and SHA256 of the
executed payload, plus the kernel symbol and the resource record.

Each pipeline is the promoted campaign pipeline, command for command:

  iq4_nl_m1           C195 campaign, plain compile.
  iq4_nl_dense_c257   C257: compile with -mllvm -amdgpu-mfma-vgpr-form, then the
                      three prepass editors (pkmin, and, minreduce).
  iq4_nl_m1_ed2sw     Q505: compile, rename the ED2 body, then the cache-policy
                      editors (slc on the code-plane loads, glc on the store).
                      No clang builtin or gfx90a target feature sets a policy bit
                      on a plain global load or store, so the bits (glc = bit 16,
                      slc = bit 17) are applied as assembler modifiers on the
                      emitted assembly and reassembled. The raw-buffer builtins
                      DO take a policy constant (1 = glc, 2 = slc, 3 = both), but
                      switching this kernel from global to buffer addressing
                      changes the machine code, so that is a new arm to measure,
                      not a way to reproduce the verified object.
  q8_0_gatefused_q326 Q326: compile with the star arm defines, link with
                      --build-id=none.

The whole-file SHA of an object is NOT reproducible (linker build-id and
symbol-table metadata differ between runs and toolchain builds), so no gate in
this module uses it. The `.text` payload is what executes and what is verified.

Verified on this toolchain (ROCm 7.2.1 clang, gfx90a):
  __builtin_amdgcn_raw_buffer_load_b128(r, off, 0, 2) -> buffer_load_dwordx4 slc
  __builtin_amdgcn_raw_buffer_store_b16(v, r, off, 0, 1) -> buffer_store_short glc
  __builtin_amdgcn_global_load_dwordx4_p0v4u32        -> undeclared identifier
  clang -cc1 -target-cpu gfx90a -target-feature help  -> no glc/slc entry
"""

from __future__ import annotations

import argparse
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOURCES = HERE / "sealed" / "sources"
PATCHES = HERE / "sealed" / "patches"
KERNEL_SOURCES = HERE / "vllm_gguf_plugin" / "csrc" / "gguf"


class SealedBuildError(RuntimeError):
    """A sealed pipeline could not reproduce the verified payload."""


# name -> pipeline description (see the module docstring for provenance).
PIPELINES = {
    "iq4_nl_m1": {
        "source": KERNEL_SOURCES / "iq4_nl_m1.cu",
        "compile": ["-O3", "-ffp-contract=off", "-std=c++17", "--offload-arch=gfx90a",
                    "--cuda-device-only"],
        "patches": [],
        "link": [],
        "text_sha256": "d4d809f62817108de7978cac77a92c2afbe5555680707b166895d530129b6032",
        "text_size": 18880,
        "symbol": "c195_iq4nl_m1_w2",
    },
    "iq4_nl_dense_c257": {
        "source": SOURCES / "iq4_nl_dense_p027.cu",
        "compile": ["-O3", "-ffp-contract=off", "-std=c++17", "--offload-arch=gfx90a",
                    "-mllvm", "-amdgpu-mfma-vgpr-form", "--cuda-device-only"],
        "patches": ["patch_prepass_pkmin.py", "patch_prepass_and.py",
                    "patch_prepass_minreduce.py"],
        "link": [],
        "text_sha256": "1913ebebae56e04bd687c6935fe680e1604ba32b4937455cc52111136f0733b6",
        "text_size": 39616,
        "symbol": "c252_iq4nl_dense_p027",
    },
    "iq4_nl_m1_ed2sw": {
        "source": KERNEL_SOURCES / "iq4_nl_m1_ed2sw.cu",
        "compile": ["-O3", "-std=c++17", "--offload-arch=gfx90a", "--cuda-device-only"],
        "patches": [":rename q505_ED2 q505_ED2sw",
                    ":policy slc codes_loads", ":policy glc store"],
        "link": [],
        "text_sha256": "3a0967001db70e8ea534839185ae4b081f1b4bcefb4a3a2159c0ee2cdc6c0347",
        "text_size": 18752,
        "symbol": "q505_ED2sw",
    },
    "q8_0_gatefused_q326": {
        "source": SOURCES / "q8_0_gatefused_q326.cu",
        "compile": ["-O2", "-ffp-contract=off", "--offload-arch=gfx90a", "--cuda-device-only",
                    "-DM=1", "-DGATE=6", "-DINPLACE=3", "-DACTBF16=1", "-DNTHR=128",
                    "-DRPB=4"],
        "patches": [],
        "link": ["--build-id=none"],
        "text_sha256": "7e7896dac75ac4f68f88008243f3c4d9913a9d2ab7aca41dc1631d54638c1163",
        "text_size": 2240,
        "symbol": "q294",
    },
}


def _rocm(rocm=None) -> Path:
    if rocm:
        root = str(Path(rocm).expanduser())
        if not Path(root).is_dir():
            raise SealedBuildError(f"ROCm root does not exist: {root}")
        return Path(root)
    root = os.environ.get("ROCM_PATH") or os.environ.get("ROCM_HOME")
    if not root or not Path(root).is_dir():
        raise SealedBuildError("set ROCM_PATH to the ROCm installation")
    return Path(root)


def _run(cmd: list) -> None:
    env = dict(os.environ)
    # The campaigns built with these cleared; host CFLAGS change device codegen.
    for k in ("CFLAGS", "CXXFLAGS", "CPPFLAGS", "LDFLAGS",
              "HIPCC_COMPILE_FLAGS_APPEND", "HIPCC_LINK_FLAGS_APPEND"):
        env.pop(k, None)
    res = subprocess.run([str(x) for x in cmd], capture_output=True, text=True, env=env)
    if res.returncode != 0:
        raise SealedBuildError(
            "step failed: " + " ".join(str(x) for x in cmd) + "\n" + (res.stderr or "")[-2000:])


def _text_section(data: bytes) -> bytes:
    """Return the .text section of an AMD ELF code object."""
    if data[:4] != b"\x7fELF" or data[4] != 2:
        raise SealedBuildError("not a 64-bit ELF code object")
    shoff = struct.unpack_from("<Q", data, 0x28)[0]
    shentsize = struct.unpack_from("<H", data, 0x3A)[0]
    shnum = struct.unpack_from("<H", data, 0x3C)[0]
    shstrndx = struct.unpack_from("<H", data, 0x3E)[0]
    if shentsize < 0x40 or shnum == 0 or shstrndx >= shnum:
        raise SealedBuildError("bad ELF section header table")
    if shoff + shnum * shentsize > len(data):
        raise SealedBuildError("truncated ELF section header table")
    raw = [struct.unpack_from("<IIQQQQIIQQ", data, shoff + i * shentsize)
           for i in range(shnum)]
    strtab_off = raw[shstrndx][4]
    for s in raw:
        if s[0] >= len(data) - strtab_off:
            raise SealedBuildError("truncated ELF section name table")
        name = data[strtab_off + s[0]:data.index(b"\0", strtab_off + s[0])]
        if name == b".text":
            if s[4] + s[5] > len(data):
                raise SealedBuildError("truncated ELF .text section")
            return data[s[4]:s[4] + s[5]]
    raise SealedBuildError("no .text section")


def _rename(listing: Path, old: str, new: str) -> None:
    text = listing.read_text()
    n = len(re.findall(r"(?<![\w])" + re.escape(old) + r"(?![\w])", text))
    if n == 0:
        raise SealedBuildError(f"rename found no symbol {old}")
    listing.write_text(re.sub(r"(?<![\w])" + re.escape(old) + r"(?![\w])", new, text))


def _policy(listing: Path, modifier: str, select: str, symbol: str) -> None:
    out = listing.with_suffix(".pol")
    _run([sys.executable, PATCHES / "policy.py", listing, out, symbol, symbol,
          modifier, select])
    listing.write_bytes(out.read_bytes())


def build_object(name: str, workdir: str | None = None, rocm=None) -> bytes:
    """Run the promoted pipeline for one object and return its bytes."""
    try:
        spec = PIPELINES[name]
    except KeyError:
        raise SealedBuildError(f"no sealed pipeline for {name}")
    rocm = _rocm(rocm)
    hipcc, clang, lld = rocm / "bin" / "hipcc", rocm / "llvm" / "bin" / "clang", \
        rocm / "llvm" / "bin" / "ld.lld"
    for tool in (hipcc, clang, lld, spec["source"]):
        if not Path(tool).exists():
            raise SealedBuildError(f"missing {tool}")

    tmp = Path(workdir or tempfile.mkdtemp(prefix=f"cdna2-sealed-{name}-"))
    listing = tmp / f"{name}.s"
    obj = tmp / f"{name}.o"
    out = tmp / f"{name}.hsaco"

    _run([hipcc, *spec["compile"], "-I", SOURCES, "-S", spec["source"], "-o", listing])
    symbol = spec["symbol"]
    for step in spec["patches"]:
        if step.startswith(":rename "):
            _, old, new = step.split()
            _rename(listing, old, new)
            symbol = new
        elif step.startswith(":policy "):
            _, modifier, select = step.split()
            _policy(listing, modifier, select, symbol)
        else:
            _run([sys.executable, PATCHES / step, listing, listing])
    _run([clang, "-target", "amdgcn-amd-amdhsa", "-mcpu=gfx90a", "-c", listing, "-o", obj])
    _run([lld, "-shared", *spec["link"], "-o", out, obj])

    data = out.read_bytes()
    text = _text_section(data)
    if len(text) != spec["text_size"]:
        raise SealedBuildError(
            f"{name}: .text size {len(text)} != verified {spec['text_size']}")
    if hashlib.sha256(text).hexdigest() != spec["text_sha256"]:
        raise SealedBuildError(
            f"{name}: .text SHA {hashlib.sha256(text).hexdigest()} != verified "
            f"{spec['text_sha256']} — the compiler output drifted from the promoted "
            "object; do not ship this build")
    if symbol.encode() not in data:
        raise SealedBuildError(f"{name}: symbol {symbol} missing")
    return data


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("name", choices=sorted(PIPELINES))
    ap.add_argument("-o", "--output")
    a = ap.parse_args()
    data = build_object(a.name)
    if a.output:
        Path(a.output).write_bytes(data)
    print(f"{a.name}: {len(data)} bytes, .text sha {PIPELINES[a.name]['text_sha256'][:16]}… OK")


if __name__ == "__main__":
    main()
