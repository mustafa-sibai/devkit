# Shared functions. Dot-source it:  . "$PSScriptRoot\common.ps1"

# winget exit codes
$WingetNoUpgrade = -1978335189          # 0x8A15002B: no newer version available
$WingetAlreadyInstalled = -1978335135   # 0x8A150061: package already installed
$WingetNotInstalled = -1978335212       # 0x8A150014: no installed package found
$WingetRebootRequired = -1978334967     # 0x8A150109: installed, restart needed to finish
$WingetTechMismatch = -1978335090       # 0x8A15008E: update uses a different installer type

# Exit code an install script returns when the PC must restart before continuing
$RebootRequiredExitCode = 3010

function Assert-Winget {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget is not installed. Install 'App Installer' from the Microsoft Store, then try again."
    }
}

function Get-ToolCatalog {
    return & (Join-Path $PSScriptRoot "..\tools.ps1")
}

function Get-Tool([string]$Id) {
    $tool = Get-ToolCatalog | Where-Object { $_.Id -eq $Id }
    if (-not $tool) {
        throw "Unknown tool '$Id'. Check tools.ps1."
    }
    return $tool
}

# Pulls the first version number (1.2.3) out of some text, or $null
function Get-VersionNumber([string]$Text) {
    if ($Text -match '\d+(\.\d+)+') {
        return $Matches[0]
    }
    return $null
}

# Turns "1.2.3.4.5" into a [version] that can be compared, or $null
function ConvertTo-Version([string]$Text) {
    $number = Get-VersionNumber $Text
    if (-not $number) {
        return $null
    }
    $parts = $number.Split('.') | Select-Object -First 4
    if ($parts.Count -eq 1) {
        $parts += "0"
    }
    return [version]($parts -join '.')
}

# The winget list line for an installed package, or $null when it is not installed
function Get-WingetInstalledLine([string]$WingetId) {
    $output = winget list --id $WingetId --exact --accept-source-agreements 2>$null
    if ($LASTEXITCODE -ne 0) {
        return $null
    }
    return $output | Where-Object { $_ -match [regex]::Escape($WingetId) } | Select-Object -First 1
}

# The .exe that counts as this tool, or $null when it is not installed.
# With ExePaths, only the tool's own package counts (not copies bundled with
# other tools); otherwise whatever the command resolves to on PATH.
function Get-ToolExe($Tool) {
    if ($Tool.ExePaths) {
        foreach ($path in $Tool.ExePaths) {
            if (Test-Path $path) {
                return $path
            }
        }
        return $null
    }
    if ($Tool.Command) {
        $found = Get-Command $Tool.Command -ErrorAction SilentlyContinue
        if ($found) {
            return $found.Source
        }
    }
    return $null
}

function Test-ToolInstalled($Tool) {
    if ($Tool.ExePaths -or $Tool.Command) {
        return [bool](Get-ToolExe $Tool)
    }
    return [bool](Get-WingetInstalledLine $Tool.WingetId)
}

# Installed version as a string like "1.27.4", or "unknown"
function Get-ToolVersion($Tool) {
    $version = $null
    $exe = Get-ToolExe $Tool
    if ($Tool.Version -and $exe) {
        $version = Get-VersionNumber ((& $Tool.Version $exe 2>$null) -join " ")
    }
    elseif ($Tool.WingetId) {
        # The version is the column right after the package id
        $line = Get-WingetInstalledLine $Tool.WingetId
        if ($line -match "$([regex]::Escape($Tool.WingetId))\s+(\S+)") {
            $version = Get-VersionNumber $Matches[1]
        }
    }
    if (-not $version) {
        return "unknown"
    }
    return $version
}

# Newest version available online: winget's catalog, or the Go module proxy
function Get-ToolLatestVersion($Tool) {
    $version = $null
    try {
        if ($Tool.WingetId) {
            $line = winget show --id $Tool.WingetId --exact --source winget --accept-source-agreements |
                Where-Object { $_ -match '^Version:' } |
                Select-Object -First 1
            $version = Get-VersionNumber $line
        }
        elseif ($Tool.GoModule) {
            # Ask the Go module proxy directly, so this works without Go installed
            $module = $Tool.GoModule.ToLowerInvariant()
            $info = Invoke-RestMethod -Uri "https://proxy.golang.org/$module/@latest" -TimeoutSec 15
            $version = Get-VersionNumber $info.Version
        }
    }
    catch {
        $version = $null
    }
    if (-not $version) {
        return "unknown"
    }
    # winget pads some versions: 1.53.4.0 -> 1.53.4
    if ($version -match '^\d+\.\d+\.\d+\.0$') {
        $version = $version -replace '\.0$', ''
    }
    return $version
}

# Latest version of each tool, looked up in parallel. Returns id -> version.
function Get-ToolLatestVersions($Tools) {
    $commonPath = Join-Path $PSScriptRoot "common.ps1"
    $results = $Tools | ForEach-Object -ThrottleLimit 8 -Parallel {
        . $using:commonPath
        [PSCustomObject]@{ Id = $_.Id; Latest = Get-ToolLatestVersion $_ }
    }
    $latest = @{}
    foreach ($result in $results) {
        $latest[$result.Id] = $result.Latest
    }
    return $latest
}

# Reads a project's devkit.json. Returns an ordered map of tool id -> minimum
# version ("" when any version will do), or $null when there is no devkit.json.
function Read-ProjectManifest([string]$Project) {
    if (-not $Project) {
        return $null
    }
    $manifestPath = Join-Path $Project "devkit.json"
    if (-not (Test-Path $manifestPath)) {
        return $null
    }

    $known = @(Get-ToolCatalog | Where-Object { -not $_.Bootstrap } | ForEach-Object { $_.Id })
    $tools = [ordered]@{}
    $manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
    foreach ($entry in $manifest.tools) {
        $id, $minVersion = $entry -split '\s*>=\s*', 2
        if ($known -notcontains $id) {
            throw "devkit.json lists '$id', which devkit does not know. Known tools: $($known -join ', ')"
        }
        $tools[$id] = "$minVersion"
    }
    return $tools
}

function Test-VersionAtLeast([string]$Version, [string]$MinVersion) {
    if (-not $MinVersion) {
        return $true
    }
    $current = ConvertTo-Version $Version
    if (-not $current) {
        return $false
    }
    return $current -ge (ConvertTo-Version $MinVersion)
}

function Test-IsAdmin {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Runs a PowerShell command as administrator (shows a UAC prompt when not elevated)
function Invoke-Elevated([string]$Command) {
    if (Test-IsAdmin) {
        & ([scriptblock]::Create($Command))
        return
    }
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command))
    $process = Start-Process pwsh -Verb RunAs -Wait -PassThru -ArgumentList "-NoProfile", "-EncodedCommand", $encoded
    if ($process.ExitCode -ne 0) {
        throw "Elevated command failed (exit code $($process.ExitCode))."
    }
}
