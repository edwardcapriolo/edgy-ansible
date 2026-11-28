#!/usr/bin/env bash
set -euo pipefail

IMAGE="${IMAGE:-ecapriolo/tiny-spark}"
TAG="${TAG:-4.2.1-java25}"
DOCKER_CONTEXT="${DOCKER_CONTEXT:-}"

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

if ! docker_cmd image inspect "$IMAGE_REF" >/dev/null 2>&1; then
  printf 'Local image %s was not found in Docker context %s\n' \
    "$IMAGE_REF" "${DOCKER_CONTEXT:-default}" >&2
  printf 'Build it in this context or set DOCKER_CONTEXT to the context containing it.\n' >&2
  exit 1
fi

docker_cmd run --pull=never -it "$IMAGE_REF"
