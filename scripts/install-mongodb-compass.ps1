# Installs MongoDB Compass. It adds no command to PATH, so winget is used to detect it.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id mongodb-compass -MinVersion $MinVersion
exit $LASTEXITCODE
