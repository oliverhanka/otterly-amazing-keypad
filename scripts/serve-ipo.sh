#!/usr/bin/env bash
#
# Serves the configurator at http(s)://ipo.rocks.
#
# Needs root for two reasons:
#   * mapping ipo.rocks -> 127.0.0.1 in /etc/hosts
#   * binding the privileged port (80 for HTTP, 443 for HTTPS)
#
# Usage:
#   sudo ./scripts/serve-ipo.sh                 # https://ipo.rocks (port 443)
#   sudo SCHEME=http ./scripts/serve-ipo.sh     # http://ipo.rocks  (port 80)
#
# IMPORTANT: WebHID only works in a secure context. Plain http://ipo.rocks is
# NOT secure, so the configurator cannot talk to the keyboard there. Use
# https://ipo.rocks or http://localhost:8080 for the working configurator.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CERT_DIR="$ROOT/.certs"
HOST="ipo.rocks"
SCHEME="${SCHEME:-https}"

if [ "$SCHEME" = "http" ]; then
    PORT="${PORT:-80}"
else
    PORT="${PORT:-443}"
fi

CERT="$CERT_DIR/$HOST.crt"
KEY="$CERT_DIR/$HOST.key"

if [ "$(id -u)" -ne 0 ]; then
    echo "Root is required to map $HOST -> 127.0.0.1 and bind port $PORT."
    echo "Run: sudo SCHEME=$SCHEME $0"
    exit 1
fi

# --- map the hostname locally ------------------------------------------------
if ! grep -qE "^[[:space:]]*127\.0\.0\.1[[:space:]]+$HOST([[:space:]]|$)" /etc/hosts; then
    printf '127.0.0.1 %s\n' "$HOST" >> /etc/hosts
    echo "==> Added '$HOST -> 127.0.0.1' to /etc/hosts"
else
    echo "==> /etc/hosts already maps $HOST"
fi

# --- target user -------------------------------------------------------------
# When launched via `sudo`, SUDO_USER is set. When launched through an
# AppleScript admin prompt, fall back to the console user.
TARGET_USER="${TARGET_USER:-${SUDO_USER:-$(stat -f%Su /dev/console 2>/dev/null || true)}}"
if [ -z "$TARGET_USER" ] || [ "$TARGET_USER" = "root" ]; then
    TARGET_USER="$(id -un)"
fi
export SUDO_USER="$TARGET_USER"
export SUDO_UID="$(id -u "$TARGET_USER")"
export SUDO_GID="$(id -g "$TARGET_USER")"

# --- stop a previously started instance --------------------------------------
for proc in scripts/https_server.py scripts/http_server.py; do
    if pgrep -f "$proc" >/dev/null 2>&1; then
        echo "==> Stopping previous server instance ($proc)"
        pkill -9 -f "$proc" 2>/dev/null || true
    fi
done
sleep 1

if [ "$SCHEME" = "http" ]; then
    echo "==> Starting HTTP server on port $PORT (as $TARGET_USER)"
    echo "    Open http://$HOST"
    echo "    NOTE: WebHID does NOT work on plain http://$HOST."
    echo "    Press Ctrl+C to stop."
    echo
    exec python3 "$ROOT/scripts/http_server.py" "$ROOT/web" "$PORT"
else
    mkdir -p "$CERT_DIR"
    if [ ! -f "$CERT" ] || [ ! -f "$KEY" ]; then
        echo "==> Generating self-signed certificate for $HOST..."
        openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
            -keyout "$KEY" -out "$CERT" \
            -subj "/CN=$HOST" \
            -addext "subjectAltName=DNS:$HOST" >/dev/null 2>&1
    fi
    chown -R "$TARGET_USER" "$CERT_DIR" 2>/dev/null || true

    echo "==> Starting HTTPS server on port $PORT (as $TARGET_USER)"
    echo "    Open https://$HOST in Chrome/Edge."
    echo "    The certificate is self-signed: accept the warning once."
    echo "    Press Ctrl+C to stop."
    echo
    exec python3 "$ROOT/scripts/https_server.py" "$ROOT/web" "$CERT" "$KEY" "$PORT"
fi
