#!/usr/bin/env bash
set -euo pipefail

ARM_CONTEXT="${ARM_CONTEXT:-colima}"
AMD_CONTEXT="${AMD_CONTEXT:-colima-x86}"
USE_COLIMA="${USE_COLIMA:-auto}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

if [ -f "$SCRIPT_DIR/inc.sh" ]; then
  . "$SCRIPT_DIR/inc.sh"
fi

if [ "$USE_COLIMA" = "auto" ]; then
  case "$(uname -s)" in
    Darwin) USE_COLIMA=true ;;
    *) USE_COLIMA=false ;;
  esac
fi

push_arch_tag() {
  local suffix="$1"
  local context="$2"
  local docker_cmd=(docker)

  if [ "$USE_COLIMA" = "true" ]; then
    docker_cmd+=(--context "$context")
  fi

  "${docker_cmd[@]}" push "$IMAGE_REPO:$VERSION-$suffix"
  "${docker_cmd[@]}" push "$IMAGE_REPO:latest-$suffix"
}

push_manifest() {
  local tag="$1"

  docker buildx imagetools create \
    --tag "$IMAGE_REPO:$tag" \
    "$IMAGE_REPO:$tag-amd64" \
    "$IMAGE_REPO:$tag-arm64"
}

push_arch_tag arm64 "$ARM_CONTEXT"
push_arch_tag amd64 "$AMD_CONTEXT"
push_manifest "$VERSION"
push_manifest latest
