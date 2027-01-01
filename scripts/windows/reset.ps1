param([ValidateSet("reset", "purge")][string]$Mode = "reset")
$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
$Image = "crm-demo:latest"

if (Get-Command podman -ErrorAction SilentlyContinue) {
    $Runtime = "podman"
} elseif (Get-Command docker -ErrorAction SilentlyContinue) {
    $Runtime = "docker"
} else {
    Write-Error "Install Podman Desktop or Docker Desktop first."
    exit 1
}

if ($Mode -eq "purge") {
    $Confirm = Read-Host "purge: stop containers, wipe all data volumes, and remove ${Image}? [y/N]"
} else {
    $Confirm = Read-Host "reset: stop containers and wipe all data volumes back to /setup? [y/N]"
}

if ($Confirm -notmatch "^(y|yes)$") {
    Write-Host "${Mode}: cancelled"
    exit 0
}

& $Runtime compose -f (Join-Path $Dir "compose.yml") down -v

if ($Mode -eq "purge") {
    $Exists = $false
    try {
        & $Runtime image inspect $Image *> $null
        if ($LASTEXITCODE -eq 0) { $Exists = $true }
    } catch {
        $Exists = $false
    }
    if ($Exists) {
        & $Runtime rmi $Image *> $null
        Write-Host "purge: removed $Image"
    }
    Write-Host "purge: complete (you may now delete this folder)"
} else {
    Write-Host "reset: complete (run .\demo.ps1 run to start fresh at /setup)"
}
