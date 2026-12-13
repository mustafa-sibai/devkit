<#
.SYNOPSIS
    Uninstalls dev tools that devkit installed.

.DESCRIPTION
    With a project that has a devkit.json: lists the project's tools that are
    installed and asks Y/N before uninstalling them.
    Without one: shows the installed tools in a menu to pick from.

    PowerShell 7 and gum are never uninstalled: setup needs them.
    The tools are removed from the whole PC, so other projects that use them
    will need to run setup again.

.PARAMETER Project
    Folder that may hold a devkit.json.

.EXAMPLE
    pwsh -File .\uninstall.ps1 -Project D:\repos\blog
#>
param(
    [string]$Project
)

$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    Write-Host "This script only supports Windows. Exiting."
    exit 1
}

$ScriptsDir = Join-Path $PSScriptRoot "scripts"
. "$ScriptsDir\common.ps1"

# The menu and parallel lookups need PowerShell 7
if ($PSVersionTable.PSEdition -ne "Core") {
    if (-not (Get-Command pwsh -ErrorAction SilentlyContinue)) {
        throw "PowerShell 7 is not installed. Run setup.ps1 first."
    }
    $pwshArgs = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $PSCommandPath)
    if ($Project) {
        $pwshArgs += @("-Project", $Project)
    }
    & pwsh @pwshArgs
    exit $LASTEXITCODE
}

$catalog = @(Get-ToolCatalog | Where-Object { -not $_.Bootstrap })
$projectTools = Read-ProjectManifest $Project

$title = "devkit uninstall"
$candidates = $catalog
if ($projectTools) {
    $projectName = Split-Path (Resolve-Path $Project) -Leaf
    $title = "devkit uninstall: $projectName"
    $candidates = @($catalog | Where-Object { $projectTools.Contains($_.Id) })
}

Write-Host ""
gum style --border rounded --padding "0 2" --border-foreground 212 $title

$installed = @($candidates | Where-Object { Test-ToolInstalled $_ })
if ($installed.Count -eq 0) {
    Write-Host "None of these tools are installed. Nothing to uninstall."
    exit 0
}

Write-Host ""
Write-Host ("  {0,-16} {1}" -f "Tool", "Installed")
foreach ($tool in $installed) {
    Write-Host ("  {0,-16} {1}" -f $tool.Name, (Get-ToolVersion $tool))
}
Write-Host ""

if ($projectTools) {
    $selected = $installed
    Write-Host "These tools will be uninstalled from this PC (other projects that use them will need setup again):"
    foreach ($tool in $selected) {
        Write-Host "  - $($tool.Name)"
    }
    Write-Host ""
    $answer = Read-Host "Do you want to continue? (Y/N)"
    if ($answer -ne "Y" -and $answer -ne "y") {
        Write-Host "Uninstall cancelled."
        exit 0
    }
}
else {
    $chooseArgs = @("choose", "--no-limit", "--header", "Pick tools to uninstall (space to toggle, enter to confirm)")
    $chooseArgs += @($installed.Name)
    $selectedNames = @(& gum @chooseArgs)
    if ($LASTEXITCODE -ne 0 -or $selectedNames.Count -eq 0) {
        Write-Host "Nothing selected."
        exit 0
    }
    $selected = @($installed | Where-Object { $selectedNames -contains $_.Name })
}

# Reverse catalog order, so a tool goes before the tools it requires (Air before Go)
[array]::Reverse($selected)

$failed = @()
foreach ($tool in $selected) {
    Write-Host ""
    gum style --foreground 212 "==> $($tool.Name)"
    try {
        & "$ScriptsDir\uninstall-tool.ps1" -Id $tool.Id
    }
    catch {
        Write-Host "FAILED: $($tool.Name) could not be uninstalled ($_)." -ForegroundColor Red
        $failed += $tool.Name
    }
}

Write-Host ""
if ($failed.Count -gt 0) {
    Write-Host "Failed: $($failed -join ', ')" -ForegroundColor Red
    exit 1
}
gum style --foreground 82 "OK: Uninstall complete."
Write-Host "Open a new terminal so PATH changes apply everywhere."
