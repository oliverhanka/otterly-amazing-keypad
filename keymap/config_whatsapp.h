/* SPDX-License-Identifier: GPL-2.0-or-later */

#pragma once

/*
 * Vial identity (same as the other variants).
 */
#define VIAL_KEYBOARD_UID {0xD0, 0xDE, 0x9D, 0xF6, 0x47, 0x87, 0x5E, 0x37}
#define VIAL_UNLOCK_COMBO_ROWS { 0, 0 }
#define VIAL_UNLOCK_COMBO_COLS { 0, 2 }

/*
 * The WS2812B LEDs on this board are wired in RGB order.
 */
#define WS2812_BYTE_ORDER WS2812_BYTE_ORDER_RGB

/*
 * WhatsApp variant: original rainbow RGB (cycle left/right).
 */
#define RGB_MATRIX_DEFAULT_ON true
#define RGB_MATRIX_DEFAULT_MODE RGB_MATRIX_CYCLE_LEFT_RIGHT
#define RGB_MATRIX_DEFAULT_HUE 0
#define RGB_MATRIX_DEFAULT_SAT 255
#define RGB_MATRIX_DEFAULT_VAL 255
#define RGB_MATRIX_DEFAULT_SPD 127
