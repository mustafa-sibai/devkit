# Installs Bun.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id bun -MinVersion $MinVersion
exit $LASTEXITCODE
