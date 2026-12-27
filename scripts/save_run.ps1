# save_run.ps1 - archive one CORDIC experiment run into results\ and commit it.
#
# Run from anywhere; paths are relative to the Cordic folder. Example:
#   .\scripts\save_run.ps1 -Run fx_w18_n12 -Src src_fixed -Component cordic_fixed -Msg "fixed W=18 N=12: RMSE(theta)=..."
#
# -Run        new results subfolder name (e.g. float_n12, fx_w18_n12). Must not exist yet.
# -Src        source folder this run used (src or src_fixed)
# -Component  Vitis HLS component folder name (cordic_baseline, cordic_fixed, ...)
# -Workspace  Vitis workspace folder, if different from -Component (default: same name)
# -Msg        commit message; put the key numbers in it
# -Cosim      also archive the C/RTL co-simulation report and log (only if this run included co-sim)

param(
    [Parameter(Mandatory = $true)][string]$Run,
    [Parameter(Mandatory = $true)][string]$Src,
    [Parameter(Mandatory = $true)][string]$Component,
    [string]$Workspace = "",
    [Parameter(Mandatory = $true)][string]$Msg,
    [switch]$Cosim
)

$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
if ($Workspace -eq "") { $Workspace = $Component }

$work = Join-Path $Workspace (Join-Path $Component "cordiccart2pol")
$dst  = Join-Path "results" $Run

if (Test-Path $dst) { throw "results\$Run already exists. Pick a new run name so nothing is overwritten." }
if (-not (Test-Path $work)) { throw "Component work_dir not found: $work" }

New-Item -ItemType Directory -Force $dst | Out-Null

# Exact source that produced this run
Copy-Item (Join-Path $Src "*.cpp"), (Join-Path $Src "*.h") $dst

# Reports and logs, saved under fixed names so every run folder looks the same
$files = @{
    "hls\csim\report\cordiccart2pol_csim.log" = "csim_report.log"
    "logs\hls_run_csim.log"                   = "csim.log"
    "hls\syn\report\csynth.rpt"               = "csynth.rpt"
    "logs\hls_compile.log"                    = "hls_compile.log"
}
# Co-sim reports stay in the work_dir after a co-sim run, so copy them only when this run included co-sim
if ($Cosim) {
    $files["hls\sim\report\cordiccart2pol_cosim.rpt"] = "cosim.rpt"
    $files["logs\hls_run_cosim.log"] = "cosim.log"
}
foreach ($f in $files.Keys) {
    $p = Join-Path $work $f
    if (Test-Path $p) { Copy-Item $p (Join-Path $dst $files[$f]) }
    else { Write-Warning "Not found (skipped): $p" }
}

git add $dst $Src RESULTS.md scripts
git commit -m $Msg
Write-Host "Saved and committed results\$Run"
