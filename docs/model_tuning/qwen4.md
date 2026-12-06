# Qwen4-35B-A3B

Per-model rationale behind the `Qwen4-35B-A3B` entry in `presets/*.ini`, with the measured numbers
each decision rests on. Not auto-loaded into the agent context; read on demand. Cross-model rules
are in `docs/presets.md`; the architecture's shared mechanisms are in
`docs/model_tuning/qwen3.8-flash-next.md` and referenced here rather than restated.

Arch `qwen4exp`, the one Qwen3.8-Flash-Next runs, at smaller widths: 40 blocks (30 gated-delta-net,
10 QSA sparse attention at 3, 7, ..., 39), `n_embd` 2048, 256 experts with 8 used and one shared,
4 hyper-connection streams, a 20.5 B-parameter n-gram table (`per_layer_token_embd`, 128 wide) on
block 1, one MTP block as `blk.40`, a `qwen3vl_merger` projector and `context_length = 1048576`.
Upstream support starts at b12969 (#33626); a lower build has no `qwen4` pre-tokenizer.

## Quantization

- **Self-quantized from `Qwen/Qwen4-35B-A3B` (BF16)** by `windows_manage_large_language_models`, whose
  `tensor_types/Qwen4-35B-A3B.txt` holds the per-tensor types. The result, read back with
  `GGUFReader`:

  | Tensors                                                           | Type        | GiB   |
  | ----------------------------------------------------------------- | ----------- | ----: |
  | Routed experts, blocks 0-39                                       | IQ4_XS      | 15.94 |
  | Attention, GDN `attn_qkv_gate` / `ssm_out`, shared expert, `hc_*` | Q8_0        |  1.75 |
  | MTP block: experts / everything else                              | Q4_0 / Q8_0 |  0.48 |
  | `output`                                                          | Q6_K        |  0.39 |
  | `per_layer_token_embd` and `token_embd`                           | Q8_0        | 20.77 |
  | Routers, `ssm_beta_alpha`, norms / indexer, `ple_conv1d`          | F32 / BF16  |  0.12 |
  | **Total**                                                         |             | 39.45 |

  Everything but the last two embedding tables, 18.68 GiB, is what competes for VRAM.
- **The importance matrix runs over all of `calibration_datav5.txt` with `--nextn`.** 15 of 31,488
  expert slices stayed without data, against 735 of 30,720 that 20 wikitext chunks left on
  Qwen3.6-35B-A3B; `--nextn` gives the MTP block data instead of a blanket Q4_0 pin.
- **`ple_conv1d` stays BF16.** llama-imatrix records it with 32768 values against a 4-wide row, and
  any conversion, the F16 fallback included, makes llama-quantize abort on the size mismatch
  (`src/llama-quant.cpp:3678-3681`) after it has written about 22 GB of an unreadable file.
- **The n-gram table is Q8_0, which costs no speed.** It is read lazily, 16 rows a token. Against a
  file identical except for an IQ4_NL table (A B A B, same entry):

  | Table  | Decode t/s, three prompts | Prefill t/s, 30928 tokens |
  | ------ | ------------------------- | ------------------------: |
  | IQ4_NL | 112.5 / 118.8 / 115.0     |                    2767.6 |
  | Q8_0   | 115.0 / 116.6 / 116.7     |                    2776.7 |

  Both rows are the second of two runs per file, so both read a warm page cache.

## The 24 GB entry

Measured 2026-12-06 on b13016, RTX PRO 5000 Blackwell Laptop 24 GB, Core Ultra 9 285HX, 192 GB
DDR5, through the router with `--models-max 1`. Probe: three 512-token completions at the preset's
sampling with seed 42, then one 30928-token prompt with 128 generated:

| Arm                                  | Decode t/s                | Prefill t/s, 30928 | Decode after 30928 | Free after load |
| ------------------------------------ | ------------------------- | -----------------: | -----------------: | --------------: |
| **shipped**: ctx 131072, q8_0, MTP 1 | **115.2 / 115.4 / 117.5** |         **2757.8** |           **91.4** |     **934 MiB** |
| `ngram-mod` only                     | 111.6 / 113.2 / 117.1     |             3133.2 |               83.0 |        2136 MiB |
| f16 K and V                          | 105.8 / 112.6 / 107.5     |             1809.4 |               96.1 |         940 MiB |
| ctx 65536                            | 131.9 / 128.7 / 129.2     |             2931.4 |              100.5 |        2234 MiB |
| batch and ubatch 2048                | 100.5 / 103.2 / 101.5     |             2542.3 |               77.7 |         758 MiB |
| ctx 262144                           | 92.1 / 88.6 / 81.6        |             1134.4 |               73.6 |         936 MiB |

The shipped arm ran first and last; its repeat read 114.7 / 116.4 / 116.4 and 2771.7.

- **`fit = on` moves expert fractions to the CPU at every context**, which is why context costs
  decode: 65536 gains 12 % over 131072, 262144 loses 25 %. 131072 ships as the reach a long agent
  session needs; a client that never goes past 64K is faster on a copy of the entry at 65536.
- **MTP at depth 1 is even at short context and worth 10 % after 31K**, accepting 67-68 % of its
  drafts; it costs 1.2 GiB that `fit` takes back from the experts and 12 % of long prefill. Depth 2
  and up are reported to crash on CUDA (#33673, open), so 1 ships.
- **f16 K and V lose everywhere but decode after 31K (+5 %).** Only an f16 cache takes the CUDA MMA
  kernel's sparse gather on decode; q8_0 decodes on the vector kernel, which scans every cell
  (`ggml/src/ggml-cuda/fattn.cu:787-818`). At these depths the doubled cache costs more than the
  gather saves, and long prefill drops by a third.
- **ubatch stays at the default 512.** The entry is mostly GPU-resident, so a larger compute buffer
  only displaces experts (`docs/presets.md` -> *batch-size and ubatch-size*).
- **`load-mode = mmap`, `no-host = true` and `fit` are Flash-Next's mechanism**
  (`docs/model_tuning/qwen3.8-flash-next.md`): `dio` would read the 20 GiB table that mmap leaves
  lazy.
- **CLIP stays on the CPU.** 934 MiB free leaves no room for the projector; a 1097-token image
  request read at 114 t/s and returned `7391` correctly.
- **The template pin is upstream's `Qwen4-35B-A3B.jinja`, not the fixed Qwen template**, whose default
  effort `medium` this model's template rejects. It accepts `xhigh`, `high`, `low` and `off` only;
  a client sending `reasoning_effort: "medium"` gets HTTP 400.
- **No `reasoning = on`.** It pins `enable_thinking = true` into the template context, so a request
  asking for `reasoning_effort: "none"` still renders with thinking while the parser expects none.
  The default `auto` already turns thinking on for this template.
- **With `draft-mtp` a sequence keeps one recurrent row**, not `1 + n_rs_seq`: `qwen4exp` rolls back
  by replay, which widens the conv history by the pending tokens instead
  (`src/llama-memory-recurrent.cpp:109-147`).

## Strata suite

`benchmark.ps1`, 3 runs, medians, temperature 0: chat decode 131.4 tok/s, 16K prompt 3118 tok/s,
agent decode 167.4 tok/s, agent cache hit 70.7 %. Basalt's published Qwen4-35B-A3B figures are on
an RTX 5090 and an RTX 5060 Ti, with an NVFP4 pack built from the BF16 checkpoint; no Basalt row on
this card exists yet.

## Not done

- **No 16 GB or dual-GPU entry.** Neither card was available; the CUDA 13 MMQ failure on sm_75 and
  sm_89 (#33687) is unverified there.
- **No Basalt measurement on this card**, and no quality comparison against Unsloth's or bartowski's
  quants.
