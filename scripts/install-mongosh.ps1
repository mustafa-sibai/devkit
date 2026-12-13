# Installs the MongoDB Shell (mongosh).
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id mongosh -MinVersion $MinVersion
exit $LASTEXITCODE
