// SPDX-License-Identifier: GPL-2.0-only
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include "p5_cmc623_protocol.h"

static void test_write_encoding(void)
{
    p5_cmc623_u8 out[P5_CMC623_WRITE_LEN] = { 0 };

    assert(p5_cmc623_encode_write(0xb4, 0xc064, out) == 0);
    assert(out[0] == 0xb4);
    assert(out[1] == 0xc0);
    assert(out[2] == 0x64);

    assert(p5_cmc623_encode_write(0x00, 0x0000, out) == 0);
    assert(out[0] == 0x00 && out[1] == 0x00 && out[2] == 0x00);
    assert(p5_cmc623_encode_write(0xff, 0xffff, out) == 0);
    assert(out[0] == 0xff && out[1] == 0xff && out[2] == 0xff);
}

static void test_read_decoding(void)
{
    const p5_cmc623_u8 in[P5_CMC623_READ_LEN] = { 0x12, 0x34 };
    p5_cmc623_u16 value = 0;

    assert(p5_cmc623_decode_read(in, &value) == 0);
    assert(value == 0x1234);
}

static void test_invalid_arguments(void)
{
    const p5_cmc623_u8 in[P5_CMC623_READ_LEN] = { 0, 0 };
    p5_cmc623_u8 out[P5_CMC623_WRITE_LEN];
    p5_cmc623_u16 value;

    assert(p5_cmc623_encode_write(0, 0, NULL) == -EINVAL);
    assert(p5_cmc623_decode_read(NULL, &value) == -EINVAL);
    assert(p5_cmc623_decode_read(in, NULL) == -EINVAL);
    (void)out;
}

int main(void)
{
    test_write_encoding();
    test_read_decoding();
    test_invalid_arguments();
    puts("P5 CMC623 protocol tests: PASS");
    return 0;
}
