#!/usr/bin/env bash
#
# Batch-flash RP2040 keypads.
#
#   ./scripts/flash-batch.sh          # flash 12 keypads
#   ./scripts/flash-batch.sh 5        # flash 5 keypads
#
# Plug in one keypad at a time. Stock firmware is rebooted into BOOTSEL
# automatically (1200-baud touch); already-flashed keypads are skipped.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV="$ROOT/scripts/.venv"

if [ ! -x "$VENV/bin/python" ] || ! "$VENV/bin/python" -c "import serial, hid" >/dev/null 2>&1; then
    echo "==> Setting up flashing environment (pyserial, hid)..."
    [ -x "$VENV/bin/python" ] || python3 -m venv "$VENV"
    "$VENV/bin/pip" install --quiet --upgrade pip
    "$VENV/bin/pip" install --quiet pyserial hid
fi

export PYTHONUNBUFFERED=1
exec "$VENV/bin/python" "$ROOT/scripts/flash_batch.py" "$@"
