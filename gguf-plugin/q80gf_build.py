# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Build the promoted Q8_0 gate-fused shared-expert object, isolated from ambient flags.

The packaged device object is the promoted, independently verified code object
``R725`` / arm ``R1`` of work item 527.  This module rebuilds it from the
assembly that the promoted artifact was produced from, and refuses to package
anything that is not byte-identical to the verified object.  Verification is
never transferred by source similarity: the only accepted outcome is the pinned
SHA-256 of the promoted code object.

Promoted arm defines (recorded for the rebuild path; the assembly shipped here
is the promoted arm's output, so the defines are not re-applied at build time):

    -DM=1 -DGATE=6 -DINPLACE=3 -DACTBF16=1 -DNTHR=128 -DRPB=4

The device build that produced that assembly also required ``-ffp-contract=off``.
Without it the epilogue contracts ``v_cvt_f32_f16_e32`` + multiply + add into one
``v_fma_mix_f32``, drops one ``v_cvt_f32_f16_e32``, and rewrites the ``s_waitcnt``
ladder at the epilogue drain. Q333 reproduced this on the promoted source:

    hipcc -x hip --offload-arch=gfx90a -O3 -DM=1 -DGATE=6 -DINPLACE=3 \
        -DACTBF16=1 -DNTHR=128 -DRPB=4 -ffp-contract=off -S -o rebuilt.s \
        kernels/q8_0-bf16x4-q326-gatefused.cu

At those defines the ``q294`` entry-to-``s_endpgm`` body of the rebuild is
byte-identical to the shipped assembly (SHA-256 of that region
74c41b6020f1bd5b0563f695f1272cb8ebdf0985ba099fee7b118ca12532dd66 for both, 210
lines). The same command without ``-ffp-contract=off`` gives a 209-line body,
SHA-256 b1083f9abdcfae9e8c360f6c1a61571b8d3f9decdf62bd433b2e3c92d4556b4b, with
one ``v_fma_mix_f32``, one fewer ``v_cvt_f32_f16_e32``, and an extra
``s_waitcnt vmcnt(1)`` before the ``v_cvt_f32_f16_e32`` at the epilogue drain.
``-O2`` with ``-ffp-contract=off`` reproduces the shipped body region too, so the
flag, not the optimisation level, is the term that matters.

``GATE=6`` is the hoisted sigmoid with ``v_rcp_f32``, evaluated once in the
wavefront-0 consumer block and applied inside the fp32 accumulator, so the
shared-expert output is written once with a single bf16 rounding.
"""

import hashlib
import importlib.util
import os
import struct
import subprocess
import sys
from pathlib import Path

ASSEMBLY_NAME = "q8_0_gatefused_q326.s"
ASSEMBLY_SHA = "9e66a949d94f57e73baf95156f662b3f120a261ad7945096074385b0614a7f2a"
OBJECT_SHA = "34b0167154deadf4a20bdef8d479ba7634e68c76fab095c68c75dc13754e9f2b"
FUNCTION_NAME = b"q294"
DESCRIPTOR_NAME = b"q294.kd"
# Kernarg layout of the promoted body, in declaration order:
#   const u8* W, const u16* XF, u16* out, int rows, const float* GATEP
# The value is checked against the promoted assembly directive below, so the
# host marshalling in csrc/q80gf_host.cpp and the promoted object cannot drift
# apart without the build refusing to package.
KERNARG_SIZE = 40
KERNARG_SIZE_DIRECTIVE = ".amdhsa_kernarg_size"
EXPECTED_IDENT = b"\x7fELF\x02\x01\x01\x40\x04\x00\x00\x00\x00\x00\x00\x00"


def _check_kernarg_size(assembly_text: str) -> None:
    """Refuse an assembly whose kernarg region is not the pinned 40 bytes."""
    recorded = [
        int(line.split()[-1])
        for line in assembly_text.splitlines()
        if line.strip().startswith(KERNARG_SIZE_DIRECTIVE)
    ]
    if recorded != [KERNARG_SIZE]:
        raise RuntimeError(
            "Q8_0 gate fusion promoted assembly kernarg size is "
            f"{recorded}, expected exactly [{KERNARG_SIZE}]"
        )


def _bounded(data: bytes, start: int, length: int, label: str) -> bytes:
    if start < 0 or length < 0 or start > len(data) or length > len(data) - start:
        raise RuntimeError(f"Q8_0 gate fusion invalid {label} extent")
    return data[start : start + length]


def _symbols(data: bytes) -> dict[bytes, tuple[int, int, int, int, int]]:
    """Return every symbol of one AMDGPU code object, keyed by name."""
    if len(data) < 64:
        raise RuntimeError("Q8_0 gate fusion requires an ELF64 code object")
    header = struct.unpack_from("<16sHHIQQQIHHHHHH", data)
    if header[0] != EXPECTED_IDENT:
        raise RuntimeError("Q8_0 gate fusion requires AMDGPU ELF64 ABI version 4")
    section_offset, section_size, section_count, names_index = (
        header[6],
        header[11],
        header[12],
        header[13],
    )
    if (
        section_size != 64
        or not section_count
        or names_index >= section_count
        or section_offset > len(data)
        or section_count > (len(data) - section_offset) // section_size
    ):
        raise RuntimeError("Q8_0 gate fusion invalid ELF section table")
    sections = tuple(
        struct.unpack_from("<IIQQQQIIQQ", data, section_offset + i * section_size)
        for i in range(section_count)
    )
    names_section = sections[names_index]
    names = _bounded(data, names_section[4], names_section[5], "section-name table")

    def name_of(section) -> bytes:
        start = section[0]
        if start >= len(names):
            raise RuntimeError("Q8_0 gate fusion invalid ELF section name")
        end = names.find(b"\0", start)
        if end < 0:
            raise RuntimeError("Q8_0 gate fusion unterminated ELF section name")
        return names[start:end]

    records: dict[bytes, tuple[int, int, int, int, int]] = {}
    for section in sections:
        if name_of(section) not in {b".dynsym", b".symtab"}:
            continue
        strings_section = sections[section[6]]
        strings = _bounded(
            data, strings_section[4], strings_section[5], "symbol string table"
        )
        table = _bounded(data, section[4], section[5], "symbol table")
        if len(table) % 24:
            raise RuntimeError("Q8_0 gate fusion truncated ELF symbol table")
        for at in range(0, len(table), 24):
            name_offset, info, other, index, value, size = struct.unpack_from(
                "<IBBHQQ", table, at
            )
            if name_offset >= len(strings):
                raise RuntimeError("Q8_0 gate fusion invalid ELF symbol name")
            end = strings.find(b"\0", name_offset)
            if end < 0:
                raise RuntimeError("Q8_0 gate fusion unterminated ELF symbol name")
            records[strings[name_offset:end]] = (info, other, index, value, size)
    for required in (FUNCTION_NAME, DESCRIPTOR_NAME):
        if required not in records:
            raise RuntimeError(f"Q8_0 gate fusion missing {required.decode()} symbol")
    if records[FUNCTION_NAME][0] != 0x12:
        raise RuntimeError("Q8_0 gate fusion function symbol is not a kernel")
    if records[DESCRIPTOR_NAME][0] != 0x11:
        raise RuntimeError("Q8_0 gate fusion kernel descriptor symbol changed")
    return records


def _load_iq4nl_build():
    """Load the sibling build helper that owns the shared ROCm-root resolver."""
    module = sys.modules.get("iq4nl_build")
    if module is not None and hasattr(module, "resolve_rocm_root"):
        return module
    path = Path(__file__).with_name("iq4nl_build.py")
    spec = importlib.util.spec_from_file_location("iq4nl_build", path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"cannot load iq4nl_build build helper from {path}")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    try:
        spec.loader.exec_module(module)
    except BaseException:
        sys.modules.pop(spec.name, None)
        raise
    return module


def resolve_rocm_root(torch_rocm_home=None) -> Path:
    """Use one ROCm root for the extension and the strict device build.

    The resolver lives in ``iq4nl_build`` so both strict device builds in this
    plugin share one definition; ``setup.py`` already resolves the root through
    it before it calls ``build_object``.
    """
    return _load_iq4nl_build().resolve_rocm_root(torch_rocm_home)


def build_object(directory: Path, rocm_root=None) -> Path:
    """Rebuild the promoted object and emit the header that embeds it."""
    directory.mkdir(parents=True, exist_ok=True)
    assembly = Path(__file__).parent / "vllm_gguf_plugin/csrc/gguf" / ASSEMBLY_NAME
    if hashlib.sha256(assembly.read_bytes()).hexdigest() != ASSEMBLY_SHA:
        raise RuntimeError(
            "Q8_0 gate fusion promoted assembly changed: FULL quant verification "
            "required"
        )
    _check_kernarg_size(assembly.read_text())
    rocm = resolve_rocm_root(rocm_root)
    clang = rocm / "llvm/bin/clang"
    lld = rocm / "llvm/bin/ld.lld"
    for tool in (clang, lld):
        if not tool.is_file() or not os.access(tool, os.X_OK):
            raise RuntimeError(f"Q8_0 gate fusion lacks required tool: {tool}")
    obj = directory / "q8_0_gatefused_q326.o"
    code = directory / "q8_0_gatefused_q326.hsaco"
    env = os.environ.copy()
    # Ambient HIP/C++ flags must not reinterpret the accepted device build.
    for key in (
        "HIPCC_COMPILE_FLAGS_APPEND",
        "HIPCC_LINK_FLAGS_APPEND",
        "CFLAGS",
        "CXXFLAGS",
        "CPPFLAGS",
        "LDFLAGS",
    ):
        env.pop(key, None)
    for command in (
        [
            str(clang),
            "-target",
            "amdgcn-amd-amdhsa",
            "-mcpu=gfx90a",
            "-c",
            str(assembly),
            "-o",
            str(obj),
        ],
        [str(lld), "-shared", str(obj), "-o", str(code)],
    ):
        print("Q8_0 gate fusion strict build:", " ".join(command), flush=True)
        subprocess.run(command, env=env, check=True, timeout=300)
    data = code.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if digest != OBJECT_SHA:
        raise RuntimeError(
            "Q8_0 gate fusion rebuilt object is not the promoted object: "
            f"got {digest}, expected {OBJECT_SHA}. FULL quant verification required."
        )
    symbols = _symbols(data)
    function = symbols[FUNCTION_NAME]
    if function[4] <= 0:
        raise RuntimeError("Q8_0 gate fusion function extent is empty")
    print("Q8_0 gate fusion HSACO SHA256:", digest, flush=True)
    path = directory / "q80gf_object.h"
    path.write_text(
        "// Generated from the promoted, body-verified Q8_0 gate-fused code object.\n"
        f"// SHA-256 {OBJECT_SHA}\n"
        "alignas(16) static const unsigned char q80gf_object[] = {\n"
        + ",".join(str(byte) for byte in data)
        + "\n};\n"
    )
    return directory
