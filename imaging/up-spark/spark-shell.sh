#!/usr/bin/env bash
set -euo pipefail

IMAGE="${IMAGE:-ecapriolo/up-spark}"
TAG="${TAG:-4.2.1-scala2.13-java25-ubuntu-r1}"
ARCH_SUFFIX="${ARCH_SUFFIX:-$(case "$(uname -m)" in x86_64) printf amd64 ;; aarch64|arm64) printf arm64 ;; *) printf '%s' "$(uname -m)" ;; esac)}"
JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Duser.home=/tmp"

exec docker run --rm -it \
  -e HOME=/tmp \
  -e JAVA_TOOL_OPTIONS="$JAVA_TOOL_OPTIONS" \
  "$IMAGE:$TAG-$ARCH_SUFFIX" \
  /opt/spark/bin/spark-shell "$@"
