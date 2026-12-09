# G10 2026 - Node-RED /data backup (Windows PowerShell 5.1+)
[CmdletBinding()]
param(
    [switch]$LeaveStopped,
    [string]$DestinationDirectory,
    [switch]$AllowIncomplete
)

$ErrorActionPreference = 'Stop'
$composeFile = Join-Path $PSScriptRoot 'compose.yaml'
$volume = 'g10-2026_node_red_data'
$image = 'nodered/node-red:4.1.5'
$backupDir = Join-Path $PSScriptRoot 'backups'
function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw "Docker failed (exit $LASTEXITCODE): $($args -join ' ')" }
}
function Invoke-Compose {
    Invoke-Docker compose -f $composeFile -p g10-2026 @args
}
function Assert-Config {
    if (-not (Test-Path -LiteralPath $composeFile -PathType Leaf)) { throw 'compose.yaml not found.' }
    $cfg = (Invoke-Compose config --format json | Out-String) | ConvertFrom-Json
    $mount = @($cfg.services.'node-red'.volumes | Where-Object { $_.target -eq '/data' })
    if ($cfg.name -ne 'g10-2026' -or $cfg.services.'node-red'.image -ne $image -or
        $mount.Count -ne 1 -or $mount[0].type -ne 'volume' -or
        $mount[0].source -ne 'node_red_data' -or $cfg.volumes.node_red_data.name -ne $volume) {
        throw 'Unexpected Compose configuration. This script is for G10 2026 / Node-RED 4.1.5 only.'
    }
}
function Test-Volume {
    return (@(Invoke-Docker volume ls --format '{{.Name}}') -contains $volume)
}
function Assert-IdleVolume {
    $users = @(Invoke-Docker ps --filter "volume=$volume" --format '{{.Names}}')
    if ($users.Count -gt 0) { throw "Volume still in use: $($users -join ', ')" }
}
function New-TempDir {
    $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('g10-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dir | Out-Null
    return $dir
}
function Remove-Helper([string]$id) {
    if ($id) {
        & docker rm -f -v $id | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Warning "Could not remove helper container: $id" }
    }
}

Assert-Config
if (-not (Test-Volume)) { throw "Volume not found: $volume" }
if (-not $DestinationDirectory) { $DestinationDirectory = $backupDir }
New-Item -ItemType Directory -Path $DestinationDirectory -Force | Out-Null
$stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMdd-HHmmss-fff')
$name = "g10-2026-$stamp-$([guid]::NewGuid().ToString('N').Substring(0,8)).tar.gz"
$final = Join-Path $DestinationDirectory $name
$partial = "$final.partial"
$temp = New-TempDir
$localArchive = Join-Path $temp 'backup.tar.gz'
$helper = $null
$success = $false
$running = @(Invoke-Compose ps --status running -q node-red).Count -gt 0
try {
    if ($running) { Invoke-Compose stop -t 60 node-red | Out-Host }
    Assert-IdleVolume
    $archiveCommand = 'set -e; test -f /data/settings.js; tar -czf /tmp/backup.tar.gz -C /data .; tar -tzf /tmp/backup.tar.gz >/dev/null'
    if ($AllowIncomplete) { $archiveCommand = 'set -e; tar -czf /tmp/backup.tar.gz -C /data .; tar -tzf /tmp/backup.tar.gz >/dev/null' }
    $helper = (Invoke-Docker create --network none --user 0 --entrypoint /bin/sh --mount "type=volume,source=$volume,target=/data,readonly,volume-nocopy" $image -c $archiveCommand).Trim()
    Invoke-Docker start -a $helper | Out-Host
    if ((Invoke-Docker inspect --format '{{.State.ExitCode}}' $helper) -ne '0') { throw 'Archive creation failed.' }
    Invoke-Docker cp "${helper}:/tmp/backup.tar.gz" $localArchive | Out-Host
    Copy-Item -LiteralPath $localArchive -Destination $partial
    if ((Get-FileHash -LiteralPath $localArchive -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $partial -Algorithm SHA256).Hash) { throw 'Backup copy hash mismatch.' }
    Move-Item -LiteralPath $partial -Destination $final
    $success = $true
    Write-Host "Backup saved: $final"
} finally {
    Remove-Helper $helper
    if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial -Force -ErrorAction Continue }
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction Continue
    if ($running -and $success -and -not $LeaveStopped) { Invoke-Compose start node-red | Out-Host }
    if (-not $success) { Write-Warning 'Backup failed. Node-RED may be stopped. Previous backups were not overwritten.' }
}
