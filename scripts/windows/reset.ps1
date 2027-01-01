param([ValidateSet("reset", "purge")][string]$Mode = "reset")
$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
. (Join-Path $PSScriptRoot "compose.ps1")
$Image = "localhost/crm-demo:latest"
$Volumes = "${Project}_crm_demo_pg and ${Project}_crm_demo_attachments"

$Prompt = "${Mode}: stop project $Project and delete volumes $Volumes"
if ($Mode -eq "purge") {
    $Prompt += " and remove $Image"
}
$Confirm = Read-Host "${Prompt}? [y/N]"

if ($Confirm -notmatch "^(y|yes)$") {
    Write-Host "${Mode}: cancelled"
    exit 0
}

Invoke-DemoCompose down -v

if ($Mode -eq "purge") {
    if (Test-DemoImage $Image) {
        & $Runtime rmi $Image
        if ($LASTEXITCODE -ne 0) { throw "Image removal failed (exit $LASTEXITCODE)." }
        Write-Host "purge: removed $Image"
    }
    Write-Host "purge: complete (you may now delete this folder)"
} else {
    Write-Host "reset: complete (run .\demo.ps1 run to start fresh at /setup)"
}
