#!/usr/bin/env bash
set -euo pipefail

ARM_CONTEXT="${ARM_CONTEXT:-colima}"
AMD_CONTEXT="${AMD_CONTEXT:-colima-x86}"
ARM_COLIMA_PROFILE="${ARM_COLIMA_PROFILE:-default}"
AMD_COLIMA_PROFILE="${AMD_COLIMA_PROFILE:-x86}"
CHECK_COLIMA_PROFILES="${CHECK_COLIMA_PROFILES:-true}"
USE_COLIMA="${USE_COLIMA:-auto}"
NO_CACHE="${NO_CACHE:-false}"
read -r -a ARCH_LIST <<< "${ARCHES:-arm64 amd64}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
BUILD_BASE_IMAGE="${BUILD_BASE_IMAGE:-ecapriolo/jdk-25:latest-cdevel}"
RUNTIME_BASE_IMAGE="${RUNTIME_BASE_IMAGE:-ecapriolo/jdk-25:latest}"
IMAGE_REPO="${IMAGE_REPO:-ecapriolo/beakerx}"
VERSION="${VERSION:-0.0.1}"
TARGETS=("runtime:" "runtime-root:-root")

if [ -f "$SCRIPT_DIR/inc.sh" ]; then
  . "$SCRIPT_DIR/inc.sh"
fi

if [ "$USE_COLIMA" = "auto" ]; then
  case "$(uname -s)" in
    Darwin) USE_COLIMA=true ;;
    *) USE_COLIMA=false ;;
  esac
fi

check_colima_profile() {
  local profile="$1"
  local arch="$2"

  if [ "$USE_COLIMA" != "true" ] || [ "$CHECK_COLIMA_PROFILES" != "true" ]; then
    return 0
  fi

  if ! command -v colima >/dev/null 2>&1; then
    echo "colima is not installed or not on PATH; set CHECK_COLIMA_PROFILES=false to skip this check" >&2
    exit 1
  fi

  local status
  if ! status="$(colima list 2>/dev/null | awk -v profile="$profile" 'NR > 1 && $1 == profile { print $2; found=1 } END { if (!found) exit 1 }')"; then
    echo "Colima profile '$profile' for $arch was not found" >&2
    echo "Set ${arch}_COLIMA_PROFILE to the correct profile name, or create it with: colima start --profile $profile" >&2
    exit 1
  fi

  if [ "$status" != "Running" ]; then
    echo "Colima profile '$profile' for $arch is $status; start it with: colima start --profile $profile" >&2
    exit 1
  fi
}

check_docker_context() {
  local context="$1"
  local arch="$2"
  local docker_cmd=(docker)

  if [ "$USE_COLIMA" = "true" ]; then
    docker_cmd+=(--context "$context")
  fi

  if ! "${docker_cmd[@]}" info >/dev/null 2>&1; then
    echo "Docker context '$context' for $arch is not reachable" >&2
    echo "Set ${arch}_CONTEXT to the correct Docker context name" >&2
    exit 1
  fi

  if ! "${docker_cmd[@]}" buildx inspect >/dev/null 2>&1; then
    echo "Docker context '$context' for $arch is not usable with buildx" >&2
    echo "Check builders with: docker --context $context buildx ls" >&2
    exit 1
  fi
}

build_one() {
  local target="$1"
  local variant="$2"
  local platform="$3"
  local context="$4"
  local suffix="$5"
  local docker_cmd=(docker)

  if [ "$USE_COLIMA" = "true" ]; then
    docker_cmd+=(--context "$context")
  fi

  local cmd=(
    "${docker_cmd[@]}" buildx build
    --platform "$platform"
    --target "$target"
    --build-arg "BUILD_BASE_IMAGE=$BUILD_BASE_IMAGE"
    --build-arg "RUNTIME_BASE_IMAGE=$RUNTIME_BASE_IMAGE"
    --tag "$IMAGE_REPO:$VERSION$variant-$suffix"
    --tag "$IMAGE_REPO:latest$variant-$suffix"
    --load
    --file "$SCRIPT_DIR/Dockerfile"
    "$SCRIPT_DIR"
  )

  if [ "$NO_CACHE" = "true" ]; then
    cmd=(
      "${docker_cmd[@]}" buildx build
      --platform "$platform"
      --no-cache
      --target "$target"
      --build-arg "BUILD_BASE_IMAGE=$BUILD_BASE_IMAGE"
      --build-arg "RUNTIME_BASE_IMAGE=$RUNTIME_BASE_IMAGE"
      --tag "$IMAGE_REPO:$VERSION$variant-$suffix"
      --tag "$IMAGE_REPO:latest$variant-$suffix"
      --load
      --file "$SCRIPT_DIR/Dockerfile"
      "$SCRIPT_DIR"
    )
  fi

  "${cmd[@]}"
}

for arch in "${ARCH_LIST[@]}"; do
  case "$arch" in
    arm64)
      check_colima_profile "$ARM_COLIMA_PROFILE" ARM
      check_docker_context "$ARM_CONTEXT" ARM
      ;;
    amd64)
      check_colima_profile "$AMD_COLIMA_PROFILE" AMD
      check_docker_context "$AMD_CONTEXT" AMD
      ;;
    *)
      echo "Unsupported ARCHES entry '$arch'; use arm64 and/or amd64." >&2
      exit 2
      ;;
  esac
done

for entry in "${TARGETS[@]}"; do
  IFS=":" read -r target suffix <<< "$entry"
  for arch in "${ARCH_LIST[@]}"; do
    case "$arch" in
      arm64) build_one "$target" "$suffix" linux/arm64 "$ARM_CONTEXT" arm64 ;;
      amd64) build_one "$target" "$suffix" linux/amd64 "$AMD_CONTEXT" amd64 ;;
    esac
  done
done
