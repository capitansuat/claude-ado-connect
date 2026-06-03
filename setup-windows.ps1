# Connect Claude Desktop to Azure DevOps Boards (Windows)
# No admin rights needed. Installs a private, user-local Node and configures Claude.
# Usage: powershell -ExecutionPolicy Bypass -File setup-windows.ps1 [-Org <organization>]
param([string]$Org)

$ErrorActionPreference = "Stop"

if (-not $Org) { $Org = Read-Host "Azure DevOps organization name (e.g. contoso)" }
if (-not $Org) { Write-Host "ERROR: organization is required."; exit 1 }

$NodeMajor = "24"   # Node Active LTS line. Bump only if this line reaches end of life.
$InstallDir = Join-Path $env:USERPROFILE ".claude-devops"
$ClaudeDir  = Join-Path $env:APPDATA "Claude"
$Config     = Join-Path $ClaudeDir "claude_desktop_config.json"

Write-Host "==> Setting up the Claude to Azure DevOps connection for org: $Org"

$Arch = "x64"
if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { $Arch = "arm64" }
elseif ($env:PROCESSOR_ARCHITECTURE -eq "x86" -and -not [Environment]::Is64BitOperatingSystem) { $Arch = "x86" }

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$NodeDir = Get-ChildItem -Path $InstallDir -Directory -Filter "node-v$NodeMajor*-win-$Arch" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $NodeDir -or -not (Test-Path (Join-Path $NodeDir.FullName "node.exe"))) {
    Write-Host "==> Downloading a private copy of Node.js (no admin needed)"
    $base = "https://nodejs.org/dist/latest-v$NodeMajor.x/"
    try { $listing = Invoke-WebRequest -UseBasicParsing -Uri $base }
    catch { Write-Host "ERROR: could not reach nodejs.org."; exit 1 }
    $m = [regex]::Match($listing.Content, "node-v$NodeMajor\.\d+\.\d+-win-$Arch\.zip")
    if (-not $m.Success) { Write-Host "ERROR: could not find a Node download for your PC (arch: $Arch)."; exit 1 }
    $file = $m.Value
    $zip = Join-Path $InstallDir "node.zip"
    Invoke-WebRequest -UseBasicParsing -Uri ($base + $file) -OutFile $zip
    Expand-Archive -Path $zip -DestinationPath $InstallDir -Force
    Remove-Item $zip -Force
    $NodeDir = Get-Item (Join-Path $InstallDir ($file -replace '\.zip$',''))
}

$NodeExe = Join-Path $NodeDir.FullName "node.exe"
$NpxCli  = Join-Path $NodeDir.FullName "node_modules\npm\bin\npx-cli.js"
if (-not (Test-Path $NodeExe) -or -not (Test-Path $NpxCli)) {
    Write-Host "ERROR: Node was not set up correctly at $($NodeDir.FullName)"; exit 1
}
Write-Host "==> Using Node at: $NodeExe"

New-Item -ItemType Directory -Force -Path $ClaudeDir | Out-Null

$cfg = [PSCustomObject]@{}
if (Test-Path $Config) {
    $raw = (Get-Content -Raw -Path $Config).Trim()
    if ($raw) {
        try { $cfg = $raw | ConvertFrom-Json }
        catch { Write-Host "ERROR: existing Claude config is not valid JSON. Aborting."; exit 1 }
    }
    $stamp = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    Copy-Item $Config "$Config.bak.$stamp"
}

if (-not ($cfg.PSObject.Properties.Name -contains 'mcpServers')) {
    $cfg | Add-Member -NotePropertyName 'mcpServers' -NotePropertyValue ([PSCustomObject]@{}) -Force
}

$ado = [PSCustomObject]@{
    command = $NodeExe
    args    = @($NpxCli, "-y", "@azure-devops/mcp", $Org)
}
$cfg.mcpServers | Add-Member -NotePropertyName 'ado' -NotePropertyValue $ado -Force

$json = $cfg | ConvertTo-Json -Depth 10
[System.IO.File]::WriteAllText($Config, $json)
Write-Host "==> Claude config updated: $Config"

Write-Host ""
Write-Host "Done. Next steps:"
Write-Host "  1. Quit Claude Desktop completely, then open it again."
Write-Host "  2. Ask Claude: List my Azure DevOps projects."
Write-Host "  3. A browser opens the first time. Sign in with your organization account."
Write-Host ""
