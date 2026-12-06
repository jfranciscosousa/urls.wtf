#!/usr/bin/env bash
# Idempotent, non-interactive setup for a fresh git worktree.
#   scripts/setup-worktree.sh              set up (safe to re-run)
#   scripts/setup-worktree.sh --teardown   stop and delete this worktree's private Postgres
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Per-worktree identity: isolates the port, data dir and database names.
HASH="$(printf %s "$ROOT" | cksum | cut -d' ' -f1)"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/urls-wtf/$HASH"
PGDATA="$STATE/data"
PORT_FILE="$STATE/port"

# Never prompt: no stdin, no password prompt, short connect timeout.
export PGCONNECT_TIMEOUT=3
export PGPASSWORD="${PGPASSWORD:-postgres}"

if command -v mise >/dev/null 2>&1; then
  x() { mise exec -- "$@" </dev/null; }
  mise install </dev/null
else
  x() { "$@" </dev/null; }
fi

log() { printf '==> %s\n' "$*"; }

# Admin URL (database "postgres") for a database URL.
admin_url() { printf '%s/postgres' "${1%/*}"; }

reachable() { x psql "$(admin_url "$1")" -w -qtAc 'select 1' >/dev/null 2>&1; }

env_url() { sed -n 's/^DATABASE_URL=//p' "$1" | head -n 1; }

set_env_url() { # file url
  local tmp
  tmp="$(mktemp)"
  sed "s|^DATABASE_URL=.*|DATABASE_URL=$2|" "$1" >"$tmp" && cat "$tmp" >"$1"
  rm -f "$tmp"
}

port_in_use() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }

if [ "${1:-}" = "--teardown" ]; then
  if [ -d "$PGDATA" ]; then
    x pg_ctl -D "$PGDATA" -m fast -w stop || true
  fi
  rm -rf "$STATE"
  log "Removed private Postgres at $STATE. .env and .env.test are unchanged."
  exit 0
fi

log "Installing dependencies"
x pnpm install --frozen-lockfile

# Fresh env files get worktree-specific database names so parallel
# worktrees on a shared Postgres do not collide.
new_env() { # file example dbname
  [ -f "$1" ] && return 0
  cp "$2" "$1"
  set_env_url "$1" "$(env_url "$1" | sed "s|/[^/]*\$|/$3_$HASH|")"
  log "Created $1"
}
new_env .env .env.example urls_wtf
new_env .env.test .env.test.example urls_wtf_test

DEV_URL="$(env_url .env)"
TEST_URL="$(env_url .env.test)"

if reachable "$DEV_URL"; then
  log "Using reachable Postgres from .env"
else
  log "No reachable Postgres for .env; using private instance in $STATE"
  mkdir -p "$STATE"
  if [ -f "$PORT_FILE" ]; then
    PORT="$(cat "$PORT_FILE")"
  else
    PORT=$((54000 + HASH % 1000))
    while port_in_use "$PORT"; do PORT=$((PORT + 1)); done
    echo "$PORT" >"$PORT_FILE"
  fi
  if [ ! -f "$PGDATA/PG_VERSION" ]; then
    x initdb -D "$PGDATA" -U postgres --auth=trust -E UTF8 >/dev/null
  fi
  if ! x pg_ctl -D "$PGDATA" status >/dev/null 2>&1; then
    x pg_ctl -D "$PGDATA" -l "$STATE/postgres.log" -w \
      -o "-p $PORT -c listen_addresses=127.0.0.1 -c unix_socket_directories=$STATE" start >/dev/null
  fi
  BASE="postgres://postgres@127.0.0.1:$PORT"
  DEV_URL="$BASE/${DEV_URL##*/}"
  TEST_URL="$BASE/${TEST_URL##*/}"
  set_env_url .env "$DEV_URL"
  set_env_url .env.test "$TEST_URL"
fi

ensure_db() { # url
  local name="${1##*/}"
  if [ "$(x psql "$(admin_url "$1")" -w -qtAc "select 1 from pg_database where datname = '$name'")" != 1 ]; then
    x psql "$(admin_url "$1")" -w -q -c "create database \"$name\""
    log "Created database $name"
  fi
}
ensure_db "$DEV_URL"
ensure_db "$TEST_URL"

log "Running migrations"
x pnpm run db:migrate
x pnpm run db:migrate:test

log "Ready"
echo "DATABASE_URL (dev):  $DEV_URL"
echo "DATABASE_URL (test): $TEST_URL"
