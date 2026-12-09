# G10 2026 - Node-RED /data restore (Windows PowerShell 5.1+)
[CmdletBinding()]
param([string]$Archive)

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
if (-not $Archive) {
    if (-not (Test-Path -LiteralPath $backupDir -PathType Container)) { throw 'Backup directory not found.' }
    $latest = Get-ChildItem -LiteralPath $backupDir -File -Filter 'g10-2026-*.tar.gz' | Sort-Object Name -Descending | Select-Object -First 1
    if (-not $latest) { throw 'No backup archive found.' }
    $Archive = $latest.FullName
}
$Archive = (Resolve-Path -LiteralPath $Archive).ProviderPath
if (-not (Test-Path -LiteralPath $Archive -PathType Leaf)) { throw 'Archive not found.' }
$existing = Test-Volume
Write-Host "Restore source: $Archive"
Write-Host "Restore target: $volume"
if ($existing) { Write-Warning 'Existing data will be backed up to backups\before-restore, then replaced.' }
Write-Warning 'Use only your own trusted G10 backup. Node-RED will remain stopped after restore.'
if ((Read-Host 'Type RESTORE to continue') -cne 'RESTORE') { Write-Host 'Cancelled.'; return }
$temp = New-TempDir
$localArchive = Join-Path $temp 'restore.tar.gz'
$helper = $null
$success = $false
try {
    Copy-Item -LiteralPath $Archive -Destination $localArchive
    if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $localArchive -Algorithm SHA256).Hash) { throw 'Archive copy hash mismatch.' }
    # Ensure the pinned image is available without starting Node-RED.
    if (-not (@(Invoke-Docker image ls --format '{{.Repository}}:{{.Tag}}') -contains $image)) { Invoke-Docker pull $image | Out-Host }
    # Validate and fully extract the archive in an isolated helper before touching live data.
    $helper = (Invoke-Docker create --network none --user 0 --entrypoint /bin/sh $image -c 'set -e; mkdir -p /tmp/stage; tar -tzf /tmp/restore.tar.gz >/dev/null; tar -xzf /tmp/restore.tar.gz -C /tmp/stage; test -f /tmp/stage/settings.js').Trim()
    Invoke-Docker cp $localArchive "${helper}:/tmp/restore.tar.gz" | Out-Host
    Invoke-Docker start -a $helper | Out-Host
    if ((Invoke-Docker inspect --format '{{.State.ExitCode}}' $helper) -ne '0') { throw 'Archive validation failed.' }
    Remove-Helper $helper
    $helper = $null
    if ($existing) {
        $backupScript = Join-Path $PSScriptRoot 'backup.ps1'
        if (-not (Test-Path -LiteralPath $backupScript -PathType Leaf)) { throw 'backup.ps1 is required for safe restore.' }
        & $backupScript -LeaveStopped -AllowIncomplete -DestinationDirectory (Join-Path $backupDir 'before-restore')
    } else {
        Invoke-Compose create node-red | Out-Host
    }
    if (-not (Test-Volume)) { throw 'Restore target volume not found.' }
    Assert-IdleVolume
    # The archive has been validated and existing data saved. Replace only /data contents.
    $helper = (Invoke-Docker create --network none --user 0 --entrypoint /bin/sh --mount "type=volume,source=$volume,target=/data,volume-nocopy" $image -c 'set -e; tar -tzf /tmp/restore.tar.gz >/dev/null; rm -rf /data/* /data/.[!.]* /data/..?*; tar -xzf /tmp/restore.tar.gz -C /data; test -f /data/settings.js').Trim()
    Invoke-Docker cp $localArchive "${helper}:/tmp/restore.tar.gz" | Out-Host
    Invoke-Docker start -a $helper | Out-Host
    if ((Invoke-Docker inspect --format '{{.State.ExitCode}}' $helper) -ne '0') { throw 'Restore failed.' }
    $success = $true
    Write-Host 'Restore complete. Start with: docker compose up -d'
} finally {
    Remove-Helper $helper
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction Continue
    if (-not $success) { Write-Warning 'Restore did not complete. Do not start Node-RED until the data is checked. If replacement began, use the saved before-restore archive for recovery.' }
}
