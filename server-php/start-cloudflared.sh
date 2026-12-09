#!/usr/bin/env bash
set -euo pipefail

TUNNEL_NAME="${CLOUDFLARE_TUNNEL:-remotedeskit}"
LOCAL_URL="${LOCAL_SERVER_URL:-http://localhost:8080}"

echo "Iniciando túnel Cloudflare ($TUNNEL_NAME -> $LOCAL_URL)..."
exec cloudflared tunnel run --url "$LOCAL_URL" "$TUNNEL_NAME"
