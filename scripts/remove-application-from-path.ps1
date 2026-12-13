# Removes a folder from PATH (user and machine) and from the current session.
# Removing it from the machine PATH needs admin (asks through UAC).
param(
    [Parameter(Mandatory = $true)]
    [string]$PathToRemove
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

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

$userEntries = Get-PathEntries "User"
if ($userEntries | Where-Object { Test-SamePath $_ $PathToRemove }) {
    $remaining = $userEntries | Where-Object { -not (Test-SamePath $_ $PathToRemove) }
    [Environment]::SetEnvironmentVariable("Path", ($remaining -join ';'), "User")
    Write-Host "Removed from user PATH: $PathToRemove"
}

$machineEntries = Get-PathEntries "Machine"
if ($machineEntries | Where-Object { Test-SamePath $_ $PathToRemove }) {
    $remaining = $machineEntries | Where-Object { -not (Test-SamePath $_ $PathToRemove) }
    $newMachinePath = $remaining -join ';'
    Write-Host "Removing from the machine PATH (needs admin): $PathToRemove"
    Invoke-Elevated "[Environment]::SetEnvironmentVariable('Path', '$($newMachinePath.Replace("'", "''"))', 'Machine')"
}

$env:Path = ($env:Path -split ';' | Where-Object { $_ -and -not (Test-SamePath $_ $PathToRemove) }) -join ';'
exit 0
