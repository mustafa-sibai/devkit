# Installs PowerShell 7 (pwsh), or upgrades it to the latest version.
# Exits with 3010 when it upgraded the pwsh that is running this script,
# which means the caller should stop and ask for a new terminal.
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

function Get-PwshVersion {
    return (& pwsh -NoProfile -Command '$PSVersionTable.PSVersion.ToString()')
}

function Test-PwshInstalled {
    return [bool](Get-Command pwsh -ErrorAction SilentlyContinue)
}

if (-not (Test-PwshInstalled)) {
    Write-Host "PowerShell 7 not found. Installing via winget..."
    Assert-Winget
    winget install --id Microsoft.PowerShell --exact --silent --source winget --accept-source-agreements --accept-package-agreements
    if (@(0, $WingetAlreadyInstalled) -notcontains $LASTEXITCODE) {
        throw "winget failed to install PowerShell 7 (exit code $LASTEXITCODE)."
    }
    & "$PSScriptRoot\refresh-path.ps1"

    if (-not (Test-PwshInstalled)) {
        throw "PowerShell 7 installed but still not accessible from PATH. Try opening a new PowerShell window."
    }
    Write-Host "OK: PowerShell $(Get-PwshVersion) installed successfully: $((Get-Command pwsh).Source)"
    exit 0
}

$latest = winget show --id Microsoft.PowerShell --exact --source winget --accept-source-agreements |
    Where-Object { $_ -match '^Version:' } | Select-Object -First 1
$latest = ($latest -replace '^Version:\s*', '').Trim() -replace '\.0$', ''  # 7.7.1.0 -> 7.7.1
Write-Host "PowerShell  installed: $(Get-PwshVersion)  latest: $latest"
winget upgrade --id Microsoft.PowerShell --exact --silent --source winget --accept-source-agreements --accept-package-agreements | Out-Null

switch ($LASTEXITCODE) {
    0 {
        & "$PSScriptRoot\refresh-path.ps1"
        if ($PSVersionTable.PSEdition -eq "Core") {
            Write-Host "PowerShell 7 was upgraded while running. Close this window and open a new one." -ForegroundColor Yellow
            exit $RebootRequiredExitCode
        }
        Write-Host "OK: PowerShell upgraded to $(Get-PwshVersion)."
    }
    $WingetNoUpgrade { Write-Host "OK: PowerShell $(Get-PwshVersion) is up to date: $((Get-Command pwsh).Source)" }
    $WingetNotInstalled { Write-Host "OK: PowerShell $(Get-PwshVersion) found, but it was not installed by winget, so it was not upgraded." -ForegroundColor Yellow }
    $WingetTechMismatch {
        # 0x8A15008E: the new version uses a different installer type, so winget cannot upgrade in place
        Write-Host "PowerShell 7 has an update, but winget cannot upgrade this install in place." -ForegroundColor Yellow
        Write-Host "To update it, close all PowerShell 7 windows and run this from Windows PowerShell:" -ForegroundColor Yellow
        Write-Host "  winget uninstall --id Microsoft.PowerShell --exact; winget install --id Microsoft.PowerShell --exact --source winget" -ForegroundColor Yellow
        Write-Host "OK: Continuing with PowerShell $(Get-PwshVersion)."
    }
    default { throw "winget failed to upgrade PowerShell 7 (exit code $LASTEXITCODE)." }
}
exit 0
