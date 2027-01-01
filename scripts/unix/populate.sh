#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${DIR}/scripts/unix/compose.sh"
URL="http://127.0.0.1:8080"
ATTACH_DIR="${DIR}/.data/attachments"

if ! container=$("$RUNTIME" ps -q --filter status=running \
     --filter "label=com.docker.compose.project=${PROJECT}" --filter label=com.docker.compose.service=app) ||
   [[ ! "$container" =~ ^[0-9a-f]{12,64}$ ]] ||
   ! endpoint=$("$RUNTIME" port "$container" 8080/tcp) ||
   [[ "$endpoint" != 127.0.0.1:8080 ]]; then
  echo "populate: project ${PROJECT} must have a running app publishing 127.0.0.1:8080" >&2
  exit 1
fi

if ! curl -fsS "${URL}/healthz" >/dev/null 2>&1; then
  echo "populate: server not running (run ./demo run)" >&2
  exit 1
fi

export CRM_URL="$URL"
export CRM_ATTACH_DIR="$ATTACH_DIR"

exec python3 - <<'PY'
import datetime
import json
import os
import sys
import urllib.error
import urllib.request
import uuid

BASE = os.environ["CRM_URL"]
ATTACH_DIR = os.environ["CRM_ATTACH_DIR"]

def req(method, path, body=None, token=None, headers=None):
    hdrs = dict(headers or {})
    data = None
    if body is not None:
        data = json.dumps(body).encode("utf-8")
        hdrs["Content-Type"] = "application/json"
    if token:
        hdrs["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(BASE + path, data=data, headers=hdrs, method=method)
    try:
        with urllib.request.urlopen(request, timeout=15) as resp:
            raw = resp.read()
            return json.loads(raw) if raw else None
    except urllib.error.HTTPError as err:
        detail = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"{method} {path} failed ({err.code}): {detail}") from err

def upload(token, parent_key, parent_id, filename):
    path = os.path.join(ATTACH_DIR, filename)
    with open(path, "rb") as f:
        content = f.read()
    boundary = uuid.uuid4().hex
    mime = "text/csv" if filename.lower().endswith(".csv") else "text/plain"
    parts = [
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"{parent_key}\"\r\n\r\n{parent_id}\r\n".encode(),
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"{filename}\"\r\nContent-Type: {mime}\r\n\r\n".encode() + content + b"\r\n",
        f"--{boundary}--\r\n".encode(),
    ]
    data = b"".join(parts)
    hdrs = {
        "Authorization": f"Bearer {token}",
        "Content-Type": f"multipart/form-data; boundary={boundary}",
    }
    request = urllib.request.Request(BASE + "/api/attachments", data=data, headers=hdrs, method="POST")
    with urllib.request.urlopen(request, timeout=15) as resp:
        return json.loads(resp.read())

status = req("GET", "/api/setup/status")
if not status or not status.get("setup_open"):
    print("populate: database is not empty (run ./demo reset first)", file=sys.stderr)
    sys.exit(1)

owner = req("POST", "/api/setup", {
    "workspace": {
        "name": "Northbench LLP",
        "slug": "northbench-llp",
        "currency": "INR",
        "timezone": "Asia/Kolkata",
        "default_country": "IN",
    },
    "owner": {
        "name": "Akash Sharma",
        "email": "akash@northbench.in",
        "password": "akash@2027",
    },
})
owner_id = owner["id"]
login = req("POST", "/api/auth/login", {"email": "akash@northbench.in", "password": "akash@2027"}, headers={"X-Client-Mode": "token"})
token = login["token"]

harsh = req("POST", "/api/users", {"name": "Harsh Agarwal", "email": "harsh@northbench.in", "password": "harsh@2027", "role": "manager"}, token=token)
rohit = req("POST", "/api/users", {"name": "Rohit Srivastav", "email": "rohit@northbench.in", "password": "rohit@2027", "role": "rep"}, token=token)
users = {"Akash Sharma": owner_id, "Harsh Agarwal": harsh["id"], "Rohit Srivastav": rohit["id"]}

pipelines = req("GET", "/api/pipelines", token=token)
stages = {s["name"]: s["id"] for s in pipelines[0]["stages"]}

company_defs = [
    ("Shwetambara LLP", "shwetambara.example", "Akash Sharma"),
    ("Shwetambara Swiss Looms", "shwetambaraswisslooms.example", "Rohit Srivastav"),
    ("Bansal Tea & Spices", "bansalteaspices.example", "Akash Sharma"),
    ("Goenka Minerals", "goenkaminerals.example", "Akash Sharma"),
    ("Sinclair Designs", "sinclairdesigns.example", "Rohit Srivastav"),
]
companies = {}
for name, domain, owner_name in company_defs:
    co = req("POST", "/api/companies", {"name": name, "domain": domain, "owner_id": users[owner_name]}, token=token)
    companies[name] = co["id"]

contact_defs = [
    ("Shwetambara Bansal", "+919000000001", "shwetambara@hotmail.com", "Shwetambara LLP", "customer", "Akash Sharma"),
    ("Prachi Goenka", "+919000000002", "prachi@outlook.com", "Bansal Tea & Spices", "active", "Akash Sharma"),
    ("Tanisha Bajaj", "+919000000003", "tanisha@yahoo.com", None, "enquiry", "Akash Sharma"),
    ("Utsav Panchal", "+919000000004", "utsav@gmail.com", None, "active", "Rohit Srivastav"),
    ("Ananya Rawat", "+919000000005", "ananya@proton.me", None, "enquiry", "Harsh Agarwal"),
    ("Ved Tomar", "+919000000006", "ved@outlook.com", None, "active", "Rohit Srivastav"),
    ("Ada Chaturvedi", "+919000000007", "ada@gmail.com", None, "enquiry", "Harsh Agarwal"),
    ("Reeya Chettri", "+919000000008", "reeya@yahoo.com", None, "enquiry", "Rohit Srivastav"),
    ("Ayesha Merchant", "+919000000009", "ayesha@gmail.com", "Shwetambara Swiss Looms", "active", "Rohit Srivastav"),
    ("Bali Chaturvedi", "+919000000010", "bali@outlook.com", None, "enquiry", "Harsh Agarwal"),
    ("Bhavesh Goenka", "+919000000011", "bhavesh@gmail.com", "Goenka Minerals", "active", "Akash Sharma"),
    ("Edulji Bharucha", "+919000000012", "edulji@proton.me", None, "customer", "Harsh Agarwal"),
    ("Fardeen Chishti", "+919000000013", "fardeen@yahoo.com", None, "active", "Rohit Srivastav"),
    ("Freya Sodawala", "+919000000014", "freya@gmail.com", None, "active", "Akash Sharma"),
    ("Ishita Sinclair", "+919000000015", "ishita@outlook.com", "Sinclair Designs", "enquiry", "Rohit Srivastav"),
    ("Ismaile Rami Al Saleh", "+919000000016", "ismaile@gmail.com", None, "active", "Harsh Agarwal"),
    ("Khriesenuo Yhome", "+919000000017", "khriesenuo@proton.me", None, "enquiry", "Harsh Agarwal"),
    ("Maria Varghese", "+919000000018", "maria@outlook.com", "Shwetambara LLP", "active", "Harsh Agarwal"),
    ("Rudra Basnet", "+919000000019", "rudra@gmail.com", None, "enquiry", "Rohit Srivastav"),
]
contacts = {}
for name, phone, email, co_name, lifecycle, owner_name in contact_defs:
    payload = {
        "name": name,
        "lifecycle": lifecycle,
        "owner_id": users[owner_name],
        "identities": [
            {"kind": "phone", "raw_value": phone, "is_primary": True},
            {"kind": "email", "raw_value": email, "is_primary": True},
        ],
    }
    if co_name:
        payload["company_id"] = companies[co_name]
    c = req("POST", "/api/contacts", payload, token=token)
    contacts[name] = c["id"]

old_id = req("POST", f"/api/contacts/{contacts['Shwetambara Bansal']}/identities", {"kind": "phone", "raw_value": "+919000000099", "label": "old"}, token=token)
req("POST", f"/api/contacts/{contacts['Shwetambara Bansal']}/identities/{old_id['id']}/archive", {"end_reason": "old number"}, token=token)

deal_defs = [
    ("Office software setup", "Shwetambara Bansal", "Shwetambara LLP", "Won", 4500000, "Akash Sharma", None, False),
    ("Fleet tracking sheet cleanup", "Prachi Goenka", "Bansal Tea & Spices", "Quote Sent", 2800000, "Akash Sharma", None, False),
    ("Warehouse billing migration", "Bhavesh Goenka", "Goenka Minerals", "Qualified", 6000000, "Akash Sharma", None, False),
    ("Inventory lookup tool", "Ayesha Merchant", "Shwetambara Swiss Looms", "New", None, "Rohit Srivastav", None, False),
    ("Storefront support retainer", "Maria Varghese", "Shwetambara LLP", "Quote Sent", 1800000, "Harsh Agarwal", None, False),
    ("Annual maintenance renewal", "Edulji Bharucha", None, "Won", 7200000, "Harsh Agarwal", None, False),
    ("Internal directory setup", "Utsav Panchal", None, "Lost", 2200000, "Rohit Srivastav", "price", False),
    ("Booking form overhaul", "Ved Tomar", None, "Lost", 3000000, "Rohit Srivastav", "timing", False),
    ("Data export cleanup", "Freya Sodawala", None, "Qualified", 1500000, "Akash Sharma", None, True),
    ("Website contact workflow", "Ismaile Rami Al Saleh", None, "New", 2000000, "Harsh Agarwal", None, False),
]
deals = {}
for title, contact_name, co_name, stage_name, amount, owner_name, lost_reason, reopen in deal_defs:
    payload = {
        "title": title,
        "contact_id": contacts[contact_name],
        "owner_id": users[owner_name],
        "stage_id": stages[stage_name] if not lost_reason and not reopen else stages["New"],
    }
    if co_name:
        payload["company_id"] = companies[co_name]
    if amount is not None:
        payload["amount_minor"] = amount
    d = req("POST", "/api/deals", payload, token=token)
    if lost_reason:
        d = req("PATCH", f"/api/deals/{d['id']}", {"version": d["version"], "stage_id": stages["Lost"], "lost_reason": lost_reason}, token=token)
    if reopen:
        d = req("PATCH", f"/api/deals/{d['id']}", {"version": d["version"], "stage_id": stages["Lost"], "lost_reason": "timing"}, token=token)
        d = req("PATCH", f"/api/deals/{d['id']}", {"version": d["version"], "stage_id": stages["Qualified"]}, token=token)
    deals[title] = d["id"]

ist = datetime.timezone(datetime.timedelta(hours=5, minutes=30))
today = datetime.datetime.now(ist).replace(hour=10, minute=0, second=0, microsecond=0)

def due(days):
    return (today + datetime.timedelta(days=days)).astimezone(datetime.timezone.utc).isoformat().replace("+00:00", "Z")

task_defs = [
    ("Call back regarding pricing", "deal_id", deals["Fleet tracking sheet cleanup"], -2, "Akash Sharma"),
    ("Share revised checklist", "contact_id", contacts["Tanisha Bajaj"], -1, "Akash Sharma"),
    ("Confirm installation date", "deal_id", deals["Storefront support retainer"], 0, "Harsh Agarwal"),
    ("Send intro message", "contact_id", contacts["Rudra Basnet"], 0, "Rohit Srivastav"),
    ("Follow up after demo", "contact_id", contacts["Ishita Sinclair"], 0, "Rohit Srivastav"),
    ("Review scope notes", "deal_id", deals["Warehouse billing migration"], 3, "Akash Sharma"),
    ("Check in on paused request", "contact_id", contacts["Ada Chaturvedi"], 7, "Harsh Agarwal"),
]
for title, key, target, offset, assignee in task_defs:
    req("POST", "/api/tasks", {"title": title, key: target, "due_at": due(offset), "assignee_id": users[assignee]}, token=token)

event_defs = [
    ("Shwetambara Bansal", "call", "Confirmed final setup details and handover schedule."),
    ("Prachi Goenka", "message", "Sent updated quote sheet and asked for confirmation."),
    ("Bhavesh Goenka", "note", "Requested a single export format before approval."),
    ("Ayesha Merchant", "call", "Initial discussion completed; waiting on sample item list."),
    ("Edulji Bharucha", "note", "Renewal approved for the next 12 months."),
    ("Utsav Panchal", "message", "Declined for now due to budget."),
    ("Ved Tomar", "call", "Asked to revisit next quarter."),
    ("Freya Sodawala", "note", "Reopened after internal timeline changed."),
]
for contact_name, kind, summary in event_defs:
    req("POST", "/api/events", {"subject_type": "contact", "subject_id": contacts[contact_name], "kind": kind, "summary": summary}, token=token)

attach_defs = [
    ("contact_id", contacts["Tanisha Bajaj"], "enquiry-notes.txt"),
    ("deal_id", deals["Warehouse billing migration"], "requirements-summary.txt"),
    ("deal_id", deals["Fleet tracking sheet cleanup"], "quote-items.csv"),
    ("company_id", companies["Shwetambara LLP"], "meeting-summary.txt"),
]
for key, target, filename in attach_defs:
    upload(token, key, target, filename)

print("populate: done")
print("  workspace:   Northbench LLP (INR, IN, Asia/Kolkata)")
print("  owner:       akash@northbench.in / akash@2027")
print("  manager:     harsh@northbench.in / harsh@2027")
print("  rep:         rohit@northbench.in / rohit@2027")
PY
