/* SPDX-License-Identifier: GPL-2.0-only */
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>

#include "../p5_melfas_parser.h"

static void test_press_and_rotation(void)
{
	const p5_melfas_u8 report[5] = { 0x11, 0x32, 0xbc, 0xe8, 0x55 };
	struct p5_melfas_event event;

	assert(p5_melfas_parse_report(report, 799, 1279, &event) == 0);
	assert(event.kind == P5_MELFAS_CONTACT);
	assert(event.report_id == 1);
	assert(event.slot == 0);
	assert(event.pressed == 1);
	assert(event.x == 1000);
	assert(event.y == 99);
	assert(event.pressure == 0x55);
}

static void test_release_and_last_slot(void)
{
	const p5_melfas_u8 report[5] = { 0x0a, 0x00, 0x00, 0x01, 0x00 };
	struct p5_melfas_event event;

	assert(p5_melfas_parse_report(report, 799, 1279, &event) == 0);
	assert(event.report_id == 10);
	assert(event.slot == 9);
	assert(event.pressed == 0);
	assert(event.x == 1);
	assert(event.y == 799);
}

static void test_special_ids(void)
{
	const p5_melfas_u8 report[5] = { 0x1f, 0, 0, 0, 0 };
	struct p5_melfas_event event;

	assert(p5_melfas_parse_report(report, 799, 1279, &event) == 1);
	assert(event.kind == P5_MELFAS_SPECIAL);
	assert(event.report_id == 0x0f);
}

static void test_invalid_ids_and_coordinates(void)
{
	const p5_melfas_u8 bad_id[5] = { 0x0b, 0, 0, 0, 0 };
	const p5_melfas_u8 bad_x[5] = { 0x01, 0x50, 0, 0, 0 };
	struct p5_melfas_event event;

	assert(p5_melfas_parse_report(bad_id, 799, 1279, &event) == -EINVAL);
	assert(p5_melfas_parse_report(bad_x, 799, 1279, &event) == -ERANGE);
	assert(p5_melfas_parse_report(NULL, 799, 1279, &event) == -EINVAL);
	assert(p5_melfas_parse_report(bad_id, 799, 1279, NULL) == -EINVAL);
}

int main(void)
{
	test_press_and_rotation();
	test_release_and_last_slot();
	test_special_ids();
	test_invalid_ids_and_coordinates();
	puts("P5 Melfas parser tests: PASS");
	return 0;
}
