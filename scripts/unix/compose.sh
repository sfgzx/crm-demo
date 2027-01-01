if command -v podman >/dev/null 2>&1 && podman compose version >/dev/null 2>&1; then
  RUNTIME=podman
  COMPOSE=(podman compose)
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  RUNTIME=docker
  COMPOSE=(docker compose)
elif command -v docker >/dev/null 2>&1 && command -v docker-compose >/dev/null 2>&1; then
  RUNTIME=docker
  COMPOSE=(docker-compose)
else
  echo "Install Podman or Docker with a Compose provider." >&2
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  digest="$(printf '%s' "$DIR" | sha256sum)"
else
  digest="$(printf '%s' "$DIR" | shasum -a 256)"
fi
PROJECT="crm-demo-${digest:0:32}"
COMPOSE+=(-p "$PROJECT" -f "${DIR}/compose.yml")
