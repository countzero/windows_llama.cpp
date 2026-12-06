# llama-server Presets

## Start

Pick the preset matching your GPU VRAM budget:

```powershell
llama-server --models-dir D:\AI\LLM\gguf --models-preset presets\models_16GB_VRAM.ini --models-max 1
```

```powershell
llama-server --models-dir E:\AI\LLM\gguf --models-preset presets\models_24GB_VRAM.ini --models-max 1
```

Dual-GPU (16 GB + 8 GB across two cards) - set the device order **before** launching so the
per-device `fit-target` values line up with the physical cards:

```powershell
$env:CUDA_DEVICE_ORDER = "PCI_BUS_ID"   # CUDA0 = 8 GB GPU, CUDA1 = 16 GB GPU
llama-server --models-dir D:\AI\LLM\gguf --models-preset presets\models_16GB_8GB_VRAM.ini --models-max 1
```

| Flag              | Purpose                                                 |
|-------------------|---------------------------------------------------------|
| `--models-dir`    | Directory containing GGUF files (router mode source #1) |
| `--models-preset` | INI file with model configs (router mode source #2)     |

> [!TIP]
> `main-gpu`, `split-mode`, `tensor-split`, and `threads` are handled by the preset's `[*]`
> global section. `--host`, `--port`, `--models-dir` and `--models-max` must stay on the CLI or
> in `.env`: they configure the router itself, which strips them from every preset section, so
> a `models-max` in `[*]` is ignored without a warning (`docs/presets.md` -> *Slots and the
> prompt cache*).

> [!NOTE]
> The presets `models_16GB_VRAM.ini`, `models_24GB_VRAM.ini`, and `models_16GB_8GB_VRAM.ini` are each tuned for its VRAM budget (context size, KV quantisation, and MoE offload differ). Copy one as a starting point for other hardware. Only `models_16GB_8GB_VRAM.ini` pins GPUs — the other two leave `split-mode`/`tensor-split` unset, so on a multi-GPU host they spread across every visible CUDA device and may exceed the budget named in the file. Pin with `CUDA_VISIBLE_DEVICES` before launching; its indices follow `CUDA_DEVICE_ORDER`, which defaults to `FASTEST_FIRST` and does **not** match `nvidia-smi` ordering, so a GPU UUID is the unambiguous choice. Every entry uses `load-mode = dio` except `Qwen3.8-Flash-Next` and `Qwen4-35B-A3B`, which need `mmap` so that their 20-27 GiB n-gram embedding table can be read on demand, and the DeepSeek-V4.1 entry, which needs it for its 135 GB Engram table — do not normalise either away.

> [!IMPORTANT]
> **`models_16GB_8GB_VRAM.ini` (dual-GPU: one GPU with 16 GB VRAM + one with 8 GB VRAM).**
> It uses `split-mode = layer` (pipeline parallel - the recommended mode for consumer GPUs
> on PCIe without NVLink). The `[*]` section sets `tensor-split = 1,2` to weight the 16 GB
> card twice as heavily as the 8 GB card; the two `Qwen3.8-27B` entries override it to
> `1,3`, which buys prompt processing at the cost of 16 GB-card VRAM per context token.
> `main-gpu = 1` puts scratch buffers and intermediate results
> on the 16 GB card. `--models-max 1` limits to one loaded model at a time. Every entry
> except `Qwen3.8-Flash-Next` sets `fit = off` with a fixed `ctx-size` and
> `n-gpu-layers = -1` baked in for deterministic launches.
>
> - **Device order matters.** `tensor-split`, `main-gpu`, and `--device` all
>   follow llama.cpp's CUDA order (shown by `llama-server --list-devices`), **not** the
>   `nvidia-smi` order. Set `CUDA_DEVICE_ORDER=PCI_BUS_ID` (as above) so `CUDA0` is the
>   8 GB card and `CUDA1` is the 16 GB card, then **verify once** with `--list-devices`.
> - **Vision entries split two ways.** The two `Qwen3.8-27B` entries and `Inkling-2-Mini` set
>   `mmproj-device = CUDA0`, putting the projector on the card that is not saturated —
>   4.5x faster image prefill than running CLIP on the CPU. The `gemma-4` and
>   `Qwen3.8-Flash-Next` entries set `no-mmproj-offload = true` instead, which runs CLIP
>   on the CPU; for `Qwen3.8-Flash-Next` that is required rather than a choice, because on a
>   `fit = on` entry the projector loads after the expert split is already committed.
> - **Never set both keys on one entry.** `mmproj-device` and `no-mmproj-offload` write the
>   same field and preset keys are emitted in unordered-map order, so the winner is whichever
>   lands last. Use one. And on a VRAM-saturated card, letting the projector onto the GPU can
>   OOM the CLIP warmup buffer silently and only fail at image-generation time, so verify a
>   change with a real image request rather than a clean startup.

## INI Format

Each `[section]` is a model. Keys are `llama-server` flags without `--` for example:

```INI
[model-name]
model = /path/to/file.gguf
n-gpu-layers = -1
ctx-size = 262144
parallel = 2
```

The section header (e.g. `[gemma-4-31B-it.IQ4_XS.gguf]`) is the model name clients pass in the OpenAI-compatible `"model"` field.

> [!TIP]
> See `llama-server --help` for all flags.

> [!IMPORTANT]
> All `Qwen3.8-*` and Bonsai entries set
> `chat-template-file = vendor\Qwen-Fixed-Chat-Templates\chat_template.jinja`, replacing the
> buggy template embedded in the GGUF. The vendored file covers Qwen 3.5, 3.6 and 3.8; the
> Bonsai 1 models derive from Qwen3.6-27B and `Ternary-Bonsai-2-27B` from Qwen3.8-27B. The path
> is repo-relative, so launch `llama-server` from the repository root. If you cloned without
> `--recurse-submodules`, run `git submodule update --init` first, or startup fails on a
> missing file.
>
> Bonsai entries pin `reasoning-effort = medium`, `Qwen3.8-*` entries `xhigh`. Both are pinned
> because the template's own default has moved between releases. Clients can override per
> request via the OpenAI `reasoning_effort` field. Rationale: `docs/model_tuning/qwen.md`.
>
> All `gemma-4-*` entries set `chat-template-file = vendor\llama.cpp\models\templates\google-gemma-4-31B-it.jinja` —
> the official Google template bundled with llama.cpp itself, kept in lock-step with
> its built-in Gemma 4 parser. The same repo-root launch caveat applies.
> `Qwen3-Coder-Next` entries continue to use their GGUF-embedded template.

