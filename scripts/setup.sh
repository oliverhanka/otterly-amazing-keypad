#!/usr/bin/env bash
#
# One-time setup: clones the Vial QMK fork and installs the build toolchain.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QMK_DIR="$ROOT/vial-qmk"
QMK_REPO="https://github.com/vial-kb/vial-qmk.git"
QMK_BRANCH="vial"

echo "==> Repository root: $ROOT"

# ---------------------------------------------------------------- vial-qmk ---
if [ ! -d "$QMK_DIR/.git" ]; then
    echo "==> Cloning vial-qmk (shallow)..."
    git clone --depth 1 -b "$QMK_BRANCH" "$QMK_REPO" "$QMK_DIR"
else
    echo "==> vial-qmk already present, skipping clone."
fi

echo "==> Fetching required submodules (ChibiOS, pico-sdk)..."
git -C "$QMK_DIR" submodule update --init --depth 1 \
    lib/pico-sdk lib/chibios lib/chibios-contrib lib/printf

# ------------------------------------------------------------ python venv ---
if [ ! -x "$QMK_DIR/.venv/bin/qmk" ]; then
    echo "==> Creating Python virtualenv and installing QMK CLI..."
    python3 -m venv "$QMK_DIR/.venv"
    "$QMK_DIR/.venv/bin/pip" install --quiet --upgrade pip
    "$QMK_DIR/.venv/bin/pip" install --quiet -r "$QMK_DIR/requirements.txt"
    "$QMK_DIR/.venv/bin/pip" install --quiet qmk
fi

# Tell the QMK CLI where its firmware tree lives.
echo "==> Configuring QMK CLI..."
"$QMK_DIR/.venv/bin/qmk" config user.qmk_home="$QMK_DIR"
"$QMK_DIR/.venv/bin/qmk" config user.keyboard=waveshare/rp2040_keyboard_3
"$QMK_DIR/.venv/bin/qmk" config user.keymap=vial

# --------------------------------------------------------------- toolchain ---
if [ "$(uname -s)" = "Darwin" ]; then
    if [ ! -d "/opt/homebrew/opt/arm-none-eabi-gcc@8" ] && [ ! -d "/usr/local/opt/arm-none-eabi-gcc@8" ]; then
        echo "==> Installing ARM toolchain (GCC 8.5 with newlib) via Homebrew..."
        brew tap osx-cross/arm >/dev/null 2>&1 || true
        # Homebrew >= 7 refuses untrusted taps.
        brew trust osx-cross/arm >/dev/null 2>&1 || true
        brew install osx-cross/arm/arm-none-eabi-gcc@8
    fi
else
    if ! command -v arm-none-eabi-gcc >/dev/null 2>&1; then
        echo "!! arm-none-eabi-gcc not found. Install it with your package manager"
        echo "   (e.g. 'sudo apt install gcc-arm-none-eabi' on Debian/Ubuntu)."
        exit 1
    fi
fi

echo
echo "==> Setup complete. Next: ./scripts/build.sh"
