#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${DIR}/scripts/unix/compose.sh"

"${COMPOSE[@]}" down

echo "stop: complete"
