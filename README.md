# CRM Demo

Containerised local demo package for the CRM prototype. Developed under [Shwetambara FOSS Lab](https://github.com/sfossl) by [sfgzx](https://github.com/sfgzx). Source repository: [crm-architecture](https://github.com/sfgzx/crm-architecture) (private).

No source code, Go toolchain, Node toolchain, or manual PostgreSQL setup is required to run this demo.

## Structure

| Path | Purpose |
| :--- | :--- |
| `demo`, `demo.ps1` | Launcher commands for Linux/macOS and Windows (PowerShell) |
| `compose.yml` | Runs the application container and PostgreSQL 17 on an isolated network |
| `scripts/unix/` | Linux and macOS helpers (`start.sh`, `stop.sh`, `reset.sh`, `populate.sh`) |
| `scripts/windows/` | Windows PowerShell helpers (`start.ps1`, `stop.ps1`, `reset.ps1`, `populate.ps1`) |
| `.data/attachments/` | Sample files uploaded by `populate` |
| `LICENSE` | Terms governing this demo package |

## Prerequisites

| Requirement | Notes |
| :--- | :--- |
| Container runtime | Podman Desktop (recommended, free for commercial teams) or Docker Desktop |
| Browser | Chrome, Chromium, Edge, or Firefox on `http://localhost:8080` |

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
2. Download `crm-demo-image.tar.gz` (and optionally `crm-demo-image.tar.gz.sha256`) from the **Releases** page into the root of that folder (next to `compose.yml`).
3. Run `./demo run` (Linux/macOS) or `.\demo.ps1 run` (Windows).
4. Open `http://localhost:8080`. On a fresh start, the application redirects automatically to `/setup`.

## How the Container Works

The release archive contains a pre-compiled `linux/amd64` container image (`crm-demo:latest`) with the compiled Go server binary and the minified static frontend bundle only. Starting the demo launches two isolated containers via `compose.yml`:

| Service | Image | Role |
| :--- | :--- | :--- |
| `db` | `postgres:17-alpine` | Isolated PostgreSQL 17 database (data stored in volume `crm_demo_pg`) |
| `app` | `crm-demo:latest` | Compiled CRM binary serving the API and web interface on `127.0.0.1:8080` |

No network access to the private source repository is needed at runtime.

## Testing Walkthrough

1. Complete `/setup` (or run `./demo populate` / `.\demo.ps1 populate` to load the sample dataset).
2. Sign in with the Owner account.
3. Capture a contact using `New Contact` (or press `n`) with a phone or email, a note, and a follow-up date.
4. Open `Pipeline`, create a deal linked to that contact, move it across stages, and test marking a deal `Lost` (requires a reason) and reopening it.
5. Open `Today` to test `Snooze`, `Done` (with an optional note and next follow-up), and `Undo`.
6. Open `Summary` to review stage totals, overdue tasks, stalled deals, and drill-down links.
7. Open `Settings` to update workspace details, invite a Manager or Rep, manage stages, test CSV import/export, and check identity history.

## Cleanup

- Stop only (keep data): `./demo stop` or `.\demo.ps1 stop`
- Wipe all data back to `/setup`: `./demo reset` or `.\demo.ps1 reset`
- Complete uninstall (wipe data + remove image): `./demo purge` or `.\demo.ps1 purge`, then delete this folder.

## Integrity Check

Verify the downloaded archive before loading it:

| Operating system | Command |
| :--- | :--- |
| Windows (PowerShell) | `Get-FileHash crm-demo-image.tar.gz -Algorithm SHA256` |
| Linux / macOS | `sha256sum -c crm-demo-image.tar.gz.sha256` |

## Licence

Governed by the provisional [Shwetambara Restricted Source-Available Licence](LICENSE). Viewing and evaluating this demo package requires authorisation under that licence. It is not open source.
