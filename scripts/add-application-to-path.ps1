# Adds a folder to PATH (persistent) and to the current session.
# Running it twice is safe: a folder that is already there is not added again.
#
#   -First  Put the folder at the front of the machine PATH, so it wins over
#           older copies of the same tool. Windows searches the machine PATH
#           before the user PATH, so this needs admin (asks through UAC).
#           Without it, the folder is appended to the user PATH (no admin).
param(
    [Parameter(Mandatory = $true)]
    [string]$PathToAdd,

    [switch]$First
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

$PathToAdd = $PathToAdd.TrimEnd('\')

function Test-SamePath([string]$A, [string]$B) {
    return $A.TrimEnd('\') -ieq $B.TrimEnd('\')
}

function Get-PathEntries([string]$Scope) {
    $value = [Environment]::GetEnvironmentVariable("Path", $Scope)
    if (-not $value) {
        return @()
    }
    return @($value -split ';' | Where-Object { $_ })
}

if ($First) {
    $machineEntries = Get-PathEntries "Machine"
    if ($machineEntries.Count -eq 0 -or -not (Test-SamePath $machineEntries[0] $PathToAdd)) {
        $rest = $machineEntries | Where-Object { -not (Test-SamePath $_ $PathToAdd) }
        $newMachinePath = (@($PathToAdd) + $rest) -join ';'
        Write-Host "Moving to the front of the machine PATH (needs admin): $PathToAdd"
        Invoke-Elevated "[Environment]::SetEnvironmentVariable('Path', '$($newMachinePath.Replace("'", "''"))', 'Machine')"
    }

    # A copy in the user PATH would be redundant
    $userEntries = Get-PathEntries "User"
    if ($userEntries | Where-Object { Test-SamePath $_ $PathToAdd }) {
        $remaining = $userEntries | Where-Object { -not (Test-SamePath $_ $PathToAdd) }
        [Environment]::SetEnvironmentVariable("Path", ($remaining -join ';'), "User")
    }

    $sessionRest = $env:Path -split ';' | Where-Object { $_ -and -not (Test-SamePath $_ $PathToAdd) }
    $env:Path = (@($PathToAdd) + $sessionRest) -join ';'
    exit 0
}

$allEntries = (Get-PathEntries "Machine") + (Get-PathEntries "User")
if (-not ($allEntries | Where-Object { Test-SamePath $_ $PathToAdd })) {
    $userEntries = Get-PathEntries "User"
    [Environment]::SetEnvironmentVariable("Path", ((@($userEntries) + $PathToAdd) -join ';'), "User")
    Write-Host "Added to user PATH: $PathToAdd"
}

# Make it usable right away without restarting the terminal
if (-not ($env:Path -split ';' | Where-Object { $_ -and (Test-SamePath $_ $PathToAdd) })) {
    $env:Path = "$($env:Path.TrimEnd(';'));$PathToAdd"
}
exit 0
