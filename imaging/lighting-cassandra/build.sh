#!/usr/bin/env bash
set -euo pipefail

ARM_CONTEXT="${ARM_CONTEXT:-colima}"
AMD_CONTEXT="${AMD_CONTEXT:-colima-x86}"
ARM_COLIMA_PROFILE="${ARM_COLIMA_PROFILE:-default}"
AMD_COLIMA_PROFILE="${AMD_COLIMA_PROFILE:-x86}"
CHECK_COLIMA_PROFILES="${CHECK_COLIMA_PROFILES:-true}"
USE_COLIMA="${USE_COLIMA:-auto}"
NO_CACHE="${NO_CACHE:-false}"
CASSANDRA_VERSION="${CASSANDRA_VERSION:-5.0.8}"
BASE_IMAGE="${BASE_IMAGE:-cassandra:${CASSANDRA_VERSION}}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

. "$SCRIPT_DIR/inc.sh"

if [ "$USE_COLIMA" = "auto" ]; then
  case "$(uname -s)" in
    Darwin) USE_COLIMA=true ;;
    *) USE_COLIMA=false ;;
  esac
fi

cat <<EOF > "$SCRIPT_DIR/Dockerfile"
FROM $BASE_IMAGE

COPY lighting-cassandra.sh /usr/local/bin/lighting-cassandra.sh
RUN chmod +x /usr/local/bin/lighting-cassandra.sh \\
    && /usr/local/bin/lighting-cassandra.sh build

ENTRYPOINT ["/usr/local/bin/lighting-cassandra.sh"]
CMD ["cassandra", "-f"]
EOF

check_colima_profile() {
  local profile="$1"
  local arch="$2"

  if [ "$USE_COLIMA" != "true" ] || [ "$CHECK_COLIMA_PROFILES" != "true" ]; then
    return 0
  fi

  if ! command -v colima >/dev/null 2>&1; then
    printf 'colima is required when USE_COLIMA=true\n' >&2
    exit 1
  fi

  if ! colima status --profile "$profile" >/dev/null 2>&1; then
    printf 'colima profile %s is not running for %s builds\n' "$profile" "$arch" >&2
    exit 1
  fi
}

build_one() {
  local platform="$1"
  local context="$2"
  local suffix="$3"
  local docker_cmd=(docker)

  if [ "$USE_COLIMA" = "true" ]; then
    docker_cmd+=(--context "$context")
  fi

  local cmd=(
    "${docker_cmd[@]}" buildx build
    --platform "$platform"
    --tag "$IMAGE_REPO:$VERSION-$suffix"
    --tag "$IMAGE_REPO:latest-$suffix"
    --file "$SCRIPT_DIR/Dockerfile"
    --load
    "$SCRIPT_DIR"
  )

  if [ "$NO_CACHE" = "true" ]; then
    cmd=(
      "${docker_cmd[@]}" buildx build
      --platform "$platform"
      --no-cache
      --tag "$IMAGE_REPO:$VERSION-$suffix"
      --tag "$IMAGE_REPO:latest-$suffix"
      --file "$SCRIPT_DIR/Dockerfile"
      --load
      "$SCRIPT_DIR"
    )
  fi

  "${cmd[@]}"
}

check_colima_profile "$ARM_COLIMA_PROFILE" arm64
check_colima_profile "$AMD_COLIMA_PROFILE" amd64

build_one linux/arm64 "$ARM_CONTEXT" arm64
build_one linux/amd64 "$AMD_CONTEXT" amd64
