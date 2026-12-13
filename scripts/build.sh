#!/usr/bin/env bash
#
# Builds the firmware variants:
#   firmware/waveshare_rp2040_keyboard_3_vial_mac.uf2       (⌘⇧M / ⌘⇧O / ⌘⇧H)
#   firmware/waveshare_rp2040_keyboard_3_vial_win.uf2       (Ctrl+Shift+M / O / H)
#   firmware/waveshare_rp2040_keyboard_3_vial_whatsapp.uf2  (Ctrl+Shift+M / O, WhatsApp Web)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QMK_DIR="$ROOT/vial-qmk"
KEYBOARD="waveshare/rp2040_keyboard_3"
KEYMAP="vial"
KM_DST="$QMK_DIR/keyboards/$KEYBOARD/keymaps/$KEYMAP"
UF2_SRC="$QMK_DIR/${KEYBOARD//\//_}_$KEYMAP.uf2"

if [ ! -d "$QMK_DIR/.git" ]; then
    echo "!! vial-qmk not found. Run ./scripts/setup.sh first."
    exit 1
fi

echo "==> Installing shared keymap files into vial-qmk..."
mkdir -p "$KM_DST"
cp "$ROOT/keymap/rules.mk" "$ROOT/keymap/vial.json" "$KM_DST"/

echo "==> Installing keyboard config (USB product name)..."
cp "$ROOT/keyboard/config.h" "$QMK_DIR/keyboards/$KEYBOARD/config.h"

export PATH="$QMK_DIR/.venv/bin:/opt/homebrew/opt/arm-none-eabi-gcc@8/bin:/opt/homebrew/opt/arm-none-eabi-binutils/bin:/opt/homebrew/bin:$PATH"

mkdir -p "$ROOT/firmware"

for variant in mac win whatsapp; do
    echo "==> Building $KEYBOARD:$KEYMAP ($variant)"
    case "$variant" in
        whatsapp) cp "$ROOT/keymap/config_whatsapp.h" "$KM_DST/config.h" ;;
        *)        cp "$ROOT/keymap/config.h" "$KM_DST/config.h" ;;
    esac
    cp "$ROOT/keymap/keymap_$variant.c" "$KM_DST/keymap.c"
    make -C "$QMK_DIR" "$KEYBOARD:$KEYMAP"
    cp "$UF2_SRC" "$ROOT/firmware/waveshare_rp2040_keyboard_3_vial_$variant.uf2"
done

echo
echo "==> Done:"
for variant in mac win whatsapp; do
    echo "    firmware/waveshare_rp2040_keyboard_3_vial_$variant.uf2"
done
echo
echo "    Flash: ./scripts/flash.sh -m | -w | -wa"
