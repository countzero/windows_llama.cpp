# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).


## [1.71.1] - 2027-01-01

### Fixed
- [Tooling] Allow OpenCode to edit the repository's own files, which the deny rules block since OpenCode 2.7.0


## [1.71.0] - 2026-12-06

### Added
- [Presets] Add a MedGemma 2 26B-A4B IQ4_XS entry with 1120-token images to the 24 GB tier


## [1.70.0] - 2026-12-06

### Added
- [Presets] Add a Qwen4-35B-A3B IQ4_XS entry with MTP drafting to the 24 GB tier
- [Documentation] Add docs/model_tuning/qwen4.md

### Fixed
- [Documentation] Correct the recurrent-state rows a Qwen3.8-Flash-Next sequence keeps under MTP drafting


## [1.69.0] - 2026-12-06

### Changed
- [Vendor] Bump llama.cpp submodule to fac2b15 (b13016) for Qwen4-35B-A3B #33626


## [1.68.0] - 2026-12-05

### Changed
- [Build] Install the Python dependencies even when the CMake build fails, and fail the run afterwards


## [1.67.0] - 2026-12-05

### Removed
- [Build] Remove the qwen4exp converter patch, which no longer applies on top of the upstream fix #33626


## [1.66.1] - 2026-12-02

### Fixed
- [Presets] Rename the 24 GB Inkling-2-Mini entry's DFlash2 drafter to dflash-Inkling-2-Mini-DFlash2.Q8_0.gguf so a models-dir scan no longer offers it as a model


## [1.66.0] - 2026-12-02

### Changed
- [Presets] Retune the 24 GB Inkling-2-Mini entry for flash attention with ubatch 1024 and the DFlash2 drafter


## [1.65.0] - 2026-12-02

### Changed
- [Examples] Rename examples\benchmark.ps1 to examples\llama-bench.ps1, leaving benchmark.ps1 in the repository root as the only script of that name

### Fixed
- [Docs] Correct AGENTS.md, which described examples\benchmark.ps1 as a perplexity script; it runs llama-bench


## [1.64.0] - 2026-12-02

### Removed
- [Presets] Remove the Muse-Glimmer-30B entry from the 16 GB + 8 GB tier


## [1.63.0] - 2026-12-02

### Changed
- [Benchmark] Move examples\strata-bench.ps1 to benchmark.ps1 in the repository root, writing to .tmp\bench\ like the benchmark.ps1 of ai_strata and ai_basalt
- [Benchmark] Benchmark the model the router has loaded when benchmark.ps1 is given no -model


## [1.62.0] - 2026-12-02

### Added
- [Examples] Add strata-bench.ps1, which runs Strata's quick benchmark suite against one model of the router so its numbers compare with ai_strata and ai_basalt


## [1.61.0] - 2026-12-02

### Added
- [Presets] Add an Inkling-2-Mini IQ4_XS entry with its DSpark drafter to the 16 GB + 8 GB tier

### Changed
- [Vendor] Bump llama.cpp submodule to 0df4073 for flash attention on Inkling 2 #33063

### Fixed
- [Docs] Correct the claim that flash attention never runs on Inkling 2's attention


## [1.60.0] - 2026-11-25

### Added
- [Presets] Add an Inkling-2-Mini IQ4_XS entry to the 24 GB tier
- [Docs] Add docs/model_tuning/inkling-2.md

### Changed
- [Vendor] Bump llama.cpp submodule to 36d818e for Inkling 2 and its DSpark drafter #32218


## [1.59.0] - 2026-10-21

### Added
- [Docs] Add docs/releases.md


## [1.58.0] - 2026-10-21

### Added
- [Presets] Add a DeepSeek-V4.1-Flash-1017 UD-IQ2_XXS entry to the 24 GB tier
- [Docs] Add docs/model_tuning/deepseek-v4.1-flash.md


## [1.57.0] - 2026-10-21

### Changed
- [Presets] Switch the 24 GB Qwen3.8-Flash-Next entry to Unsloth's UD-IQ4_XS with the BF16 projector and ngram-mod only, renamed to Qwen3.8-Flash-Next-UD-IQ4_XS
- [Docs] Correct the claim that Unsloth's separate Qwen3.8-Flash-Next MTP head carries ratio 0 for its block


## [1.56.0] - 2026-10-21

### Changed
- [Presets] Move the 24 GB tier's model paths from D:\AI\LLM\gguf to E:\AI\LLM\gguf

### Removed
- [Presets] Remove the DeepSeek-V4-Flash-0731, DeepSeek-V4-Flash-0731+DSpark, Muse-Glimmer-30B, Ling-3.0-tiny and MiniCPM5-2B entries from the 24 GB tier


## [1.55.0] - 2026-10-20

### Added
- [Tooling] Add the worktree-guard OpenCode plugin, which limits the built-in `session_move` to the main tree and `.worktrees/<branch-slug>`

### Changed
- [Tooling] Port the OpenCode edit permissions to the OpenCode V2 rule array
- [Agents] Read the OpenCode session ID from `OPENCODE_SESSION_ID`

### Removed
- [Tooling] Remove the `worktree_enter` OpenCode tool, replaced by the built-in `session_move`
- [Tooling] Remove the OpenCode session-id-injector plugin


## [1.54.2] - 2026-10-16

### Changed
- [Presets] Set reasoning to auto on the 24 GB Ternary-Bonsai-2-27B entry so clients can turn thinking off


## [1.54.1] - 2026-10-16

### Fixed
- [Presets] Remove the ignored models-max key from the [*] sections and pass --models-max 1 on every router launch
- [Config] Set LLAMA_ARG_MODELS_MAX=1 in .env.example


## [1.54.0] - 2026-10-15

### Changed
- [Presets] Raise batch-size and ubatch-size to 2048 on the 24 GB Qwen3.8-Flash-Next entry
- [Vendor] Bump llama.cpp submodule to 23deec0
- [Docs] Correct the claim that the DeepSeek dspark sidecar cannot run on a 24 GB card


## [1.53.0] - 2026-10-13

### Added
- [Skills] Add the pr-audit skill with its reviewer and verifier agents
- [Skills] Add the trim-prose skill
- [Tooling] Add the `worktree_enter` OpenCode tool and `docs/worktrees.md`

### Changed
- [Docs] Add shared-working-tree rules and ban scratch files in the OS temp directory

### Removed
- [Skills] Remove the pr-code-review skill, replaced by pr-audit


## [1.52.0] - 2026-10-13

### Added
- [Presets] Add Ternary-Bonsai-2-27B Q2_0 entry with MTP to 16 GB + 8 GB tier

### Changed
- [Docs] Replace the agent background-launch recipe with one that opens no window


## [1.51.0] - 2026-10-13

### Added
- [Presets] Add Ternary-Bonsai-2-27B Q2_0 entry with MTP to 16 GB tier

### Changed
- [Vendor] Bump llama.cpp submodule to 9d7d504


## [1.50.0] - 2026-10-12

### Changed
- [Presets] Add MTP speculative decoding to the 24 GB Ternary-Bonsai-2-27B entry


## [1.49.0] - 2026-10-12

### Added
- [Presets] Add Ternary-Bonsai-2-27B Q2_0 entry to 24 GB tier

### Changed
- [Vendor] Bump llama.cpp submodule to 08ffba2 for the Bonsai 2 Hadamard runtime #29600


## [1.48.0] - 2026-10-05

### Changed
- [Presets] Retune the 16 GB Qwen3.8-Flash-Next entry to ctx-size 131072, batch-size and ubatch-size 2048, fit-target 2048 and threads 24


## [1.47.0] - 2026-10-02

### Changed
- [Presets] Raise batch-size and ubatch-size to 1024 on the 24 GB Qwen3.8-Flash-Next entry


## [1.46.0] - 2026-10-02

### Changed
- [Presets] Enable the built-in MTP head with spec-draft-n-max 2 on the 24 GB Qwen3.8-Flash-Next entry


## [1.45.0] - 2026-10-02

### Added
- [Build] Add a patch so qwen4exp conversion keeps its sparse-attention layers under the pinned transformers

### Changed
- [Vendor] Bump llama.cpp submodule to 207bdab for the Qwen3.8-Flash-Next MTP head #29761


## [1.44.0] - 2026-09-19

### Removed
- [Agents] Remove the CLAUDE.md import shim, replaced by native AGENTS.md support in Claude Code v2.1.277


## [1.43.0] - 2026-09-15

### Changed
- [Presets] Lower the Qwen3.8-Flash-Next dual-GPU ctx-size to 131072
- [Presets] Add batch-size and ubatch-size 2048 to the Qwen3.8-Flash-Next dual-GPU entry
- [Presets] Pin the Qwen3.8-Flash-Next dual-GPU entry to CUDA1 with a local main-gpu override
- [Presets] Raise the Qwen3.8-Flash-Next dual-GPU fit-target to 2048


## [1.42.0] - 2026-09-13

### Added
- [Presets] Add Qwen3.8-27B IQ4_XS entries to the 16 GB and dual-GPU tiers
- [Presets] Add Qwen3.8-27B-Uncensored IQ4_XS entry to the dual-GPU tier
- [Presets] Add Qwen3.8-Flash-Next IQ4_XS entries to the 16 GB and dual-GPU tiers
- [Presets] Add Muse-Glimmer-30B IQ4_XS entry to the dual-GPU tier
- [Presets] Add Ling-3.0-tiny IQ4_XS entry to the 24 GB tier
- [Presets] Add MiniCPM5-2B IQ4_XS entry to the 24 GB tier
- [Configuration] Add .env configuration for the router-mode launch environment
- [Configuration] Add .env.example template
- [Configuration] Add load_env.ps1 to load .env into the current session
- [Configuration] Note the R615 minimum driver for CUDA_SCALE_LAUNCH_QUEUES with CUDA graphs
- [Configuration] Carry a commented CUDA_VISIBLE_DEVICES pin for the two presets that do not pin devices
- [Documentation] Add a conventions reference at docs/conventions.md
- [Documentation] Add Ling 3.0 tuning notes
- [Documentation] Add MiniCPM5 tuning notes

### Changed
- [Build] Replace the deprecated GGML_CUDA_FA_ALL_QUANTS flag with GGML_CUDA_FA_QUANTS narrowed to the three K/V pairs the presets use
- [Build] Retarget the torch override to 2.11.0+cu130
- [Build] Bump the transformers override to 5.16.1
- [Build] Pin the numpy override to the 2.2 line that upstream pins
- [Presets] Lower the Qwen3.8-Flash-Next 24 GB ctx-size to 262144 and parallel to 1
- [Presets] Lower the Qwen3.8-Flash-Next 24 GB fit-target to 1024
- [OpenCode] Export SESSION_ID through the shell environment instead of the system prompt
- [Documentation] Split docs/model_tuning.md into one file per model family under docs/model_tuning/
- [Documentation] Move the no-host, fit, swa-full and context-shift mechanisms into docs/presets.md
- [Vendor] Bump llama.cpp submodule to b10948

### Removed
- [Presets] Drop the Qwen3.6-27B entries from the 16 GB, 24 GB and dual-GPU tiers
- [Presets] Drop the Qwen3.6-35B-A3B entries from the 16 GB, 24 GB and dual-GPU tiers
- [Presets] Drop the Qwen3.6-27B-uncensored-heretic-v2 entry from the dual-GPU tier
- [Presets] Drop the gemma-4-12B-it-qat-q4_0 entry from the 24 GB tier
- [Presets] Remove kv-unified from the Qwen3.8-Flash-Next 24 GB entry

### Fixed
- [Build] Abort the rebuild when CMake configuration or compilation fails instead of reporting success
- [Build] Restore the caller's working directory when the rebuild aborts
- [Build] Abort the rebuild when a Python dependency step fails
- [Documentation] Correct the flash-attention fallback from a CPU-backend collapse to an f16 K/V conversion above b10876
- [Documentation] Widen the identical-cache-type trap from deepseek4 to any MLA entry
- [Documentation] Fix the grammar example in the README that dropped its last flag onto a separate command


## [1.41.0] - 2026-08-28

### Added
- [Presets] Add Qwen3.8-27B IQ4_XS entry to the 24 GB tier
- [Presets] Add Qwen3.8-Flash-Next IQ4_XS entry to the 24 GB tier
- [Presets] Pin chat-template-file on the Qwen3.8-27B entry
- [Presets] Pin reasoning-effort to medium on all Qwen 3.6 and Bonsai entries
- [Presets] Pin reasoning-effort to xhigh on the Qwen3.8 entries
- [Agents] Add session-retrospective skill for routing session learnings into AGENTS.md and docs/
- [Agents] Inject SESSION_ID at session start for Claude Code and OpenCode
- [Build] Apply patches from ./patches to the llama.cpp submodule after checkout
- [Build] Abort the build when a local patch no longer applies
- [Documentation] Add an always-on trap index and a docs reference table to AGENTS.md

### Changed
- [Documentation] Move the preset rationale out of AGENTS.md into docs/presets.md and docs/model_tuning.md
- [Documentation] Move the build-system rationale out of AGENTS.md into docs/build_system.md
- [Vendor] Bump Qwen-Fixed-Chat-Templates submodule to v22.4
- [Vendor] Bump llama.cpp submodule to b10660 for Qwen3.8-Flash-Next support #27742
- [Presets] Override the Muse-Glimmer-30B context_length metadata to 262144
- [Presets] Raise Muse-Glimmer-30B 24 GB ctx-size to 524288 and parallel to 2
- [Presets] Switch Muse-Glimmer-30B 24 GB KV cache to q5_0 K / q4_1 V

### Removed
- [Presets] Drop the Qwen3.6-27B-uncensored-heretic-v2 entry from the 24 GB tier
- [Agents] Stop tracking .claude/settings.local.json

### Fixed
- [Documentation] Correct the GGML_CUDA_FA_ALL_QUANTS failure mode from an abort to a silent CPU fallback
- [Documentation] Correct the claim that Muse-Glimmer-30B has no bundled chat template
- [Conversion] Fix GGUF conversion stalling when a tensor row width puts the quantizer group on a slow allocation size


## [1.40.0] - 2026-08-05

### Added
- [Presets] Add DeepSeek-V4-Flash-0731 UD-Q8_K_XL entry to the 24 GB tier
- [Documentation] Document DeepSeek-V4-Flash-0731 KV cache, fit, cache-ram, and chat template behavior

### Fixed
- [Presets] Fix DeepSeek-V4-Flash-0731 failing to load by bypassing the pinned host buffer for CPU-resident experts
- [Documentation] Correct the claim that load-mode = dio enables DirectIO on Windows


## [1.39.0] - 2026-08-03

### Added
- [Presets] Add Bonsai-27B Q1_0 entry to 16 GB tier
- [Presets] Add Qwen3.6-27B-uncensored-heretic-v2 entry to dual-GPU 16GB+8GB tier
- [Presets] Add Ternary-Bonsai-27B Q2_0 ternary entry to 16 GB tier

### Changed
- [Documentation] Note that unpinned VRAM-tier presets span all visible CUDA devices
- [Presets] Replace deprecated direct-io/no-mmap with load-mode = dio in all VRAM tiers
- [Presets] Set image-min-tokens = 1024 on all Qwen-VL entries

### Removed
- [Presets] Drop dead gemma-4-31B-it entries from the 16 GB and 24 GB tiers


## [1.38.1] - 2026-06-30

### Fixed
- [Build] Select the newest Visual Studio instance with the C++ x64 toolset when locating ml64.exe (#3)


## [1.38.0] - 2026-06-30

### Added
- [Documentation] Add MIT license
- [Documentation] Add status badges and Support section to the README
- [Documentation] Add GitHub Sponsors and Ko-fi funding configuration

### Changed
- [Build] Enable GGML_CUDA_FA_ALL_QUANTS on CUDA builds for all KV cache quant combinations
- [Build] Pin GGML_SCHED_MAX_COPIES=1 on CUDA builds
- [Presets] Switch dual-GPU 16GB+8GB KV cache to q5_0 K / q4_1 V
- [Presets] Add tensor-split 1,2 to all dual-GPU 16GB+8GB entries
- [Presets] Switch dual-GPU 16GB+8GB gemma-4-31B draft model to q4_0
- [Presets] Retune dual-GPU 16GB+8GB ctx sizes (gemma-4-31B 102400, Qwen3.6-27B 200000)
- [Presets] Lower gemma-4-31B 24GB ctx-size to 100000
- [Presets] Lower Qwen3.6-27B IQ3_XXS 16GB ctx-size to 100000
- [Presets] Switch Qwen3.6-27B IQ3_XXS 16GB entry from fit-target to fit=off
- [Vendor] Bump llama.cpp submodule to b3fed31

### Removed
- [Presets] Drop gemma-4-26B-A4B from dual-GPU 16GB+8GB tier


## [1.37.0] - 2026-06-15

### Added
- [Examples] Add speed-bench wrapper for SPEED-Bench server benchmarking
- [Presets] Add dual-GPU models_16GB_8GB_VRAM.ini preset (16 GB + 8 GB VRAM)
- [Presets] Add gemma-4-31B EAGLE3 speculative-decoding variant to 24 GB tier
- [Tooling] Add pr-code-review and plan-review agent skills

### Changed
- [Documentation] Move repo guidance to AGENTS.md with a CLAUDE.md import shim
- [Presets] Hoist shared threads/models-max into a [*] global section on the 24 GB tier
- [Presets] Switch gemma-4-31B-it 24 GB draft model and draft KV cache to q4_0
- [Presets] Lower gemma-4 24 GB ctx sizes (31B-it 131072, EAGLE3 81920)
- [Presets] Pin gemma-4 entries to the llama.cpp-bundled google-gemma-4-31B-it chat template
- [Vendor] Bump llama.cpp submodule to e36a602

### Removed
- [Presets] Drop gemma-4-26B-A4B from 24 GB tier


## [1.36.0] - 2026-06-08

### Added
- [Presets] Add gemma-4-26B-A4B and gemma-4-12B entries to 24 GB tier

### Changed
- [Build] Default build parallelism to 80% of cores on non-SMT CPUs, physical cores on SMT CPUs
- [Presets] Add direct-io, no-mmap, and fit=off to Qwen3.6 and gemma 16/24 GB tiers
- [Presets] Add draft KV cache types (cache-type-k-draft/cache-type-v-draft) to spec-decode entries
- [Presets] Combine draft-mtp with ngram-mod on Qwen3.6 16 GB tiers
- [Presets] Rework gemma-4-31B 16 GB entry (q4_0 KV cache, no-mmproj-offload)
- [Presets] Rework gemma 24 GB tier to QAT q4_0 unquantized models with draft-mtp,ngram-mod speculative decoding
- [Presets] Set parallel=1 on Qwen3.6 24 GB entries
- [Presets] Lower Qwen3.6-27B 24 GB spec-draft-n-max to 3
- [Vendor] Bump llama.cpp submodule to 42a0afd

### Removed
- [Presets] Drop gemma-4-26B-A4B and Qwen3-Coder-Next from 16 GB tier


## [1.35.0] - 2026-05-29

### Changed
- [Presets] Combine draft-mtp with ngram-mod on Qwen3.6 24 GB tiers (RS-rollback regression fixed upstream, #23269)
- [Presets] Re-enable mmproj-offload on Qwen3.6 24 GB tiers
- [Presets] Raise Qwen3.6-27B 24 GB ctx-size from 172032 to 184320


## [1.34.0] - 2026-05-18

### Changed
- [Vendor] Bump Qwen-Fixed-Chat-Templates submodule to v19
- [Presets] Repoint chat-template-file to unified chat_template.jinja
- [Presets] Drop chat-template-kwargs preserve_thinking override
- [Presets] Fold MTP into main Qwen3.6-27B-IQ4_XS entry (spec-type draft-mtp,ngram-mod)
- [Presets] Increase MTP ctx-size on Qwen3.6 entries
- [Vendor] Bump llama.cpp submodule to c3f95c1 (#23237)

### Removed
- [Build] Drop webui-download.cmake npm-resolver patch (fixed upstream in #23064)
- [Presets] Remove standalone Qwen3.6-27B-IQ4_XS-MTP duplicate entry
- [Presets] Remove Abiray-Qwen3.6-27B-NVFP4 entries
- [Presets] Remove draft-model speculative decoding presets


## [1.33.0] - 2026-05-15

### Changed
- [Presets] Combine draft-mtp with ngram-mod fallback on Qwen3.6 MTP entries

### Fixed
- [Presets] Rename spec-type `mtp` to `draft-mtp` on Qwen3.6 MTP entries (#22673)
- [Examples] Add --model CLI flag to mtp-bench.py for router-mode compatibility


## [1.32.0] - 2026-05-15

### Added
- [Build] Abort rebuild when a running process was launched from vendor/llama.cpp/build/
- [Examples] Add MTP speculative-decoding benchmark script

### Changed
- [Vendor] Bump Qwen-Fixed-Chat-Templates submodule to 5983684 (chat_template-v13)
- [Presets] Switch all Qwen 3.6 entries to chat_template-v13.jinja
- [Documentation] Note v13 template fixes in CLAUDE.md
- [Build] Mirror pinned SHA of non-llama.cpp submodules into working tree on each build
- [Build] Patch webui-download.cmake to resolve npm via find_program


## [1.31.0] - 2026-05-10

### Added
- [Presets] Add 24 GB Qwen3.6-27B-IQ4_XS-MTP entry with spec-type=mtp (#22673)
- [Presets] Add 24 GB Qwen3.6-35B-A3B-MTP-IMAT-IQ4_XS-Q8nextn entry with spec-type=mtp

### Changed
- [Vendor] Bump Qwen-Fixed-Chat-Templates submodule to 7efa9ee (chat_template-v8)
- [Presets] Switch all Qwen 3.6 entries to chat_template-v8.jinja
- [Documentation] Note v8 template fixes in CLAUDE.md
- [Vendor] Bump llama.cpp submodule to a8fd165

### Fixed
- [Build] Force-fetch PR ref and skip unused version lookup in -pullRequest path


## [1.30.0] - 2026-05-07

### Added
- [Vendor] Add Qwen-Fixed-Chat-Templates submodule at vendor/Qwen-Fixed-Chat-Templates (pinned 81ec3f0)
- [Presets] Add 24 GB Qwen3.6-35B-A3B IQ4_XS + Qwen3.5-0.8B IQ4_XS draft entry
- [Presets] Add 24 GB Abiray-Qwen3.6-27B-NVFP4 entries (with and without speculative draft)

### Changed
- [Build] Scope per-build submodule reset to vendor/llama.cpp only
- [Presets] Wire chat-template-file to vendor/Qwen-Fixed-Chat-Templates/qwen3.6 on all Qwen 3.6 entries
- [Presets] Bump 24 GB Qwen3.6-27B preset from IQ3_XXS to IQ4_XS
- [Documentation] Clarify parallelJobs rationale for hybrid non-SMT CPUs in CLAUDE.md
- [Vendor] Bump llama.cpp submodule to 739393b


## [1.29.0] - 2026-04-28

### Added
- [Build] Add -parallelJobs option to override cmake --build --parallel
- [Presets] Add 24 GB Qwen3.6-27B IQ3_XXS + Qwen3.5-0.8B IQ4_XS draft-model entry
- [Documentation] Document physical-core build parallelism rationale in CLAUDE.md

### Changed
- [Build] Cap default build parallelism at physical cores
- [Presets] Bump Qwen3.5-27B to Qwen3.6-27B in 16 GB and 24 GB tiers
- [Presets] Tune Qwen3.6 anti-repeat sampling (min-p, presence-penalty); reduce parallel on 24 GB
- [Documentation] Refresh CLAUDE.md ngram-mod flag names and line citations
- [Vendor] Bump llama.cpp submodule to f42e29f

### Fixed
- [Presets] Adopt renamed ngram-mod flags (#22397): spec-ngram-mod-n-match / -n-min / -n-max
- [Examples] Adopt renamed draft flags in speculative_decoding.ps1: --spec-draft-n-min / -n-max / -p-min
- [Presets] Fix presence_penalty to presence-penalty hyphenation in 24 GB Qwen3.6 entries


## [1.28.0] - 2026-04-22

### Added
- [Presets] Add 24 GB VRAM presets example for coding models
- [Presets] Add 16 GB VRAM presets example for coding models
- [Presets] Add presets/README.md with quick start, INI format docs,
  shipped-preset catalogue, and model-selection notes
- [Presets] Add model aliases
- [Documentation] Add CLAUDE.md with repo guidance for Claude Code

### Changed
- [Build] Override transformers package version to 5.3.0
- [Build] Override numpy to resolve opencv-python-headless dependency conflict
- [Build] Clean untracked files in vendor/llama.cpp before each build to
  prevent stale header shadowing
- [Presets] Harmonize ngram-mod speculative decoding across presets
  (n=24, draft-min=48, draft-max=64), normalize min-p=0.01 and
  ctx-checkpoints=32

### Fixed
- [Build] Pass ml64.exe as ASM compiler for CMake 4.1+ MSVC builds
  (also for the OFF accelerator case)
- [Presets] Fix 16 GB preset bugs: stray quote in Qwen3-Coder-Next header,
  missing jinja and n-cpu-moe=40, incorrect reasoning=on, and
  mmproj-offload=true CLIP warmup OOM on Qwen3.6 IQ3_XXS

## [1.27.0] - 2026-02-23

### Added
- [Build] Add bartowski1182 calibration_datav5.txt
- [Server] Add -disableMultimodal option to enable prompt caching

### Fixed
- [Documentation] Fix prerequisites installation order

## [1.26.0] - 2026-01-05

### Added
- [Build] Add -pullRequest option to build a specific pull request
- [Server] Add automatic loading of mmproj file

### Changed
- [Build] Update OpenBLAS
- [Build] Update torch and tiktoken packages
- [Server] Remove now per default enabled --jinja option
- [Server] Default llama-server host to 0.0.0.0
- [Server] Make -fa explicit

### Fixed
- [Build] Fix tiktoken package version
- [Build] Fix torch dependency
- [Build] Use -UseBasicParsing to silence warning in PowerShell 5.1
- [Server] Fix UTF-8 encoding error

## [1.25.0] - 2025-05-31

### Added
- [Server] Add -disableThinking option

## [1.24.0] - 2025-01-09

### Fixed
- [Server] Fix path to gguf_dump.py

## [1.23.0] - 2024-11-26

### Added
- [Server] Add -additionalArguments option

## [1.22.0] - 2024-10-14

### Removed
- [Server] Remove deprecated self extending context window from llama-server example
- [Server] Remove --log-disable from llama-server example

## [1.21.0] - 2024-08-03

### Added
- [Server] Add -help option
- [Server] Add -chatTemplate option
- [Server] Add human readable file size
- [Benchmark] Add llama-bench example

### Changed
- [Build] Update torch to 2.2.1+cu121
- [Build] Update OpenBLAS to 0.3.27
- [Build] Update Python to 3.12
- [Server] Default KV cache type to f16
- [Documentation] Use gemma-2-9b-it-IQ4_XS.gguf model across all examples

### Fixed
- [Build] Fix CUDA build after renaming in upstream llama.cpp
- [Build] Fix gguf_dump.py after renaming in upstream llama.cpp
- [Build] Add missing tiktoken package to support GLM models
- [Build] Fix wikitext URI

### Removed
- [Server] Remove broken chrome startup

## [1.20.0] - 2024-06-13

### Changed
- [Build] Simplify the python dependency installation
- [Build] Downgrade the "torch" package to 2.1.2+cu121

## [1.19.0] - 2024-06-13

### Added
- [Build] Add build targets option

### Changed
- [Server] Change binary `server` to `llama-server` to match renaming in llama.cpp project
- [Tools] Change binary `tokenize` to `llama-tokenize` to match renaming in llama.cpp project
- [Documentation] Update examples to match the state of the llama.cpp project

## [1.18.0] - 2024-06-05

### Added
- [Server] Limit KV cache data types to f32, f16, q8_0 and q4_0

### Changed
- [Build] Rename cuBLAS to CUDA

## [1.17.0] - 2024-06-04

### Added
- [Server] Add kvCacheDataType option
- [Server] Automatically enable q4_0 quantized KV cache with Flash Attention
- [Server] Automatically enable Flash Attention on GPUS with at least Pascal architecture
- [Build] Enable parallel building with CMake utilizing all CPU threads

## [1.16.0] - 2024-05-30

### Added
- [Server] Add verbose option
- [Server] Output the exact invocation command of the llama.cpp server

## [1.15.0] - 2024-05-27

### Added
- [Tools] Add count_tokens.ps1 script
- [Server] Add n-predict option

### Changed
- [Build] Update "torch" package to 2.4.0.dev20240516+cu121

## [1.14.0] - 2024-04-30

### Added
- [Server] Enable flash attention

### Fixed
- [Build] Fix installation of latest python packages

### Removed
- [Server] Remove now per default enabled option --cont-batching

## [1.13.0] - 2024-03-12

### Added
- [Server] Add -port option
- [Build] Add list of installed python packages

### Changed
- [Build] Update "torch" package to 2.3.0.dev20240311+cu121

## [1.12.0] - 2024-03-01

### Added
- [Server] Add fallback for empty head_count_kv values
- [Server] Add fallback if model details could not be read by gguf-dump.py

## [1.11.0] - 2024-02-20

### Added
- [Server] Add filename of the model path as an alias
- [Server] Add support for self extending the context window (SelfExtend)

## [1.10.0] - 2024-02-19

### Added
- [Server] Add automatic calculation of numberOfGPULayers option
- [Server] Add formatted output of computed memory details

### Fixed
- [Server] Fix numberOfGPULayers option override

## [1.9.0] - 2024-02-11

### Added
- [Server] Add contextSize option
- [Server] Add numberOfGPULayers option

## [1.8.0] - 2024-01-31

### Added
- [Server] Add parallel option
- [Server] Add support for executing the server example script from any directory

## [1.7.0] - 2024-01-29

### Added
- [Server] Add listing available models if model path is missing
- [Server] Add KV cache placeholder
- [Server] Add polling for server before starting the browser
- [Server] Add maximum of 10 parallel job executions

## [1.6.0] - 2024-01-25

### Added
- [Build] Add automatic NVIDIA GPU detection in the build context

### Changed
- [Server] Replace all server examples with one generic server.ps1 script
- [Build] Update OpenBLAS to v0.3.26

### Fixed
- [Build] Fix python requirements installation

## [1.5.0] - 2023-09-28

### Added
- [Build] Add Falcon 180B convert script
- [Build] Add additional convert requirements for Falcon models
- [Server] Add example for Falcon 40B model
- [Server] Add example for FashionGPT 70B model
- [Server] Add example for Llama 2 7B model
- [Server] Add example for Llama 2 13B model
- [Server] Add example for Upstage Llama 2 70B
- [Server] Add example for Phind CodeLlama 34B model
- [Server] Add example for Phind CodeLlama 34B model with 16k context
- [Server] Add example for Phind CodeLlama 34B model with 32k context
- [Server] Add example for WizardCoder 15B model
- [Server] Add example for Mistral 7B model
- [Prompt] Add prompt to chat with Llama 2

## [1.4.0] - 2023-09-01

### Added
- [Prompt] Add german language prompt
- [Grammar] Add JSON grammar with floating point numbers support
- [Documentation] Add RoPE parameter to documentation
- [Documentation] Add JSON response to documentation
- [Documentation] Add version parameter to documentation
- [Documentation] Add prompt cache to documentation
- [Documentation] Add enabling of Hardware Accelerated GPU Scheduling to documentation

### Fixed
- [Build] Fix python requirements installation

## [1.3.0] - 2023-07-13

### Added
- [Build] Add optional version parameter
- [Build] Add console output and execution duration

### Changed
- [Build] Default llama.cpp version to latest release tag

## [1.2.0] - 2023-07-06

### Added
- [Build] Add server example to the build
- [Build] Add documentation on how to use the webinterface

### Fixed
- [Build] Fix automatic update of the submodules

## [1.1.0] - 2023-07-03

### Added
- [Build] Add dataset "wikitext-2-raw-v1"
- [Build] Add documentation on how to measure model perplexity

## [1.0.0] - 2023-06-28

### Added
- [Build] OpenBLAS workaround for Windows
- [Build] Rebuild script
