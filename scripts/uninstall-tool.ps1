# Uninstalls a tool from the catalog (tools.ps1).
#
# winget packages are removed with 'winget uninstall'; Go tools by deleting
# their binary. Afterwards, the folder the tool ran from is taken off PATH,
# but only when that folder is gone (shared folders such as winget's Links
# folder stay).
param(
    [Parameter(Mandatory = $true)]
    [string]$Id
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

$tool = Get-Tool $Id
$name = $tool.Name

if (-not (Test-ToolInstalled $tool)) {
    Write-Host "OK: $name is not installed."
    exit 0
}

$version = Get-ToolVersion $tool

# Remember where the command lives, to clean up PATH afterwards
$commandDir = $null
$exe = Get-ToolExe $tool
if ($exe) {
    $commandDir = Split-Path $exe -Parent
}

if ($tool.WingetId) {
    Assert-Winget
    Write-Host "Uninstalling $name $version via winget..."
    winget uninstall --id $tool.WingetId --exact --silent --accept-source-agreements --disable-interactivity
    $code = $LASTEXITCODE
    if ($code -eq $WingetNotInstalled) {
        throw "$name was not installed through winget. Uninstall it from Windows Settings > Apps."
    }
    if ($code -eq $WingetRebootRequired) {
        Write-Host "$name needs a restart to finish uninstalling." -ForegroundColor Yellow
    }
    elseif ($code -ne 0) {
        throw "winget failed to uninstall $name (exit code $code)."
    }
}
elseif ($tool.GoModule) {
    Write-Host "Uninstalling $name $version (deleting $exe)..."
    Remove-Item $exe -Force
}
else {
    throw "devkit does not know how to uninstall $name."
}

& "$PSScriptRoot\refresh-path.ps1"

if ($commandDir -and -not (Test-Path $commandDir)) {
    & "$PSScriptRoot\remove-application-from-path.ps1" $commandDir
}

if (Test-ToolInstalled $tool) {
    if ($tool.Command) {
        Write-Host "$name was uninstalled, but another copy is still on PATH: $((Get-Command $tool.Command).Source)" -ForegroundColor Yellow
    }
    else {
        Write-Host "$name still shows as installed. It may need a restart to finish." -ForegroundColor Yellow
    }
}
else {
    Write-Host "OK: $name uninstalled."
}
exit 0
