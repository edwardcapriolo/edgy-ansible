#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPOSITORY="${DOCKERHUB_REPOSITORY:-ecapriolo/beakerx}"
README_FILE="${DOCKERHUB_README_FILE:-$SCRIPT_DIR/README.md}"
SHORT_DESCRIPTION="${DOCKERHUB_SHORT_DESCRIPTION:-BeakerX JVM kernels with JupyterLab}"

: "${DOCKERHUB_USERNAME:?Set DOCKERHUB_USERNAME}"
: "${DOCKERHUB_TOKEN:?Set DOCKERHUB_TOKEN to a Docker Hub access token}"

if [ ! -f "$README_FILE" ]; then
  echo "README file not found: $README_FILE" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required to safely encode the Docker Hub description." >&2
  exit 1
fi

login_payload="$(jq -n \
  --arg username "$DOCKERHUB_USERNAME" \
  --arg password "$DOCKERHUB_TOKEN" \
  '{username: $username, password: $password}')"

token="$(curl --fail-with-body --silent --show-error \
  --header 'Content-Type: application/json' \
  --data "$login_payload" \
  https://hub.docker.com/v2/users/login/ | jq -er '.token')"

description_payload="$(jq -n \
  --arg description "$SHORT_DESCRIPTION" \
  --arg full_description "$(<"$README_FILE")" \
  '{description: $description, full_description: $full_description}')"

curl --fail-with-body --silent --show-error \
  --request PATCH \
  --header "Authorization: JWT $token" \
  --header 'Content-Type: application/json' \
  --data "$description_payload" \
  "https://hub.docker.com/v2/repositories/$REPOSITORY/"

printf 'Updated Docker Hub description for %s\n' "$REPOSITORY"
