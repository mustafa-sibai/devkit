# Installs GCC (WinLibs MinGW-w64). cgo packages such as go-sqlite3 need it. Note: WinLibs also bundles cmake, nasm, ninja, gdb and more.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id gcc -MinVersion $MinVersion
exit $LASTEXITCODE
