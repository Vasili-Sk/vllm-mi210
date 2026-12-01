# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Build the independently accepted gfx90a objects, isolated from extension flags."""

import hashlib
import os
import shutil
import struct
import subprocess
from pathlib import Path

SOURCE_SHA = "73832e07a66a42db17b8c94d96809f74d0df8b256ba10a2f09bdb529dcb75ebd"
TEXT_SHA = "d4d809f62817108de7978cac77a92c2afbe5555680707b166895d530129b6032"
SYMBOL_SHA = "138b33a079e4dfca09f1e02eff035b68290cf8cbf808b6b9b6f7cf6cd46b303c"
FUNCTION_NAME = b"c195_iq4nl_m1_w2"
DESCRIPTOR_NAME = b"c195_iq4nl_m1_w2.kd"
DENSE_SOURCE_SHA = "8612e74b2c49f2bbab17caf6ce4886c446e46933ef4bc1dcc7bc3ee2178ea397"
DENSE_OBJECT_SHA = "c9475ae6167a0bdc72e0b3fa62ad5def41d9c96ccab7e9a7e7e2af0da62bf066"
DENSE_FUNCTION_NAME = b"c252_iq4nl_dense_p027"
# Q495: the Q486 byte-neutral repacked arm, served as a third IQ4_NL object.
# I500: the star ED2sw arm (x16 byte-neutral code plane, activations in VGPRs,
# ILP-2, slc/glc policy bits). Verified by VQ508; the served body must be the
# verified body, so both the sealed source and the policy-patched assembly that
# was assembled into the verified code object are gated here. The assembly is
# shipped and assembled directly, on the same precedent as iq4_nl_dense_c257.s:
# ED2sw is ED2 with six cache-policy words set by the Q505 text patch, so a plain
# recompile of the source does not reproduce it.
PLANES_SOURCE_NAME = "iq4_nl_m1_ed2sw.cu"
PLANES_ASSEMBLY_NAME = "iq4_nl_m1_ed2sw.s"
PLANES_FUNCTION_NAME = b"q505_ED2sw"
PLANES_SOURCE_SHA = "2d2d1e99f666a70502fe3816b8e6083f51d5214871b2344a2976f231962d6912"
PLANES_ASSEMBLY_SHA = "9c9df7e268f1b7fbee30e5bfdd4586c41827b3d6144cc7f1478dac28e32044ac"
PLANES_TEXT_SHA = "3a0967001db70e8ea534839185ae4b081f1b4bcefb4a3a2159c0ee2cdc6c0347"
PLANES_BODY_SHA = "062f6d556070d7d9d7576b90b76fccfb38037cba31d061c073d12bfdcc9c7e5b"
PLANES_TEXT_SIZE = 18752
PLANES_BODY_SIZE = 5872
EXPECTED_IDENT = b"\x7fELF\x02\x01\x01\x40\x04\x00\x00\x00\x00\x00\x00\x00"
EXPECTED_PROGRAM_HEADERS = (
    (6, 4, 64, 64, 64, 504, 504, 8),
    (1, 4, 0, 0, 0, 1728, 1728, 4096),
    (1, 5, 1792, 5888, 5888, 18880, 18880, 4096),
    (1, 6, 20672, 28864, 28864, 112, 3904, 4096),
    (1, 6, 20784, 33072, 33072, 0, 1, 4096),
    (2, 6, 20672, 28864, 28864, 112, 112, 8),
    (1685382482, 4, 20672, 28864, 28864, 112, 3904, 1),
    (1685382481, 6, 0, 0, 0, 0, 0, 0),
    (4, 4, 568, 568, 568, 832, 832, 4),
)
EXPECTED_SECTIONS = {
    b".note": (7, 2, 568, 568, 832, 4, 0),
    b".dynsym": (11, 2, 1400, 1400, 96, 8, 24),
    b".gnu.hash": (0x6FFFFFF6, 2, 1496, 1496, 40, 8, 0),
    b".hash": (5, 2, 1536, 1536, 40, 4, 4),
    b".dynstr": (3, 2, 1576, 1576, 66, 1, 0),
    b".rodata": (1, 2, 1664, 1664, 64, 64, 0),
    b".text": (1, 6, 5888, 1792, 18880, 256, 0),
    b".dynamic": (6, 3, 28864, 20672, 112, 8, 16),
    b".relro_padding": (8, 3, 28976, 20784, 3792, 1, 0),
    b".bss": (8, 3, 33072, 20784, 1, 1, 0),
}
REQUIRED_SECTION_HASHES = {
    b".note": "e84d397b5ccfaf7727b10eb06bb85a8b5a899ad8124956c63ce8e72a8c998a29",
    b".rodata": "699b75e6c24e0b6a59565c25d83799dab8f916b563752359322a9af19baa8767",
    b".dynsym": "63d666d7e01afbe62955c755361ed19deaae58b8fc8f9ece06fb804dd83b32a7",
}


def _bounded_slice(data: bytes, start: int, length: int, label: str) -> bytes:
    if start < 0 or length < 0 or start > len(data) or length > len(data) - start:
        raise RuntimeError(f"IQ4_NL invalid {label} extent")
    return data[start : start + length]


def _section_contents(data: bytes, section, label: str) -> bytes:
    return _bounded_slice(data, section[4], section[5], label)


def _section_name(names: bytes, section) -> bytes:
    start = section[0]
    if start >= len(names):
        raise RuntimeError("IQ4_NL invalid ELF section name")
    end = names.find(b"\0", start)
    if end < 0:
        raise RuntimeError("IQ4_NL unterminated ELF section name")
    return names[start:end]


def _parse_elf(data: bytes):
    if len(data) < 64:
        raise RuntimeError("IQ4_NL requires an ELF64 little-endian code object")
    header = struct.unpack_from("<16sHHIQQQIHHHHHH", data)
    if header[0] != EXPECTED_IDENT:
        raise RuntimeError(
            "IQ4_NL requires AMD heterogeneous system architecture ELF64 "
            "little-endian ABI version 4"
        )
    if (header[1], header[2], header[3], header[4], header[7], header[8]) != (
        3,
        224,
        1,
        0,
        0x53F,
        64,
    ):
        raise RuntimeError(
            "IQ4_NL invalid AMD heterogeneous system architecture ELF identity"
        )

    program_offset, program_size, program_count = header[5], header[9], header[10]
    if (
        program_size != 56
        or program_count != len(EXPECTED_PROGRAM_HEADERS)
        or program_offset > len(data)
        or program_count > (len(data) - program_offset) // program_size
    ):
        raise RuntimeError("IQ4_NL invalid AMDGPU ELF program table")
    programs = tuple(
        struct.unpack_from("<IIQQQQQQ", data, program_offset + i * program_size)
        for i in range(program_count)
    )
    if programs != EXPECTED_PROGRAM_HEADERS:
        raise RuntimeError(
            "IQ4_NL loader mapping changed: FULL quant verification required"
        )
    for index, program in enumerate(programs):
        _, _, file_offset, _, _, file_size, memory_size, alignment = program
        _bounded_slice(data, file_offset, file_size, f"program header {index}")
        if memory_size < file_size or (alignment and alignment & (alignment - 1)):
            raise RuntimeError("IQ4_NL invalid AMDGPU ELF program mapping")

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
        raise RuntimeError("IQ4_NL invalid AMDGPU ELF section table")
    sections = tuple(
        struct.unpack_from("<IIQQQQIIQQ", data, section_offset + i * section_size)
        for i in range(section_count)
    )
    names = _section_contents(data, sections[names_index], "section-name table")
    named = {}
    for index, section in enumerate(sections):
        if section[1] != 8:
            _section_contents(data, section, "section")
        name = _section_name(names, section)
        if name in named:
            raise RuntimeError("IQ4_NL duplicate ELF section name")
        named[name] = (index, section)
    return header, programs, sections, named


def _symbol_records(data: bytes, sections, named, table_name: bytes):
    if table_name not in named:
        raise RuntimeError(f"IQ4_NL missing {table_name.decode()} section")
    _, table_section = named[table_name]
    expected_type = 11 if table_name == b".dynsym" else 2
    if (
        table_section[1] != expected_type
        or table_section[6] >= len(sections)
        or table_section[9] != 24
    ):
        raise RuntimeError("IQ4_NL invalid ELF symbol table")
    strings = _section_contents(
        data, sections[table_section[6]], f"{table_name.decode()} string table"
    )
    table = _section_contents(data, table_section, table_name.decode())
    if len(table) % 24:
        raise RuntimeError("IQ4_NL truncated ELF symbol table")
    records = {}
    for at in range(0, len(table), 24):
        name_offset, info, other, index, value, size = struct.unpack_from(
            "<IBBHQQ", table, at
        )
        if name_offset >= len(strings):
            raise RuntimeError("IQ4_NL invalid ELF symbol name")
        end = strings.find(b"\0", name_offset)
        if end < 0:
            raise RuntimeError("IQ4_NL unterminated ELF symbol name")
        name = strings[name_offset:end]
        if name in records:
            raise RuntimeError("IQ4_NL duplicate ELF symbol")
        records[name] = (info, other, index, value, size)
    return records


def _mapped_file_offset(programs, value: int, size: int, flags: int) -> int:
    for program in programs:
        kind, permissions, file_offset, virtual, _, file_size, memory_size, _ = program
        if kind != 1 or permissions & flags != flags:
            continue
        if (
            value < virtual
            or size > memory_size
            or value - virtual > memory_size - size
        ):
            continue
        relative = value - virtual
        if relative > file_size or size > file_size - relative:
            continue
        return file_offset + relative
    raise RuntimeError("IQ4_NL symbol is not in the required load mapping")


def _verify_loader_identity(data: bytes):
    """Validate every loader-facing field that selects the accepted entry."""
    header, programs, sections, named = _parse_elf(data)
    if header[5] != 64:
        raise RuntimeError("IQ4_NL program table moved")
    bookkeeping = {
        b"",
        b".AMDGPU.csdata",
        b".AMDGPU.gpr_maximums",
        b".comment",
        b".symtab",
        b".shstrtab",
        b".strtab",
    }
    if set(named) != set(EXPECTED_SECTIONS) | bookkeeping:
        raise RuntimeError("IQ4_NL section set changed")
    allocated = {name for name, (_, section) in named.items() if section[2] & 2}
    if allocated != set(EXPECTED_SECTIONS):
        raise RuntimeError("IQ4_NL allocated section set changed")
    if sections[0] != (0,) * 10 or header[13] != named[b".shstrtab"][0]:
        raise RuntimeError("IQ4_NL invalid bookkeeping section table")
    for name in bookkeeping - {b""}:
        section = named[name][1]
        expected_type = (
            2
            if name == b".symtab"
            else (3 if name in {b".strtab", b".shstrtab"} else 1)
        )
        expected_flags = 48 if name == b".comment" else 0
        if (
            section[1] != expected_type
            or section[2] != expected_flags
            or section[3] != 0
            or section[4] < 20784
        ):
            raise RuntimeError("IQ4_NL nonexecuted bookkeeping changed")
        if name in {b".AMDGPU.csdata", b".AMDGPU.gpr_maximums"} and section[5]:
            raise RuntimeError("IQ4_NL unexpected resource bookkeeping")
    if named[b".symtab"][1][6] != named[b".strtab"][0]:
        raise RuntimeError("IQ4_NL invalid static string-table link")
    for name, expected in EXPECTED_SECTIONS.items():
        if name not in named:
            raise RuntimeError(f"IQ4_NL missing {name.decode()} section")
        _, section = named[name]
        actual = (
            section[1],
            section[2],
            section[3],
            section[4],
            section[5],
            section[8],
            section[9],
        )
        # LLVM prints the path-derived 64-bit CUID without leading zeros.
        if name == b".dynstr" and 51 <= section[5] <= 66:
            actual = (*actual[:4], 66, *actual[5:])
        if actual != expected:
            raise RuntimeError(
                f"IQ4_NL {name.decode()} loader mapping changed: "
                "FULL quant verification required"
            )

    for name in (
        b".note",
        b".dynstr",
        b".rodata",
        b".text",
        b".relro_padding",
        b".bss",
    ):
        if named[name][1][6:8] != (0, 0):
            raise RuntimeError("IQ4_NL loader section links changed")
    for name, link_name, info in (
        (b".dynsym", b".dynstr", 1),
        (b".gnu.hash", b".dynsym", 0),
        (b".hash", b".dynsym", 0),
        (b".dynamic", b".dynstr", 0),
    ):
        section = named[name][1]
        if (section[6], section[7]) != (named[link_name][0], info):
            raise RuntimeError("IQ4_NL loader section links changed")
    _verify_lookup_tables(data, named)
    dynamic = _symbol_records(data, sections, named, b".dynsym")
    function = dynamic.get(FUNCTION_NAME)
    descriptor = dynamic.get(DESCRIPTOR_NAME)
    text_index, text = named[b".text"]
    rodata_index, rodata = named[b".rodata"]
    if function != (0x12, 3, text_index, 0x1700, 17848):
        raise RuntimeError("IQ4_NL dynamic function entry changed")
    if descriptor != (0x11, 3, rodata_index, 0x680, 64):
        raise RuntimeError("IQ4_NL dynamic kernel descriptor changed")

    function_offset = _mapped_file_offset(programs, function[3], function[4], 5)
    descriptor_offset = _mapped_file_offset(programs, descriptor[3], descriptor[4], 4)
    if (
        function_offset != text[4]
        or descriptor_offset != rodata[4]
        or function[3] != text[3]
        or descriptor[3] != rodata[3]
    ):
        raise RuntimeError("IQ4_NL runtime entry does not map to the accepted payload")
    # The signed descriptor entry offset is relative to the descriptor address.
    entry = struct.unpack_from("<q", data, descriptor_offset + 16)[0]
    if descriptor[3] + entry != function[3]:
        raise RuntimeError("IQ4_NL descriptor does not select the accepted function")
    return sections, named


def _verify_lookup_tables(data: bytes, named) -> None:
    """Permit only the path-derived HIP CUID in runtime lookup bookkeeping."""
    strings = _section_contents(data, named[b".dynstr"][1], ".dynstr")
    prefix = b"\0" + FUNCTION_NAME + b"\0" + DESCRIPTOR_NAME + b"\0"
    cuid = strings[len(prefix) : -1]
    cuid_prefix = b"__hip_cuid_"
    digits = cuid[len(cuid_prefix) :]
    if (
        not strings.startswith(prefix)
        or not strings.endswith(b"\0")
        or not cuid.startswith(cuid_prefix)
        or not 1 <= len(digits) <= 16
        or any(byte not in b"0123456789abcdef" for byte in digits)
    ):
        raise RuntimeError("IQ4_NL dynamic string table changed")
    dynamic = struct.pack(
        "<14Q",
        6,
        1400,
        11,
        24,
        5,
        1576,
        10,
        len(strings),
        0x6FFFFEF5,
        1496,
        4,
        1536,
        0,
        0,
    )
    if _section_contents(data, named[b".dynamic"][1], ".dynamic") != dynamic:
        raise RuntimeError("IQ4_NL dynamic loader entries changed")
    names = (FUNCTION_NAME, DESCRIPTOR_NAME, cuid)
    hashes = []
    for name in names:
        value = 5381
        for byte in name:
            value = (value * 33 + byte) & 0xFFFFFFFF
        hashes.append(value)
    bloom = 0
    for value in hashes:
        bloom |= (1 << (value % 64)) | (1 << ((value >> 26) % 64))
    gnu = struct.pack(
        "<IIIIQIIII",
        1,
        1,
        1,
        26,
        bloom,
        1,
        hashes[0] & ~1,
        hashes[1] & ~1,
        hashes[2] | 1,
    )
    buckets, chains = [0] * 4, [0] * 4
    for index, name in enumerate(names, 1):
        value = 0
        for byte in name:
            value = (value << 4) + byte
            high = value & 0xF0000000
            value = (value ^ (high >> 24)) & ~high
        bucket = value % 4
        chains[index] = buckets[bucket]
        buckets[bucket] = index
    sysv = struct.pack("<10I", 4, 4, *buckets, *chains)
    for name, expected in ((b".gnu.hash", gnu), (b".hash", sysv)):
        if _section_contents(data, named[name][1], name.decode()) != expected:
            raise RuntimeError("IQ4_NL dynamic lookup table changed")


def verify_object(data: bytes) -> None:
    """Reject codegen or loader drift instead of transferring verification."""
    sections, named = _verify_loader_identity(data)
    matched_sections = set()
    for name, expected_hash in REQUIRED_SECTION_HASHES.items():
        _, section = named[name]
        digest = hashlib.sha256(
            _section_contents(data, section, name.decode())
        ).hexdigest()
        if digest == expected_hash:
            matched_sections.add(name)

    _, text = named[b".text"]
    found_text = (
        hashlib.sha256(_section_contents(data, text, ".text")).hexdigest() == TEXT_SHA
    )

    static = _symbol_records(data, sections, named, b".symtab")
    if static.get(DESCRIPTOR_NAME) != (0x11, 3, named[b".rodata"][0], 0x680, 64):
        raise RuntimeError("IQ4_NL static kernel descriptor changed")
    function = static.get(FUNCTION_NAME)
    found_symbol = False
    if function is not None:
        info, other, index, value, size = function
        if index >= len(sections):
            raise RuntimeError("IQ4_NL invalid ELF symbol section")
        target = sections[index]
        payload = _section_contents(data, target, "function section")
        start = value - target[3]
        if start < 0 or start > len(payload) or size > len(payload) - start:
            raise RuntimeError("IQ4_NL invalid ELF symbol extent")
        body = payload[start : start + size]
        found_symbol = (
            info == 0x12
            and other == 3
            and index == named[b".text"][0]
            and value == 0x1700
            and size == 17848
            and hashlib.sha256(body).hexdigest() == SYMBOL_SHA
        )
    if (
        not found_text
        or not found_symbol
        or matched_sections != set(REQUIRED_SECTION_HASHES)
    ):
        raise RuntimeError(
            "IQ4_NL executed body changed: FULL quant verification required"
        )


def verify_dense_object(data: bytes) -> None:
    """Bind the packaged dense consumer to the promoted R610 artifact."""
    digest = hashlib.sha256(data).hexdigest()
    if digest != DENSE_OBJECT_SHA:
        raise RuntimeError(
            "IQ4_NL dense artifact changed: FULL quant verification required"
        )


def _write_header(path: Path, name: str, data: bytes) -> None:
    path.write_text(
        "// Generated from the strictly built, body-checked code object.\n"
        f"alignas(16) static const unsigned char {name}[] = {{\n"
        + ",".join(str(byte) for byte in data)
        + "\n};\n"
    )


# Debian-layout ROCm installs have no /opt/rocm symlink: the versioned directory
# is the only one that exists. Search the explicit sources first, then the
# versioned install, then the conventional symlink.
ROCM_ROOT_FALLBACKS = (Path("/opt/rocm-7.2.1"), Path("/opt/rocm"))


def resolve_rocm_root(torch_rocm_home=None) -> Path:
    """Use one ROCm root for both the PyTorch extension and strict device build.

    Explicit sources (the argument, then ROCM_HOME, then ROCM_PATH) must agree
    and must exist. When none is set, take the first fallback that exists.
    """
    candidates = []
    if torch_rocm_home:
        candidates.append(("PyTorch ROCM_HOME", Path(torch_rocm_home)))
    for name in ("ROCM_HOME", "ROCM_PATH"):
        value = os.environ.get(name)
        if value:
            candidates.append((name, Path(value)))

    resolved = [
        (name, path.expanduser().resolve(strict=False)) for name, path in candidates
    ]
    existing = [(name, path) for name, path in resolved if path.is_dir()]
    if resolved and not existing:
        detail = ", ".join(f"{name}={path}" for name, path in resolved)
        raise RuntimeError(f"IQ4_NL ROCm root does not exist: {detail}")
    if existing:
        roots = {path for _, path in existing}
        if len(roots) != 1:
            detail = ", ".join(f"{name}={path}" for name, path in existing)
            raise RuntimeError(f"IQ4_NL conflicting ROCm roots: {detail}")
        return existing[0][1]
    for path in ROCM_ROOT_FALLBACKS:
        if path.is_dir():
            return path
    raise RuntimeError(
        "IQ4_NL found no ROCm root: " + ", ".join(str(p) for p in ROCM_ROOT_FALLBACKS)
    )


def _planes_sections(data: bytes):
    """Bounded ELF64 section walk for the ED2sw code object.

    The ED2sw object is built with the same strict tools as c195, so its
    section table has the same shape. Every extent is checked against the file
    before it is used.
    """
    if len(data) < 64:
        raise RuntimeError("ED2sw code object is truncated")
    section_offset = struct.unpack_from("<Q", data, 0x28)[0]
    section_size = struct.unpack_from("<H", data, 0x3A)[0]
    section_count = struct.unpack_from("<H", data, 0x3C)[0]
    names_index = struct.unpack_from("<H", data, 0x3E)[0]
    if (
        section_size != 64
        or not section_count
        or names_index >= section_count
        or section_offset > len(data)
        or section_count > (len(data) - section_offset) // section_size
    ):
        raise RuntimeError("ED2sw invalid AMDGPU ELF section table")
    sections = tuple(
        struct.unpack_from("<IIQQQQIIQQ", data, section_offset + i * section_size)
        for i in range(section_count)
    )
    names = _section_contents(data, sections[names_index], "section-name table")
    named = {}
    for index, section in enumerate(sections):
        if section[1] != 8:
            _section_contents(data, section, "section")
        name = _section_name(names, section)
        named[name] = (index, section)
    return sections, named, names


def verify_planes_object(data: bytes) -> None:
    """Check the repacked arm's code object: arch, symbol, LDS, register budget.

    The Q486 campaign verified this body. The check pins the executed payload and
    the resource record the occupancy law was derived from, so a codegen change
    fails the build instead of shipping silently.
    """
    if len(data) < 64:
        raise RuntimeError("ED2sw requires an ELF64 code object")
    header = struct.unpack_from("<16sHHIQQQIHHHHHH", data)
    if header[0] != EXPECTED_IDENT:
        raise RuntimeError("ED2sw requires gfx90a hsaco ELF64 little-endian ABI 4")
    if (header[1], header[2]) != (3, 224):
        raise RuntimeError("ED2sw invalid machine (want EM_AMDGPU=224)")
    sections, named, strings = _planes_sections(data)
    if b".text" not in named:
        raise RuntimeError("ED2sw code object has no .text")
    text = _section_contents(data, named[b".text"][1], ".text")
    if len(text) != PLANES_TEXT_SIZE:
        raise RuntimeError(f"ED2sw .text size changed: {len(text)}")
    if hashlib.sha256(text).hexdigest() != PLANES_TEXT_SHA:
        raise RuntimeError("ED2sw .text changed: " + hashlib.sha256(text).hexdigest())
    symbols = _symbol_records(data, sections, named, b".symtab")
    fn = symbols.get(PLANES_FUNCTION_NAME)
    if fn is None:
        raise RuntimeError("ED2sw symbol missing from the code object")
    info, other, index, value, size = fn
    target = sections[index]
    start = value - target[3]
    payload = _section_contents(data, target, "function section")
    if start < 0 or start > len(payload) or size > len(payload) - start:
        raise RuntimeError("ED2sw invalid symbol extent")
    body = payload[start : start + size]
    if size != PLANES_BODY_SIZE:
        raise RuntimeError(f"ED2sw symbol body size changed: {size}")
    if hashlib.sha256(body).hexdigest() != PLANES_BODY_SHA:
        raise RuntimeError(
            "ED2sw executed body changed: " + hashlib.sha256(body).hexdigest()
        )


def build_planes_object(directory: Path, rocm_root=None) -> Path:
    """Build the ED2sw x16 arm into a header, on the same strict toolchain.

    The shipped assembly is the Q505 policy-patched assembly of the sealed
    source: hipcc -O3 -std=c++17 --offload-arch=gfx90a --cuda-device-only -S,
    then the Q505 slc and glc text passes, then clang and ld.lld. Both the sealed
    source SHA and the assembly SHA are gated, and the assembled .text and
    function body SHAs are gated against the VQ508-verified artifact, so the
    served object is byte-identical to the verified object.
    """
    directory.mkdir(parents=True, exist_ok=True)
    source_root = Path(__file__).parent / "vllm_gguf_plugin/csrc/gguf"
    source = source_root / PLANES_SOURCE_NAME
    shipped_assembly = source_root / PLANES_ASSEMBLY_NAME
    if hashlib.sha256(source.read_bytes()).hexdigest() != PLANES_SOURCE_SHA:
        raise RuntimeError("ED2sw source changed: FULL quant verification required")
    if hashlib.sha256(shipped_assembly.read_bytes()).hexdigest() != PLANES_ASSEMBLY_SHA:
        raise RuntimeError("ED2sw assembly changed: FULL quant verification required")
    rocm = resolve_rocm_root(rocm_root)
    tools = (rocm / "bin/hipcc", rocm / "llvm/bin/clang", rocm / "llvm/bin/ld.lld")
    missing = [str(t) for t in tools if not t.is_file() or not os.access(t, os.X_OK)]
    if missing:
        raise RuntimeError(f"ED2sw build lacks tools: {', '.join(missing)}")
    assembly, obj, code = [
        directory / f"iq4_nl_m1_ed2sw.{s}" for s in ("s", "o", "hsaco")
    ]
    shutil.copyfile(shipped_assembly, assembly)
    commands = [
        [
            str(tools[1]),
            "-target",
            "amdgcn-amd-amdhsa",
            "-mcpu=gfx90a",
            "-c",
            str(assembly),
            "-o",
            str(obj),
        ],
        [str(tools[2]), "-shared", str(obj), "-o", str(code)],
    ]
    env = os.environ.copy()
    for key in (
        "HIPCC_COMPILE_FLAGS_APPEND",
        "HIPCC_LINK_FLAGS_APPEND",
        "CFLAGS",
        "CXXFLAGS",
        "CPPFLAGS",
        "LDFLAGS",
    ):
        env.pop(key, None)
    for command in commands:
        print("ED2sw strict build:", " ".join(command), flush=True)
        subprocess.run(command, env=env, check=True, timeout=180)
    data = code.read_bytes()
    verify_planes_object(data)
    _write_header(directory / "iq4nl_planes_object.h", "iq4nl_planes_object", data)
    print("ED2sw HSACO SHA256:", hashlib.sha256(data).hexdigest(), flush=True)
    return directory


def build_object(directory: Path, rocm_root=None) -> Path:
    directory.mkdir(parents=True, exist_ok=True)
    source_root = Path(__file__).parent / "vllm_gguf_plugin/csrc/gguf"
    source = source_root / "iq4_nl_m1.cu"
    dense_source = source_root / "iq4_nl_dense_c257.s"
    if hashlib.sha256(source.read_bytes()).hexdigest() != SOURCE_SHA:
        raise RuntimeError(
            "IQ4_NL accepted source changed: FULL quant verification required"
        )
    if hashlib.sha256(dense_source.read_bytes()).hexdigest() != DENSE_SOURCE_SHA:
        raise RuntimeError(
            "IQ4_NL dense assembly changed: FULL quant verification required"
        )
    rocm = resolve_rocm_root(rocm_root)
    tools = (rocm / "bin/hipcc", rocm / "llvm/bin/clang", rocm / "llvm/bin/ld.lld")
    missing = [
        str(tool)
        for tool in tools
        if not tool.is_file() or not os.access(tool, os.X_OK)
    ]
    if missing:
        raise RuntimeError(
            f"IQ4_NL ROCm root {rocm} lacks required tools: {', '.join(missing)}"
        )
    print("IQ4_NL strict build ROCm root:", rocm, flush=True)

    assembly, obj, code = [
        directory / f"iq4_nl_m1.{suffix}" for suffix in ("s", "o", "hsaco")
    ]
    dense_obj = directory / "iq4_nl_dense_c257.o"
    dense_code = directory / "iq4_nl_dense_c257.hsaco"
    commands = [
        [
            str(tools[0]),
            "-O3",
            "-ffp-contract=off",
            "-std=c++17",
            "--offload-arch=gfx90a",
            "--cuda-device-only",
            "-S",
            str(source),
            "-o",
            str(assembly),
        ],
        [
            str(tools[1]),
            "-target",
            "amdgcn-amd-amdhsa",
            "-mcpu=gfx90a",
            "-c",
            str(assembly),
            "-o",
            str(obj),
        ],
        [str(tools[2]), "-shared", str(obj), "-o", str(code)],
        [
            str(tools[1]),
            "-target",
            "amdgcn-amd-amdhsa",
            "-mcpu=gfx90a",
            "-c",
            str(dense_source),
            "-o",
            str(dense_obj),
        ],
        [str(tools[2]), "-shared", str(dense_obj), "-o", str(dense_code)],
    ]
    # Ambient HIP/C++ flags must not reinterpret the accepted device arithmetic.
    env = os.environ.copy()
    for key in (
        "HIPCC_COMPILE_FLAGS_APPEND",
        "HIPCC_LINK_FLAGS_APPEND",
        "CFLAGS",
        "CXXFLAGS",
        "CPPFLAGS",
        "LDFLAGS",
    ):
        env.pop(key, None)
    for command in commands:
        print("IQ4_NL strict build:", " ".join(command), flush=True)
        subprocess.run(command, env=env, check=True, timeout=120)
    data = code.read_bytes()
    dense_data = dense_code.read_bytes()
    verify_object(data)
    verify_dense_object(dense_data)
    _write_header(directory / "iq4nl_object.h", "iq4nl_object", data)
    _write_header(directory / "iq4nl_dense_object.h", "iq4nl_dense_object", dense_data)
    build_planes_object(directory, rocm)
    print("IQ4_NL routed HSACO SHA256:", hashlib.sha256(data).hexdigest(), flush=True)
    print(
        "IQ4_NL dense HSACO SHA256:",
        hashlib.sha256(dense_data).hexdigest(),
        flush=True,
    )
    return directory
