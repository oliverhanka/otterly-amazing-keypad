#!/usr/bin/env bash
#
# Builds the Vial firmware for the Waveshare RP2040-Keyboard-3.
# Output: firmware/waveshare_rp2040_keyboard_3_vial.uf2
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QMK_DIR="$ROOT/vial-qmk"
KEYBOARD="waveshare/rp2040_keyboard_3"
KEYMAP="vial"
KM_DST="$QMK_DIR/keyboards/$KEYBOARD/keymaps/$KEYMAP"

if [ ! -d "$QMK_DIR/.git" ]; then
    echo "!! vial-qmk not found. Run ./scripts/setup.sh first."
    exit 1
fi

echo "==> Installing keymap into vial-qmk..."
mkdir -p "$KM_DST"
cp "$ROOT"/keymap/* "$KM_DST"/

echo "==> Installing keyboard config (USB product name)..."
cp "$ROOT/keyboard/config.h" "$QMK_DIR/keyboards/$KEYBOARD/config.h"

# Toolchain from Homebrew (keg-only) + QMK CLI from the local venv.
export PATH="$QMK_DIR/.venv/bin:/opt/homebrew/opt/arm-none-eabi-gcc@8/bin:/opt/homebrew/opt/arm-none-eabi-binutils/bin:/opt/homebrew/bin:$PATH"

echo "==> Building $KEYBOARD:$KEYMAP ..."
make -C "$QMK_DIR" "$KEYBOARD:$KEYMAP"

mkdir -p "$ROOT/firmware"
cp "$QMK_DIR/${KEYBOARD//\//_}_$KEYMAP.uf2" "$ROOT/firmware/waveshare_rp2040_keyboard_3_vial.uf2"

echo
echo "==> Done: firmware/waveshare_rp2040_keyboard_3_vial.uf2"
echo "    Flash it with ./scripts/flash.sh"
