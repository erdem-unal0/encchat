# Build the Windows installer with Inno Setup 6.
#
# Usage (from the repository root, after a release build):
#   .\packaging\windows\package.ps1 -Version 0.1.0
#
# Requires ISCC.exe. On GitHub runners: choco install innosetup -y
param(
    [Parameter(Mandatory = $true)]
    [string]$Version
)

$ErrorActionPreference = "Stop"

$candidates = @(
    (Join-Path "${env:ProgramFiles(x86)}" "Inno Setup 6\ISCC.exe"),
    (Join-Path $env:ProgramFiles "Inno Setup 6\ISCC.exe")
) | Where-Object { $_ -and (Test-Path $_) }

$iscc = $candidates | Select-Object -First 1
if (-not $iscc) {
    throw "ISCC.exe not found. Install Inno Setup 6: choco install innosetup -y"
}

$script = Join-Path $PSScriptRoot "encchat.iss"
$dist = Join-Path $PSScriptRoot "..\..\dist"
New-Item -ItemType Directory -Force -Path $dist | Out-Null

& $iscc "/DAppVersion=$Version" $script
if ($LASTEXITCODE -ne 0) {
    throw "ISCC failed with exit code $LASTEXITCODE"
}
