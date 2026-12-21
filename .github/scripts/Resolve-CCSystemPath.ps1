[CmdletBinding()]
param([switch]$Firmware)

$ErrorActionPreference = 'Stop'
$workspace = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$path = $workspace
$setting = 'HOME_REPO'

if ($Firmware) {
    $path = (Resolve-Path -LiteralPath (Join-Path $workspace 'ec_accurev_git')).Path
    $setting = 'HOME_EC_ACCUREV_GIT_REPO'
}

$pattern = [Environment]::GetEnvironmentVariable($setting)
if ($pattern -and $path -notlike $pattern.TrimEnd('\', '/')) {
    throw "Checkout '$path' does not match $setting ('$pattern')."
}

$gitRoot = & git -C $path rev-parse --show-toplevel
if ($LASTEXITCODE -ne 0 -or [IO.Path]::GetFullPath($gitRoot) -ne $path) {
    throw "'$path' is not an initialized Git checkout root."
}

$path
