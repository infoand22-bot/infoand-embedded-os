// SPDX-License-Identifier: GPL-2.0-only
#include "p5_cmc623_protocol.h"

#ifdef __KERNEL__
#include <linux/errno.h>
#else
#include <errno.h>
#endif

int p5_cmc623_encode_write(p5_cmc623_u8 reg, p5_cmc623_u16 value,
                           p5_cmc623_u8 out[P5_CMC623_WRITE_LEN])
{
    if (!out)
        return -EINVAL;

    out[0] = reg;
    out[1] = (p5_cmc623_u8)(value >> 8);
    out[2] = (p5_cmc623_u8)(value & 0xff);

    return 0;
}

int p5_cmc623_decode_read(const p5_cmc623_u8 in[P5_CMC623_READ_LEN],
                          p5_cmc623_u16 *value)
{
    if (!in || !value)
        return -EINVAL;

    *value = ((p5_cmc623_u16)in[0] << 8) | in[1];

    return 0;
}
