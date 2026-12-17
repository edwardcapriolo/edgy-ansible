#!/usr/bin/env bash
set -euo pipefail

NOTEBOOK_DIR="${NOTEBOOK_DIR:-/workspace/notebooks}"
JUPYTER_PORT="${JUPYTER_PORT:-8888}"

# Lighter uses the Java Vector API and reflective java.nio access at runtime.
JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} --add-modules=jdk.incubator.vector --add-opens=java.base/java.nio=ALL-UNNAMED"
export JAVA_TOOL_OPTIONS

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

exec /opt/bunson-venv/bin/jupyter "${args[@]}" "$@"
