/* SPDX-License-Identifier: GPL-2.0-only */
#ifndef INFOAND_P5_CMC623_PROTOCOL_H
#define INFOAND_P5_CMC623_PROTOCOL_H

#ifdef __KERNEL__
#include <linux/types.h>
typedef u8 p5_cmc623_u8;
typedef u16 p5_cmc623_u16;
#else
#include <stdint.h>
typedef uint8_t p5_cmc623_u8;
typedef uint16_t p5_cmc623_u16;
#endif

#define P5_CMC623_WRITE_LEN 3
#define P5_CMC623_READ_LEN 2

/*
 * Encode the legacy CMC623 write transaction:
 * [8-bit register][value high byte][value low byte].
 * Returns 0 or -EINVAL. No bus access is performed.
 */
int p5_cmc623_encode_write(p5_cmc623_u8 reg, p5_cmc623_u16 value,
                           p5_cmc623_u8 out[P5_CMC623_WRITE_LEN]);

/*
 * Decode the two-byte big-endian value returned by the legacy read path.
 * Returns 0 or -EINVAL. No bus access is performed.
 */
int p5_cmc623_decode_read(const p5_cmc623_u8 in[P5_CMC623_READ_LEN],
                          p5_cmc623_u16 *value);

#endif
