/* SPDX-License-Identifier: GPL-2.0-only */
#ifndef INFOAND_P5_CMC623_I2C_H
#define INFOAND_P5_CMC623_I2C_H

#include <linux/device.h>
#include <linux/types.h>

/*
 * The device argument must be the bound CMC623 I2C device itself.
 * These helpers perform I2C only; they do not power, reset, initialize,
 * enable the display, or enable the backlight.
 */
int p5_cmc623_write16(struct device *dev, u8 reg, u16 value);
int p5_cmc623_read16(struct device *dev, u8 reg, u16 *value);

#endif
