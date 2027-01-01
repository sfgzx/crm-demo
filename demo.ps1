param([string]$Command = "help")
$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Scripts = Join-Path $Dir "scripts\windows"

function Show-Usage {
    Write-Host @"
usage: .\demo.ps1 <command>

lifecycle:
  run,      -r    load image if needed and start demo on http://localhost:8080
  stop,     -x    stop containers and network (keeps data)
  status,   -s    show running container status

data and cleanup:
  populate, -p    seed sample demo dataset (empty database only)
  reset,    -rs   stop containers and wipe all data back to /setup
  purge,    -pg   stop containers, wipe data, and remove demo image

help:
  help,     -h    show this help
"@
}

switch ($Command) {
    { $_ -in "run", "-r" } {
        & (Join-Path $Scripts "start.ps1")
    }
    { $_ -in "stop", "-x" } {
        & (Join-Path $Scripts "stop.ps1")
    }
    { $_ -in "status", "-s" } {
        if (Get-Command podman -ErrorAction SilentlyContinue) {
            & podman compose -f (Join-Path $Dir "compose.yml") ps
        } elseif (Get-Command docker -ErrorAction SilentlyContinue) {
            & docker compose -f (Join-Path $Dir "compose.yml") ps
        } else {
            Write-Error "Install Podman Desktop or Docker Desktop first."
            exit 1
        }
    }
    { $_ -in "populate", "-p" } {
        & (Join-Path $Scripts "populate.ps1")
    }
    { $_ -in "reset", "-rs" } {
        & (Join-Path $Scripts "reset.ps1") -Mode reset
    }
    { $_ -in "purge", "-pg" } {
        & (Join-Path $Scripts "reset.ps1") -Mode purge
    }
    { $_ -in "help", "-h", "--help", "" } {
        Show-Usage
    }
    default {
        Show-Usage
        exit 1
    }
}
