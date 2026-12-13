# Installs NASM and puts it first on PATH, ahead of the copy bundled with GCC.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id nasm -MinVersion $MinVersion
exit $LASTEXITCODE
