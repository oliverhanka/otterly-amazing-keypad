#!/usr/bin/env python3
"""Batch flashing for Waveshare RP2040-Keyboard-3 keypads.

Plug in one keypad at a time:

  * a keypad running the stock Waveshare firmware is detected via its CDC
    port and rebooted into the RP2040 bootloader (1200-baud touch),
  * a keypad already in BOOTSEL mode is used directly,
  * the UF2 is copied to the RPI-RP2 volume,
  * the script waits for the reboot, then asks for the next keypad.

A keypad already running the Vial firmware is detected and skipped.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import time

import hid
import serial
from serial.tools import list_ports

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_UF2 = os.path.join(ROOT, "firmware", "waveshare_rp2040_keyboard_3_vial.uf2")
MOUNT = "/Volumes/RPI-RP2"

STOCK_VID = 0x2E8A          # Raspberry Pi
STOCK_PID = 0x9020          # Waveshare stock demo
BOOTLOADER_PID = 0x0003     # RP2 Boot
OUR_VID = 0xFEED            # QMK/Vial firmware

POLL = 0.4


# --------------------------------------------------------------------- USB ---
def usb_devices() -> list[dict]:
    """Parse `ioreg -p IOUSB` into a list of devices."""
    out = subprocess.run(
        ["ioreg", "-p", "IOUSB", "-w0", "-l"],
        capture_output=True,
        text=True,
    ).stdout

    devices = []
    for block in re.split(r"\+-o ", out)[1:]:
        def value(key: str) -> str | None:
            m = re.search(r'"%s" = (.*)' % key, block)
            return m.group(1).strip().strip('"') if m else None

        vid = value("idVendor")
        pid = value("idProduct")
        devices.append(
            {
                "name": value("USB Product Name")
                or block.split("  <class")[0].strip(),
                "serial": value("USB Serial Number"),
                "vid": int(vid) if vid and vid.isdigit() else None,
                "pid": int(pid) if pid and pid.isdigit() else None,
            }
        )
    return devices


def keypad_devices() -> list[dict]:
    return [d for d in usb_devices() if d["vid"] in (STOCK_VID, OUR_VID)]


def bootloader_devices() -> list[dict]:
    return [
        d for d in usb_devices()
        if d["vid"] == STOCK_VID and d["pid"] == BOOTLOADER_PID
    ]


def our_firmware_devices() -> list[dict]:
    return [d for d in usb_devices() if d["vid"] == OUR_VID]


def find_stock_port() -> str | None:
    """Return the CDC device of a keypad running the stock firmware."""
    for p in list_ports.comports():
        if p.vid == STOCK_VID and (
            p.pid == STOCK_PID or (p.product and "RP2040" in p.product)
        ):
            return p.device
    return None


def reset_to_bootloader(port: str) -> None:
    """1200-baud touch: Arduino-Pico/TinyUSB reboots into BOOTSEL."""
    s = serial.Serial(port, 1200, timeout=0.5)
    time.sleep(0.2)
    s.dtr = False
    s.rts = False
    time.sleep(0.2)
    s.close()


# ---------------------------------------------------------------- lighting ---
# Pulse:   breathing, HSV 4/255/255 = RGB 255:24:0
# Rainbow: cycle left/right (the original QMK rainbow)
PULSE_MODE = 6
RAINBOW_MODE = 14
DEFAULT_SPEED = 127
PULSE_HUE = 4
RAINBOW_HUE = 0
DEFAULT_SAT = 255
DEFAULT_VAL = 255


def find_raw_hid() -> dict | None:
    for d in hid.enumerate():
        if (
            d.get("vendor_id") == OUR_VID
            and d.get("usage_page") == 0xFF60
            and d.get("usage") == 0x61
        ):
            return d
    return None


def wait_for_raw_hid(timeout: float = 20.0) -> dict | None:
    deadline = time.time() + timeout
    while time.time() < deadline:
        d = find_raw_hid()
        if d:
            return d
        time.sleep(POLL)
    return None


def configure_lighting(rainbow: bool = False) -> bool:
    """Apply the default LED setting via the Vial raw-HID protocol."""
    mode = RAINBOW_MODE if rainbow else PULSE_MODE
    hue = RAINBOW_HUE if rainbow else PULSE_HUE
    for attempt in range(1, 4):
        d = wait_for_raw_hid(timeout=10)
        if not d:
            continue
        # Give the firmware a moment to finish booting (EEPROM/RGB init).
        time.sleep(1.5)
        try:
            dev = hid.Device(path=d["path"])
        except Exception as exc:
            print(f"   Could not open raw HID: {exc}")
            time.sleep(1)
            continue

        def send(data: list[int]) -> list[int]:
            dev.write(bytes(data) + b"\0" * (32 - len(data)))
            return list(dev.read(32, timeout=800) or [])

        try:
            # VIA id_lighting_set_value (0x07) / VialRGB set_mode (0x41)
            send([0x07, 0x41, mode, 0x00, DEFAULT_SPEED,
                  hue, DEFAULT_SAT, DEFAULT_VAL])
            # VIA id_lighting_save (0x09)
            send([0x09])
            time.sleep(0.2)
            resp = send([0x08, 0x41])
        except Exception as exc:
            print(f"   Lighting command failed: {exc}")
            dev.close()
            time.sleep(1)
            continue
        dev.close()

        if (
            len(resp) >= 8
            and resp[2] == mode
            and resp[5] == hue
            and resp[6] == DEFAULT_SAT
            and resp[7] == DEFAULT_VAL
        ):
            return True
        print(f"   Lighting readback: {resp[:9]}")
        time.sleep(1)
    return False


# ------------------------------------------------------------------- flash ---
def mount_present() -> bool:
    return os.path.isdir(MOUNT)


def wait_for_mount(timeout: float = 20.0) -> bool:
    deadline = time.time() + timeout
    while time.time() < deadline:
        if mount_present():
            return True
        time.sleep(POLL)
    return False


def wait_for_mount_gone(timeout: float = 30.0) -> bool:
    deadline = time.time() + timeout
    while time.time() < deadline:
        if not mount_present():
            return True
        time.sleep(POLL)
    return False


def wait_for_writable(timeout: float = 10.0) -> bool:
    """macOS mounts the FAT volume slightly late; wait until it accepts writes."""
    deadline = time.time() + timeout
    test = os.path.join(MOUNT, ".flash_test")
    while time.time() < deadline:
        try:
            with open(test, "w") as f:
                f.write("x")
            os.remove(test)
            return True
        except OSError:
            time.sleep(POLL)
    return False


def flash_uf2(uf2: str) -> bool:
    if not wait_for_mount():
        print("!! Bootloader volume did not appear.")
        return False
    if not wait_for_writable():
        print("!! Bootloader volume is not writable.")
        return False

    dest = os.path.join(MOUNT, os.path.basename(uf2))
    for attempt in range(1, 11):
        try:
            shutil.copyfile(uf2, dest)
            os.sync()
            return True
        except OSError as exc:
            if attempt == 10:
                print(f"!! Copy failed: {exc}")
                return False
            time.sleep(0.5)
    return False


def wait_for_unplug(timeout: float = 600.0) -> None:
    print("   Unplug the keypad to continue...")
    deadline = time.time() + timeout
    while time.time() < deadline:
        if not keypad_devices() and not mount_present():
            return
        time.sleep(POLL)
    print("   (timeout while waiting for unplug)")


# -------------------------------------------------------------------- main ---
def main() -> int:
    ap = argparse.ArgumentParser(description="Batch flash RP2040 keypads.")
    ap.add_argument(
        "count", nargs="?", type=int, default=12,
        help="number of keypads to flash (default: 12)",
    )
    ap.add_argument("--uf2", default=DEFAULT_UF2, help="firmware file to flash")
    ap.add_argument(
        "--single", action="store_true",
        help="flash one keypad and exit (no wait for unplug)",
    )
    args = ap.parse_args()

    if not os.path.isfile(args.uf2):
        print(f"!! Firmware not found: {args.uf2}")
        return 1

    total = 1 if args.single else args.count
    flashed = 0
    seen_serials: set[str] = set()

    print(f"Firmware : {args.uf2}")
    print(f"Target   : {total} keypads")
    print()

    while flashed < total:
        print(f"=== [{flashed + 1}/{total}] Waiting for a keypad...")

        reset_attempts = 0

        # Wait until a keypad is available in BOOTSEL.
        while True:
            if bootloader_devices():
                break

            port = find_stock_port()
            if port:
                if reset_attempts < 2:
                    reset_attempts += 1
                    print(f"   Stock firmware detected on {port}; rebooting to bootloader...")
                    try:
                        reset_to_bootloader(port)
                    except Exception as exc:
                        print(f"   Could not reset via 1200 baud: {exc}")
                    if wait_for_mount(timeout=15):
                        break
                else:
                    print("   Waiting for BOOTSEL mode. Hold BOOT and tap RESET on the keypad.")
                    time.sleep(1.0)
                continue

            if our_firmware_devices():
                print("   This keypad already runs the Vial firmware.")
                if args.single:
                    return 1
                print("   Unplug it and plug in an unflashed keypad.")
                wait_for_unplug()
                continue

            time.sleep(POLL)

        # Deduplicate by bootloader serial.
        serial_num = None
        for d in bootloader_devices():
            if d["serial"]:
                serial_num = d["serial"]
                break

        if serial_num and serial_num in seen_serials:
            print(f"   Already flashed serial {serial_num}; unplug it.")
            if args.single:
                return 1
            wait_for_unplug()
            continue

        if not flash_uf2(args.uf2):
            print("!! Flashing failed. Unplug the keypad and try again.")
            if args.single:
                return 1
            wait_for_unplug()
            continue

        if serial_num:
            seen_serials.add(serial_num)
        flashed += 1
        print(
            f"==> Flashed {flashed}/{total}"
            + (f"  (serial {serial_num})" if serial_num else "")
        )

        if not wait_for_mount_gone(timeout=30):
            print("   Warning: the bootloader volume did not disappear.")
        time.sleep(1.0)
        print("   Keypad reboots into the Vial firmware.")

        rainbow = "whatsapp" in os.path.basename(args.uf2).lower()
        if configure_lighting(rainbow):
            if rainbow:
                print("   Default LED applied: rainbow cycle.")
            else:
                print("   Default LED applied: pulsing, RGB 255:24:0.")
        else:
            print("   Warning: could not apply the default LED setting.")

        if not args.single:
            wait_for_unplug()

    print(f"\nDone: {flashed} keypad(s) flashed.")
    print("Configurator: https://ipo.click")
    return 0


if __name__ == "__main__":
    sys.exit(main())
