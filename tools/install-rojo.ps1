$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$workspaceDirectory = Split-Path -Parent $PSScriptRoot
$toolDirectory = Join-Path $workspaceDirectory '.tools\rojo-7.7.1'
$archivePath = Join-Path $toolDirectory 'rojo.zip'
$expectedHash = 'd4dfa3493a1613a43fc87312d6dac660d7c8bf38e6a99aa5dcd0d26154ba0b82'
New-Item -ItemType Directory -Path $toolDirectory -Force | Out-Null
Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-windows-x86_64.zip' -OutFile $archivePath
if ((Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expectedHash) {
    throw 'Rojo archive checksum mismatch.'
}
Expand-Archive -LiteralPath $archivePath -DestinationPath $toolDirectory -Force
& (Join-Path $toolDirectory 'rojo.exe') --version
if ($LASTEXITCODE -ne 0) { throw 'Rojo installation check failed.' }
