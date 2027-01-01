$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
. (Join-Path $PSScriptRoot "compose.ps1")

Invoke-DemoCompose down
Write-Host "Stopped."
