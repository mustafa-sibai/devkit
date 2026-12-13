<#
.SYNOPSIS
    Installs dev tools on Windows.

.DESCRIPTION
    1. Installs or upgrades PowerShell 7, then re-runs itself in it.
    2. Installs gum, which draws the menu.
    3. With a project that has a devkit.json: shows the project's tools, lists
       the ones that are missing or too old, and asks Y/N before installing.
       Without one: shows every tool in tools.ps1 in a menu to pick from.

    A project's devkit.json looks like this ("name>=version" sets a minimum):

        { "tools": ["go", "bun", "task", "cmake>=4.2"] }

.PARAMETER Project
    Folder that may hold a devkit.json.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Project D:\repos\blog
#>
param(
    [string]$Project
)

$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    Write-Host "This setup script only supports Windows. Exiting."
    exit 1
}

$ScriptsDir = Join-Path $PSScriptRoot "scripts"
. "$ScriptsDir\common.ps1"

# --- PowerShell 7 and gum ----------------------------------------------------

& "$ScriptsDir\install-powershell-core.ps1"
if ($LASTEXITCODE -eq $RebootRequiredExitCode) {
    exit 0
}
if ($PSVersionTable.PSEdition -ne "Core") {
    Write-Host "Re-running setup in PowerShell 7..."
    $pwshArgs = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $PSCommandPath)
    if ($Project) {
        $pwshArgs += @("-Project", $Project)
    }
    & pwsh @pwshArgs
    exit $LASTEXITCODE
}

& "$ScriptsDir\install-gum.ps1"

# --- The project's devkit.json, if it has one --------------------------------

$catalog = @(Get-ToolCatalog | Where-Object { -not $_.Bootstrap })

# Tool id -> minimum version ("" when any version will do)
$projectTools = Read-ProjectManifest $Project
$projectName = $null
if ($projectTools) {
    $projectName = Split-Path (Resolve-Path $Project) -Leaf
}
else {
    $projectTools = [ordered]@{}
}

function Get-MinVersion([string]$Id) {
    if ($projectTools.Contains($Id)) {
        return $projectTools[$Id]
    }
    return $null
}

# --- Current state -----------------------------------------------------------

if ($projectName) {
    $shown = @($catalog | Where-Object { $projectTools.Contains($_.Id) })
    $title = "devkit setup: $projectName"
}
else {
    $shown = $catalog
    $title = "devkit setup"
}

Write-Host ""
gum style --border rounded --padding "0 2" --border-foreground 212 $title
Write-Host "Checking installed and latest versions..."

$latestVersions = Get-ToolLatestVersions $shown

# Tools that are missing, or older than the project's minimum
$needed = @()

Write-Host ""
Write-Host ("  {0,-16} {1,-12} {2,-12} {3}" -f "Tool", "Installed", "Latest", "")
foreach ($tool in $shown) {
    $minVersion = Get-MinVersion $tool.Id
    $note = $tool.Description

    if (Test-ToolInstalled $tool) {
        $installed = Get-ToolVersion $tool
        if (-not (Test-VersionAtLeast $installed $minVersion)) {
            $note = "needs $minVersion or newer"
            $needed += $tool.Id
        }
    }
    else {
        $installed = "-"
        $needed += $tool.Id
    }

    Write-Host ("  {0,-16} {1,-12} {2,-12} {3}" -f $tool.Name, $installed, $latestVersions[$tool.Id], $note)
}
Write-Host ""

# --- Decide what to install --------------------------------------------------

if ($projectName) {
    if ($needed.Count -eq 0) {
        gum style --foreground 82 "OK: Everything $projectName needs is installed."
        Write-Host "Run update-tools to upgrade tools that are behind the latest version."
        exit 0
    }
    $selectedIds = $needed
}
else {
    $chooseArgs = @("choose", "--no-limit", "--header", "Pick tools to install (space to toggle, enter to confirm)")
    $chooseArgs += @($catalog.Name)

    $selectedNames = @(& gum @chooseArgs)
    if ($LASTEXITCODE -ne 0 -or $selectedNames.Count -eq 0) {
        Write-Host "Nothing selected."
        exit 0
    }
    $selectedIds = @($catalog | Where-Object { $selectedNames -contains $_.Name } | ForEach-Object { $_.Id })
}

# Add anything a selected tool requires that is not installed yet
$requiredBy = @{}
$added = $true
while ($added) {
    $added = $false
    foreach ($id in @($selectedIds)) {
        foreach ($requiredId in @((Get-Tool $id).Requires)) {
            if (-not $requiredId -or $selectedIds -contains $requiredId) {
                continue
            }
            if (-not (Test-ToolInstalled (Get-Tool $requiredId))) {
                $selectedIds += $requiredId
                $requiredBy[$requiredId] = (Get-Tool $id).Name
                $added = $true
            }
        }
    }
}

# Catalog order, so requirements are installed first
$toInstall = @($catalog | Where-Object { $selectedIds -contains $_.Id })

if ($projectName) {
    Write-Host "These tools will be installed:"
    foreach ($tool in $toInstall) {
        if ($requiredBy.ContainsKey($tool.Id)) {
            Write-Host "  - $($tool.Name) (needed by $($requiredBy[$tool.Id]))"
        }
        else {
            Write-Host "  - $($tool.Name)"
        }
    }
    Write-Host ""
    $answer = Read-Host "Do you want to continue? (Y/N)"
    if ($answer -ne "Y" -and $answer -ne "y") {
        Write-Host "Setup cancelled."
        exit 0
    }
}

# --- Install -----------------------------------------------------------------

foreach ($tool in $toInstall) {
    Write-Host ""
    gum style --foreground 212 "==> $($tool.Name)"
    & (Join-Path $ScriptsDir $tool.Script) -MinVersion (Get-MinVersion $tool.Id)

    if ($LASTEXITCODE -eq $RebootRequiredExitCode) {
        Write-Host ""
        gum style --foreground 214 "Setup paused: restart your PC, then run setup again to finish."
        exit 0
    }
}

Write-Host ""
gum style --foreground 82 "OK: Setup complete."
Write-Host "Open a new terminal so PATH changes apply everywhere."
