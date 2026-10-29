# SPDX-License-Identifier: Apache-2.0
"""Build the independently accepted gfx90a object, isolated from extension flags."""

import hashlib
import os
import struct
import subprocess
from pathlib import Path

SOURCE_SHA = "ea94378c41a297f3bf298622a2d27a2df657b633fe76650dfa7d23b39ae0f97c"
TEXT_SHA = "d4d809f62817108de7978cac77a92c2afbe5555680707b166895d530129b6032"
SYMBOL_SHA = "138b33a079e4dfca09f1e02eff035b68290cf8cbf808b6b9b6f7cf6cd46b303c"


def verify_object(data: bytes) -> None:
    """Reject codegen drift rather than transfer verification by source similarity."""
    if len(data) < 64 or data[:6] != b"\x7fELF\x02\x01":
        raise RuntimeError("IQ4_NL requires an ELF64 little-endian code object")
    header = struct.unpack_from("<16sHHIQQQIHHHHHH", data)
    offset, entry_size, count, names_index = (
        header[6], header[11], header[12], header[13]
    )
    if (header[2] != 224 or entry_size != 64 or not count or
            names_index >= count or offset > len(data) or
            count > (len(data) - offset) // entry_size):
        raise RuntimeError("IQ4_NL invalid AMDGPU ELF section table")
    sections = [struct.unpack_from("<IIQQQQIIQQ", data, offset + i * entry_size)
                for i in range(count)]

    def contents(section):
        start, length = section[4:6]
        if start + length > len(data):
            raise RuntimeError("IQ4_NL invalid ELF section extent")
        return data[start:start + length]

    names = contents(sections[names_index])
    found_text = found_symbol = False
    required_sections = {
        b".note": "e84d397b5ccfaf7727b10eb06bb85a8b5a899ad8124956c63ce8e72a8c998a29",
        b".rodata": "699b75e6c24e0b6a59565c25d83799dab8f916b563752359322a9af19baa8767",
    }
    matched_sections = set()
    for section in sections:
        if section[0] >= len(names):
            raise RuntimeError("IQ4_NL invalid ELF section name")
        name = names[section[0]:].split(b"\0", 1)[0]
        if name in required_sections and (
            hashlib.sha256(contents(section)).hexdigest() == required_sections[name]
        ):
            matched_sections.add(name)
        if name == b".text":
            found_text = hashlib.sha256(contents(section)).hexdigest() == TEXT_SHA
        if section[1] == 2:
            if section[6] >= count or section[9] != 24:
                raise RuntimeError("IQ4_NL invalid ELF symbol table")
            strings = contents(sections[section[6]])
            table = contents(section)
            if len(table) % 24:
                raise RuntimeError("IQ4_NL truncated ELF symbol table")
            for at in range(0, len(table), 24):
                n, _, _, index, value, size = struct.unpack_from("<IBBHQQ", table, at)
                if n >= len(strings):
                    raise RuntimeError("IQ4_NL invalid ELF symbol name")
                if strings[n:].split(b"\0", 1)[0] == b"c195_iq4nl_m1_w2":
                    if index >= count:
                        raise RuntimeError("IQ4_NL invalid ELF symbol section")
                    target = sections[index]
                    start = value - target[3]
                    payload = contents(target)
                    if start < 0 or start > len(payload) or size > len(payload) - start:
                        raise RuntimeError("IQ4_NL invalid ELF symbol extent")
                    body = payload[start:start + size]
                    found_symbol = (size == 17848 and
                                    hashlib.sha256(body).hexdigest() == SYMBOL_SHA)
    if not found_text or not found_symbol or matched_sections != set(required_sections):
        raise RuntimeError(
            "IQ4_NL executed body changed: FULL quant verification required"
        )


def build_object(directory: Path) -> Path:
    directory.mkdir(parents=True, exist_ok=True)
    source = Path(__file__).parent / "vllm_gguf_plugin/csrc/gguf/iq4_nl_m1.cu"
    if hashlib.sha256(source.read_bytes()).hexdigest() != SOURCE_SHA:
        raise RuntimeError(
            "IQ4_NL accepted source changed: FULL quant verification required"
        )
    rocm = Path(os.environ.get("ROCM_PATH", "/opt/rocm"))
    assembly, obj, code = [directory / f"iq4_nl_m1.{s}" for s in ("s", "o", "hsaco")]
    commands = [
        [str(rocm / "bin/hipcc"), "-O3", "-ffp-contract=off", "-std=c++17",
         "--offload-arch=gfx90a", "--cuda-device-only", "-S", str(source),
         "-o", str(assembly)],
        [str(rocm / "llvm/bin/clang"), "-target", "amdgcn-amd-amdhsa",
         "-mcpu=gfx90a", "-c", str(assembly), "-o", str(obj)],
        [str(rocm / "llvm/bin/ld.lld"), "-shared", str(obj), "-o", str(code)],
    ]
    # Ambient HIP/C++ flags must not reinterpret the accepted device arithmetic.
    env = os.environ.copy()
    for key in ("HIPCC_COMPILE_FLAGS_APPEND", "HIPCC_LINK_FLAGS_APPEND",
                "CFLAGS", "CXXFLAGS", "CPPFLAGS", "LDFLAGS"):
        env.pop(key, None)
    for command in commands:
        print("IQ4_NL strict build:", " ".join(command), flush=True)
        subprocess.run(command, env=env, check=True, timeout=120)
    data = code.read_bytes()
    verify_object(data)
    (directory / "iq4nl_object.h").write_text(
        "// Generated from the strictly built, body-checked code object.\n"
        "alignas(16) static const unsigned char iq4nl_object[] = {\n" +
        ",".join(str(byte) for byte in data) + "\n};\n")
    print("IQ4_NL packaged HSACO SHA256:", hashlib.sha256(data).hexdigest(), flush=True)
    return directory
