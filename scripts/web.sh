#!/usr/bin/env bash
#
# Serves the simple configurator on http://localhost:<port>.
# WebHID needs a secure context; http://localhost counts as secure.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${1:-8080}"

echo "==> Open http://localhost:$PORT in Chrome or Edge"
echo "    (press Ctrl+C to stop the server)"
echo

cd "$ROOT/web"
exec python3 -m http.server "$PORT" --bind 127.0.0.1
