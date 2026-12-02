#Requires -Version 5.0

<#
.SYNOPSIS
Runs Strata's quick benchmark suite against one model of a router-mode llama.cpp server.

.DESCRIPTION
This script runs tools/strata/strata_bench.py, the default suite of Strata's
tools/strata_bench.py as ai_basalt carries it (see docs/build_system.md ->
Strata benchmark), against the router-mode llama-server that is already
running. ai_strata and ai_basalt benchmark Strata and Basalt with the same
suite and a script of the same name, so the four numbers it prints (chat
decode, 16K prompt, agent decode, agent cache hit) compare directly with their
Tiers tables.

The server is neither started nor stopped. The model is loaded through the
router's /models/load endpoint first, so its load time is not measured.

Not to be confused with examples\benchmark.ps1, which measures perplexity.

.PARAMETER model
Specifies the preset section id (the OpenAI "model" field) to benchmark.
Defaults to the model the router has loaded, when it has exactly one.

.PARAMETER url
Specifies the router server URL, e.g. 127.0.0.1:8080 (the scheme is optional).
localhost is replaced by 127.0.0.1.

.PARAMETER out
Specifies the folder to write the results to, instead of
.tmp\bench\llama.cpp-<build>_<model>\ in the repository root.

.PARAMETER compare
Specifies an earlier results folder (or its results.json) to print beside this
run. A results folder of ai_strata's or ai_basalt's benchmark.ps1 works as
well. A folder that holds several runs uses the newest.

.PARAMETER arguments
Passed on to tools/strata/strata_bench.py unchanged, for example --runs 5,
--long or --clients 2. See its --help.

.PARAMETER help
Shows the manual on how to use this script.

.EXAMPLE
.\benchmark.ps1

.EXAMPLE
.\benchmark.ps1 -model "Inkling-2-Mini.IQ4_XS.gguf"

.EXAMPLE
.\benchmark.ps1 -model "Inkling-2-Mini.IQ4_XS.gguf" -compare "..\ai_basalt\.tmp\bench\basalt-a388da24"

.EXAMPLE
.\benchmark.ps1 --runs 5 --long
#>

# Without this, "--runs 5" binds "--runs" to -model by position.
[CmdletBinding(PositionalBinding = $false)]
Param (

    [Parameter(
        HelpMessage="The preset section id to benchmark."
    )]
    [String]
    $model,

    [Parameter(
        HelpMessage="The router server URL, e.g. 127.0.0.1:8080."
    )]
    [String]
    $url="127.0.0.1:8080",

    [Parameter(
        HelpMessage="The folder to write the results to."
    )]
    [String]
    $out,

    [Parameter(
        HelpMessage="An earlier results folder to print beside this run."
    )]
    [String]
    $compare,

    [Parameter(ValueFromRemainingArguments)]
    [String[]]
    $arguments,

    [switch]
    $help
)

if ($help) {
    Get-Help -Detailed $PSCommandPath
    exit
}

$ErrorActionPreference = "Stop"

$stopwatch = [System.Diagnostics.Stopwatch]::startNew()

$repositoryPath = $PSScriptRoot
$benchPath = Join-Path $repositoryPath "tools\strata\strata_bench.py"
$llamaCppPath = Join-Path $repositoryPath "vendor\llama.cpp"
$invariant = [System.Globalization.CultureInfo]::InvariantCulture

function Find-Results {
    Param ([String] $path)

    if ((Test-Path -LiteralPath $path -PathType "Leaf") -and (Split-Path -Path $path -Leaf) -eq "results.json") {
        return (Resolve-Path -LiteralPath $path).Path
    }

    Get-ChildItem -LiteralPath $path -Filter "results.json" -Recurse -File -ErrorAction "SilentlyContinue" |
        Sort-Object -Property "LastWriteTime" -Descending |
        Select-Object -First 1 -ExpandProperty "FullName"
}

function Format-Number {
    Param ($value, [String] $format, [String] $unit)

    if ($null -eq $value) {
        return "skipped"
    }

    "$(([double]$value).ToString($format, $invariant)) ${unit}"
}

$compareResults = $null

if ($compare) {
    $compareResults = Find-Results -path $compare

    if (!$compareResults) {
        throw "No results.json found in '${compare}'."
    }
}

$rootUrl = $url.Trim().TrimEnd('/')
if ($rootUrl -notmatch '://') {
    $rootUrl = "http://${rootUrl}"
}
$rootUrl = $rootUrl -replace '(?i)/v1$', ''
# Python tries ::1 first and the router listens on IPv4 only, which adds about
# 2 s to every request and to every first-token time the suite reports.
$rootUrl = $rootUrl -replace '(?i)://localhost(?=[:/]|$)', '://127.0.0.1'

try {
    $modelsResponse = Invoke-RestMethod -Uri "${rootUrl}/v1/models" -TimeoutSec 10
} catch {
    throw "Could not reach the router at ${rootUrl}. Start llama-server in router mode as README.md -> Usage says. Underlying error: $($_.Exception.Message)"
}

if (!$model) {

    $loadedModels = @($modelsResponse.data | Where-Object { $_.status.value -eq "loaded" })

    if ($loadedModels.Count -ne 1) {
        Write-Host "The router has $($loadedModels.Count) models loaded; name the one to benchmark with -model." -ForegroundColor "Red"
        Write-Host "Available models:" -ForegroundColor "Yellow"
        $modelsResponse.data | ForEach-Object {
            Write-Host "   $($_.id)" -ForegroundColor "DarkYellow"
        }
        exit 1
    }

    $model = $loadedModels[0].id
}

$entry = $modelsResponse.data | Where-Object { $_.id -eq $model -or ($_.aliases -contains $model) } | Select-Object -First 1

if (!$entry) {
    Write-Host "Unknown model id: ${model}" -ForegroundColor "Red"
    Write-Host "Available models:" -ForegroundColor "Yellow"
    $modelsResponse.data | ForEach-Object {
        Write-Host "   $($_.id)" -ForegroundColor "DarkYellow"
    }
    exit 1
}

# The suite's warm-up would absorb the load as well, but loading here first
# keeps a failed load from surfacing as a failed benchmark request.
if ($entry.status.value -ne "loaded") {

    Write-Host "Loading ${model}..." -ForegroundColor "Yellow"

    $loadBody = ConvertTo-Json @{ model = $model } -Compress
    Invoke-RestMethod -Uri "${rootUrl}/models/load" -Method Post -Body $loadBody -ContentType "application/json" | Out-Null

    $deadline = (Get-Date).AddMinutes(5)
    do {
        Start-Sleep -Seconds 2
        $status = ((Invoke-RestMethod -Uri "${rootUrl}/v1/models" -TimeoutSec 10).data |
            Where-Object { $_.id -eq $entry.id }).status.value

        if ($status -eq "unloaded") {
            throw "${model} failed to load. Read the router's console for the reason."
        }
    } while ($status -ne "loaded" -and (Get-Date) -lt $deadline)

    if ($status -ne "loaded") {
        throw "${model} did not finish loading within 5 minutes."
    }
}

$build = git -C $llamaCppPath describe --tags --always
$outPath = if ($out -and [System.IO.Path]::IsPathRooted($out)) {
    $out
} elseif ($out) {
    [System.IO.Path]::GetFullPath((Join-Path (Get-Location).Path $out))
} else {
    Join-Path $repositoryPath (".tmp\bench\llama.cpp-${build}_" + ($model -replace '[^\w\.\-]', '_'))
}

New-Item -Path $outPath -ItemType "directory" -Force | Out-Null

Write-Host "Benchmarking llama.cpp..." -ForegroundColor "Yellow"
Write-Host "Server: ${rootUrl} (${model})" -ForegroundColor "DarkYellow"
Write-Host "Version: ${build}" -ForegroundColor "DarkYellow"
Write-Host "Results: ${outPath}" -ForegroundColor "DarkYellow"

if ($compareResults) {
    Write-Host "Compare: ${compareResults}" -ForegroundColor "DarkYellow"
}

conda activate llama.cpp

$startedAt = Get-Date
$benchEnvironment = @{ STRATA_BENCH_MODEL = $model; STRATA_BENCH_SERVER = "llama.cpp"; STRATA_BENCH_COMMIT = $build }
$previousEnvironment = @{}

foreach ($name in $benchEnvironment.Keys) {
    $previousEnvironment[$name] = [Environment]::GetEnvironmentVariable($name)
    [Environment]::SetEnvironmentVariable($name, $benchEnvironment[$name])
}

try {

    $benchArguments = @("-X", "utf8", "-u", $benchPath, "--url", $rootUrl, "--out", $outPath)

    if ($compareResults) {
        $benchArguments += @("--compare", $compareResults)
    }

    & python @benchArguments @arguments

    if ($LASTEXITCODE -ne 0) {
        throw "tools/strata/strata_bench.py failed with exit code ${LASTEXITCODE}."
    }

} finally {
    foreach ($name in $previousEnvironment.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previousEnvironment[$name])
    }
}

$resultsPath = Get-ChildItem -LiteralPath $outPath -Filter "results.json" -Recurse -File |
    Where-Object { $_.LastWriteTime -ge $startedAt } |
    Sort-Object -Property "LastWriteTime" -Descending |
    Select-Object -First 1 -ExpandProperty "FullName"

if (!$resultsPath) {
    throw "tools/strata/strata_bench.py wrote no results.json under ${outPath}."
}

$results = (Get-Content -Raw -LiteralPath $resultsPath | ConvertFrom-Json).results

$row = [ordered]@{
    "llama.cpp"       = $build
    "Chat decode"     = Format-Number -value $results.chat.decode_tps.median -format "0.0" -unit "tok/s"
    "16K prompt"      = Format-Number -value $results.prompts."16K".prompt_tps.median -format "0" -unit "tok/s"
    "Agent decode"    = Format-Number -value $results.agent.turn_decode_tps.median -format "0.0" -unit "tok/s"
    "Agent cache hit" = Format-Number -value $results.agent.hit_pct.median -format "0.0" -unit "%"
}

$stopwatch.Stop()
$durationInSeconds = [Math]::Floor([Decimal]($stopwatch.Elapsed.TotalSeconds))

Write-Host "Medians:" -ForegroundColor "Yellow"
[pscustomobject]$row | Format-Table -AutoSize | Out-Host
Write-Host "Finished the benchmark in ${durationInSeconds} seconds: ${resultsPath}" -ForegroundColor "Yellow"
