# Installs MongoDB Community Server and turns it into a single-node replica set.
#
# Multi-document transactions need MongoDB's oplog, which only exists once
# replication is enabled. A one-member replica set is enough to unlock it.
# Editing mongod.cfg and restarting the service need admin (asks through UAC).
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

$ReplicaSetName = "rs0"
$ServiceName = "MongoDB"

# Newest server first: C:\Program Files\MongoDB\Server\<version>\bin
function Get-MongoBinDirs {
    $serverDir = Join-Path $env:ProgramFiles "MongoDB\Server"
    if (-not (Test-Path $serverDir)) {
        return @()
    }
    return Get-ChildItem $serverDir -Directory |
        Sort-Object { ConvertTo-Version $_.Name } -Descending |
        ForEach-Object { Join-Path $_.FullName "bin" }
}

function Assert-Mongosh {
    if (-not (Get-Command mongosh -ErrorAction SilentlyContinue)) {
        throw "mongosh is not installed or not on PATH. Run install-mongosh.ps1 first."
    }
}

function Enable-ReplicaSetConfig {
    $binDir = Get-MongoBinDirs | Select-Object -First 1
    $configPath = $null
    if ($binDir) {
        $configPath = Join-Path $binDir "mongod.cfg"
    }
    if (-not $configPath -or -not (Test-Path $configPath)) {
        throw "Could not find mongod.cfg, so the replica set was not set up."
    }

    $config = Get-Content $configPath -Raw
    if ($config -match "(?m)^\s*replSetName:\s*$([regex]::Escape($ReplicaSetName))\s*$") {
        Write-Host "OK: Replica set '$ReplicaSetName' already configured in mongod.cfg."
        return
    }

    Write-Host "Enabling replica set '$ReplicaSetName' in mongod.cfg and restarting MongoDB (needs admin)..."
    $escapedPath = $configPath.Replace("'", "''")
    Invoke-Elevated ("Add-Content -Path '$escapedPath' -Value ""``r``nreplication:``r``n  replSetName: $ReplicaSetName``r``n""; " +
        "Restart-Service -Name $ServiceName")
    Start-Sleep -Seconds 3
}

function Initialize-ReplicaSet {
    $status = & mongosh --quiet --eval "try { rs.status().ok } catch (e) { 0 }" 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Could not connect to MongoDB with mongosh. Is the '$ServiceName' service running?"
    }
    if ("$status".Trim() -eq "1") {
        Write-Host "OK: Replica set '$ReplicaSetName' already initiated."
        return
    }

    Write-Host "Initiating replica set '$ReplicaSetName'..."
    & mongosh --quiet --eval "rs.initiate()"
    if ($LASTEXITCODE -ne 0) {
        throw "rs.initiate() failed (exit code $LASTEXITCODE)."
    }
    Write-Host "OK: Replica set '$ReplicaSetName' initiated."
}

& "$PSScriptRoot\install-winget-tool.ps1" -Id mongodb -MinVersion $MinVersion -PathDirs @(Get-MongoBinDirs)
$code = $LASTEXITCODE

Assert-Mongosh
Enable-ReplicaSetConfig
Initialize-ReplicaSet

exit $code
