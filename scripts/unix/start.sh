#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${DIR}/scripts/unix/compose.sh"
IMAGE="localhost/crm-demo:latest"

if ! "$RUNTIME" image inspect "$IMAGE" >/dev/null 2>&1; then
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
  echo "start: loading image from ${ARCHIVE##*/}"
  if [[ "$ARCHIVE" == *.gz ]]; then
    gzip -dc "$ARCHIVE" | "$RUNTIME" load
  else
    "$RUNTIME" load -i "$ARCHIVE"
  fi
  if ! "$RUNTIME" image inspect "$IMAGE" >/dev/null 2>&1; then
    echo "start: archive did not load the expected image ${IMAGE}" >&2
    exit 1
  fi
fi

"${COMPOSE[@]}" up -d

echo "start: waiting for http://localhost:8080/healthz"
for _ in $(seq 1 40); do
  if curl -fsS "http://127.0.0.1:8080/healthz" >/dev/null 2>&1; then
    echo "start: ready at http://localhost:8080"
    exit 0
  fi
  sleep 0.5
done

echo "start: timed out waiting for server" >&2
"${COMPOSE[@]}" logs --tail 20 >&2 || true
exit 1
