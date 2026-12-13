/* SPDX-License-Identifier: GPL-2.0-or-later */

#include QMK_KEYBOARD_H

/*
 * Windows / MS Teams preset:
 *   left   = Mute / Unmute      (Ctrl+Shift+M)
 *   middle = Camera on / off    (Ctrl+Shift+O)
 *   right  = End call           (Ctrl+Shift+H)
 */
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [0] = LAYOUT(LCTL(LSFT(KC_M)), LCTL(LSFT(KC_O)), LCTL(LSFT(KC_H)))
};
