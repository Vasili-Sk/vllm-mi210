# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

import os
import pathlib
import sys

import tomllib
from setuptools import setup


def _package_version() -> str:
    project = tomllib.loads(pathlib.Path("pyproject.toml").read_text())
    version = project["tool"]["vllm_gguf_plugin"]["base_version"]
    suffix = os.environ.get("VLLM_GGUF_PLUGIN_LOCAL_VERSION_SUFFIX")
    if not suffix:
        return version
    normalized_suffix = suffix if suffix.startswith("+") else f"+{suffix}"
    return f"{version}{normalized_suffix}"


def _should_build_extension() -> bool:
    packaging_commands = {"sdist", "egg_info", "dist_info"}
    return not any(command in packaging_commands for command in sys.argv[1:])


def _boolean_setting(name: str, default: bool = False) -> bool:
    value = os.environ.get(name)
    if value is None:
        return default
    normalized = value.strip().lower()
    if normalized in {"1", "true", "yes", "on"}:
        return True
    if normalized in {"0", "false", "no", "off"}:
        return False
    raise RuntimeError(f"{name} must be a Boolean value, got {value!r}")


setup_kwargs: dict = {"version": _package_version()}

if _should_build_extension():
    import torch
    from torch.utils import cpp_extension

    BuildExtension = cpp_extension.BuildExtension
    CUDAExtension = cpp_extension.CUDAExtension
    is_rocm = getattr(torch.version, "hip", None) is not None
    build_iq4nl = _boolean_setting("VLLM_GGUF_BUILD_IQ4NL_M1_BF16")
    if build_iq4nl and not is_rocm:
        raise RuntimeError(
            "VLLM_GGUF_BUILD_IQ4NL_M1_BF16 requires a ROCm PyTorch build"
        )

    nvcc_args = [
        "-O3",
        "-std=c++17",
        # Exposes aoti_torch_get_current_cuda_stream in the AOTI shim.
        "-DUSE_CUDA",
    ]
    if not is_rocm:
        # hipcc (ROCm 7.x) rejects nvcc-only flags like --use_fast_math.
        nvcc_args.insert(2, "--use_fast_math")

    class GGUFBuildExtension(BuildExtension):
        def build_extensions(self):
            if build_iq4nl:
                from iq4nl_build import build_object

                generated = build_object(
                    pathlib.Path(self.build_temp).resolve() / "iq4nl",
                    rocm_root=cpp_extension.ROCM_HOME,
                )
                for extension in self.extensions:
                    if extension.name == "vllm_gguf_plugin._C_iq4nl":
                        extension.include_dirs.append(str(generated))
            super().build_extensions()

    iq4nl_extensions = []
    if build_iq4nl:
        from iq4nl_build import resolve_rocm_root

        # CUDAExtension and the strict device build must use the same root.
        cpp_extension.ROCM_HOME = str(resolve_rocm_root(cpp_extension.ROCM_HOME))
        print("IQ4_NL extension ROCm root:", cpp_extension.ROCM_HOME, flush=True)
        iq4nl_extensions.append(
            CUDAExtension(
                name="vllm_gguf_plugin._C_iq4nl",
                sources=["vllm_gguf_plugin/csrc/iq4nl_host.cpp"],
                py_limited_api=True,
                extra_compile_args={"cxx": ["-O3", "-std=c++17", "-DUSE_CUDA"]},
            )
        )

    setup_kwargs.update(
        ext_modules=[
            CUDAExtension(
                name="vllm_gguf_plugin._C_gguf",
                sources=[
                    "vllm_gguf_plugin/csrc/torch_bindings.cpp",
                    "vllm_gguf_plugin/csrc/gguf/gguf_kernel.cu",
                ],
                include_dirs=[
                    "vllm_gguf_plugin/csrc",
                    "vllm_gguf_plugin/csrc/gguf",
                ],
                py_limited_api=True,
                extra_compile_args={
                    "cxx": ["-O3", "-std=c++17"],
                    "nvcc": nvcc_args,
                },
            )
        ]
        + iq4nl_extensions,
        cmdclass={"build_ext": GGUFBuildExtension},
        options={"bdist_wheel": {"py_limited_api": "cp310"}},
    )

setup(**setup_kwargs)
