$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
. (Join-Path $PSScriptRoot "compose.ps1")
$Base = "http://127.0.0.1:8080"
$AttachDir = Join-Path $Dir ".data\attachments"

$TargetError = "populate: project $Project must have a running app publishing 127.0.0.1:8080"
$Containers = @(& $Runtime ps -q --filter status=running --filter "label=com.docker.compose.project=$Project" --filter "label=com.docker.compose.service=app")
if ($LASTEXITCODE -ne 0) { throw $TargetError }
if ($Containers.Count -ne 1 -or $Containers[0] -cnotmatch "^[0-9a-f]{12,64}$") { throw $TargetError }
$Endpoint = & $Runtime port $Containers[0] 8080/tcp
if ($LASTEXITCODE -ne 0 -or "$Endpoint" -cne "127.0.0.1:8080") { throw $TargetError }

try {
    $null = Invoke-WebRequest -UseBasicParsing -Uri "$Base/healthz" -TimeoutSec 3
} catch {
    Write-Error "populate: server not running (run .\demo.ps1 run)"
    exit 1
}

function Invoke-CrmApi {
    param(
        [string]$Method,
        [string]$Path,
        $Body = $null,
        [string]$Token = "",
        [hashtable]$Headers = @{}
    )
    $h = @{}
    foreach ($k in $Headers.Keys) { $h[$k] = $Headers[$k] }
    if ($Token) { $h["Authorization"] = "Bearer $Token" }
    $params = @{
        Method          = $Method
        Uri             = "$Base$Path"
        Headers         = $h
        UseBasicParsing = $true
        TimeoutSec      = 15
    }
    if ($null -ne $Body) {
        $params["ContentType"] = "application/json; charset=utf-8"
        $params["Body"] = [System.Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 10 -Compress))
    }
    return Invoke-RestMethod @params
}

function Send-CrmAttachment {
    param(
        [string]$Token,
        [string]$ParentKey,
        [string]$ParentId,
        [string]$Filename
    )
    $filePath = Join-Path $AttachDir $Filename
    $fileBytes = [System.IO.File]::ReadAllBytes($filePath)
    $boundary = [System.Guid]::NewGuid().ToString("N")
    $enc = [System.Text.Encoding]::UTF8
    $ms = New-Object System.IO.MemoryStream
    $mime = if ($Filename.ToLowerInvariant().EndsWith(".csv")) { "text/csv" } else { "text/plain" }
    $head = $enc.GetBytes(
        "--$boundary`r`nContent-Disposition: form-data; name=`"$ParentKey`"`r`n`r`n$ParentId`r`n" +
        "--$boundary`r`nContent-Disposition: form-data; name=`"file`"; filename=`"$Filename`"`r`nContent-Type: $mime`r`n`r`n"
    )
    $tail = $enc.GetBytes("`r`n--$boundary--`r`n")
    $ms.Write($head, 0, $head.Length)
    $ms.Write($fileBytes, 0, $fileBytes.Length)
    $ms.Write($tail, 0, $tail.Length)
    $bodyBytes = $ms.ToArray()
    $ms.Dispose()
    $null = Invoke-RestMethod -Method Post -Uri "$Base/api/attachments" `
        -Headers @{ Authorization = "Bearer $Token" } `
        -ContentType "multipart/form-data; boundary=$boundary" `
        -Body $bodyBytes -UseBasicParsing -TimeoutSec 15
}

$status = Invoke-CrmApi -Method "Get" -Path "/api/setup/status"
if (-not $status.setup_open) {
    Write-Error "populate: database is not empty (run .\demo.ps1 reset first)"
    exit 1
}

$owner = Invoke-CrmApi -Method "Post" -Path "/api/setup" -Body @{
    workspace = @{
        name            = "Northbench LLP"
        slug            = "northbench-llp"
        currency        = "INR"
        timezone        = "Asia/Kolkata"
        default_country = "IN"
    }
    owner = @{
        name     = "Akash Sharma"
        email    = "akash@northbench.in"
        password = "akash@2027"
    }
}

$login = Invoke-CrmApi -Method "Post" -Path "/api/auth/login" `
    -Body @{ email = "akash@northbench.in"; password = "akash@2027" } `
    -Headers @{ "X-Client-Mode" = "token" }
$token = $login.token

$harsh = Invoke-CrmApi -Method "Post" -Path "/api/users" -Token $token -Body @{ name = "Harsh Agarwal"; email = "harsh@northbench.in"; password = "harsh@2027"; role = "manager" }
$rohit = Invoke-CrmApi -Method "Post" -Path "/api/users" -Token $token -Body @{ name = "Rohit Srivastav"; email = "rohit@northbench.in"; password = "rohit@2027"; role = "rep" }
$users = @{
    "Akash Sharma"    = $owner.id
    "Harsh Agarwal"   = $harsh.id
    "Rohit Srivastav" = $rohit.id
}

$pipelines = Invoke-CrmApi -Method "Get" -Path "/api/pipelines" -Token $token
$stages = @{}
foreach ($s in $pipelines[0].stages) { $stages[$s.name] = $s.id }

$companyDefs = @(
    @("Shwetambara LLP", "shwetambara.example", "Akash Sharma"),
    @("Shwetambara Swiss Looms", "shwetambaraswisslooms.example", "Rohit Srivastav"),
    @("Bansal Tea & Spices", "bansalteaspices.example", "Akash Sharma"),
    @("Goenka Minerals", "goenkaminerals.example", "Akash Sharma"),
    @("Sinclair Designs", "sinclairdesigns.example", "Rohit Srivastav")
)
$companies = @{}
foreach ($def in $companyDefs) {
    $co = Invoke-CrmApi -Method "Post" -Path "/api/companies" -Token $token -Body @{ name = $def[0]; domain = $def[1]; owner_id = $users[$def[2]] }
    $companies[$def[0]] = $co.id
}

$contactDefs = @(
    @("Shwetambara Bansal", "+919000000001", "shwetambara@hotmail.com", "Shwetambara LLP", "customer", "Akash Sharma"),
    @("Prachi Goenka", "+919000000002", "prachi@outlook.com", "Bansal Tea & Spices", "active", "Akash Sharma"),
    @("Tanisha Bajaj", "+919000000003", "tanisha@yahoo.com", $null, "enquiry", "Akash Sharma"),
    @("Utsav Panchal", "+919000000004", "utsav@gmail.com", $null, "active", "Rohit Srivastav"),
    @("Ananya Rawat", "+919000000005", "ananya@proton.me", $null, "enquiry", "Harsh Agarwal"),
    @("Ved Tomar", "+919000000006", "ved@outlook.com", $null, "active", "Rohit Srivastav"),
    @("Ada Chaturvedi", "+919000000007", "ada@gmail.com", $null, "enquiry", "Harsh Agarwal"),
    @("Reeya Chettri", "+919000000008", "reeya@yahoo.com", $null, "enquiry", "Rohit Srivastav"),
    @("Ayesha Merchant", "+919000000009", "ayesha@gmail.com", "Shwetambara Swiss Looms", "active", "Rohit Srivastav"),
    @("Bali Chaturvedi", "+919000000010", "bali@outlook.com", $null, "enquiry", "Harsh Agarwal"),
    @("Bhavesh Goenka", "+919000000011", "bhavesh@gmail.com", "Goenka Minerals", "active", "Akash Sharma"),
    @("Edulji Bharucha", "+919000000012", "edulji@proton.me", $null, "customer", "Harsh Agarwal"),
    @("Fardeen Chishti", "+919000000013", "fardeen@yahoo.com", $null, "active", "Rohit Srivastav"),
    @("Freya Sodawala", "+919000000014", "freya@gmail.com", $null, "active", "Akash Sharma"),
    @("Ishita Sinclair", "+919000000015", "ishita@outlook.com", "Sinclair Designs", "enquiry", "Rohit Srivastav"),
    @("Ismaile Rami Al Saleh", "+919000000016", "ismaile@gmail.com", $null, "active", "Harsh Agarwal"),
    @("Khriesenuo Yhome", "+919000000017", "khriesenuo@proton.me", $null, "enquiry", "Harsh Agarwal"),
    @("Maria Varghese", "+919000000018", "maria@outlook.com", "Shwetambara LLP", "active", "Harsh Agarwal"),
    @("Rudra Basnet", "+919000000019", "rudra@gmail.com", $null, "enquiry", "Rohit Srivastav")
)
$contacts = @{}
foreach ($def in $contactDefs) {
    $payload = @{
        name       = $def[0]
        lifecycle  = $def[4]
        owner_id   = $users[$def[5]]
        identities = @(
            @{ kind = "phone"; raw_value = $def[1]; is_primary = $true },
            @{ kind = "email"; raw_value = $def[2]; is_primary = $true }
        )
    }
    if ($def[3]) { $payload["company_id"] = $companies[$def[3]] }
    $c = Invoke-CrmApi -Method "Post" -Path "/api/contacts" -Token $token -Body $payload
    $contacts[$def[0]] = $c.id
}

$oldId = Invoke-CrmApi -Method "Post" -Path "/api/contacts/$($contacts['Shwetambara Bansal'])/identities" -Token $token -Body @{ kind = "phone"; raw_value = "+919000000099"; label = "old" }
$null = Invoke-CrmApi -Method "Post" -Path "/api/contacts/$($contacts['Shwetambara Bansal'])/identities/$($oldId.id)/archive" -Token $token -Body @{ end_reason = "old number" }

$dealDefs = @(
    @("Office software setup", "Shwetambara Bansal", "Shwetambara LLP", "Won", 4500000, "Akash Sharma", $null, $false),
    @("Fleet tracking sheet cleanup", "Prachi Goenka", "Bansal Tea & Spices", "Quote Sent", 2800000, "Akash Sharma", $null, $false),
    @("Warehouse billing migration", "Bhavesh Goenka", "Goenka Minerals", "Qualified", 6000000, "Akash Sharma", $null, $false),
    @("Inventory lookup tool", "Ayesha Merchant", "Shwetambara Swiss Looms", "New", $null, "Rohit Srivastav", $null, $false),
    @("Storefront support retainer", "Maria Varghese", "Shwetambara LLP", "Quote Sent", 1800000, "Harsh Agarwal", $null, $false),
    @("Annual maintenance renewal", "Edulji Bharucha", $null, "Won", 7200000, "Harsh Agarwal", $null, $false),
    @("Internal directory setup", "Utsav Panchal", $null, "Lost", 2200000, "Rohit Srivastav", "price", $false),
    @("Booking form overhaul", "Ved Tomar", $null, "Lost", 3000000, "Rohit Srivastav", "timing", $false),
    @("Data export cleanup", "Freya Sodawala", $null, "Qualified", 1500000, "Akash Sharma", $null, $true),
    @("Website contact workflow", "Ismaile Rami Al Saleh", $null, "New", 2000000, "Harsh Agarwal", $null, $false)
)
$deals = @{}
foreach ($def in $dealDefs) {
    $stageName = if (-not $def[6] -and -not $def[7]) { $def[3] } else { "New" }
    $payload = @{
        title      = $def[0]
        contact_id = $contacts[$def[1]]
        owner_id   = $users[$def[5]]
        stage_id   = $stages[$stageName]
    }
    if ($def[2]) { $payload["company_id"] = $companies[$def[2]] }
    if ($null -ne $def[4]) { $payload["amount_minor"] = $def[4] }
    $d = Invoke-CrmApi -Method "Post" -Path "/api/deals" -Token $token -Body $payload
    if ($def[6]) {
        $d = Invoke-CrmApi -Method "Patch" -Path "/api/deals/$($d.id)" -Token $token -Body @{ version = $d.version; stage_id = $stages["Lost"]; lost_reason = $def[6] }
    }
    if ($def[7]) {
        $d = Invoke-CrmApi -Method "Patch" -Path "/api/deals/$($d.id)" -Token $token -Body @{ version = $d.version; stage_id = $stages["Lost"]; lost_reason = "timing" }
        $d = Invoke-CrmApi -Method "Patch" -Path "/api/deals/$($d.id)" -Token $token -Body @{ version = $d.version; stage_id = $stages["Qualified"] }
    }
    $deals[$def[0]] = $d.id
}

$istOffset = [TimeSpan]::FromMinutes(330)
$nowIst = [DateTimeOffset]::UtcNow.ToOffset($istOffset)
$todayIst = New-Object DateTimeOffset($nowIst.Year, $nowIst.Month, $nowIst.Day, 10, 0, 0, $istOffset)
function Get-DueUtc([int]$Days) { return $todayIst.AddDays($Days).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ") }

$taskDefs = @(
    @("Call back regarding pricing", "deal_id", $deals["Fleet tracking sheet cleanup"], -2, "Akash Sharma"),
    @("Share revised checklist", "contact_id", $contacts["Tanisha Bajaj"], -1, "Akash Sharma"),
    @("Confirm installation date", "deal_id", $deals["Storefront support retainer"], 0, "Harsh Agarwal"),
    @("Send intro message", "contact_id", $contacts["Rudra Basnet"], 0, "Rohit Srivastav"),
    @("Follow up after demo", "contact_id", $contacts["Ishita Sinclair"], 0, "Rohit Srivastav"),
    @("Review scope notes", "deal_id", $deals["Warehouse billing migration"], 3, "Akash Sharma"),
    @("Check in on paused request", "contact_id", $contacts["Ada Chaturvedi"], 7, "Harsh Agarwal")
)
foreach ($def in $taskDefs) {
    $body = @{ title = $def[0]; due_at = (Get-DueUtc $def[3]); assignee_id = $users[$def[4]] }
    $body[$def[1]] = $def[2]
    $null = Invoke-CrmApi -Method "Post" -Path "/api/tasks" -Token $token -Body $body
}

$eventDefs = @(
    @("Shwetambara Bansal", "call", "Confirmed final setup details and handover schedule."),
    @("Prachi Goenka", "message", "Sent updated quote sheet and asked for confirmation."),
    @("Bhavesh Goenka", "note", "Requested a single export format before approval."),
    @("Ayesha Merchant", "call", "Initial discussion completed; waiting on sample item list."),
    @("Edulji Bharucha", "note", "Renewal approved for the next 12 months."),
    @("Utsav Panchal", "message", "Declined for now due to budget."),
    @("Ved Tomar", "call", "Asked to revisit next quarter."),
    @("Freya Sodawala", "note", "Reopened after internal timeline changed.")
)
foreach ($def in $eventDefs) {
    $null = Invoke-CrmApi -Method "Post" -Path "/api/events" -Token $token -Body @{
        subject_type = "contact"
        subject_id   = $contacts[$def[0]]
        kind         = $def[1]
        summary      = $def[2]
    }
}

$attachDefs = @(
    @("contact_id", $contacts["Tanisha Bajaj"], "enquiry-notes.txt"),
    @("deal_id", $deals["Warehouse billing migration"], "requirements-summary.txt"),
    @("deal_id", $deals["Fleet tracking sheet cleanup"], "quote-items.csv"),
    @("company_id", $companies["Shwetambara LLP"], "meeting-summary.txt")
)
foreach ($def in $attachDefs) {
    Send-CrmAttachment -Token $token -ParentKey $def[0] -ParentId $def[1] -Filename $def[2]
}

Write-Host "populate: done"
Write-Host "  workspace:   Northbench LLP (INR, IN, Asia/Kolkata)"
Write-Host "  owner:       akash@northbench.in / akash@2027"
Write-Host "  manager:     harsh@northbench.in / harsh@2027"
Write-Host "  rep:         rohit@northbench.in / rohit@2027"
