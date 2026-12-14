# Upgrades installed devkit tools, showing the installed and latest version of
# each. Tools that are not installed are skipped.
#
# Pulls the latest devkit first, so the newest tool catalog and scripts are used.
#
# With a project that has a devkit.json, only the project's tools are upgraded,
# plus PowerShell 7 and gum. Without one, every installed tool is.
#
# "Latest" is the newest version in winget's online catalog (or, for Go tools,
# on the Go module proxy): the version an upgrade gets you.
param(
    [string]$Project
)

$ErrorActionPreference = "Stop"

# --- Pull the latest devkit --------------------------------------------------

if (git -C $PSScriptRoot remote) {
    Write-Host "Pulling latest devkit from git..."
    $before = git -C $PSScriptRoot rev-parse HEAD
    git -C $PSScriptRoot pull --ff-only --quiet
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Could not pull devkit; using the copy in $PSScriptRoot."
    }
    else {
        $after = git -C $PSScriptRoot rev-parse HEAD
        if ($after -eq $before) {
            Write-Host "OK: devkit is up to date."
        }
        else {
            $shortBefore = git -C $PSScriptRoot rev-parse --short $before
            $shortAfter = git -C $PSScriptRoot rev-parse --short $after
            Write-Host "OK: devkit updated $shortBefore -> $shortAfter."
            # This script may have changed on disk: run the new copy instead
            & $PSCommandPath @PSBoundParameters
            exit $LASTEXITCODE
        }
    }
}

# --- Upgrade -----------------------------------------------------------------

$ScriptsDir = Join-Path $PSScriptRoot "scripts"
. "$ScriptsDir\common.ps1"

$tools = @(Get-ToolCatalog)
$projectTools = Read-ProjectManifest $Project
if ($projectTools) {
    $tools = @($tools | Where-Object { $_.Bootstrap -or $projectTools.Contains($_.Id) })
}

Assert-Winget

# Says how to replace a copy winget cannot upgrade with one it can
function Write-ReinstallHint($Tool) {
    $exe = Get-ToolExe $Tool
    if ($exe) {
        Write-Host "  Installed at: $exe" -ForegroundColor Yellow
    }
    Write-Host "  Uninstall it, then run the project's setup.ps1 to install it through winget." -ForegroundColor Yellow
}

# PowerShell goes through its own script, which handles upgrading the running shell
& "$ScriptsDir\install-powershell-core.ps1"
if ($LASTEXITCODE -eq $RebootRequiredExitCode) {
    Write-Host "Run update-tools again from the new window to upgrade the rest."
    exit 0
}

$failed = @()
$rebootNeeded = $false

foreach ($tool in $tools) {
    Write-Host ""
    if (-not (Test-ToolInstalled $tool)) {
        Write-Host "$($tool.Name): not installed, skipping."
        continue
    }

    $current = Get-ToolVersion $tool
    $latest = Get-ToolLatestVersion $tool
    Write-Host "$($tool.Name)  installed: $current  latest: $latest"

    try {
        if ($tool.WingetId) {
            winget upgrade --id $tool.WingetId --exact --silent --source winget --accept-source-agreements --accept-package-agreements | Out-Null
            $code = $LASTEXITCODE
            if ($code -eq $WingetNoUpgrade) {
                Write-Host "OK: $($tool.Name) is up to date."
                continue
            }
            if ($code -eq $WingetNotInstalled) {
                Write-Host "$($tool.Name) was not installed through winget, so it cannot be upgraded here." -ForegroundColor Yellow
                Write-ReinstallHint $tool
                continue
            }
            if ($code -eq $WingetTechMismatch) {
                Write-Host "$($tool.Name) has an update that winget cannot install over this copy." -ForegroundColor Yellow
                Write-ReinstallHint $tool
                continue
            }
            if ($code -eq $WingetRebootRequired) {
                $rebootNeeded = $true
            }
            elseif ($code -ne 0) {
                throw "winget exit code $code"
            }
        }
        else {
            if ($current -eq $latest) {
                Write-Host "OK: $($tool.Name) is up to date."
                continue
            }
            & go install "$($tool.GoModule)@latest"
            if ($LASTEXITCODE -ne 0) {
                throw "go install exit code $LASTEXITCODE"
            }
        }

        & "$ScriptsDir\refresh-path.ps1"
        Write-Host "OK: $($tool.Name) upgraded $current -> $(Get-ToolVersion $tool)."
    }
    catch {
        Write-Host "FAILED: $($tool.Name) could not be upgraded ($_)." -ForegroundColor Red
        $failed += $tool.Name
    }
}

Write-Host ""
if ($rebootNeeded) {
    Write-Host "Some upgrades need a restart to finish." -ForegroundColor Yellow
}
if ($failed.Count -gt 0) {
    Write-Host "Failed: $($failed -join ', ')" -ForegroundColor Red
    exit 1
}
Write-Host "OK: Tools upgraded successfully."
exit 0
