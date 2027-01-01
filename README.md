# CRM Demo

Containerised local demo package for the CRM prototype, developed under [Shwetambara FOSS Lab](https://github.com/sfossl) by [Akash Sharma](https://github.com/sfgzx) from the private [crm-architecture](https://github.com/sfgzx/crm-architecture) repository.

No source code, Go toolchain, Node toolchain, or manual PostgreSQL setup is required to run this demo.

## Structure

| Path | Purpose |
| :--- | :--- |
| `demo`, `demo.ps1` | Launcher commands for Linux/macOS and Windows (PowerShell) |
| `compose.yml` | Runs the application container and PostgreSQL 17 on an isolated network |
| `scripts/unix/` | Linux and macOS command and Compose helpers |
| `scripts/windows/` | Windows PowerShell command and Compose helpers |
| `.data/attachments/` | Sample files uploaded by `populate` |
| `LICENSE` | Terms governing this demo package |

## Prerequisites

| Command | Linux and macOS | Windows |
| :--- | :--- | :--- |
| `help` | Bash, `dirname` and `cat` | Windows PowerShell 5.1 or PowerShell 7 |
| `run`, `stop`, `status`, `reset`, `purge`, `populate` | Bash, `dirname`, `sha256sum` or `shasum`, and local Podman with a Compose provider or local Docker with Compose (plugin or compatible standalone `docker-compose`) | Windows PowerShell 5.1 or PowerShell 7, and local Podman with a Compose provider or Docker Desktop with Compose |
| `run` | `curl`, `seq`, `sleep`, and `gzip` when loading a compressed archive | A running container engine |
| `populate` | A running demo, `curl` and Python 3 | A running demo |
| Archive verification | Linux `sha256sum` or macOS `shasum` | `Get-FileHash` |

Use an engine that supports Linux amd64 images and a Compose provider that supports `pull_policy` and health-based `depends_on`. Reserve `127.0.0.1:8080` for the demo. Open it in Chrome, Chromium, Edge or Firefox.

Safari and WebKit reject `Secure` session cookies over plain HTTP loopback. Use Chrome, Edge, or Firefox for local testing.

## Commands

| Command | Short | Action |
| :--- | :--- | :--- |
| `run` | `-r` | Load release image if needed, start containers, wait for `http://localhost:8080` |
| `stop` | `-x` | Stop containers and network (no background processes; keeps data) |
| `status` | `-s` | Show running container status |
| `populate` | `-p` | Seed sample demo data on an empty database |
| `reset` | `-rs` | Confirm, stop containers, and wipe all data volumes back to `/setup` |
| `purge` | `-pg` | Confirm, stop containers, wipe volumes, and remove the demo image |
| `help` | `-h` | Show usage summary |

Prefix commands with `./demo` on Linux/macOS or `.\demo.ps1` on Windows (PowerShell).

## Setup

1. Download or clone this repository into a local folder.
2. Download `crm-demo-image.tar.gz` and `crm-demo-image.tar.gz.sha256` from **Releases** into the folder containing `compose.yml`.
3. Follow the [integrity check](#integrity-check) in that folder. Proceed only if the checksum matches.
4. Run `./demo run` (Linux/macOS) or `.\demo.ps1 run` (Windows).
5. Open `http://localhost:8080`. On a fresh start, the application redirects automatically to `/setup`.

## How the Container Works

The release archive contains a pre-compiled `linux/amd64` container image with the Go server binary and minified frontend bundle. Compose uses a project name derived from the installation directory and prefixes its named volumes with that name.

| Service | Image | Role |
| :--- | :--- | :--- |
| `db` | `postgres:17-alpine` | Isolated PostgreSQL 17 database with project volume `crm_demo_pg` |
| `app` | `localhost/crm-demo:latest` | CRM API and web interface on `127.0.0.1:8080` with project volume `crm_demo_attachments` |

Stop any previous demo stack before upgrading. The new project uses separate volumes from earlier versions. Moving the installation folder also changes the project name.

No network access to the private source repository is needed at runtime.

## Testing Walkthrough

1. Complete `/setup` (or run `./demo populate` / `.\demo.ps1 populate` to load the sample dataset).
2. Sign in with the Owner account.
3. Capture a contact using `New Contact` (or press `n`) with a phone or email, a note, and a follow-up date.
4. Open `Pipeline`, create a deal linked to that contact, move it across stages, and test marking a deal `Lost` (requires a reason) and reopening it.
5. Open `Today` to test `Snooze`, `Done` (with an optional note and next follow-up), and `Undo`.
6. Open `Summary` to review stage totals, overdue tasks, stalled deals, and drill-down links.
7. Open `Settings` to update workspace details, add a Manager or Rep using `Create user`, manage stages, test CSV import/export, and check identity history.

## Cleanup

| Level | Command | Removes | Keeps |
| :--- | :--- | :--- | :--- |
| Stop | `./demo stop` or `.\demo.ps1 stop` | Running containers and network | Database data, attachments, both images, demo folder |
| Reset | `./demo reset` or `.\demo.ps1 reset` | Containers, network, database volume, attachments volume | Both images, demo folder (next `run` starts fresh at `/setup`) |
| Purge | `./demo purge` or `.\demo.ps1 purge` | Containers, network, both volumes, `localhost/crm-demo:latest` | Cached `docker.io/library/postgres:17-alpine` base image, demo folder |
| Zero trace | Run `purge`, remove the base image, then delete this folder | Everything listed above plus `docker.io/library/postgres:17-alpine` and downloaded files | Nothing from this demo |

Remove the cached PostgreSQL base image only if no other local project uses it:

```bash
podman rmi docker.io/library/postgres:17-alpine
```

Substitute `docker` for `podman` on Docker installations.

## Integrity Check

Verify the archive against the published checksum from the installation folder before starting the demo.

| Operating system | Command |
| :--- | :--- |
| Linux | `sha256sum -c crm-demo-image.tar.gz.sha256` |
| macOS | `shasum -a 256 -c crm-demo-image.tar.gz.sha256` |
| Windows (PowerShell) | Compare the `Get-FileHash` result with the digest in the published checksum file using the commands below. |

```powershell
$published = ((Get-Content -LiteralPath 'crm-demo-image.tar.gz.sha256' -TotalCount 1) -split '\s+', 2)[0]
$actual = (Get-FileHash -LiteralPath 'crm-demo-image.tar.gz' -Algorithm SHA256).Hash
if ($actual -ne $published) { throw 'SHA-256 checksum mismatch.' }
```

## Licence

Consult the provisional [Shwetambara Restricted Source-Available Licence](LICENSE). Clause 4 permits inspection for evaluation, subject to the licence. Clauses 5 and 6 govern authorisation to run or distribute the demo.
