#!/usr/bin/env bash
#
# Flash a single RP2040 keypad with one of the firmware presets.
#
#   ./scripts/flash.sh -m     macOS   (⌘⇧M mute, ⌘⇧O camera, ⌘⇧H end call)
#   ./scripts/flash.sh -w     Windows (Ctrl+Shift+M / O / H)
#   ./scripts/flash.sh -wa    Windows WhatsApp (Ctrl+Shift+M / O, open WhatsApp Web)
#
# Handles a keypad running the stock Waveshare firmware (1200-baud reset),
# a keypad already in BOOTSEL, and reports an already-flashed keypad.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
    cat <<EOF
Usage: $0 -m|-w|-wa
  -m    macOS firmware        (⌘⇧M mute, ⌘⇧O camera, ⌘⇧H end call)
  -w    Windows firmware      (Ctrl+Shift+M, Ctrl+Shift+O, Ctrl+Shift+H)
  -wa   Windows WhatsApp      (Ctrl+Shift+M, Ctrl+Shift+O, open WhatsApp Web)
EOF
}

UF2=""
for arg in "$@"; do
    case "$arg" in
        -m)  UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_mac.uf2" ;;
        -w)  UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_win.uf2" ;;
        -wa) UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_whatsapp.uf2" ;;
        *)   echo "Unknown option: $arg"; usage; exit 1 ;;
    esac
done

if [ -z "$UF2" ]; then
    usage
    exit 1
fi

if [ ! -f "$UF2" ]; then
    echo "!! Firmware not found: $UF2"
    echo "   Run ./scripts/build.sh first."
    exit 1
fi

exec "$ROOT/scripts/flash-batch.sh" --single --uf2 "$UF2"
