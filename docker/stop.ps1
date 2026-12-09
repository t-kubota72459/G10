# G10 2026 - Stop Node-RED and save a backup
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'backup.ps1') -LeaveStopped
Write-Host 'Node-RED stopped and backup saved.'
