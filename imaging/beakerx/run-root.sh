#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
. "$SCRIPT_DIR/inc.sh"

IMAGE="${IMAGE:-$IMAGE_REPO}"
TAG="${TAG:-$VERSION-root}"
DOCKER_CONTEXT="${DOCKER_CONTEXT:-}"
NOTEBOOK_DIR="${NOTEBOOK_DIR:-$PWD/notebooks}"

if [ -z "${ARCH_SUFFIX:-}" ]; then
  case "$(uname -m)" in
    x86_64) ARCH_SUFFIX=amd64 ;;
    aarch64|arm64) ARCH_SUFFIX=arm64 ;;
    *) ARCH_SUFFIX="$(uname -m)" ;;
  esac
fi

IMAGE_REF="$IMAGE:$TAG-$ARCH_SUFFIX"
docker_cmd() {
  if [ -n "$DOCKER_CONTEXT" ]; then
    docker --context "$DOCKER_CONTEXT" "$@"
  else
    docker "$@"
  fi
}

mkdir -p "$NOTEBOOK_DIR"
docker_args=(run --pull=never --rm -it
  -p "${JUPYTER_PORT:-8888}:8888"
  -v "$NOTEBOOK_DIR:/workspace/notebooks")
if [ -n "${JUPYTER_TOKEN:-}" ]; then
  docker_args+=(-e "JUPYTER_TOKEN=$JUPYTER_TOKEN")
fi
docker_cmd "${docker_args[@]}" "$IMAGE_REF"
