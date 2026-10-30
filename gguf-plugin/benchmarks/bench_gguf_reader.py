# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: Copyright contributors to the vLLM project
"""Measure the installed GGUF reader on cached files without GPU access."""

import argparse
import gc
import importlib.util
import json
import os
import resource
import sys
import threading
import time
from pathlib import Path


def available():
    with open("/proc/meminfo") as file:
        for line in file:
            if line.startswith("MemAvailable:"):
                return int(line.split()[1]) * 1024
    raise RuntimeError("MemAvailable is missing")


def physical_reads():
    with open("/proc/self/io") as file:
        for line in file:
            if line.startswith("read_bytes:"):
                return int(line.split()[1])
    raise RuntimeError("read_bytes is missing")


def identity(stat):
    return (stat.st_ino, stat.st_size, stat.st_mtime_ns, stat.st_ctime_ns)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="+", type=Path)
    parser.add_argument("--indexed-module", type=Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    if available() < 4 * 1024**3:
        raise RuntimeError("MemAvailable below 4 GiB")

    import gguf

    reader_type = gguf.GGUFReader
    indexed = None
    if args.indexed_module:
        spec = importlib.util.spec_from_file_location(
            "indexed_reader", args.indexed_module
        )
        indexed = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(indexed)
        reader_type = indexed.IndexedGGUFReader

    class ProfileReader(reader_type):
        def __init__(self, *args, **kwargs):
            self.phase_seconds = {}
            self.field_samples = []
            self.field_clock = None
            super().__init__(*args, **kwargs)

        def _push_field(self, field, skip_sum=False):
            if self.field_clock is not None:
                now = time.perf_counter()
                self.field_samples.append(
                    {
                        "name": field.name,
                        "seconds": now - self.field_clock,
                        "values": len(field.data),
                        "array_views": len(field._prefix)
                        if hasattr(field, "_materialize")
                        else len(field.parts),
                        "types": [value.name for value in field.types],
                    }
                )
                self.field_clock = now
            return super()._push_field(field, skip_sum)

        def _build_fields(self, *args):
            start = time.perf_counter()
            self.field_clock = start
            try:
                return super()._build_fields(*args)
            finally:
                self.phase_seconds["metadata"] = time.perf_counter() - start
                self.field_clock = None

        def _build_tensor_info(self, *args):
            start = time.perf_counter()
            result = super()._build_tensor_info(*args)
            self.phase_seconds["tensor_info"] = time.perf_counter() - start
            return result

        def _build_tensors(self, *args):
            start = time.perf_counter()
            result = super()._build_tensors(*args)
            self.phase_seconds["tensor_views"] = time.perf_counter() - start
            return result

    minimum = [available()]
    stop = threading.Event()

    def sample():
        while not stop.wait(0.2):
            minimum[0] = min(minimum[0], available())
            if minimum[0] < 4 * 1024**3:
                print('{"kind":"memory_abort"}', flush=True)
                os._exit(86)

    sampler = threading.Thread(target=sample, daemon=True)
    sampler.start()
    try:
        for path in args.paths:
            before = path.stat()
            print(json.dumps({"kind": "start", "path": str(path)}), flush=True)
            before_io = physical_reads()
            before_usage = resource.getrusage(resource.RUSAGE_SELF)
            cpu = time.process_time()
            start = time.perf_counter()
            reader = ProfileReader(path, "r")
            seconds = time.perf_counter() - start
            cpu_seconds = time.process_time() - cpu
            after_usage = resource.getrusage(resource.RUSAGE_SELF)
            read_bytes = physical_reads() - before_io
            after = path.stat()
            if identity(before) != identity(after):
                raise RuntimeError("Source changed during the read")
            print(
                json.dumps(
                    {
                        "kind": "reader",
                        "path": str(path),
                        "size": before.st_size,
                        "mtime_ns": before.st_mtime_ns,
                        "seconds": seconds,
                        "cpu_seconds": cpu_seconds,
                        "physical_read_bytes": read_bytes,
                        "minor_faults": after_usage.ru_minflt - before_usage.ru_minflt,
                        "major_faults": after_usage.ru_majflt - before_usage.ru_majflt,
                        "phase_seconds": reader.phase_seconds,
                        "fields": len(reader.fields),
                        "tensors": len(reader.tensors),
                        "metadata_array_views": sum(
                            item["array_views"] for item in reader.field_samples
                        ),
                        "slowest_fields": sorted(
                            reader.field_samples,
                            key=lambda item: item["seconds"],
                            reverse=True,
                        )[:12],
                        "min_mem_available": minimum[0],
                        "torch_imported": "torch" in sys.modules,
                    }
                ),
                flush=True,
            )
            if args.verify:
                reference = gguf.GGUFReader(path, "r")
                assert reader.data_offset == reference.data_offset
                assert list(reader.fields) == list(reference.fields)
                for name, field in reference.fields.items():
                    candidate = reader.fields[name]
                    assert candidate.offset == field.offset, name
                    assert candidate.types == field.types, name
                    assert list(candidate.data) == field.data, name
                    assert candidate.contents() == field.contents(), name
                assert len(reader.tensors) == len(reference.tensors)
                for candidate, original in zip(reader.tensors, reference.tensors):
                    assert candidate.name == original.name
                    assert candidate.tensor_type == original.tensor_type
                    assert candidate.shape.tolist() == original.shape.tolist()
                    assert candidate.n_elements == original.n_elements
                    assert candidate.n_bytes == original.n_bytes
                    assert candidate.data_offset == original.data_offset
                    assert candidate.data.shape == original.data.shape
                    assert candidate.data.dtype == original.data.dtype
                    assert not candidate.data.flags.writeable
                del reference
                gc.collect()
                if indexed is not None:
                    cached = indexed.get_gguf_reader(path)
                    assert indexed.get_gguf_reader(path) is cached
                    assert cached.data.mode == "r"
                print(json.dumps({"kind": "verified", "path": str(path)}), flush=True)
            del reader
            gc.collect()
    finally:
        stop.set()
        sampler.join()


if __name__ == "__main__":
    main()
