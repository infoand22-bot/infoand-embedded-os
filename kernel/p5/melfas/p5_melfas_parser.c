/* SPDX-License-Identifier: GPL-2.0-only */
#include "p5_melfas_parser.h"

#ifdef __KERNEL__
#include <linux/errno.h>
#else
#include <errno.h>
#endif

int p5_melfas_parse_report(const p5_melfas_u8 report[5],
			   p5_melfas_u16 max_x,
			   p5_melfas_u16 max_y,
			   struct p5_melfas_event *event)
{
	p5_melfas_u8 report_id;
	p5_melfas_u16 raw_x;
	p5_melfas_u16 raw_y;

	if (!report || !event || !max_x || !max_y)
		return -EINVAL;

	report_id = report[0] & 0x0f;
	event->kind = P5_MELFAS_CONTACT;
	event->report_id = report_id;
	event->slot = 0;
	event->pressed = 0;
	event->pressure = 0;
	event->x = 0;
	event->y = 0;

	/* The legacy firmware reserves IDs 0x0c..0x0f for status reports. */
	if (report_id >= 0x0c) {
		event->kind = P5_MELFAS_SPECIAL;
		return 1;
	}

	if (report_id < 1 || report_id > 10)
		return -EINVAL;

	raw_y = ((p5_melfas_u16)(report[1] & 0x0f) << 8) | report[2];
	raw_x = ((p5_melfas_u16)(report[1] & 0xf0) << 4) | report[3];

	/* In the P5's 270-degree orientation, X spans max_y and Y max_x. */
	if (raw_x > max_y || raw_y > max_x)
		return -ERANGE;

	event->slot = report_id - 1;
	event->pressed = !!(report[0] & 0x10);
	event->pressure = report[4];
	event->x = raw_x;
	event->y = max_x - raw_y;

	return 0;
}
