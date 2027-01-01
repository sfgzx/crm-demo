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

$Exists = $false
try {
    & $Runtime image inspect $Image *> $null
    if ($LASTEXITCODE -eq 0) { $Exists = $true }
} catch {
    $Exists = $false
}

if (-not $Exists) {
    $Candidates = @(
        (Join-Path $Dir "crm-demo-image.tar.gz"),
        (Join-Path $Dir ".out\crm-demo-image.tar.gz"),
        (Join-Path $Dir "crm-demo-image.tar"),
        (Join-Path $Dir ".out\crm-demo-image.tar")
    )
    $Archive = $Candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Archive) {
        Write-Error "Missing crm-demo-image.tar.gz. Download it from Releases into this folder."
        exit 1
    }
    Write-Host "Loading image from $(Split-Path -Leaf $Archive)..."
    & $Runtime load -i $Archive
}

& $Runtime compose -f (Join-Path $Dir "compose.yml") up -d

Write-Host "Waiting for http://localhost:8080/healthz ..."
for ($i = 0; $i -lt 40; $i++) {
    try {
        $resp = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:8080/healthz" -TimeoutSec 2
        if ($resp.StatusCode -eq 200) {
            Write-Host "Ready at http://localhost:8080"
            exit 0
        }
    } catch {}
    Start-Sleep -Milliseconds 500
}

Write-Error "Timed out waiting for server."
exit 1
