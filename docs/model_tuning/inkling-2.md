# Inkling 2

Per-model rationale behind the `Inkling-2-Mini` entries, with the measured numbers each decision
rests on. Not auto-loaded into the agent context; read on demand. Cross-model rules (`fit`,
`ubatch-size`, `mmproj-offload`, slots, device pinning) are in `docs/presets.md` and referenced
here rather than restated.

## 24 GB entry

`[Inkling-2-Mini.IQ4_XS.gguf]` in `presets/models_24GB_VRAM.ini`, sized at build 12939
(`0df4073`), where flash attention runs on Inkling's attention (*Build*):

- **`ctx-size` 262144 with `batch-size`/`ubatch-size` 1024**: the prefill knee (*Single-GPU
  ubatch*). 1374 MiB free at the lowest point through an image request, a 102400-token prompt and
  the Strata suite (*Measurements*).
- **`cache-type-k`/`cache-type-v` `q8_0`** with `flash-attn = true` (*KV cache*).
- **The DFlash2 drafter**, Q8_0, greedy, `spec-draft-n-max = 3`, draft KV `q8_0`, and
  `spec-draft-n-ubatch = 256` so the draft context does not inherit the target's ubatch
  (*DFlash2*).
- **Q8_0 projector on the GPU** (`mmproj-offload = true`), verified with a real image request.
- **`fit = off`**, every layer on the GPU, `load-mode = dio`.
- **Sampling** temperature 1.0, top-p 1.0, top-k 0, min-p 0; the embedded chat template, no
  `chat-template-file` (*Sampling and reasoning*).

## 16 GB + 8 GB entry

`[Inkling-2-Mini.IQ4_XS.gguf]` in `presets/models_16GB_8GB_VRAM.ini`, sized at build
b12925-14 (`0df4073`), where flash attention runs on Inkling's attention (*Build*):

- **`tensor-split = 1,8`**, so the 2060 holds only blocks that run once per token
  (*Dual-GPU placement*).
- **`cache-type-k`/`cache-type-v` `q4_0`**, the price of `1,8` at `ctx-size` 131072.
- **`batch-size`/`ubatch-size` 512**: prefill against the margin the drafter needs.
- **DSpark on CUDA0** (`spec-draft-device`), Q8_0, `spec-draft-n-max = 4`, draft KV `q4_0`
  (*DSpark on the dual-GPU entry*).
- **BF16 projector on CUDA0** (`mmproj-device`), verified with a real image request.
- **`fit = off`**, `load-mode = dio`, the same sampling as the 24 GB entry plus a pinned
  `reasoning-effort = high`, the template's own default.

## Model and quant

Thinking Machines' `thinkingmachines/Inkling-2-Mini`, Apache-2.0: a multimodal MoE of 26.4B
total and 3.4B active parameters, 128 routed experts with 8 used and no shared expert. GGUF arch
is `inkling2_loop`: 24 physical blocks, of which blocks 6-17 run three times with shared weights
(`loop.start` 6, `loop.end` 18, `loop.count` 3), so every token makes 48 layer visits. 20 blocks
are sliding-window (window 1024) and 4 are global; there is no RoPE, position enters as a learned
relative-position bias, and K, V and the attention output pass a short convolution whose state is
recurrent. `context_length` is 1048576.

- **The file is a local IQ4_XS, 14.38 GB.** Its metadata names the imatrix
  `Inkling-2-Mini.importance-matrix.gguf` (392 entries, 1770 chunks). Comparable published quants
  are larger: Unsloth `UD-IQ4_XS` 15.73 GB, bartowski `IQ4_XS` 15.09 GB, ggml-org `IQ4_NL`
  17.63 GB. Unsloth's root files are mainline layout since 2026-11-23; anything from
  `Old_Support/` needs their fork.
- **A file converted on 2026-11-24 needs no re-conversion.** Every Inkling change merged since is
  graph, kernel, parser or drafter work; `conversion/inkling2.py` gained only the DSpark class, the
  LoRA name map and NVFP4 pass-through, and the vocab fix #32799 (`ignore_merges`) applies at load.
- **NVFP4 pass-through (#33062) was not taken.** The checkpoint ships blocks 0-19's experts in
  NVFP4 and 20-23's in MXFP8. `convert_hf_to_gguf.py` keeps the NVFP4 experts at the default
  `--outtype auto`, but `llama-quantize` to IQ4_XS re-quantizes them unless each is pinned with
  `--tensor-type ...=nvfp4`. Published KLD puts such a file below IQ4_XS (ggml-org and Xylolabs
  cards, about 0.0026-0.0029 against 0.0037) for 1.3 GB or more, and NVFP4's 4.5 bpw runs through
  the generic W4A8 path off Blackwell. Neither tier has that memory to spare.
- **The dual-GPU drafter is exported from the checkpoint, not downloaded.**
  `windows_manage_large_language_models` does not export a drafter bundled inside a full model,
  so it is `convert_hf_to_gguf.py <src> --dspark --outtype bf16`, then `llama-quantize` to Q8_0,
  into `dspark-Inkling-2-Mini.Q8_0.gguf` (374 MiB). The converter reads the target's unembed from
  the source directory, so the full checkpoint must be on disk.

## Build

- **The arch needs b12600 (#32694) and the DSpark drafter b12720 (#32218).** Commit `36d818e`
  (build 12727) contains both. A build before b12611 (#32704) loads Unsloth's files but produces
  gibberish.
- **Flash attention on Inkling's attention needs #33053 and #33063**, both after `36d818e`: the
  graph passes the relative-position bias as an indexed bias, and the flash path now accepts one
  (`src/llama-graph.cpp:3228`). The submodule pins `0df4073`. The dual-GPU entry depends on it:
  at 131072 x 512 the dense fallback asks for 12885 MiB of compute buffer (*Attention and the
  compute buffer*), and the entry loads with 1.3 GB to spare instead.
- **The 24 GB entry's DFlash2 drafter needs #33073**, also contained in `0df4073`.

## Attention and the compute buffer

Measured at build 12727, before flash attention took the indexed bias; *Single-GPU ubatch* is
the same budget at `0df4073`.

- **Flash attention did not run on Inkling's own attention, so the dense KQ matrix set the memory
  budget.** `src/models/inkling2.cpp:380-394` passed the relative-position bias as `kq_b`, and
  `build_attn_mha` took the flash path only when `kq_b == nullptr` (`src/llama-graph.cpp:3168` at
  that build). The fallback materialises `kq` and `kq + kq_b` in F32 for all 24 heads: the CUDA0
  compute buffer is ~196 bytes per (context cell x ubatch token). Measured: 3221 MiB at
  131072 x 128 and at 65536 x 256, 3195 MiB at 262144 x 64, 6549 MiB at 65536 x 512, and
  131072 x 512 asks for 12885 MiB and fails to load.
- **ubatch cost prefill only mildly there, so context won.** On the same 48.7k-token prompt:
  ubatch 64 457 t/s, 128 418-489 t/s, 256 519 t/s, 512 572 t/s (*Measurements*; run-to-run noise
  is ~10 %). Generation does not move. With flash attention at `0df4073` this trade is gone.

## Single-GPU ubatch

Measured 2026-12-02 on the RTX PRO 5000 Blackwell Laptop 24 GB (display on the iGPU), build 12939
(`0df4073`): `ctx-size` 262144, `q8_0` KV, Q8_0 projector on the GPU, no drafter, `batch-size`
equal to `ubatch-size`. *Prefill* and *code* are a 32768-token source prompt with 512 greedy
tokens; *chat* is the mean of the four prompts of *DFlash2*. "Free" is the lowest free memory
sampled every 0.5 s.

| ubatch | Free (MiB) | Prefill 32K (t/s) | Code tg (t/s) | Chat tg (t/s) |
| ------ | ---------- | ----------------- | ------------- | ------------- |
| 64     | 4304       | 764               | 74.8          | 86.8          |
| 256    | 3968       | 1129              | 75.0          | 88.0          |
| 512    | 3472       | 1411              | 75.2          | 88.0          |
| 1024   | 2492       | 1577-1626         | 73.0-74.5     | 86.8-88.1     |
| 2048   | 558        | 1541              | 72.3          | 87.4          |

- **Flash attention gave back 3.4 GB at the old entry's 262144 x 64**: 4304 MiB free against 879.
  The KV cache is unchanged (4352 MiB global, 170 MiB SWA); the target's compute buffer at
  ubatch 1024 is 2883 MiB.
- **1024 is the knee.** Prefill doubles from 64 to 1024 and falls back at 2048, which costs a
  further 1.9 GB. Decode does not move.
- **The freed memory does not buy context.** Another 65536 cells cost 1088 MiB of `q8_0` KV and
  would leave about 290 MiB of the 1374 the entry keeps with its drafter (*DFlash2*); the drafter
  was worth more.

## KV cache

- **`q8_0`/`q8_0` halves the KV cache and costs nothing measurable.** Only the 8 global-layer
  visits grow with context: f16 4096 MiB at 131072 cells, q8_0 2176 MiB; the 40 SWA visits hold
  1280 cells, 200 MiB f16 or 106 MiB q8_0. At 131072 x 128 q8_0 left 3536 MiB free against f16's
  1466 MiB, at 71.7 / 68.9 t/s generation against 67.0 / 64.7. Unsloth's report that q8_0 used
  *more* VRAM than f16 on mainline does not reproduce on this build.
- **`flash-attn = true` is required.** A quantized V cache is refused without it
  (`src/llama-context.cpp:4534-4540`). `q8_0-q8_0` and `q4_0-q4_0` are compiled pairs
  (`docs/build_system.md` -> *CUDA build flags*).
- **The dual-GPU entry goes one step further to `q4_0`.** At `1,8` and `q8_0` the 4070 kept
  273 MiB, at `q4_0` 1518 MiB, at unchanged speed. K and V may differ here (not MLA); they are kept
  equal so no new FlashAttention pair is needed.

## Dual-GPU placement

Measured 2026-12-02 at b12925-14 (`0df4073`), 4070 Ti SUPER (CUDA1, display) plus 2060 SUPER
(CUDA0, PCIe 3.0 x4), `CUDA_DEVICE_ORDER=PCI_BUS_ID`, `ctx-size` 131072, BF16 projector on CUDA0,
`ubatch-size` 256, `q8_0` KV unless marked. Generation is greedy on raw source code after a 64,
8192 or 32768-token prompt; "free" is the lowest 4070 free memory sampled every 0.5 s.

- **`tensor-split` counts cache slots, not blocks.** The loop gives every visit its own KV and
  conv slot, so the layer split runs over 48 slots plus the output layer (`n_layer_all` in
  `src/llama-model.cpp`), while the weights live in the first 24 blocks. A ratio that hands the
  2060 a looped block costs that block three times per token:

  | `tensor-split` | tg 0 / 8K / 32K (t/s) | pp 8K (t/s) | Free (MiB) |
  | -------------- | --------------------- | ----------- | ---------- |
  | `1,4`          | 30 / 24 / 24          | 565         | 2221       |
  | `1,5`          | 33 / 30 / 30          | 665         | 1844       |
  | `1,6`          | 51 / 49 / 46          | 1005        | 566        |
  | `1,7`          | 47 / 50 / 47          | 985         | 900        |
  | `1,8`          | 64 / 65 / 64          | 1185        | 273        |
  | `1,10`, `q4_0` | 63 / 67 / 61          | 1235        | 865        |
  | `1,12`, `q4_0` | 61 / 65 / 57          | 1299        | 352        |

  Past `1,8` more weight on the 4070 buys nothing. `1,7` behaves like `1,6`, so the slot that
  tips over is not where block arithmetic puts it; measure a new ratio, do not interpolate.
- **Overriding experts onto the 2060 loses to a plain split.** `-ot ...=CUDA0` on the experts of
  7 to 12 run-once blocks with `tensor-split = 0,1` gives 53-59 t/s at 8K and 48-54 at 32K
  whatever the count: every overridden block crosses PCIe twice. Experts of 8 blocks on the CPU
  instead (`--device CUDA1`) give 48 t/s and 796 t/s prefill.
- **`ubatch-size` 512 with `batch-size` 512.** At `1,8` and `q4_0`, prefill at 8K / 32K is
  1191 / 1077 t/s at 256, 1744 / 1460 at 512 and 1930 / 1565 at 1024, with 1518, 1318 and
  839 MiB free. `batch-size = 512` is load-bearing: with the drafter loaded, the default 2048
  leaves the 4070 at 146 MiB and 512 at 365-492 MiB, the placement otherwise unchanged.
- **The order of the cards is part of the entry.** Without `CUDA_DEVICE_ORDER=PCI_BUS_ID` CUDA
  enumerates the 4070 first, `1,8` lands on the 2060, and the load fails allocating 10217 MiB on
  device 1. Launch through `load_env.ps1`.

## DSpark

- **The drafter that loads is Unsloth's root `dspark-Inkling-2-Mini-Q8_0.gguf`, 503,889,952
  bytes.** It carries `dflash.has_markov_context = true` and the unpadded 200058-row
  `markov_w1`; the 0.40 GB `_Old` file is padded to 201024 rows and fails `check_tensor_dims`.
  On the GPU it costs ~1.3 GB (469 MiB weights, 277 MiB KV at q8_0, 550 MiB compute), more than
  the 262144 entry's margin.
- **At build 12727 and temperature 1.0 every DSpark setting decoded slower than no drafter.** At
  131072 x 128, q8_0, the mean accepted length on the code probe was 2.71 at `n-max` 3, yet decode
  fell from 71.7 to 46.7 t/s; on prose acceptance was 13-30 %. `--spec-draft-sampling
  probabilistic`, the Inkling-specific temperature path, was slower still (23-41 t/s).
  Speculative decoding on this arch rolled back through context checkpoints of the recurrent conv
  state ("speculative decoding will use checkpoints" at load), a cost per draft round that plain
  decoding never pays.
- **Only greedy code gained there.** At temperature 0 and `n-max` 3: code 67.5 -> 83.7 t/s
  (+24 %, acceptance 67 %), prose 66.4 -> 51.0 t/s (-23 %, 27 %).
- **ngram-mod alone gained nothing** on these probes (66.5 / 62.2 / 51.3 t/s against
  71.7 / 68.9 / 53.4), within noise of a loss.
- **At `0df4073` on the 24 GB card DSpark still loses on chat.** It costs 469 MiB of weights,
  544 MiB of draft KV (it keeps a full-context cache, unlike DFlash2) and 1164 MiB of compute at
  `spec-draft-n-ubatch` 256, so it fits only at a target ubatch of 512: at 1024 the first request
  runs out of memory with 274 MiB left. There, against 86.8 t/s chat and 74.0 code without a
  drafter: `n-max` 2 78.7 / 97.1, 3 79.8 / 103.9, 4 73.7 / 109.4; probabilistic `n-max` 3 35.3 /
  101.1.

## DFlash2

- **The drafter is na0x2c6's `Inkling-2-Mini-DFlash2-Q8_0.gguf`, 537,695,040 bytes**, SHA-256
  `c2179daa877bbdca5d8ca87c8562296578e72840aa3b5eba60ac2fb54aef2d42`, converted from
  `incoai/Inkling-2-Mini-DFlash2` with the #33073 converter (the repository's
  `scripts/convert.sh` pins both source revisions). It lives in its own directory as
  `Inkling-2-Mini-DFlash2\dflash-Inkling-2-Mini-DFlash2.Q8_0.gguf`: a `--models-dir` scan skips
  files that start with `mtp-`, `dspark-` or `dflash-` (`common/preset.cpp:372`), and under the
  download's own name the directory showed up as a model that fails to load with `dflash
  requires ctx_other`. No Unsloth, bartowski or ggml-org conversion exists; a file whose
  parameter count equals the safetensors' 494,983,424 is unconverted (the converter trims the
  vocab and adds the embedding norm, 494,491,136), and maternion's copies before 2026-11-27 lack
  `token_embd_norm` and accept nothing.
- **It costs ~0.9 GB, less than half of DSpark**: 501 MiB weights, 24 MiB draft KV, 406 MiB compute
  at `spec-draft-n-ubatch` 256. Without that key the draft context takes the target's ubatch and
  the entry runs out of memory on the first request. The draft encoder is chunked to the draft
  ubatch (`common/speculative.cpp:705-719`), so a smaller value is safe.
- **Greedy `n-max` 3 is the only setting that beats no drafter on both probes.** Same setup as
  *Single-GPU ubatch* at 1024 with `spec-draft-n-ubatch` 256. *Chat* is four prompts at the entry's
  sampling, `reasoning-effort` high, 768 tokens each: a Python function, a database explanation, a
  travel plan and a timetable sum. *Code* is the 32K greedy probe:

  | Drafter               | Chat tg (t/s) | Accept    | Code tg (t/s) | Accept    | Free (MiB) |
  | --------------------- | ------------- | --------- | ------------- | --------- | ---------- |
  | none                  | 86.8-88.1     | n/a       | 73.0-74.5     | n/a       | 2492       |
  | `n-max` 2             | 94.2          | 0.46      | 96.9          | 0.84      | 1428       |
  | `n-max` 3             | 91.9-94.7     | 0.37      | 98.8-103.1    | 0.72      | 1424       |
  | `n-max` 4             | 90.4          | 0.30      | 102.6         | 0.68      | 1420       |
  | `n-max` 5             | 80.4          | 0.24      | 93.3          | 0.56      | 1418       |
  | `n-max` 7             | 77.7          | 0.21      | 102.9         | 0.51      | 1410       |
  | probabilistic 3, 5, 7 | 44.0-45.6     | 0.33-0.44 | 101.6-105.5   | 0.51-0.72 | 1410-1424  |

  No-drafter and `n-max` 3 are an A-B-B-A run plus one earlier pair; the rest are single runs.
- **The mean hides a split by content.** Per chat prompt at `n-max` 3: code 114-117 and the
  timetable sum 114 t/s against 86-87 without a drafter, the two prose prompts 68-74 against 87.
  Pure prose therefore decodes 15-22 % slower. `n-max` 2 halves the loss on one prose prompt and
  gives up 5 % on code; `n-max` 3 is also the llama.cpp default.
- **Probabilistic draft sampling halves chat speed** on both drafters. The vendor's acceptance
  lengths (4.96 tokens on GSM8K against DSpark's 3.52) are SGLang's at temperature 1.0 and
  `n-max` 7, and do not carry over: here `n-max` 7 accepts 21 % on chat.

## DSpark on the dual-GPU entry

- **At `0df4073` the drafter wins at temperature 1.0.** Same setup as *Dual-GPU placement* with
  `1,8`, `q4_0`, batch and ubatch 512 and the self-exported Q8_0 drafter on CUDA0. *Chat* is four
  mixed prompts at the entry's sampling, `reasoning-effort` high, 768 tokens each; *code* is
  greedy generation after a 32768-token source prompt:

  | Drafter             | Chat tg (t/s) | Accept | Code tg (t/s) | Free (MiB) |
  | ------------------- | ------------- | ------ | ------------- | ---------- |
  | none                | 59.0          | n/a    | 67.1          | 1445       |
  | `n-max` 2           | 69.5 / 70.5   | 0.571  | 84.5 / 83.8   | 509 / 421  |
  | `n-max` 3           | 68.1          | 0.459  | 93.6          | 365        |
  | `n-max` 4           | 72.6 / 72.5   | 0.426  | 99.8 / 98.6   | 395 / 433  |
  | `n-max` 3, Q4_0     | 67.5          | 0.446  | n/a           | 450        |

  Pairs are an A-B-B-A run; the second of each adds a 100K-token fill (57.2 t/s at `n-max` 4,
  893 t/s prefill) and an image request. Two runs without a drafter at batch 2048 bracketed the
  sweep at 60.2 and 60.7 t/s. Which of the build, the drafter file or the hardware turned the
  24 GB result around is not isolated.
- **The drafter goes on the 2060.** On CUDA1 at `n-max` 3 it gave 63.8 t/s against 66.9 on
  CUDA0, and there it competes for the memory this entry is short of.
- **`n-max` 4 rides the display margin.** Its lowest 4070 free memory was 395-433 MiB against the
  ~400 MiB floor (`docs/presets.md` -> *Device pinning and multi-GPU*); `n-max` 2 gives about
  80 MiB back for 3-4 % of chat speed.
- **No ngram-mod, no probabilistic draft sampling.** At `n-max` 5 (drafter on CUDA1, batch 2048)
  adding ngram-mod measured 58.7 against 58.5 t/s, and probabilistic sampling 23.7 t/s. `n-max` 5
  and 7 alone fell to 58.5 and 55.5. `spec-draft-p-min` must stay 0: the Inkling export has no
  confidence head and the drafter throws.

## Sampling and reasoning

- **Use temperature 1.0, top-p 1.0, top-k 0, min-p 0.** The vendor's `generation_config.json`
  sets only temperature 1.0; the rest is Unsloth's recommendation.
- **Reasoning is always on; the effort defaults to the template's `high`.** `reasoning_effort` maps
  `none`/`minimal`/`low`/`medium`/`high`/`xhigh`/`max` to 0.0-0.99 and the embedded template
  defaults to `high` (0.9). Even 0.0 still thinks. Clients set it per request; the vendor warns
  of reasoning loops, so clients should cap `max_tokens`. Tool calls parse through the
  dedicated Inkling handler: a `get_weather` request returned `finish_reason = tool_calls` with
  arguments `{"city":"Berlin"}`.
- **No `context-shift`, no `swa-full`, no `image-min-tokens`.** The log-scaled position term reads
  the absolute position, so a shift changes what the global layers see; `swa-full` would grow 40
  window slots to full context; the `inkling2v` preprocessor only shrinks images.

## Measurements

Measured 2026-11-25 on the RTX PRO 5000 Blackwell Laptop 24 GB (display on the iGPU), build 12727
(`36d818e`), `Inkling-2-Mini.IQ4_XS.gguf`. Base flags: `parallel` 1, `kv-unified`, `fit = off`,
`n-gpu-layers -1`, `flash-attn = on`, `threads` 24, no projector unless noted. Probes, each
`reasoning_effort` `low`, seed 42: *code* (red-black tree, 1024 tokens), *prose* (essay, 1024
tokens), *long* (48,743-token prompt of this repository's docs, 512 tokens). Speed is the
server's `timings`, one run per arm.

| Arm                 | KV   | Ctx x ubatch  | Free after load MiB | Code tok/s | Prose tok/s | Long prefill tok/s | Long decode tok/s |
| ------------------- | ---- | ------------- | ------------------: | ---------: | ----------: | -----------------: | ----------------: |
| f16 131k ub512      | f16  | 131072 x 512  |       does not load |            |             |                    |                   |
| f16 131k ub256      | f16  | 131072 x 256  |       does not load |            |             |                    |                   |
| f16 131k ub128      | f16  | 131072 x 128  |                1466 |      67.00 |       64.66 |              417.5 |             50.63 |
| f16 65k ub512       | f16  | 65536 x 512   |                 380 |      71.74 |       75.33 |              572.4 |             53.75 |
| f16 65k ub256       | f16  | 65536 x 256   |                3537 |      70.94 |       70.88 |              519.0 |             50.98 |
| q8 131k ub128       | q8_0 | 131072 x 128  |                3536 |      71.66 |       68.88 |              435.6 |             53.42 |
| + projector         | q8_0 | 131072 x 128  |                3119 |      70.02 |             |              489.2 |             53.63 |
| + projector         | q8_0 | 196608 x 128  |                 447 |      73.66 |             |              500.7 |             52.83 |
| + projector, entry  | q8_0 | 262144 x 64   |                 879 |      71.64 |             |              457.3 |             55.63 |

Speculative arms at q8_0, 131072 x 128, draft KV q8_0, temperature 1.0 (acceptance in brackets):

| Arm                          | Free after load MiB | Code tok/s    | Prose tok/s   | Long prefill tok/s | Long decode tok/s |
| ---------------------------- | ------------------: | ------------- | ------------- | -----------------: | ----------------: |
| none                         |                3536 | 71.66         | 68.88         |              435.6 |             53.42 |
| ngram-mod                    |                3456 | 66.54         | 62.19         |              434.5 |             51.28 |
| DSpark `n-max` 2             |                2317 | 64.78 (54 %)  | 54.92 (30 %)  |              355.6 |             35.03 |
| DSpark `n-max` 3             |                2313 | 46.70 (57 %)  | 31.49 (21 %)  |              394.0 |             37.42 |
| DSpark `n-max` 4             |                2298 | 58.95 (37 %)  | 43.62 (19 %)  |              405.1 |             40.32 |
| DSpark `n-max` 5             |                2296 | 51.44 (24 %)  | 39.61 (13 %)  |              442.3 |             40.26 |
| DSpark `n-max` 3 + ngram-mod |                2252 | 69.93 (54 %)  | 47.98 (21 %)  |              465.0 |             40.87 |
| DSpark probabilistic 3       |                2252 | 34.28 (50 %)  | 26.38 (28 %)  |              466.9 |             25.27 |
| DSpark probabilistic 5       |                2246 | 41.21 (66 %)  | 23.48 (18 %)  |              413.5 |             23.69 |

- **The code and prose rows carry reasoning of varying length**, so a single row can swing by
  ~20 % (`n-max` 3 against `n-max` 3 + ngram-mod on code); the sign of the DSpark result holds
  across all seven arms.
- **The 24 GB entry through the router** (build 12939, `--models-max 1`): `n_ctx_slot = 262144`,
  `draft-dflash2` with `n_max=3`, loaded in 8.1 s with 1546 MiB free. The lowest free memory was
  1422 MiB after an image request (123 tokens, `7391` read correctly), 1376 MiB through a
  102400-token greedy completion and 1374 MiB through the Strata suite. At that depth prefill ran
  at 968 t/s and decode at 60.7 t/s with 159 of 288 draft tokens accepted. A `get_weather` request
  still returned `finish_reason = tool_calls`.
- **The dual-GPU entry through the router** (`load_env.ps1`, `--models-max 1`): loaded on first
  request, 77.0 t/s with 451 of 928 draft tokens accepted, 618 MiB free on the 4070 afterwards;
  the image request ran at about 400 t/s prefill on the 2060 and described the test image
  correctly.

## Strata suite

The quick benchmark ai_strata and ai_basalt run (`benchmark.ps1`, `docs/build_system.md` ->
*Strata benchmark*), 3 runs, medians, temperature 0, thinking requested off:

| Server              | Hardware, model                                          | Chat decode | 16K prompt | Agent decode | Agent cache hit |
| ------------------- | -------------------------------------------------------- | ----------- | ---------- | ------------ | --------------- |
| llama.cpp `0df4073` | 4070 Ti SUPER + 2060 SUPER, the dual-GPU entry           | 61.9 tok/s  | 1664 tok/s | 67.9 tok/s   | 69.2 %          |
| llama.cpp `0df4073` | RTX PRO 5000 Blackwell Laptop 24 GB, the 24 GB entry     | 102.1 tok/s | 1883 tok/s | 95.2 tok/s   | 69.2 %          |
| Basalt `a388da24`   | RTX PRO 5000 Blackwell Laptop 24 GB, NVFP4 + Q8 pack     | 149.3 tok/s | 4731 tok/s | 143.8 tok/s  | 69.3 %          |

The Basalt row is ai_basalt's README. Basalt runs only on Blackwell; against the dual-GPU row it
differs in hardware, weights and engine, against the 24 GB row in weights and engine only. The
cache hit depends on the server's prompt reuse alone and compares directly. Both llama.cpp rows
run the DSpark or DFlash2 drafter, which pays most at Strata's temperature 0. On the dual-GPU
entry chat decode spread 53.6-67.0 tok/s and agent decode 59.8-97.2, chat first token 0.25 s; on
the 24 GB entry 87.6-117.9 and 69.9-112.2, chat first token 0.22 s. The first dual-GPU run went
through `localhost` and paid about 2 s per request (`docs/build_system.md` -> *Strata benchmark*);
it also read lower engine speeds, 48.1 tok/s chat decode and 1589 tok/s 16K prompt, for a reason
not isolated.

## Not done

- **No 16 GB single-card entry.** Unsloth's `UD-IQ3_XXS` or `UD-Q3_K_XL` are the starting quants;
  with flash attention now on, the compute-buffer arithmetic above no longer sizes it.
- **DFlash2 on the dual-GPU entry is untested.** It costs less than half of DSpark's memory, which
  is what that entry is short of.
- **No adaptive drafting.** A client that knows it is asking for prose would decode faster without
  the drafter, but the per-request `speculative.*` fields are compiled out at `0df4073`
  (`tools/server/server-schema.cpp:200-201`), so neither the preset nor the client can switch it.
- **The 24 GB chat probe is four prompts with fixed seeds**; acceptance on long agentic sessions is
  inferred from Strata's agent turns only.
