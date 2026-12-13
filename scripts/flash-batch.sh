#!/usr/bin/env bash
#
# Batch-flash RP2040 keypads with the macOS or Windows MS Teams preset.
#
#   ./scripts/flash-batch.sh -m 12     macOS firmware, 12 keypads
#   ./scripts/flash-batch.sh -w 12     Windows firmware, 12 keypads
#
# Plug in one keypad at a time. Stock firmware is rebooted into BOOTSEL
# automatically (1200-baud touch); already-flashed keypads are skipped.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV="$ROOT/scripts/.venv"

usage() {
    cat <<EOF
Usage: $0 -m|-w|-wa [count]
  -m    macOS firmware        (⌘⇧M mute, ⌘⇧O camera, ⌘⇧H end call)
  -w    Windows firmware      (Ctrl+Shift+M, Ctrl+Shift+O, Ctrl+Shift+H)
  -wa   Windows WhatsApp      (Ctrl+Shift+M, Ctrl+Shift+O, open WhatsApp Web)

Examples:
  $0 -m 12      flash 12 keypads with the macOS preset
  $0 -w 12      flash 12 keypads with the Windows preset
  $0 -wa 12     flash 12 keypads with the WhatsApp preset
EOF
}

UF2=""
ARGS=()
for arg in "$@"; do
    case "$arg" in
        -m)  UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_mac.uf2" ;;
        -w)  UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_win.uf2" ;;
        -wa) UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_whatsapp.uf2" ;;
        *)   ARGS+=("$arg") ;;
    esac
done

# flash.sh passes an explicit --uf2, so allow that as well.
has_uf2=0
for arg in "${ARGS[@]:-}"; do
    [ "$arg" = "--uf2" ] && has_uf2=1
done

if [ -z "$UF2" ] && [ "$has_uf2" -eq 0 ]; then
    usage
    exit 1
fi

if [ -n "$UF2" ] && [ ! -f "$UF2" ]; then
    echo "!! Firmware not found: $UF2"
    echo "   Run ./scripts/build.sh first."
    exit 1
fi

if [ ! -x "$VENV/bin/python" ] || ! "$VENV/bin/python" -c "import serial, hid" >/dev/null 2>&1; then
    echo "==> Setting up flashing environment (pyserial, hid)..."
    [ -x "$VENV/bin/python" ] || python3 -m venv "$VENV"
    "$VENV/bin/pip" install --quiet --upgrade pip
    "$VENV/bin/pip" install --quiet pyserial hid
fi

export PYTHONUNBUFFERED=1

if [ -n "$UF2" ]; then
    exec "$VENV/bin/python" "$ROOT/scripts/flash_batch.py" --uf2 "$UF2" "${ARGS[@]:-}"
else
    exec "$VENV/bin/python" "$ROOT/scripts/flash_batch.py" "${ARGS[@]:-}"
fi
