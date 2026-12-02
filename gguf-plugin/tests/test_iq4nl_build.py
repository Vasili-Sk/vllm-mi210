# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Check automatic ROCm packaging and loader identity without a GPU runtime."""

import importlib.util
import os
import runpy
import struct
import sys
from pathlib import Path
from types import SimpleNamespace

import pytest

ROOT = Path(__file__).parents[1]
spec = importlib.util.spec_from_file_location("iq4nl_build", ROOT / "iq4nl_build.py")
build = importlib.util.module_from_spec(spec)
spec.loader.exec_module(build)


@pytest.fixture
def clean_roots(monkeypatch):
    for name in ("ROCM_HOME", "ROCM_PATH"):
        monkeypatch.delenv(name, raising=False)


def test_setup_rocm_builds_consumer_by_default(monkeypatch, tmp_path, clean_roots):
    """Every ROCm build must compile and package the strict consumer."""
    import setuptools
    import torch
    from torch.utils import cpp_extension

    calls, packaged = [], {}
    monkeypatch.chdir(ROOT)
    monkeypatch.setattr(sys, "argv", ["setup.py", "build_ext"])
    monkeypatch.setattr(torch.version, "hip", "7.2")
    monkeypatch.setattr(cpp_extension, "ROCM_HOME", str(tmp_path))
    monkeypatch.setattr(setuptools, "setup", lambda **kw: packaged.update(kw))
    monkeypatch.setattr(
        cpp_extension,
        "CUDAExtension",
        lambda **kw: SimpleNamespace(include_dirs=[], **kw)
        if "include_dirs" not in kw
        else SimpleNamespace(**kw),
    )

    class Builder:
        def build_extensions(self):
            calls.append("generic")

    monkeypatch.setattr(cpp_extension, "BuildExtension", Builder)
    monkeypatch.setitem(sys.modules, "iq4nl_build", build)
    monkeypatch.setattr(
        build,
        "build_object",
        lambda *a, **kw: calls.append(kw["rocm_root"]) or tmp_path,
    )
    monkeypatch.setenv("VLLM_GGUF_BUILD_IQ4NL_M1_BF16", "0")
    monkeypatch.setenv("VLLM_GGUF_IQ4NL_M1_BF16", "0")
    runpy.run_path(str(ROOT / "setup.py"))
    assert [e.name for e in packaged["ext_modules"]] == [
        "vllm_gguf_plugin._C_gguf",
        "vllm_gguf_plugin._C_iq4nl",
    ]
    builder = packaged["cmdclass"]["build_ext"]()
    builder.extensions = packaged["ext_modules"]
    builder.build_temp = str(tmp_path)
    builder.build_extensions()
    assert calls == [str(tmp_path), "generic"]

    def fail(*args, **kwargs):
        raise RuntimeError("body mismatch")

    monkeypatch.setattr(build, "build_object", fail)
    calls.clear()
    with pytest.raises(RuntimeError, match="body mismatch"):
        builder.build_extensions()
    assert not calls


def test_setup_non_rocm_omits_gfx90a_consumer(monkeypatch):
    import setuptools
    import torch
    from torch.utils import cpp_extension

    packaged = {}
    monkeypatch.chdir(ROOT)
    monkeypatch.setattr(sys, "argv", ["setup.py", "build_ext"])
    monkeypatch.setattr(torch.version, "hip", None)
    monkeypatch.setattr(setuptools, "setup", lambda **kw: packaged.update(kw))
    monkeypatch.setattr(
        cpp_extension,
        "CUDAExtension",
        lambda **kw: SimpleNamespace(include_dirs=[], **kw)
        if "include_dirs" not in kw
        else SimpleNamespace(**kw),
    )
    runpy.run_path(str(ROOT / "setup.py"))
    assert [e.name for e in packaged["ext_modules"]] == ["vllm_gguf_plugin._C_gguf"]


def test_setup_loads_helper_without_project_on_sys_path(
    monkeypatch, tmp_path, clean_roots
):
    """PEP 517 can execute setup.py without its directory on sys.path."""
    import setuptools
    import torch
    from torch.utils import cpp_extension

    packaged = {}
    monkeypatch.chdir(ROOT)
    monkeypatch.setattr(sys, "argv", ["setup.py", "build_ext"])
    monkeypatch.setattr(
        sys, "path", [entry for entry in sys.path if entry not in {"", str(ROOT)}]
    )
    monkeypatch.setattr(torch.version, "hip", "7.2")
    monkeypatch.setattr(cpp_extension, "ROCM_HOME", str(tmp_path))
    monkeypatch.setattr(setuptools, "setup", lambda **kw: packaged.update(kw))
    monkeypatch.setattr(
        cpp_extension,
        "CUDAExtension",
        lambda **kw: SimpleNamespace(include_dirs=[], **kw)
        if "include_dirs" not in kw
        else SimpleNamespace(**kw),
    )
    sys.modules.pop("iq4nl_build", None)
    try:
        runpy.run_path(str(ROOT / "setup.py"))
        helper = sys.modules["iq4nl_build"]
        assert Path(helper.__file__).resolve() == (ROOT / "iq4nl_build.py").resolve()
        assert [e.name for e in packaged["ext_modules"]] == [
            "vllm_gguf_plugin._C_gguf",
            "vllm_gguf_plugin._C_iq4nl",
        ]
    finally:
        sys.modules.pop("iq4nl_build", None)


def test_setup_rejects_conflict_before_extension_creation(monkeypatch, tmp_path):
    import torch
    from torch.utils import cpp_extension

    monkeypatch.chdir(ROOT)
    monkeypatch.setattr(sys, "argv", ["setup.py", "build_ext"])
    monkeypatch.setattr(torch.version, "hip", "7.2")
    monkeypatch.setenv("ROCM_HOME", str(tmp_path))
    monkeypatch.setattr(cpp_extension, "ROCM_HOME", str(tmp_path / "other"))
    monkeypatch.setattr(
        cpp_extension, "CUDAExtension", lambda **kw: pytest.fail("extension created")
    )
    monkeypatch.setitem(sys.modules, "iq4nl_build", build)
    with pytest.raises(RuntimeError, match="conflicting ROCm roots"):
        runpy.run_path(str(ROOT / "setup.py"))


@pytest.mark.parametrize("name", ["ROCM_HOME", "ROCM_PATH", "torch"])
def test_nondefault_root(monkeypatch, tmp_path, clean_roots, name):
    if name != "torch":
        monkeypatch.setenv(name, str(tmp_path))
    assert build.resolve_rocm_root(tmp_path if name == "torch" else None) == tmp_path


def test_conflicting_roots(monkeypatch, tmp_path, clean_roots):
    monkeypatch.setenv("ROCM_HOME", str(tmp_path))
    monkeypatch.setenv("ROCM_PATH", str(tmp_path / "other"))
    with pytest.raises(RuntimeError, match="conflicting ROCm roots"):
        build.resolve_rocm_root(tmp_path)


def test_missing_root(tmp_path, clean_roots):
    with pytest.raises(RuntimeError, match="does not exist"):
        build.resolve_rocm_root(tmp_path / "missing")


def test_missing_default_root(monkeypatch, clean_roots):
    monkeypatch.setattr(Path, "is_dir", lambda self: False)
    with pytest.raises(RuntimeError, match="ROCm root does not exist"):
        build.resolve_rocm_root()


def test_equivalent_root_symlinks(monkeypatch, tmp_path, clean_roots):
    alias = tmp_path / "alias"
    alias.symlink_to(tmp_path, target_is_directory=True)
    monkeypatch.setenv("ROCM_HOME", str(alias))
    assert build.resolve_rocm_root(tmp_path) == tmp_path


def test_shipped_object_gate_fails_closed(monkeypatch, tmp_path, clean_roots):
    """A shipped code object that is not the verified object is refused."""
    monkeypatch.setattr(build, "PLANES_OBJECT_SHA", "0" * 64)
    with pytest.raises(RuntimeError, match="ED2sw shipped object is not"):
        build.build_planes_object(tmp_path)


def test_planes_body_corruption_rejects():
    """The structural body check binds the executed ED2sw payload."""
    source_root = Path(build.__file__).parent / "vllm_gguf_plugin/csrc/gguf"
    data = bytearray((source_root / build.PLANES_OBJECT_NAME).read_bytes())
    # flip one bit inside the .text payload; the .text SHA check must fire
    _, text_section = build._planes_sections(bytes(data))[1][b".text"]
    data[text_section[4] + 8] ^= 1
    with pytest.raises(RuntimeError, match="ED2sw .text changed"):
        build.verify_planes_object(bytes(data))


@pytest.fixture(scope="module")
def object_directory(tmp_path_factory):
    """Packaging the shipped, verified objects is the positive control; no GPU."""
    return build.build_object(tmp_path_factory.mktemp("object"))


@pytest.fixture(scope="module")
def object_bytes():
    source_root = Path(build.__file__).parent / "vllm_gguf_plugin/csrc/gguf"
    return (source_root / "iq4_nl_m1.hsaco").read_bytes()


@pytest.fixture(scope="module")
def dense_object_bytes():
    source_root = Path(build.__file__).parent / "vllm_gguf_plugin/csrc/gguf"
    return (source_root / "iq4_nl_dense_c257.hsaco").read_bytes()


def test_rebuilt_object_passes(object_bytes):
    build.verify_object(object_bytes)


def test_rebuilt_dense_object_is_promoted_artifact(dense_object_bytes):
    build.verify_dense_object(dense_object_bytes)
    assert (
        build.hashlib.sha256(dense_object_bytes).hexdigest() == build.DENSE_OBJECT_SHA
    )


def test_dense_headers_are_generated(object_directory):
    assert (object_directory / "iq4nl_object.h").is_file()
    assert (object_directory / "iq4nl_dense_object.h").is_file()


def test_accepted_container_passes():
    path = os.environ.get("IQ4NL_ACCEPTED_TEST_OBJECT")
    if path is None:
        pytest.skip("accepted standalone container not supplied")
    build.verify_object(Path(path).read_bytes())


@pytest.mark.parametrize(
    "offset,fmt,value",
    [
        (48, "<I", 0),
        (8, "B", 255),
        (16, "<H", 1),
        (18, "<H", 62),
        (5, "B", 2),
        (7, "B", 0),
        (32, "<Q", 65),
        (40, "<Q", 2**64 - 1),
    ],
)
def test_identity_mutations_reject(object_bytes, offset, fmt, value):
    data = bytearray(object_bytes)
    struct.pack_into(fmt, data, offset, value)
    with pytest.raises(RuntimeError):
        build.verify_object(bytes(data))


@pytest.mark.parametrize(
    "section",
    [b".text", b".rodata", b".note", b".dynamic", b".dynstr", b".gnu.hash", b".hash"],
)
def test_runtime_bytes_reject_corruption(object_bytes, section):
    _, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    data[named[section][1][4]] ^= 1
    with pytest.raises(RuntimeError):
        build.verify_object(bytes(data))


@pytest.mark.parametrize(
    "cuid",
    [
        b"__hip_cuid_",
        b"__hip_cuid_" + b"1" * 17,
        b"__hip_cuid_A",
        b"__hip_cuid_g",
        b"_hip_cuid_1",
        b"__hip_cuid_1\0",
        b"__hip_cuid_\xff",
    ],
)
def test_cuid_requires_bounded_lowercase_hex(cuid):
    strings = b"\0" + build.FUNCTION_NAME + b"\0" + build.DESCRIPTOR_NAME + b"\0"
    strings += cuid + b"\0"
    section = (0, 3, 2, 0, 0, len(strings), 0, 0, 1, 0)
    with pytest.raises(RuntimeError, match="dynamic string table changed"):
        build._verify_lookup_tables(strings, {b".dynstr": (0, section)})


def test_cuid_rejects_each_non_hex_byte():
    prefix = b"\0" + build.FUNCTION_NAME + b"\0" + build.DESCRIPTOR_NAME + b"\0"
    for byte in range(256):
        if byte in b"0123456789abcdef":
            continue
        strings = prefix + b"__hip_cuid_" + bytes([byte]) + b"\0"
        section = (0, 3, 2, 0, 0, len(strings), 0, 0, 1, 0)
        with pytest.raises(RuntimeError, match="dynamic string table changed"):
            build._verify_lookup_tables(strings, {b".dynstr": (0, section)})


@pytest.mark.parametrize(
    "table,entry",
    [(b".dynsym", 1), (b".dynsym", 2), (b".symtab", 15), (b".symtab", 16)],
)
def test_symbol_mapping_mutations_reject(object_bytes, table, entry):
    _, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    offset = named[table][1][4] + entry * 24 + 8
    value = struct.unpack_from("<Q", data, offset)[0]
    struct.pack_into("<Q", data, offset, value + 256)
    with pytest.raises(RuntimeError):
        build.verify_object(bytes(data))


def test_vc147_executable_segment_mutation_rejects(object_bytes):
    data = bytearray(object_bytes)
    offset = 64 + 2 * 56 + 8
    value = struct.unpack_from("<Q", data, offset)[0]
    struct.pack_into("<Q", data, offset, value + 256)
    with pytest.raises(RuntimeError, match="loader mapping"):
        build.verify_object(bytes(data))


@pytest.mark.parametrize(
    "section,field,value",
    [
        (b".comment", 4, 4),
        (b".comment", 8, 6),
        (b".symtab", 40, 65535),
        (b".AMDGPU.csdata", 32, 1),
    ],
)
def test_undefined_bookkeeping_change_rejects(object_bytes, section, field, value):
    header, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    at = header[6] + named[section][0] * 64 + field
    struct.pack_into("<I", data, at, value)
    with pytest.raises(RuntimeError):
        build.verify_object(bytes(data))


def test_nonexecuted_comment_change_passes(object_bytes):
    _, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    data[named[b".comment"][1][4]] ^= 1
    build.verify_object(bytes(data))


@pytest.mark.parametrize(
    "section,field,byte",
    [
        (section, field, byte)
        for section in (
            b".note",
            b".dynstr",
            b".rodata",
            b".text",
            b".relro_padding",
            b".bss",
        )
        for field in (40, 44)
        for byte in range(4)
    ],
)
def test_allocated_zero_link_info_single_byte_mutations_reject(
    object_bytes, section, field, byte
):
    header, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    at = header[6] + named[section][0] * 64 + field + byte
    data[at] ^= 1
    with pytest.raises(RuntimeError, match="loader section links changed"):
        build.verify_object(bytes(data))


@pytest.mark.parametrize("field,value", [(0, 2**64 - 1), (1, 2**64 - 1)])
def test_section_extents_are_bounded(object_bytes, field, value):
    header, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    # sh_offset and sh_size of the nonexecuted comment still need bounds.
    at = header[6] + named[b".comment"][0] * 64 + 24 + field * 8
    struct.pack_into("<Q", data, at, value)
    with pytest.raises(RuntimeError, match="extent"):
        build.verify_object(bytes(data))


def test_descriptor_entry_offset_rejects(object_bytes):
    _, _, _, named = build._parse_elf(object_bytes)
    data = bytearray(object_bytes)
    data[named[b".rodata"][1][4] + 16] ^= 1
    with pytest.raises(RuntimeError, match="descriptor"):
        build.verify_object(bytes(data))


def test_source_mismatch_fails_closed(monkeypatch, tmp_path, clean_roots):
    monkeypatch.setattr(build, "SOURCE_SHA", "0" * 64)
    with pytest.raises(RuntimeError, match="accepted source changed"):
        build.build_object(tmp_path)


def test_routed_object_gate_fails_closed(monkeypatch, tmp_path, clean_roots):
    monkeypatch.setattr(build, "OBJECT_SHA", "0" * 64)
    with pytest.raises(RuntimeError, match="routed object is not the accepted"):
        build.build_object(tmp_path)


def test_dense_object_gate_fails_closed(monkeypatch, tmp_path, clean_roots):
    monkeypatch.setattr(build, "DENSE_OBJECT_SHA", "0" * 64)
    with pytest.raises(RuntimeError, match="dense artifact changed"):
        build.build_object(tmp_path)


def test_dense_artifact_corruption_rejects(dense_object_bytes):
    data = bytearray(dense_object_bytes)
    data[len(data) // 2] ^= 1
    with pytest.raises(RuntimeError, match="dense artifact changed"):
        build.verify_dense_object(bytes(data))
