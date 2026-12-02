

# Windows llama.cpp

[![Latest release](https://img.shields.io/github/v/release/countzero/windows_llama.cpp)](https://github.com/countzero/windows_llama.cpp/releases/latest)
[![Last commit](https://img.shields.io/github/last-commit/countzero/windows_llama.cpp)](https://github.com/countzero/windows_llama.cpp/commits/main)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE.md)
[![PowerShell 5.0+](https://img.shields.io/badge/PowerShell-5.0%2B-5391FE)](https://github.com/PowerShell/PowerShell)
[![GitHub Sponsors](https://img.shields.io/github/sponsors/countzero?label=Sponsor&logo=GitHub)](https://github.com/sponsors/countzero)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-Tip-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/finnkumkar)

A PowerShell automation to rebuild [llama.cpp](https://github.com/ggerganov/llama.cpp) for a Windows environment. It automates the following steps:

1. Fetching and extracting a specific release of [OpenBLAS](https://github.com/xianyi/OpenBLAS/releases)
2. Fetching the latest version of [llama.cpp](https://github.com/ggerganov/llama.cpp)
3. Fixing OpenBLAS binding in the `CMakeLists.txt`
4. Rebuilding the binaries with CMake
5. Updating the Python dependencies
6. Automatically detects the best BLAS acceleration

## BLAS support

This script currently supports `OpenBLAS` for CPU BLAS acceleration and `CUDA` for NVIDIA GPU BLAS acceleration.

## Installation

### 1. Install Prerequisites

Download and install the latest versions in the following order:

1. [Git](https://git-scm.com/download)
2. [Git Large File Storage](https://git-lfs.com)
3. [Miniconda](https://conda.io/projects/conda/en/stable/user-guide/install)
4. [Visual Studio 2022 - Community](https://aka.ms/vs/17/release/vs_community.exe)
5. [Cuda](https://developer.nvidia.com/cuda-downloads)
6. [CMake](https://cmake.org/download/)

> [!TIP]
> When installing Visual Studio 2022 it is sufficent to just install the `Build Tools for Visual Studio 2022` package. Also make sure that `Desktop development with C++` is enabled in the installer.

### 2. Enable Hardware Accelerated GPU Scheduling (optional)

Execute the following in a PowerShell terminal with Administrator privileges to enable the [Hardware Accelerated GPU Scheduling](https://devblogs.microsoft.com/directx/hardware-accelerated-gpu-scheduling/) feature:

```PowerShell
New-ItemProperty `
    -Path "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" `
    -Name "HwSchMode" `
    -Value "2" `
    -PropertyType DWORD `
    -Force
```

Then restart your computer to activate the feature.

### 3. Clone the repository from GitHub

Clone the repository to a nice place on your machine via:

```PowerShell
git clone --recurse-submodules git@github.com:countzero/windows_llama.cpp.git
```

### 4. Create a new Conda environment

Create a new Conda environment for this project with a specific version of Python:

```PowerShell
conda create --name llama.cpp python=3.12
```

### 5. Initialize Conda for shell interaction

To make Conda available in you current shell execute the following:

```PowerShell
conda init
```

> [!TIP]
> You can always revert this via `conda init --reverse`.

### 6. Execute the build script

To build llama.cpp binaries for a Windows environment with the best available BLAS acceleration execute the script:

```PowerShell
./rebuild_llama.cpp.ps1
```

> [!TIP]
> If PowerShell is not configured to execute files allow it by executing the following in an elevated PowerShell: `Set-ExecutionPolicy RemoteSigned`

### 7. Download a large language model

Download a large language model (LLM) with weights in the GGUF format into the `./vendor/llama.cpp/models` directory. You can for example download the [gemma-2-9b-it](https://huggingface.co/google/gemma-2-9b-it) model in a quantized GGUF format:

* https://huggingface.co/bartowski/gemma-2-9b-it-GGUF/resolve/main/gemma-2-9b-it-IQ4_XS.gguf

> [!TIP]
> See the [🤗 Open LLM Leaderboard](https://huggingface.co/spaces/HuggingFaceH4/open_llm_leaderboard) and [LMSYS Chatbot Arena Leaderboard](https://chat.lmsys.org/?leaderboard) for best in class open source LLMs.

## Usage

### Chat via server script

You can easily chat with a specific model by using the [.\examples\server.ps1](./examples/server.ps1) script:

```PowerShell
.\examples\server.ps1 -model ".\vendor\llama.cpp\models\gemma-2-9b-it-IQ4_XS.gguf"
```

> [!NOTE]
> The script will automatically start the llama.cpp server with an optimal configuration for your machine.

Execute the following to get detailed help on further options of the server script:

```PowerShell
Get-Help -Detailed .\examples\server.ps1
```

### Chat via CLI

You can now chat with the model:

```PowerShell
./vendor/llama.cpp/build/bin/Release/llama-cli `
    --model "./vendor/llama.cpp/models/gemma-2-9b-it-IQ4_XS.gguf" `
    --ctx-size 8192 `
    --threads 16 `
    --n-gpu-layers 33 `
    --reverse-prompt '[[USER_NAME]]:' `
    --prompt-cache "./cache/gemma-2-9b-it-IQ4_XS.gguf.prompt" `
    --file "./vendor/llama.cpp/prompts/chat-with-vicuna-v1.txt" `
    --color `
    --interactive
```

### Chat via Webinterface

You can start llama.cpp as a webserver:

```PowerShell
./vendor/llama.cpp/build/bin/Release/llama-server `
    --model "./vendor/llama.cpp/models/gemma-2-9b-it-IQ4_XS.gguf" `
    --ctx-size 8192 `
    --threads 16 `
    --n-gpu-layers 33
```

And then access llama.cpp via the webinterface at:

* http://127.0.0.1:8080/

### Serve multiple models via presets

You can run llama.cpp as a router that exposes several preconfigured models behind a single endpoint. Each model is defined as an INI section with `llama-server` flags as keys:

```PowerShell
./vendor/llama.cpp/build/bin/Release/llama-server `
    --models-dir "D:\AI\LLM\gguf" `
    --models-preset "./presets/models_24GB_VRAM.ini" `
    --models-max 1
```

Clients select a model by its section header name in the OpenAI-compatible `"model"` request field. The router loads and unloads models on demand.

> [!NOTE]
> See [presets/README.md](./presets/README.md) for the INI format, shipped presets, and how to add your own.

#### Configure the router via .env

Many `llama-server` flags have an environment variable equivalent; `llama-server --help` prints `(env: LLAMA_ARG_…)` under each flag that has one. You can keep the machine-specific values in a `.env` file instead of repeating them on every launch:

```PowerShell
Copy-Item .env.example .env   # then edit .env for this machine
```

Load it and start the router from the repository root, substituting your own checkout path. The presets reference `chat-template-file` paths relative to the repository root, so the `Set-Location` is required:

```PowerShell
pwsh -noexit -c "Set-Location '<path\to\windows_llama.cpp>'; . .\load_env.ps1; llama-server"
```

A flag on the command line overrides the corresponding variable, so switching to another VRAM tier for a single launch is:

```PowerShell
pwsh -noexit -c "Set-Location '<path\to\windows_llama.cpp>'; . .\load_env.ps1; llama-server --models-preset presets\models_16GB_8GB_VRAM.ini"
```

`llama-server` then prints a `warn: LLAMA_ARG_MODELS_PRESET environment variable is set, but will be overwritten` line. That is expected.

> [!TIP]
> Both commands fit into the Windows Run dialog (Win+R). Router mode is pure C++, so `conda activate` is not needed here.

### Increase the context size

You can increase the context size of a model with a minimal quality loss by setting the RoPE parameters. The formula for the parameters is as follows:

```
context_scale = increased_context_size / original_context_size
rope_frequency_scale = 1 / context_scale
rope_frequency_base = 10000 * context_scale
```

> [!NOTE]
> To increase the context size of an [openchat-3.6-8b-20240522](https://huggingface.co/openchat/openchat-3.6-8b-20240522) model from its original context size of `8192` to `32768` means, that the `context_scale` is `4.0`. The `rope_frequency_scale` will then be `0.25` and the `rope_frequency_base` equals `40000`.

To extend the context to 32k execute the following:

```PowerShell
./vendor/llama.cpp/build/bin/Release/llama-cli `
    --model "./vendor/llama.cpp/models/gemma-2-9b-it-IQ4_XS.gguf" `
    --ctx-size 32768 `
    --rope-freq-scale 0.25 `
    --rope-freq-base 40000 `
    --threads 16 `
    --n-gpu-layers 33 `
    --reverse-prompt '[[USER_NAME]]:' `
    --prompt-cache "./cache/gemma-2-9b-it-IQ4_XS.gguf.prompt" `
    --file "./vendor/llama.cpp/prompts/chat-with-vicuna-v1.txt" `
    --color `
    --interactive
```

### Enforce JSON response

You can enforce a specific grammar for the response generation. The following will always return a JSON response:

```PowerShell
./vendor/llama.cpp/build/bin/Release/llama-cli `
    --model "./vendor/llama.cpp/models/gemma-2-9b-it-IQ4_XS.gguf" `
    --ctx-size 8192 `
    --threads 16 `
    --n-gpu-layers 33 `
    --prompt-cache "./cache/gemma-2-9b-it-IQ4_XS.gguf.prompt" `
    --prompt "The scientific classification (Taxonomy) of a Llama: " `
    --grammar-file "./vendor/llama.cpp/grammars/json.gbnf" `
    --color
```

### Measure model perplexity

Execute the following to measure the perplexity of the GGML formatted model:

```PowerShell
./vendor/llama.cpp/build/bin/Release/llama-perplexity `
    --model "./vendor/llama.cpp/models/gemma-2-9b-it-IQ4_XS.gguf" `
    --ctx-size 8192 `
    --threads 16 `
    --n-gpu-layers 33 `
    --file "./vendor/wikitext-2-raw-v1/wikitext-2-raw/wiki.test.raw"
```

### Compare a model with Strata and Basalt

The [.\benchmark.ps1](./benchmark.ps1) script runs the quick benchmark of [Strata](https://github.com/Niko1221/Strata), the same suite the `benchmark.ps1` of [ai_strata](https://github.com/countzero/ai_strata) and [ai_basalt](https://github.com/countzero/ai_basalt) runs, against one model of the running router and prints chat decode, 16K prompt, agent decode and agent cache hit:

```PowerShell
. .\load_env.ps1; llama-server --models-max 1

.\benchmark.ps1 -model "Inkling-2-Mini.IQ4_XS.gguf"
```

Run it from a second PowerShell window. Without `-model` it benchmarks the model the router has loaded. `-compare` puts an earlier results folder beside the run, also one of ai_strata or ai_basalt; arguments such as `--runs 5` or `--long` pass through to the suite. Results go to `.tmp\bench\`. It is not [.\examples\benchmark.ps1](./examples/benchmark.ps1), which measures perplexity.

```PowerShell
Get-Help -Detailed .\benchmark.ps1
```

### Count prompt tokens

You can easily count the tokens of a prompt for a specific model by using the [.\examples\count_tokens.ps1](./examples/count_tokens.ps1) script:

```PowerShell
 .\examples\count_tokens.ps1 `
     -model ".\vendor\llama.cpp\models\gemma-2-9b-it-IQ4_XS.gguf" `
     -file ".\prompts\chat_with_llm.txt"
```

To inspect the actual tokenization result you can use the `-debug` flag:

```PowerShell
 .\examples\count_tokens.ps1 `
     -model ".\vendor\llama.cpp\models\gemma-2-9b-it-IQ4_XS.gguf" `
     -prompt "Hello Word!" `
     -debug
```

> [!NOTE]
> The script is a simple wrapper for the [tokenize.cpp](https://github.com/ggerganov/llama.cpp/blob/master/examples/tokenize/tokenize.cpp) example of the llama.cpp project.

Execute the following to get detailed help on further options of the server script:

```PowerShell
Get-Help -Detailed .\examples\count_tokens.ps1
```

## Build

### Rebuild llama.cpp

Every time there is a new release of [llama.cpp](https://github.com/ggerganov/llama.cpp) you can simply execute the script to automatically rebuild everything:

| Command                                               | Description                                  |
| ----------------------------------------------------- | -------------------------------------------- |
| `./rebuild_llama.cpp.ps1`                             | Automatically detects best BLAS acceleration |
| `./rebuild_llama.cpp.ps1 -blasAccelerator "OFF"`      | Without any BLAS acceleration                |
| `./rebuild_llama.cpp.ps1 -blasAccelerator "OpenBLAS"` | With CPU BLAS acceleration                   |
| `./rebuild_llama.cpp.ps1 -blasAccelerator "CUDA"`     | With NVIDIA GPU BLAS acceleration            |

### Build a specific version of llama.cpp

You can build a specific version of llama.cpp by specifying a git tag, commit or pull request:

| Command                                        | Description              |
| ---------------------------------------------- | ------------------------ |
| `./rebuild_llama.cpp.ps1`                      | The latest release       |
| `./rebuild_llama.cpp.ps1 -version "b1138"`     | The tag `b1138`          |
| `./rebuild_llama.cpp.ps1 -version "1d16309"`   | The commit `1d16309`     |
| `./rebuild_llama.cpp.ps1 -pullRequest "18675"` | The pull request `18675` |

## Support

If this project saves you time, consider supporting future work:

- [GitHub Sponsors](https://github.com/sponsors/countzero): recurring or one-time.
- [Ko-fi](https://ko-fi.com/finnkumkar): one-time tip, no signup required.

<a href="https://ko-fi.com/finnkumkar"><img src="https://storage.ko-fi.com/cdn/kofi2.png?v=6" alt="Support on Ko-fi" width="180"></a>
