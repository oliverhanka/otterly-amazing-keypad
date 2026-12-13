/* SPDX-License-Identifier: GPL-2.0-or-later */

#include QMK_KEYBOARD_H

/*
 * Windows / WhatsApp preset:
 *   left   = Mute / Unmute      (Ctrl+Shift+M)
 *   middle = Camera on / off    (Ctrl+Shift+O)
 *   right  = Open WhatsApp Web  (Win+R, type https://web.whatsapp.com, Enter)
 */
enum custom_keycodes {
    KC_WHATSAPP = SAFE_RANGE,
};

const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [0] = LAYOUT(LCTL(LSFT(KC_M)), LCTL(LSFT(KC_O)), KC_WHATSAPP)
};

bool process_record_user(uint16_t keycode, keyrecord_t *record) {
    if (keycode == KC_WHATSAPP) {
        if (record->event.pressed) {
            // Open the Windows "Run" dialog, type the URL and press Enter.
            SEND_STRING(SS_LGUI("r") SS_DELAY(800) "https://web.whatsapp.com" SS_TAP(X_ENTER));
        }
        return false;
    }
    return true;
}
