// SPDX-License-Identifier: GPL-2.0-only
#include <errno.h>
#include <stdio.h>
#include <string.h>

#include "p5_melfas_parser.h"

static void encode_contact(p5_melfas_u8 report[5],
                           p5_melfas_u16 raw_x,
                           p5_melfas_u16 raw_y)
{
    report[0] = 0x11; /* report ID 1, contact pressed */
    report[1] = (p5_melfas_u8)(((raw_x >> 8) << 4) | (raw_y >> 8));
    report[2] = (p5_melfas_u8)(raw_y & 0xff);
    report[3] = (p5_melfas_u8)(raw_x & 0xff);
    report[4] = 100;
}

int main(void)
{
    p5_melfas_u8 report[5];
    struct p5_melfas_event event;
    int ret;

    encode_contact(report, 1000, 200);
    ret = p5_melfas_parse_report(report, 799, 1279, &event);
    if (ret || event.kind != P5_MELFAS_CONTACT || event.slot != 0 ||
        !event.pressed || event.x != 1000 || event.y != 599 ||
        event.pressure != 100) {
        fprintf(stderr, "P5 270-degree coordinate mapping failed\n");
        return 1;
    }

    memset(report, 0, sizeof(report));
    report[0] = 0x0c;
    if (p5_melfas_parse_report(report, 799, 1279, &event) != 1 ||
        event.kind != P5_MELFAS_SPECIAL) {
        fprintf(stderr, "P5 special report ID handling failed\n");
        return 2;
    }

    encode_contact(report, 1300, 200);
    if (p5_melfas_parse_report(report, 799, 1279, &event) != -ERANGE) {
        fprintf(stderr, "P5 X range validation failed\n");
        return 3;
    }

    encode_contact(report, 1000, 800);
    if (p5_melfas_parse_report(report, 799, 1279, &event) != -ERANGE) {
        fprintf(stderr, "P5 Y range validation failed\n");
        return 4;
    }

    puts("PASS: P5 Melfas report decoding and 270-degree coordinate transform");
    return 0;
}
