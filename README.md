# OTterly amazing keypad — firmware + web configurator

This repository turns the **Waveshare RP2040-Keyboard-3** into a fully
re-programmable macropad called **OTterly amazing keypad**. Configuration
happens in the browser, no software installation required:

* Simple configurator (keys + LED colour): **<https://ipo.click>**
* Full configurator (layers, macros, effects): **<https://vial.rocks>**

Both use WebHID, so use Chrome / Edge / Chromium.

From there you can change:

* **key assignments** (every key, all layers, macros, combos, tap-dance, …)
* **LED colour** — per key, plus brightness, hue/saturation and effects

All settings are stored in the RP2040's emulated EEPROM, so they survive
power cycles and firmware re-flashes (unless you explicitly reset them).

---

## Hardware

| Function        | RP2040 pin | Notes                                  |
|-----------------|------------|----------------------------------------|
| Key 1 (left)    | GP14       | active low, internal pull-up           |
| Key 2 (middle)  | GP13       | active low, internal pull-up           |
| Key 3 (right)   | GP12       | active low, internal pull-up           |
| RGB LEDs        | GP18       | 3 × WS2812B in a chain (RGB order)     |

The board has **three keys and three RGB LEDs — it has no rotary encoder.**

---

## Quick start

### 1. Flash the prebuilt firmware

Three ready-to-flash firmwares are included:

```
firmware/waveshare_rp2040_keyboard_3_vial_mac.uf2       # ⌘⇧M / ⌘⇧O / ⌘⇧H
firmware/waveshare_rp2040_keyboard_3_vial_win.uf2       # Ctrl+Shift+M / O / H
firmware/waveshare_rp2040_keyboard_3_vial_whatsapp.uf2  # Ctrl+Shift+M / O + WhatsApp Web
```

Use the helper script:

```bash
./scripts/flash.sh -m      # macOS / MS Teams preset
./scripts/flash.sh -w      # Windows / MS Teams preset
./scripts/flash.sh -wa     # Windows WhatsApp preset (rainbow LED)
```

`flash.sh` handles:

* a keypad running the **stock Waveshare firmware** — it reboots it into
  BOOTSEL with a 1200-baud touch,
* a keypad already in **BOOTSEL** mode — it flashes it directly.

If the keypad already runs the Vial firmware, the script reports that and exits.

To flash manually, put the board into bootloader mode:

* hold **BOOT**, tap **RESET**, then release both, **or**
* hold the **left key** while plugging in the USB cable (bootmagic — only on
  keypads already running the Vial firmware).

A drive called **`RPI-RP2`** appears. Drag the desired `.uf2` onto it.

### Batch flashing (production)

To flash many keypads with the same firmware:

```bash
./scripts/flash-batch.sh -m 12   # macOS preset
./scripts/flash-batch.sh -w 12   # Windows preset
./scripts/flash-batch.sh -wa 12  # Windows WhatsApp preset (rainbow LED)
```

Plug in **one keypad at a time**. The script:

* detects a keypad running the stock Waveshare firmware via its CDC port and
  reboots it into the RP2040 bootloader (1200-baud touch),
* uses a keypad already in BOOTSEL mode directly,
* copies the UF2, waits for the reboot, and asks for the next keypad,
* applies the default LED setting (**pulsing, RGB 255:24:0**) via the Vial raw-HID protocol
  (the firmware itself also defaults to this on a fresh EEPROM),
* skips keypads that already run the Vial firmware,
* keeps track of bootloader serial numbers to avoid flashing the same board twice.

If a stock keypad does not enter BOOTSEL automatically, hold **BOOT** and tap
**RESET**; the script keeps waiting for the drive.

The first run creates `scripts/.venv` and installs `pyserial` (git-ignored).

### 2a. Simple configurator (recommended)

This repo ships a minimal web app — just keys and LED colour, nothing else.
It talks to the same firmware over WebHID, so no extra software is needed.

```bash
make web          # serves web/ on http://localhost:8080
```

Then open **<http://localhost:8080>** in Chrome or Edge and click **Connect**.

The page shows the PwC logo and is branded **OTterly amazing keypad**.

#### Serving at ipo.click

`ipo.click` is the public configurator. For production, upload the contents of
`web/` to your web host (e.g. ALL-INKL.COM) and point the domain's DNS at it.
HTTPS is required for WebHID.

The scripts below are for **local development only**: they map `ipo.click` to
`127.0.0.1` in `/etc/hosts`, which would override the public domain on this
machine. Use `http://localhost:8080` for local testing instead if you host
`ipo.click` publicly.

To map the name locally (adds `127.0.0.1 ipo.click` to `/etc/hosts`) and serve
the page — needs admin rights once:

```bash
sudo ./scripts/serve-ipo.sh                 # https://ipo.click (port 443)
sudo SCHEME=http ./scripts/serve-ipo.sh     # http://ipo.click  (port 80)
```

The HTTPS mode creates a self-signed certificate. Chrome upgrades typed
hostnames to HTTPS, so **use <https://ipo.click>** — plain HTTP loads the
page but cannot control the keyboard.

> **WebHID needs a secure context.** Plain `http://ipo.click` is not secure,
> so the page loads but the **Connect** button cannot reach the keyboard.
> The page shows a banner when this is the case. Use `https://ipo.click` or
> `http://localhost:8080` for the working configurator.

#### Keep the servers running across reboots

Background processes die when the Mac reboots. To install both servers as
launchd services (start automatically at login/boot):

```bash
make services        # or: ./scripts/install-launchd.sh
```

* `rocks.ipo.web` (LaunchAgent) — `http://localhost:8080`
* `rocks.ipo.http` (LaunchDaemon) — `http://ipo.click` (port 80)
* `rocks.ipo.https` (LaunchDaemon) — `https://ipo.click` (port 443)

The daemon part asks for admin rights once; the self-signed certificate is
also added to the System keychain so Chrome doesn't warn. Service definitions
live in `scripts/launchd/`.

> If `ipo.click` is hosted elsewhere instead, just upload the contents of
> `web/` to that server. It is a static page with relative paths; HTTPS is
> required for WebHID.

* **Keys** — click a key slot, then press any key on your keyboard (or pick
  one from the list). Changes are written to the board immediately.
  The **Use Teams layout** button assigns all three keys at once.
* **Mac / Windows toggle** at the top switches the MS Teams shortcuts between
  `⌘⇧` (macOS) and `Ctrl+Shift` (Windows). Keys currently bound to a Teams
  action are rewritten to the selected platform's shortcut.
* **LED** — choose an effect (**Solid colour**, **RGB cycle**, **Pulsing**,
  **Off**), colour, brightness and speed. Settings are saved on the keyboard.

### MS Teams shortcuts

The key picker has an **MS Teams** group with the macOS shortcuts:

| Action             | Shortcut | QMK keycode |
|--------------------|----------|-------------|
| Mute / unmute      | `⌘⇧M`    | `0x0A10`    |
| Camera on / off    | `⌘⇧O`    | `0x0A12`    |
| End call           | `⌘⇧H`    | `0x0A0B`    |

These are QMK “modifier + key” keycodes (GUI+Shift+M etc.), so they are sent
as a single keypress. On Windows use the Ctrl variants (`0x0310`, `0x0312`,
`0x030B`) if needed.

> `http://localhost` counts as a secure context, which WebHID requires.
> Opening `index.html` directly from disk (`file://`) will not work.

### 2b. Full configurator (Vial)

For layers, macros, combos, tap-dance, key overrides and RGB effects, use the
full Vial configurator:

1. Open **<https://vial.rocks>** in Chrome or Edge.
2. Click **Authorize** and pick the keyboard (VID/PID `FEED:0000`).
3. The keyboard is locked by default. **Hold the left + right key together
   for about five seconds** to unlock it (the unlock combo is defined in
   `keymap/config.h`).

Now you can:

* **Keymap tab** — click a key, pick a new keycode. Layers, macros, combos,
  tap-dance and key overrides are all available.
* **Lighting tab** — pick a key and set its RGB colour, or choose an effect,
  brightness, hue and saturation for all LEDs.

Changes are written to the board immediately.

> Safari and Firefox do not support WebHID, so the configurator only works in
> Chromium-based browsers.

---

## Factory default keymap

The prebuilt firmware comes in three variants:

| Variant | Left | Middle | Right |
|---|---|---|---|
| **macOS** (`-m`) | Mute ⌘⇧M | Camera ⌘⇧O | End call ⌘⇧H |
| **Windows** (`-w`) | Mute Ctrl+Shift+M | Camera Ctrl+Shift+O | End call Ctrl+Shift+H |
| **Windows WhatsApp** (`-wa`) | Mute Ctrl+Shift+M | Camera Ctrl+Shift+O | Open WhatsApp Web |

Sources: `keymap/keymap_mac.c`, `keymap/keymap_win.c` and `keymap/keymap_whatsapp.c`.
`keymap/keymap.c` is the generic `CTRL / C / V` fallback (not built).

Once you configure the board with Vial, the layout from EEPROM is used.

Factory default lighting: **pulsing (breathing), RGB 255:24:0** for the
macOS/Windows variants — set via `RGB_MATRIX_DEFAULT_*` in `keymap/config.h`.
The WhatsApp variant uses the **original rainbow cycle**
(`keymap/config_whatsapp.h`).

The device enumerates as **OTterly amazing keypad** (set via
`keyboard/config.h` → `PRODUCT`).

---

## Rebuilding the firmware

Requirements: `git`, `python3`, Homebrew (macOS) or `gcc-arm-none-eabi`
(Linux).

```bash
make setup     # clone vial-qmk + submodules, install QMK CLI & ARM toolchain
make build     # build all variants into firmware/
./scripts/flash.sh -m     # flash the macOS variant
./scripts/flash.sh -w     # flash the Windows variant
./scripts/flash.sh -wa    # flash the WhatsApp variant
```

`make build` copies the shared keymap files and the selected variant into the
vial-qmk tree before compiling, so `keymap/` is the single source of truth.

### Files

```
keyboard/config.h         USB product name ("OTterly amazing keypad")
keymap/config.h           Vial UID, unlock combo, WS2812 byte order
keymap/keymap_mac.c       macOS / MS Teams preset
keymap/keymap_win.c       Windows / MS Teams preset
keymap/keymap_whatsapp.c  Windows WhatsApp preset
keymap/config_whatsapp.h  WhatsApp variant lighting (rainbow)
keymap/keymap.c           generic CTRL/C/V fallback (not built)
keymap/rules.mk           enables VIA/VIAL + RGB matrix + VialRGB
keymap/vial.json          keyboard definition embedded in the firmware
web/index.html            simple configurator (keys + LED colour, WebHID)
web/PwC_Company_Logo.svg  logo shown in the configurator
firmware/*.uf2            prebuilt firmware
scripts/serve-ipo.sh      serve at https://ipo.click (needs sudo once)
scripts/                  setup / build / flash / web helpers
vial-qmk/                 cloned QMK fork (created by setup, git-ignored)
```

### Changing the default keymap

Edit `keymap/keymap_mac.c` / `keymap/keymap_win.c` / `keymap/keymap_whatsapp.c`
and run `make build`.

Example with a second layer (hold the middle key to reach media keys):

```c
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [0] = LAYOUT(KC_LCTL, MO(1), KC_V),
    [1] = LAYOUT(KC_MUTE, KC_TRNS, KC_MPLY),
};
```

### Changing the unlock combo

Edit `keymap/config.h`. Rows/cols refer to the 1×3 matrix:

| Key    | matrix |
|--------|--------|
| left   | `0,0`  |
| middle | `0,1`  |
| right  | `0,2`  |

---

## Troubleshooting

**Board not detected by Vial**
Make sure it is running this firmware (not the stock Waveshare demo), use
Chrome/Edge, and grant the HID permission. If it still fails, unplug/replug
and re-authorize.

**Can't edit anything / keys greyed out**
The board is locked. Hold left + right for ~5 s until Vial reports it as
unlocked (Vial shows a progress bar).

**Reset everything to the factory default**
Flash the firmware again while holding the top-left key at boot (bootmagic
clears the EEPROM), or build a keymap containing `QK_CLEAR_EEPROM` and press
it. Note: re-flashing alone does *not* clear the EEPROM.

**Return to the original Waveshare firmware**
Flash the demo `.uf2` from the Waveshare wiki
(<https://www.waveshare.com/wiki/RP2040-Keyboard-3>) the same way.

**LED colours are swapped (e.g. orange shows as green)**
The WS2812B LEDs on this board use RGB byte order while QMK defaults to GRB.
`keymap/config.h` sets `WS2812_BYTE_ORDER WS2812_BYTE_ORDER_RGB` to fix this.
If your board revision uses a different order, change it to
`WS2812_BYTE_ORDER_GRB` or `WS2812_BYTE_ORDER_BGR` and rebuild.

**Linux: no permission for the USB device**
Add a udev rule for VID `FEED` (or run the configurator as a user with access
to the raw HID device). QMK's `util/udev` rules work.

---

## License

The firmware is built from [vial-qmk](https://github.com/vial-kb/vial-qmk),
which is GPL-2.0-or-later. The files in `keymap/` are derived from the
upstream QMK `waveshare/rp2040_keyboard_3` Vial keymap.
