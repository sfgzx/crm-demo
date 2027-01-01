#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODE="${1:-reset}"
IMAGE="crm-demo:latest"

if command -v podman >/dev/null 2>&1; then
  RUNTIME="podman"
elif command -v docker >/dev/null 2>&1; then
  RUNTIME="docker"
else
  echo "${MODE}: install Podman Desktop or Docker Desktop first" >&2
  exit 1
fi

if "$RUNTIME" compose version >/dev/null 2>&1; then
  COMPOSE=("$RUNTIME" compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE=(docker-compose)
else
  echo "${MODE}: compose plugin not found" >&2
  exit 1
fi

if [ "$MODE" = "purge" ]; then
  read -r -p "purge: stop containers, wipe all data volumes, and remove ${IMAGE}? [y/N] " confirm
else
  read -r -p "reset: stop containers and wipe all data volumes back to /setup? [y/N] " confirm
fi

case "$confirm" in
  y|Y|yes|YES) ;;
  *) echo "${MODE}: cancelled"; exit 0 ;;
esac

"${COMPOSE[@]}" -f "${DIR}/compose.yml" down -v

if [ "$MODE" = "purge" ]; then
  if "$RUNTIME" image exists "$IMAGE" >/dev/null 2>&1 || "$RUNTIME" image inspect "$IMAGE" >/dev/null 2>&1; then
    "$RUNTIME" rmi "$IMAGE" >/dev/null
    echo "purge: removed ${IMAGE}"
  fi
  echo "purge: complete (you may now delete this folder)"
else
  echo "reset: complete (run ./demo run to start fresh at /setup)"
fi
