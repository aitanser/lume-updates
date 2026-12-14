<#
.SYNOPSIS
    Turns one release artifact into updates.json.
.EXAMPLE
    .\publish.ps1 -Version 1.1.7-lume.6 -Package ..\Lume-1.1.7-lume.6-portable.zip -Owner myname -Repo lume-releases -Notes "fix conflicts"
#>
param(
    [Parameter(Mandatory)][string]$Version,
    [Parameter(Mandatory)][string]$Package,
    [Parameter(Mandatory)][string]$Owner,
    [Parameter(Mandatory)][string]$Repo,
    [string]$Notes = "",
    [string]$Output = "updates.json"
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Package)) { throw "package not found: $Package" }
$file = Get-Item -LiteralPath $Package
$hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
# The package carries this stamp compiled into LumeShell.exe (UTC hour). The
# manifest must use the same value, otherwise a rebuild looks 'already current'.
$build = $file.LastWriteTime.ToUniversalTime().ToString('yyyyMMddHH')
$runtime = 'native-win32'
$channel = 'native-verification'
$url  = "https://github.com/$Owner/$Repo/releases/download/v$Version/" + $file.Name
$doc = [ordered]@{
    version     = $Version
    build       = [int64]$build
    runtime     = $runtime
    channel     = $channel
    downloadUrl = $url
    sha256      = $hash
    size        = [int64]$file.Length
    notes       = $Notes
    published   = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
}
$json = ($doc | ConvertTo-Json -Depth 4) + "`n"
[System.IO.File]::WriteAllText((Join-Path (Get-Location) $Output), $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "wrote $Output"
Write-Host "  version $Version"
Write-Host "  sha256  $hash"
Write-Host "  size    $($file.Length) bytes"
Write-Host "upload $($file.Name) to GitHub Releases with tag v$Version"