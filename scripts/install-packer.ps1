# Installs Packer.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id packer -MinVersion $MinVersion
exit $LASTEXITCODE
