# gemma-4

Per-model rationale behind the `gemma-4-*` entries in `presets/*.ini`. Not auto-loaded into the
agent context; read on demand. Cross-model rules are in `docs/presets.md`.

- **All gemma-4 entries pin `chat-template-file = vendor\llama.cpp\models\templates\google-gemma-4-31B-it.jinja`.**
  This is Google's fixed official template as aligned by upstream (#21704) — the exact
  file upstream's `tests/test-chat.cpp` locks against the native gemma4 chat handler
  (`vendor/llama.cpp/common/chat.cpp:1216`), so parser and template always come from the
  same submodule commit (each rebuild resets the submodule to master, mirroring the built
  binary). GGUF-embedded templates from conversions predating Google's template fixes
  lack the `{#- OpenAI Chat Completions:` marker; llama.cpp then logs "detected an
  outdated gemma4 chat template" and rewrites messages via C++ compatibility workarounds
  (`common/chat.cpp:2250-2258`) — the pin avoids that path. One file covers the whole
  series (12B / 26B-A4B / 31B, incl. `<|image|>`/`<|audio|>` placeholders), and
  `reasoning = on` maps to the template's `enable_thinking` kwarg
  (`common/arg.cpp:3167-3175`), so no `chat-template-kwargs` are needed. Unlike the Qwen
  template, past `<|channel>thought` blocks are *stripped* from history by design —
  Gemma 4 is trained that way — so cross-turn KV-prefix invalidation is inherent
  (`ctx-checkpoints` mitigates); do not add a preserve-thinking hack. If startup fails
  reading the template after a rebuild, check whether upstream moved
  `models/templates/` — see `docs/build_system.md` -> *Upstream path dependencies*.

- **Never set `image-min-tokens` on a gemma-4 entry.** It is a `qwen3vl_merger` projector key;
  gemma-4 uses a different projector — `docs/model_tuning/qwen.md`.

- **Never lower `ubatch-size` below one image's token count on a gemma-4 entry.** gemma-4 is one of
  the three projectors for which `mtmd_decode_use_non_causal()` returns true (`GEMMA3`, `GEMMA4V`,
  `GEMMA4UV` — `tools/mtmd/mtmd.cpp:2107-2120`), so image tokens are attended bidirectionally and
  the whole image has to sit inside a single microbatch. `tools/mtmd/mtmd-helper.cpp:98-101` carries
  the upstream caveat verbatim: *"need to make sure only one image is processed at a time, and
  n_ubatch must be enough to hold the image"* — it is a TODO, not an assertion, so exceeding it
  degrades the image silently rather than failing. This is why the `ubatch-size = 256` that the
  dual-GPU Muse Glimmer entry uses to claw back VRAM cannot be copied here
  (`docs/model_tuning/muse-glimmer.md`): that projector decodes causally and may span microbatches,
  gemma-4 may not.

## MedGemma 2

`google/medgemma-2-26B-A4B-it` is gemma-4-26B-A4B with unchanged architecture, so every rule above
applies. It was trained and evaluated with 1120 tokens per image, against the 280 `GEMMA4V` defaults
to (`tools/mtmd/mtmd-model.cpp:648-649`).

- **Quantized by `windows_manage_large_language_models` with
  `tensor_types/medgemma-2-26B-A4B-it.txt`**: attention and the dense FFN Q8_0, `ffn_gate_up_exps`
  IQ4_XS, `ffn_down_exps` IQ4_NL (704 wide, so not a 256-block type), `token_embd` Q6_K; 13.77 GB.
  The importance matrix covers all 822 chunks of `calibration_datav5.txt`.
- **`image-max-tokens = 1120` with `ubatch-size = 2048`.** The server caps the image budget at
  `ubatch-size` for a non-causal projector (`tools/server/server-context.cpp:1408-1421`). Images keep
  their native size up to the cap: a 1600x1600 image read as 1121 tokens, a 512x256 one as 97.
- **`mmproj-offload = true` on 24 GB.** The entry is GPU-resident with `fit = off` and leaves
  6026 MiB free with CLIP on the CPU; on the GPU it reads the 1121-token image at 654 t/s instead of
  32 t/s and leaves 4108 MiB free after the request.
- **Measured on the 24 GB entry** (b13016, RTX PRO 5000 Blackwell Laptop 24 GB, the probe of
  `docs/model_tuning/qwen4.md`): 122.3 / 122.0 / 121.6 t/s decode, 4483 t/s prefill and 88.8 t/s
  decode after a 31655-token prompt. Strata suite: chat decode 294.9 tok/s, 16K prompt 5315 tok/s,
  agent decode 983.1 tok/s, agent cache hit 69.0 %; `ngram-mod` drafts most of its temperature-0
  turns.
- **Not done:** no 16 GB or dual-GPU entry, no drafter (no MedGemma assistant model exists), and no
  medical-text quality check of the quant.
