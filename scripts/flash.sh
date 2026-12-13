#!/usr/bin/env bash
#
# Flashes the firmware by copying the UF2 onto the RP2040 bootloader drive.
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UF2="$ROOT/firmware/waveshare_rp2040_keyboard_3_vial.uf2"
MOUNT="${RPI_RP2_MOUNT:-/Volumes/RPI-RP2}"

if [ ! -f "$UF2" ]; then
    echo "!! $UF2 not found. Run ./scripts/build.sh first."
    exit 1
fi

echo "==> Put the board into bootloader mode:"
echo "    - hold BOOT, tap RESET (or hold the LEFT key while plugging in USB)"
echo "    - or, in Vial: unlock (hold left+right ~5 s), then 'Reboot to bootloader'"
echo "    - an 'RPI-RP2' drive should appear"
echo
printf "Waiting for %s " "$MOUNT"
while [ ! -d "$MOUNT" ]; do
    printf "."
    sleep 0.5
done
echo

# macOS mounts the FAT volume slightly after the directory appears, which can
# cause a spurious "Permission denied". Wait until it is actually writable.
printf "Waiting for the drive to become writable "
for _ in $(seq 1 40); do
    if touch "$MOUNT/.qmk_write_test" 2>/dev/null; then
        rm -f "$MOUNT/.qmk_write_test"
        break
    fi
    printf "."
    sleep 0.5
done
echo

echo "==> Copying firmware..."
copied=0
for i in $(seq 1 10); do
    if cp "$UF2" "$MOUNT/" 2>/dev/null; then
        copied=1
        break
    fi
    echo "   retry $i..."
    sleep 0.5
done

if [ "$copied" -ne 1 ]; then
    echo "!! Copy failed. Is the drive still mounted?"
    exit 1
fi

sync || true
echo
echo "==> Done. The board reboots automatically into the Vial firmware."
echo "    Simple configurator: http://localhost:8080  (or: make web)"
echo "    Full configurator:   https://vial.rocks"
