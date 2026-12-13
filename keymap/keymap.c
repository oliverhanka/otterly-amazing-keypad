/* SPDX-License-Identifier: GPL-2.0-or-later */

#include QMK_KEYBOARD_H

/*
 * Factory default keymap:  CTRL | C | V   (copy & paste shortcuts)
 *
 * This is only the *initial* keymap. As soon as the board is configured once
 * with Vial, the keymap is stored in the RP2040's emulated EEPROM and loaded
 * from there on every boot. Change it live in the web configurator:
 * https://vial.rocks
 */
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [0] = LAYOUT(KC_LCTL, KC_C, KC_V)
};
