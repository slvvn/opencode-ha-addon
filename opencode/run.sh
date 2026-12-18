#!/bin/sh
set -eu

# Keep all persistent OpenCode state (sessions database, config, cache) in
# Home Assistant's add-on data volume.
export HOME=/data
export XDG_DATA_HOME=/data/.local/share
export XDG_CONFIG_HOME=/data/.config
export XDG_CACHE_HOME=/data/.cache
export XDG_STATE_HOME=/data/.local/state

mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" /data/workspace

PASSWORD=""
CORS_ORIGINS=""
if [ -f /data/options.json ]; then
  PASSWORD=$(jq -r '.server_password // empty' /data/options.json 2>/dev/null || true)
  CORS_ORIGINS=$(jq -r '.cors_origins // empty' /data/options.json 2>/dev/null || true)
fi

if [ -z "$PASSWORD" ]; then
  if [ -s /data/server_password ]; then
    PASSWORD=$(cat /data/server_password)
  else
    PASSWORD=$(od -An -N16 -t x1 /dev/urandom | tr -d ' \n')
    printf '%s' "$PASSWORD" > /data/server_password
    chmod 600 /data/server_password
  fi
fi

export OPENCODE_PASSWORD="$PASSWORD"

echo "[opencode-server] Starting OpenCode server on 0.0.0.0:4096"
echo "[opencode-server] Workspace: /data/workspace"
echo "[opencode-server] Server password: $PASSWORD"

cd /data/workspace

set -- serve --hostname 0.0.0.0 --port 4096
if [ -n "$CORS_ORIGINS" ]; then
  OLD_IFS=$IFS
  IFS=,
  for ORIGIN in $CORS_ORIGINS; do
    ORIGIN=$(printf '%s' "$ORIGIN" | tr -d ' ')
    if [ -n "$ORIGIN" ]; then
      set -- "$@" --cors "$ORIGIN"
    fi
  done
  IFS=$OLD_IFS
fi

exec opencode "$@"
