#!/usr/bin/env bash
set -euo pipefail

NOTEBOOK_DIR="${NOTEBOOK_DIR:-/workspace/notebooks}"
JUPYTER_PORT="${JUPYTER_PORT:-8888}"

mkdir -p "$NOTEBOOK_DIR"

args=(
  lab
  --ip=0.0.0.0
  "--port=$JUPYTER_PORT"
  "--ServerApp.root_dir=$NOTEBOOK_DIR"
)

if [ "$(id -u)" -eq 0 ]; then
  args+=(--allow-root)
fi

if [ -n "${JUPYTER_TOKEN:-}" ]; then
  args+=("--ServerApp.token=$JUPYTER_TOKEN")
fi

exec /opt/beakerx-venv/bin/jupyter "${args[@]}" "$@"
