# Reloads PATH from the registry into the current session, so tools that an
# installer just added are usable without opening a new terminal.
# Entries that only exist in this session are kept.

$ErrorActionPreference = "Stop"

$machine = [Environment]::GetEnvironmentVariable("Path", "Machine") -split ';'
$user = [Environment]::GetEnvironmentVariable("Path", "User") -split ';'
$session = $env:Path -split ';'

$seen = @{}
$merged = foreach ($entry in ($machine + $user + $session)) {
    $key = $entry.TrimEnd('\').ToLowerInvariant()
    if ($entry -and -not $seen.ContainsKey($key)) {
        $seen[$key] = $true
        $entry
    }
}
$env:Path = $merged -join ';'
