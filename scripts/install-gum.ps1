# Installs gum (charmbracelet), which draws setup.ps1's menu.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id gum -MinVersion $MinVersion
exit $LASTEXITCODE
