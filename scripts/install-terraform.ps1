# Installs Terraform.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id terraform -MinVersion $MinVersion
exit $LASTEXITCODE
