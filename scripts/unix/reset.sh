#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${DIR}/scripts/unix/compose.sh"
MODE="${1:-reset}"
IMAGE="localhost/crm-demo:latest"
VOLUMES="${PROJECT}_crm_demo_pg and ${PROJECT}_crm_demo_attachments"

prompt="${MODE}: stop project ${PROJECT} and delete volumes ${VOLUMES}"
if [ "$MODE" = "purge" ]; then
  prompt="${prompt} and remove ${IMAGE}"
fi
printf '%s? [y/N] ' "$prompt" >&2
read -r confirm

case "$confirm" in
  y|Y|yes|YES) ;;
  *) echo "${MODE}: cancelled"; exit 0 ;;
esac

"${COMPOSE[@]}" down -v

if [ "$MODE" = "purge" ]; then
  if "$RUNTIME" image inspect "$IMAGE" >/dev/null 2>&1; then
    "$RUNTIME" rmi "$IMAGE" >/dev/null
    echo "purge: removed ${IMAGE}"
  fi
  echo "purge: complete (you may now delete this folder)"
else
  echo "reset: complete (run ./demo run to start fresh at /setup)"
fi
