#!/usr/bin/env bash
set -euo pipefail

IMAGE="${IMAGE:-ecapriolo/lighting-cassandra}"
TAG="${TAG:-5.0.8}"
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

docker_cmd run --pull=never -p 9042:9042 -it "$IMAGE_REF"
