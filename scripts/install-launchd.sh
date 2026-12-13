#!/usr/bin/env bash
#
# Installs the web servers as launchd services so they survive reboots/logins.
#
#   rocks.ipo.web    (LaunchAgent)  -> http://localhost:8080
#   rocks.ipo.http   (LaunchDaemon) -> http://ipo.rocks       (port 80)
#   rocks.ipo.https  (LaunchDaemon) -> https://ipo.rocks      (port 443)
#
# Run: ./scripts/install-launchd.sh
# The daemon part asks for admin rights (sudo).
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT_LABEL="rocks.ipo.web"
DAEMON_LABELS=("rocks.ipo.http" "rocks.ipo.https")
CERT_DIR="$ROOT/.certs"
HOST="ipo.rocks"

# Fill __ROOT__, __UID__ and __GID__ in the plist templates.
render() {
    sed -e "s|__ROOT__|$ROOT|g" \
        -e "s|__UID__|$1|g" \
        -e "s|__GID__|$2|g" \
        "$3"
}

# --- user agent: localhost:8080 ----------------------------------------------
mkdir -p "$HOME/Library/LaunchAgents"
render "$(id -u)" "$(id -g)" "$ROOT/scripts/launchd/$AGENT_LABEL.plist" \
    > "$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"
launchctl bootout "gui/$(id -u)/$AGENT_LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"
echo "==> $AGENT_LABEL installed (http://localhost:8080)"

# --- system daemons: ipo.rocks on 80 and 443 ---------------------------------
if [ "$(id -u)" -eq 0 ]; then
    TARGET_USER="${SUDO_USER:-$(stat -f%Su /dev/console 2>/dev/null || true)}"
    if [ -z "$TARGET_USER" ] || [ "$TARGET_USER" = "root" ]; then
        TARGET_USER="$(id -un)"
    fi
    TARGET_UID="$(id -u "$TARGET_USER")"
    TARGET_GID="$(id -g "$TARGET_USER")"

    # Self-signed certificate for HTTPS.
    mkdir -p "$CERT_DIR"
    if [ ! -f "$CERT_DIR/$HOST.crt" ] || [ ! -f "$CERT_DIR/$HOST.key" ]; then
        echo "==> Generating self-signed certificate for $HOST..."
        openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
            -keyout "$CERT_DIR/$HOST.key" -out "$CERT_DIR/$HOST.crt" \
            -subj "/CN=$HOST" -addext "subjectAltName=DNS:$HOST" >/dev/null 2>&1
    fi
    chown -R "$TARGET_USER" "$CERT_DIR" 2>/dev/null || true
    security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain \
        "$CERT_DIR/$HOST.crt" >/dev/null 2>&1 || true

    for label in "${DAEMON_LABELS[@]}"; do
        render "$TARGET_UID" "$TARGET_GID" "$ROOT/scripts/launchd/$label.plist" \
            > "/Library/LaunchDaemons/$label.plist"
        chown root:wheel "/Library/LaunchDaemons/$label.plist"
        chmod 644 "/Library/LaunchDaemons/$label.plist"
        launchctl bootout "system/$label" 2>/dev/null || true
        launchctl bootstrap system "/Library/LaunchDaemons/$label.plist"
        echo "==> $label installed"
    done
else
    echo "==> Installing system daemons (needs sudo)..."
    sudo "$0"
fi
