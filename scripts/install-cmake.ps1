# Installs CMake (Kitware) and puts it first on PATH, ahead of copies bundled with GCC or Strawberry Perl. Pass -MinVersion for projects that need a newer CMake, e.g. 4.2 for the Visual Studio 2026 generator.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\install-winget-tool.ps1" -Id cmake -MinVersion $MinVersion
exit $LASTEXITCODE
