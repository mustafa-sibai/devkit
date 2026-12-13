# Installs Postman. It adds no command to PATH, so winget is used to detect it.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id postman -MinVersion $MinVersion
exit $LASTEXITCODE
