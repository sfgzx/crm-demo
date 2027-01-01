if (Get-Command podman -ErrorAction SilentlyContinue) {
    $Runtime = "podman"
} elseif (Get-Command docker -ErrorAction SilentlyContinue) {
    $Runtime = "docker"
} else {
    throw "Install Podman with a Compose provider or Docker Desktop."
}

$PathBytes = [System.Text.Encoding]::UTF8.GetBytes($Dir.ToLowerInvariant())
$PathStream = [System.IO.MemoryStream]::new($PathBytes)
try {
    $Digest = (Get-FileHash -InputStream $PathStream -Algorithm SHA256).Hash.ToLowerInvariant()
} finally {
    $PathStream.Dispose()
}
$Project = "crm-demo-" + $Digest.Substring(0, 32)

function Invoke-DemoCompose {
    & $Runtime compose -p $Project -f (Join-Path $Dir "compose.yml") @args
    if ($LASTEXITCODE -ne 0) { throw "Compose command failed (exit $LASTEXITCODE)." }
}

function Test-DemoImage {
    param([string]$Image)
    try {
        & $Runtime image inspect $Image *> $null
        return $LASTEXITCODE -eq 0
    } catch {
        return $false
    }
}
