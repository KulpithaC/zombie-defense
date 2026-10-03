$ErrorActionPreference = 'Stop'
$robloxDirectory = Join-Path $env:LOCALAPPDATA 'Roblox'
$versionsDirectory = Join-Path $robloxDirectory 'Versions'
$studios = @(Get-ChildItem -LiteralPath $versionsDirectory -Filter 'RobloxStudioBeta.exe' -Recurse -ErrorAction SilentlyContinue)
$launcherPath = Join-Path $robloxDirectory 'mcp.bat'

if ($studios.Count -gt 0) {
    $studios | ForEach-Object { Write-Output "Studio installed: $($_.FullName)" }
} else {
    Write-Output 'Studio not found. Complete the Roblox Studio installation first.'
}

if (Test-Path -LiteralPath $launcherPath) {
    Write-Output "MCP launcher found: $launcherPath"
} else {
    Write-Output 'MCP launcher not found. In Studio: Assistant > ... > Manage MCP Servers > Enable Studio as MCP server.'
}

$running = @(Get-Process -Name RobloxStudioBeta -ErrorAction SilentlyContinue)
Write-Output "Running Studio instances: $($running.Count)"
Write-Output 'A launcher file alone does not prove connectivity. Restart your AI client, then ask it to list connected Studio instances.'
