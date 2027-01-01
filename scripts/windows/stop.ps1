$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))

if (Get-Command podman -ErrorAction SilentlyContinue) {
    $Runtime = "podman"
} elseif (Get-Command docker -ErrorAction SilentlyContinue) {
    $Runtime = "docker"
} else {
    Write-Error "Install Podman Desktop or Docker Desktop first."
    exit 1
}

& $Runtime compose -f (Join-Path $Dir "compose.yml") down
Write-Host "Stopped."
