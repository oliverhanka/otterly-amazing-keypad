/* SPDX-License-Identifier: GPL-2.0-or-later */

#include QMK_KEYBOARD_H

/*
 * macOS / MS Teams preset:
 *   left   = Mute / Unmute      (⌘⇧M)
 *   middle = Camera on / off    (⌘⇧O)
 *   right  = End call           (⌘⇧H)
 */
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [0] = LAYOUT(LGUI(LSFT(KC_M)), LGUI(LSFT(KC_O)), LGUI(LSFT(KC_H)))
};
