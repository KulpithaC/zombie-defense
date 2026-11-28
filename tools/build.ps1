param([switch]$Tests)
$ErrorActionPreference = 'Stop'
$workspaceDirectory = Split-Path -Parent $PSScriptRoot
$rojoPath = Join-Path $workspaceDirectory '.tools\rojo-7.7.1\rojo.exe'
if (-not (Test-Path -LiteralPath $rojoPath)) { throw 'Run tools/install-rojo.ps1 first.' }
$buildDirectory = Join-Path $workspaceDirectory 'build'
New-Item -ItemType Directory -Path $buildDirectory -Force | Out-Null
$projectName = 'default.project.json'
$outputName = 'phase-7.rbxlx'
if ($Tests) { $projectName = 'tests.project.json'; $outputName = 'phase-7-tests.rbxlx' }
& $rojoPath build (Join-Path $workspaceDirectory $projectName) --output (Join-Path $buildDirectory $outputName)
if ($LASTEXITCODE -ne 0) { throw 'Rojo build failed.' }
node (Join-Path $PSScriptRoot 'studio-sync.cjs') (Join-Path $workspaceDirectory $projectName)
if ($LASTEXITCODE -ne 0) { throw 'Studio sync generation failed.' }
