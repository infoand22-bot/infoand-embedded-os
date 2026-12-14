/* SPDX-License-Identifier: GPL-2.0-only */
#ifndef INFOAND_P5_MELFAS_PARSER_H
#define INFOAND_P5_MELFAS_PARSER_H

#ifdef __KERNEL__
#include <linux/types.h>
typedef u8 p5_melfas_u8;
typedef u16 p5_melfas_u16;
#else
#include <stdint.h>
typedef uint8_t p5_melfas_u8;
typedef uint16_t p5_melfas_u16;
#endif

enum p5_melfas_event_kind {
	P5_MELFAS_CONTACT = 0,
	P5_MELFAS_SPECIAL = 1,
};

struct p5_melfas_event {
	enum p5_melfas_event_kind kind;
	p5_melfas_u8 report_id;
	p5_melfas_u8 slot;
	p5_melfas_u8 pressed;
	p5_melfas_u8 pressure;
	p5_melfas_u16 x;
	p5_melfas_u16 y;
};

/*
 * Decode the P5 legacy 5-byte report using the documented 270-degree
 * orientation. max_x=799 and max_y=1279 on the GT-P7300.
 *
 * Returns 0 for a contact, 1 for a special report ID (0x0c..0x0f),
 * or a negative errno. This function performs no I2C, GPIO, reset,
 * firmware, or device operations.
 */
int p5_melfas_parse_report(const p5_melfas_u8 report[5],
			   p5_melfas_u16 max_x,
			   p5_melfas_u16 max_y,
			   struct p5_melfas_event *event);

#endif
