# Installs Air with 'go install' and makes sure Go's bin folder is on PATH.
param(
    [string]$MinVersion
)

$ErrorActionPreference = "Stop"

. "$PSScriptRoot\common.ps1"

function Assert-Go {
    if (-not (Get-Command go -ErrorAction SilentlyContinue)) {
        throw "Go is not installed or not on PATH. Run install-go.ps1 first."
    }
}

$tool = Get-Tool "air"

Assert-Go

if (Test-ToolInstalled $tool) {
    $version = Get-ToolVersion $tool
    if (Test-VersionAtLeast $version $MinVersion) {
        Write-Host "OK: Air $version already installed: $((Get-Command air).Source)"
        exit 0
    }
    Write-Host "Air $version found, but $MinVersion or newer is required. Upgrading via 'go install'..."
}
else {
    Write-Host "Air not found. Installing via 'go install'..."
}

& go install "$($tool.GoModule)@latest"
if ($LASTEXITCODE -ne 0) {
    throw "go install failed (exit code $LASTEXITCODE)."
}

# Resolve the Go bin directory (where 'go install' places binaries)
$goBin = & go env GOBIN
if ([string]::IsNullOrWhiteSpace($goBin)) {
    $goBin = Join-Path (& go env GOPATH) "bin"
}
& "$PSScriptRoot\add-application-to-path.ps1" $goBin

if (-not (Test-ToolInstalled $tool)) {
    throw "Air installed but still not accessible from PATH. Try opening a new PowerShell window."
}

Write-Host "OK: Air $(Get-ToolVersion $tool) installed successfully: $((Get-Command air).Source)"
exit 0
