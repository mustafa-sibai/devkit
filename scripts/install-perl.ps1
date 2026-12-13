# Installs Strawberry Perl and puts it first on PATH, ahead of the perl bundled with Git (OpenSSL's build needs Strawberry Perl).
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id perl -MinVersion $MinVersion
exit $LASTEXITCODE
