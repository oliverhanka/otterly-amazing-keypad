#!/usr/bin/env bash
#
# Flash a single RP2040 keypad.
#
# Handles:
#   * a keypad running the stock Waveshare firmware (1200-baud reset),
#   * a keypad already in BOOTSEL mode,
#   * an already-flashed keypad (reports it and exits).
#
# For multiple keypads use scripts/flash-batch.sh.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "$ROOT/scripts/flash-batch.sh" --single
