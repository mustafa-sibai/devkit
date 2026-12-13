# Installs Go.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id go -MinVersion $MinVersion
exit $LASTEXITCODE
