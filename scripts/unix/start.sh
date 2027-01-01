#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IMAGE="crm-demo:latest"

if command -v podman >/dev/null 2>&1; then
  RUNTIME="podman"
elif command -v docker >/dev/null 2>&1; then
  RUNTIME="docker"
else
  echo "start: install Podman Desktop or Docker Desktop first" >&2
  exit 1
fi

if "$RUNTIME" compose version >/dev/null 2>&1; then
  COMPOSE=("$RUNTIME" compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE=(docker-compose)
else
  echo "start: compose plugin not found" >&2
  exit 1
fi

if ! "$RUNTIME" image exists "$IMAGE" >/dev/null 2>&1 && ! "$RUNTIME" image inspect "$IMAGE" >/dev/null 2>&1; then
  ARCHIVE=""
  for candidate in "${DIR}/crm-demo-image.tar.gz" "${DIR}/.out/crm-demo-image.tar.gz" "${DIR}/crm-demo-image.tar" "${DIR}/.out/crm-demo-image.tar"; do
    if [ -f "$candidate" ]; then
      ARCHIVE="$candidate"
      break
    fi
  done
  if [ -z "$ARCHIVE" ]; then
    echo "start: missing crm-demo-image.tar.gz (download it from Releases into this folder)" >&2
    exit 1
  fi
  echo "start: loading image from $(basename "$ARCHIVE")"
  if [[ "$ARCHIVE" == *.gz ]]; then
    gzip -dc "$ARCHIVE" | "$RUNTIME" load
  else
    "$RUNTIME" load -i "$ARCHIVE"
  fi
fi

"${COMPOSE[@]}" -f "${DIR}/compose.yml" up -d

echo "start: waiting for http://localhost:8080/healthz"
for _ in $(seq 1 40); do
  if curl -fsS "http://127.0.0.1:8080/healthz" >/dev/null 2>&1; then
    echo "start: ready at http://localhost:8080"
    exit 0
  fi
  sleep 0.5
done

echo "start: timed out waiting for server" >&2
"${COMPOSE[@]}" -f "${DIR}/compose.yml" logs --tail 20 >&2 || true
exit 1
