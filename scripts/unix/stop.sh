#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if command -v podman >/dev/null 2>&1; then
  RUNTIME="podman"
elif command -v docker >/dev/null 2>&1; then
  RUNTIME="docker"
else
  echo "stop: install Podman Desktop or Docker Desktop first" >&2
  exit 1
fi

if "$RUNTIME" compose version >/dev/null 2>&1; then
  "$RUNTIME" compose -f "${DIR}/compose.yml" down
elif command -v docker-compose >/dev/null 2>&1; then
  docker-compose -f "${DIR}/compose.yml" down
else
  echo "stop: compose plugin not found" >&2
  exit 1
fi

echo "stop: complete"
