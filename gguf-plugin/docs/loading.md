# GGUF loading

## Defaults

The plugin caches read-only GGUF indexes.
It does not rebuild tokenizer arrays for tensor-name or tensor-type checks.
The cache key includes the real path, device, inode, size, mtime, and ctime.
A changed file gets a new index.
Do not modify model files during a load.

Supported Qwen4Exp backbone loads on ROCm use direct expert loading by default.
No `--model-loader-extra-config` option is required.
The direct path requires one tensor-parallel rank, one pipeline rank, and one expert rank.
It rejects expert remapping, fused shared-expert storage, and transposed expert storage.
Automatic selection uses the normal loader for unsupported models and reloads.
MTP adapters also use the normal loader.
The cached index still applies to those normal paths.

## Options

| Option in `--model-loader-extra-config` | Default | Effect |
|---|---|---|
| `mm_proj` | Unset | Select an explicit multimodal projector. |
| `mmap_gpu` | `"auto"` | Select direct expert loading when supported. |
| `mmap_gpu_window_mb` | `16` | Set the registration or staging window in MiB. Range: 1–2048. |
| `mmap_gpu_mode` | `"auto"` | Try file registration. Retry through bounded pinned staging only if registration fails. |

`mmap_gpu: true` requires a supported direct-load configuration.
It raises an error instead of silently using the normal expert iterator.
`mmap_gpu: false` disables direct expert loading.
It does not disable index reuse.

`mmap_gpu_mode: "registered"` requires file registration and stops on registration failure.
`mmap_gpu_mode: "staging"` uses two pinned host buffers without file registration.
Copy errors, invalid file ranges, and invalid tensor layouts always stop the load.
They do not trigger a staging retry.

To disable direct expert loading:

```bash
vllm serve <model> --model-loader-extra-config '{"mmap_gpu":false}'
```

To require direct registration:

```bash
vllm serve <model> --model-loader-extra-config \
  '{"mmap_gpu":true,"mmap_gpu_mode":"registered"}'
```

The draft's copy-thread and prefault experiments are not production options.

## Data and memory

The index and transfer mappings are read-only.
They share the file-cache pages held by an external `vmtouch` process.
The plugin does not start or stop `vmtouch`.
It does not use direct storage I/O or create another complete host weight copy.

Each expert matrix goes into its final GPU allocation.
Gate and up matrices occupy the two used halves of the fused allocation.
Their copy pitch does not introduce unused padding.
The stored format stays unchanged.

Registration groups hold at most 2 GiB of mapped pages.
The transfer code drains the HIP stream before unregistering or unmapping sources.
An exit stack releases all successful registrations, including after an error.
The staging path holds at most two live window-sized buffers.
Its events prevent buffer reuse before the previous DMA completes.
A failed partial registered copy is drained before a full staging retry.
Transfer counters include both attempts in that case.

The loader collects unreachable vocabulary modules before loading expert slabs.
This releases replaced dense weights retained by method cycles.
KV-cache pools and captured graphs remain separate serving allocations.

## Code boundaries

| Module | Responsibility |
|---|---|
| `load_options.py` | Parse and validate the immutable option object. |
| `reader.py` | Read, validate, and cache immutable file indexes. |
| `expert_loading.py` | Check model support and place expert slabs. |
| `mmap_gpu.py` | Map file windows, register host memory, and manage DMA lifetime. |
| `loader.py` | Prepare the model and connect the iterator to the selected transfer path. |

The production loader does not patch the global GGUF reader or PyTorch functions.
Only the measurement harness wraps functions to record timing.
No native rebuild is required for this Python loading change.
An installed environment still needs its plugin Python files updated from this source.

## Checks

`tests/test_gguf_utils.py` compares lazy fields and tensor views with the original reader.
It covers both byte orders, file replacement, and truncated arrays.
`tests/test_mmap_gpu.py` checks default selection, explicit disablement, and unsupported cases.
It also checks partial-row copies, registration-group boundaries, cleanup failures,
and the distinction between registration errors and copy errors.

Run HIP tests only while holding the GPU lock:

```bash
~/mi210_lock env GGUF_TEST_HIP=1 uv run --no-project --python <candidate-python> -- \
  python -m pytest --confcutdir=gguf-plugin \
  -o cache_dir="$HOME/scratch/cdna2-loading-tests/pytest" \
  gguf-plugin/tests/test_mmap_gpu.py gguf-plugin/tests/test_gguf_utils.py
```

Keep all other caches and temporary files outside the repository.

## Complete-model measurement

Use `benchmarks/bench_full_load.py` with the selected environment:

- `--arm baseline`: use the immutable old reference environment.
- `--arm default`: use the new plugin without loader options.
- `--arm candidate`: require direct registered copies explicitly.
- `--arm legacy`: use the new index with the normal expert-copy path.

The harness verifies both source shards before timing.
It measures preparation, construction, weights, final processing, and GPU synchronization.
It hashes loaded weight buffers after timing.
Those deliberate SHA-256 checks are not normal loader startup work.
The measurement excludes API startup, KV profiling, graph capture, and serving warm-up.
