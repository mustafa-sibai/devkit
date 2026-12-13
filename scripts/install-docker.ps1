# Installs Docker Desktop (WSL 2 backend).
# A fresh install needs a restart before Docker works, so this exits with 3010
# and setup.ps1 stops there. Run setup again after restarting.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

$wasInstalled = Test-ToolInstalled (Get-Tool "docker")

$dockerBin = Join-Path $env:ProgramFiles "Docker\Docker\resources\bin"
& "$PSScriptRoot\install-winget-tool.ps1" -Id docker -MinVersion $MinVersion -PathDirs @($dockerBin)
$code = $LASTEXITCODE

if (-not $wasInstalled -or $code -eq $RebootRequiredExitCode) {
    Write-Host ""
    Write-Host "ACTION REQUIRED: Docker Desktop needs a restart to finish setup." -ForegroundColor Yellow
    exit $RebootRequiredExitCode
}
exit $code
