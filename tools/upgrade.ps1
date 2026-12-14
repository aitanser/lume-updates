<#
.SYNOPSIS
    Safely replaces a portable Lume install with a new green build.

.DESCRIPTION
    Keeps Data\ untouched: it holds settings, wallpapers, clipboard history and
    notes. Everything else in the target folder is program files and is replaced.
    The previous files are renamed to .bak-<timestamp> so a failed update can be
    rolled back by hand.

.EXAMPLE
    .\upgrade.ps1 -Package ..\Lume-1.1.7-lume.1-portable.zip -Target 'D:\Apps\Lume'
#>
param(
    [Parameter(Mandatory)][string]$Package,
    [Parameter(Mandatory)][string]$Target,
    [string]$DataFolder = "Data",
    [switch]$KeepBackup = $true
)

$ErrorActionPreference = 'Stop'

function Fail([string]$message) {
    Write-Host "ERROR: $message" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path -LiteralPath $Package)) { Fail "package not found: $Package" }
if (-not (Test-Path -LiteralPath $Target)) { Fail "target folder not found: $Target" }
if (-not (Test-Path -LiteralPath (Join-Path $Target 'LumeShell.exe'))) {
    Fail "target does not look like a Lume install: $Target (LumeShell.exe missing)"
}

# The running shell locks its own files, so an update while it is open is refused
# instead of half-copied.
$running = Get-Process -Name 'LumeShell' -ErrorAction SilentlyContinue
if ($running) { Fail "LumeShell is running (pid $($running.Id)). Quit Lume first." }

$stamp = Get-Date -Format 'yyyyMMddHHmmss'
$backup = Join-Path $Target (".bak-" + $stamp)
$temp = Join-Path $env:TEMP ("lume-upgrade-" + [guid]::NewGuid().ToString('N').Substring(0, 8))

Write-Host "package : $Package"
Write-Host "target  : $Target"
Write-Host "backup  : $backup"
Write-Host "data    : keeps '$DataFolder' untouched"
Write-Host ""

try {
    Expand-Archive -LiteralPath $Package -DestinationPath $temp -Force
    $root = Get-ChildItem -LiteralPath $temp -Directory | Select-Object -First 1
    if (-not $root) { Fail 'package has no top-level folder' }
    if (-not (Test-Path -LiteralPath (Join-Path $root.FullName 'LumeShell.exe'))) {
        Fail "package root does not contain LumeShell.exe: $($root.FullName)"
    }
} catch {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    Fail "cannot unpack package: $($_.Exception.Message)"
}

# Rename the old tree aside instead of deleting it: rollback is then a rename.
try {
    New-Item -ItemType Directory -Path $backup -Force | Out-Null
    Get-ChildItem -LiteralPath $Target -Force |
        Where-Object { $_.Name -ne $DataFolder -and $_.Name -notlike '.bak-*' } |
        ForEach-Object { Move-Item -LiteralPath $_.FullName -Destination $backup -Force }
} catch {
    Fail "cannot move old files aside: $($_.Exception.Message)"
}

try {
    Get-ChildItem -LiteralPath $root.FullName -Force |
        ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $Target -Recurse -Force }
} catch {
    Write-Host "copy failed, rolling back..." -ForegroundColor Yellow
    Get-ChildItem -LiteralPath $Target -Force |
        Where-Object { $_.Name -ne $DataFolder -and $_.Name -notlike '.bak-*' } |
        ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
    Get-ChildItem -LiteralPath $backup -Force |
        ForEach-Object { Move-Item -LiteralPath $_.FullName -Destination $Target -Force }
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    Fail "copy failed, previous version restored: $($_.Exception.Message)"
}

Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue

if (-not $KeepBackup) { Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue }

if (-not (Test-Path -LiteralPath (Join-Path $Target 'LumeShell.exe'))) {
    Fail "update finished but LumeShell.exe is missing; roll back from $backup"
}

Write-Host ""
Write-Host "done. start LumeShell.exe from $Target" -ForegroundColor Green
if ($KeepBackup) { Write-Host "previous files kept in $backup (delete after confirming the update)" }