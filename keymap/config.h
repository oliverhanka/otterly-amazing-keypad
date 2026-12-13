/* SPDX-License-Identifier: GPL-2.0-or-later */

#pragma once

/*
 * Unique ID that identifies this keyboard to Vial.
 * Do not change it, otherwise Vial will treat the board as a new keyboard
 * and existing settings stored in EEPROM will no longer be found.
 */
#define VIAL_KEYBOARD_UID {0xD0, 0xDE, 0x9D, 0xF6, 0x47, 0x87, 0x5E, 0x37}

/*
 * Unlock combo: hold the left and the right key at the same time for ~1 second
 * to unlock the board in Vial. This prevents accidental remapping.
 * (row/col refer to the 1x3 matrix: left = 0,0 - middle = 0,1 - right = 0,2)
 */
#define VIAL_UNLOCK_COMBO_ROWS { 0, 0 }
#define VIAL_UNLOCK_COMBO_COLS { 0, 2 }

/*
 * The WS2812B LEDs on this board are wired in RGB order (like the
 * WS2812B-2020), while QMK defaults to GRB. Without this the red and green
 * channels are swapped (orange comes out green).
 */
#define WS2812_BYTE_ORDER WS2812_BYTE_ORDER_RGB
