# Installs Task (taskfile.dev).
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id task -MinVersion $MinVersion
exit $LASTEXITCODE
