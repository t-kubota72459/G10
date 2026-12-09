# G10 2026 - Start Node-RED
[CmdletBinding()]
param()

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

Assert-Config
Invoke-Compose up -d node-red | Out-Host
Invoke-Compose ps node-red | Out-Host
Write-Host 'Node-RED: http://localhost:1881 (current test configuration)'
Write-Host 'Check that the service is ready before opening the editor.'
