#!/usr/bin/env bash
set -euo pipefail

WORKSPACE_DIR=/workspace
VENV_DIR=/opt/beakerx-venv

# Keep Gradle on the safer C1 compiler path when the image is built through
# CPU emulation. UseAVX only exists on x86 HotSpot builds.
JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -XX:TieredStopAtLevel=1"
case "$(uname -m)" in
  x86_64|amd64)
    JAVA_TOOL_OPTIONS="$JAVA_TOOL_OPTIONS -XX:UseAVX=0"
    ;;
esac
export JAVA_TOOL_OPTIONS

clone_repo() {
  local name="$1"
  local url="$2"
  local branch="$3"

  git clone --depth 1 --branch "$branch" "$url" "$WORKSPACE_DIR/$name"
}

mkdir -p "$WORKSPACE_DIR"
clone_repo beakerx_kernel_base \
  "${BASE_REPO_URL:-https://github.com/edwardcapriolo/beakerx_kernel_base.git}" \
  "${BASE_REPO_BRANCH:-master}"
clone_repo beakerx_kernel_groovy \
  "${GROOVY_REPO_URL:-https://github.com/edwardcapriolo/beakerx_kernel_groovy.git}" \
  "${GROOVY_REPO_BRANCH:-master}"
clone_repo beakerx_kernel_scala \
  "${SCALA_REPO_URL:-https://github.com/edwardcapriolo/beakerx_kernel_scala.git}" \
  "${SCALA_REPO_BRANCH:-master}"
clone_repo beakerx_kernel_clojure \
  "${CLOJURE_REPO_URL:-https://github.com/edwardcapriolo/beakerx_kernel_clojure.git}" \
  "${CLOJURE_REPO_BRANCH:-future}"

python3 -m venv "$VENV_DIR"
python="$VENV_DIR/bin/python"

"$python" -m pip install --upgrade pip setuptools wheel jupyterlab jupyter-console

(
  cd "$WORKSPACE_DIR/beakerx_kernel_base"
  ./gradlew clean install -x test --no-daemon
)

build_kernel() {
  local name="$1"
  local distribution="$2"
  local installer="$3"

  (
    cd "$WORKSPACE_DIR/$name"
    ./gradlew clean build -x test --no-daemon
  )
  "$python" -m pip install --no-deps --no-build-isolation \
    "$WORKSPACE_DIR/$name/$distribution"
  "$VENV_DIR/bin/$installer" install
}

build_kernel beakerx_kernel_groovy groovy-dist beakerx_kernel_groovy
build_kernel beakerx_kernel_scala scala-dist beakerx_kernel_scala
build_kernel beakerx_kernel_clojure clojure-dist beakerx_kernel_clojure

rm -rf \
  "$WORKSPACE_DIR/beakerx_kernel_base/.git" \
  "$WORKSPACE_DIR/beakerx_kernel_groovy/.git" \
  "$WORKSPACE_DIR/beakerx_kernel_scala/.git" \
  "$WORKSPACE_DIR/beakerx_kernel_clojure/.git"
