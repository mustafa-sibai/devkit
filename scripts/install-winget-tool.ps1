# Installs a tool from the catalog (tools.ps1) with winget.
#
#   -Id          Tool id in tools.ps1
#   -MinVersion  Upgrade when the installed version is older than this
#   -PathDirs    Folders to try adding to PATH when the installer does not
#                put the tool's command on PATH by itself
#
# Exits with 3010 when winget says a restart is needed to finish.
param(
    [Parameter(Mandatory = $true)]
    [string]$Id,

    [string]$MinVersion,

    [string[]]$PathDirs = @()
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

Assert-Winget

$tool = Get-Tool $Id
$name = $tool.Name

function Write-InstalledLocation {
    $exe = Get-ToolExe $tool
    if ($exe) {
        return ": $exe"
    }
    return "."
}

# Makes sure the tool's command runs the tool's own .exe:
#   PathFirst tools: their folder goes to the front of PATH
#   others: their folder is added when the command is not on PATH at all
function Set-ToolOnPath {
    $exe = Get-ToolExe $tool
    if (-not $exe -or -not $tool.Command) {
        return
    }
    $dir = Split-Path $exe -Parent
    $resolved = Get-Command $tool.Command -ErrorAction SilentlyContinue
    if ($tool.PathFirst) {
        if (-not $resolved -or -not ($resolved.Source -ieq $exe)) {
            & "$PSScriptRoot\add-application-to-path.ps1" $dir -First
        }
    }
    elseif (-not $resolved) {
        & "$PSScriptRoot\add-application-to-path.ps1" $dir
    }
}

if (Test-ToolInstalled $tool) {
    $version = Get-ToolVersion $tool
    if (Test-VersionAtLeast $version $MinVersion) {
        Set-ToolOnPath
        Write-Host "OK: $name $version already installed$(Write-InstalledLocation)"
        exit 0
    }
    Write-Host "$name $version found, but $MinVersion or newer is required. Upgrading via winget..."
    winget upgrade --id $tool.WingetId --exact --silent --source winget --accept-source-agreements --accept-package-agreements
}
else {
    Write-Host "$name not found. Installing via winget..."
    winget install --id $tool.WingetId --exact --silent --source winget --accept-source-agreements --accept-package-agreements
}

$code = $LASTEXITCODE
$rebootNeeded = $code -eq $WingetRebootRequired
$okCodes = @(0, $WingetNoUpgrade, $WingetAlreadyInstalled, $WingetRebootRequired)
if ($okCodes -notcontains $code) {
    throw "winget failed for $name (exit code $code)."
}

& "$PSScriptRoot\refresh-path.ps1"

Set-ToolOnPath

# Some installers don't put their command on PATH: look in the known folders
if ($tool.Command -and -not (Get-Command $tool.Command -ErrorAction SilentlyContinue)) {
    foreach ($dir in $PathDirs) {
        if (Test-Path (Join-Path $dir "$($tool.Command).exe")) {
            & "$PSScriptRoot\add-application-to-path.ps1" $dir
            break
        }
    }
}

if (-not (Test-ToolInstalled $tool)) {
    throw "$name installed but still not found. Try opening a new PowerShell window."
}
if ($tool.Command -and -not (Get-Command $tool.Command -ErrorAction SilentlyContinue)) {
    throw "$name installed but '$($tool.Command)' is not on PATH. Try opening a new PowerShell window."
}

$version = Get-ToolVersion $tool
if (-not (Test-VersionAtLeast $version $MinVersion)) {
    throw "$name $version installed, but $MinVersion or newer is required. winget may not have that version yet."
}

Write-Host "OK: $name $version installed successfully$(Write-InstalledLocation)"

if ($rebootNeeded) {
    Write-Host "$name needs a restart to finish installing." -ForegroundColor Yellow
    exit $RebootRequiredExitCode
}
exit 0
