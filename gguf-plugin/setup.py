# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project

import importlib.util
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


def _load_build_helper(name: str):
    """Load a source-tree build helper without relying on backend sys.path."""
    if module := sys.modules.get(name):
        return module
    path = pathlib.Path(__file__).with_name(f"{name}.py")
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"cannot load {name} build helper from {path}")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    try:
        spec.loader.exec_module(module)
    except BaseException:
        sys.modules.pop(spec.name, None)
        raise
    return module


setup_kwargs: dict = {"version": _package_version()}

if _should_build_extension():
    import torch
    from torch.utils import cpp_extension

    BuildExtension = cpp_extension.BuildExtension
    CUDAExtension = cpp_extension.CUDAExtension
    is_rocm = getattr(torch.version, "hip", None) is not None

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
            if is_rocm:
                generated = iq4nl_build.build_object(
                    pathlib.Path(self.build_temp).resolve() / "iq4nl",
                    rocm_root=cpp_extension.ROCM_HOME,
                )
                for extension in self.extensions:
                    if extension.name == "vllm_gguf_plugin._C_iq4nl":
                        extension.include_dirs.append(str(generated))
                q80gf_generated = q80gf_build.build_object(
                    pathlib.Path(self.build_temp).resolve() / "q80gf",
                    rocm_root=cpp_extension.ROCM_HOME,
                )
                for extension in self.extensions:
                    if extension.name == "vllm_gguf_plugin._C_q80gf":
                        extension.include_dirs.append(str(q80gf_generated))
            super().build_extensions()

    iq4nl_extensions = []
    gguf_gfx90a_sources = []
    if is_rocm:
        # Q361: promoted IQ4_XS BF16-MFMA decode consumer (star R728, q350_wf).
        # The device body uses v_mfma_f32_4x4x4bf16_1k, so it is built on the ROCm
        # path only; the dispatch guard compiles it out, and the flag defaults to 1.
        gguf_gfx90a_sources = [
            "vllm_gguf_plugin/csrc/gguf/iq4xs_bf16_mfma.cu",
        ]
        iq4nl_build = _load_build_helper("iq4nl_build")
        q80gf_build = _load_build_helper("q80gf_build")

        # CUDAExtension and the strict device build must use the same root.
        cpp_extension.ROCM_HOME = str(
            iq4nl_build.resolve_rocm_root(cpp_extension.ROCM_HOME)
        )
        print("IQ4_NL extension ROCm root:", cpp_extension.ROCM_HOME, flush=True)
        iq4nl_extensions.append(
            CUDAExtension(
                name="vllm_gguf_plugin._C_iq4nl",
                sources=["vllm_gguf_plugin/csrc/iq4nl_host.cpp"],
                py_limited_api=True,
                extra_compile_args={"cxx": ["-O3", "-std=c++17", "-DUSE_CUDA"]},
            )
        )
        iq4nl_extensions.append(
            CUDAExtension(
                name="vllm_gguf_plugin._C_q80gf",
                sources=["vllm_gguf_plugin/csrc/q80gf_host.cpp"],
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
                ]
                + gguf_gfx90a_sources,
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
