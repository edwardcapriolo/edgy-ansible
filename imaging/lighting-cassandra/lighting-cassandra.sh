#!/usr/bin/env bash
set -euo pipefail

DATA_DIR="${CASSANDRA_DATA_DIR:-/var/lib/cassandra}"
SNAPSHOT_DIR="/opt/lighting-cassandra/preinitialized-data"

configure_cassandra() {
  sed -i 's/^materialized_views_enabled:.*/materialized_views_enabled: true/' \
    /etc/cassandra/cassandra.yaml
}

wait_for_cassandra() {
  local attempts=0
  until cqlsh -e 'SELECT release_version FROM system.local' >/dev/null 2>&1; do
    attempts=$((attempts + 1))
    if [ "$attempts" -ge 300 ]; then
      printf 'Cassandra did not become ready during image initialization\n' >&2
      return 1
    fi
    sleep 1
  done
}

initialize_image() {
  configure_cassandra

  /usr/local/bin/docker-entrypoint.sh cassandra -f \
    >/tmp/lighting-cassandra-init.log 2>&1 &
  cassandra_pid=$!

  cleanup() {
    kill -TERM "$cassandra_pid" >/dev/null 2>&1 || true
    wait "$cassandra_pid" >/dev/null 2>&1 || true
  }
  trap cleanup EXIT

  wait_for_cassandra

  cqlsh <<'CQL'
CREATE KEYSPACE IF NOT EXISTS arizona_dummy
  WITH replication = {'class': 'SimpleStrategy', 'replication_factor': 1};
CREATE TABLE IF NOT EXISTS arizona_dummy.dummy_kv
  (k text PRIMARY KEY, v text);
INSERT INTO arizona_dummy.dummy_kv (k, v) VALUES ('warmup', 'ready');
CQL

  nodetool flush

  rm -rf "$SNAPSHOT_DIR"
  mkdir -p "$SNAPSHOT_DIR"
  cp -a "$DATA_DIR/data" "$SNAPSHOT_DIR/"
}

start_cassandra() {
  configure_cassandra

  if [ -d "$SNAPSHOT_DIR/data" ]; then
    rm -rf "$DATA_DIR/data"/*
    cp -a "$SNAPSHOT_DIR/data/." "$DATA_DIR/data/"
  fi

  exec /usr/local/bin/docker-entrypoint.sh "$@"
}

if [ "${1:-}" = build ]; then
  initialize_image
  exit 0
fi

start_cassandra "$@"
