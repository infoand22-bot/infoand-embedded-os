# P5 CMC623 protocol layer — K5

## Scope

This directory isolates the register wire format confirmed in the legacy P5
kernel. It is a protocol primitive, not a complete CMC623 driver.

- I2C address: 7-bit `0x38`.
- Bus: legacy GPIO-I2C controller identified as bus 10 (SDA PZ3, SCL PC6).
- Write: exactly three bytes: register, value high byte, value low byte.
- Read: legacy source performs a one-byte register-select transfer, followed
  by a separate two-byte read transfer; returned value is big-endian.

## Files

- `p5_cmc623_protocol.[ch]`: pure encode/decode helpers; no hardware access.
- `tests/test_p5_cmc623_protocol.c`: host tests for framing, endianess,
  boundary values and invalid arguments.

## Safety boundary

No GPIO, regulator, reset, I2C transfer, display enable, backlight enable or
register write occurs in this layer. Do not wire it to a live device until the
panel variant, board revision, power rails, reset polarity and full init
sequence have been independently confirmed.

## Important transport detail

The historical read path uses two separate `i2c_transfer()` calls, not a
single combined repeated-start transfer. A future regmap bus adapter must
preserve and test this behavior rather than assuming generic regmap-I2C read
semantics. Writes must preserve the exact three-byte big-endian format.

## Linux I2C transport draft

- `p5_cmc623_i2c.c` binds `samsung,p5-cmc623` and checks raw-I2C adapter support.
- Probe only allocates state and initializes a mutex. It performs no I2C access, GPIO changes, regulator operations, reset, panel enable or backlight enable.
- `p5_cmc623_write16()` sends the exact three-byte frame.
- `p5_cmc623_read16()` performs two separate I2C transfers, preserving the legacy stop-separated register-select/read sequence.
- Both helpers serialize access and reject short transfers.
- The API takes the bound CMC623 I2C device. It is not yet called by a panel/backlight consumer.

This is a transport driver only. It does not identify the chip variant, initialize its image-processing tables, sequence power, or provide a functional backlight.

The legacy P5 panel path selects timings/profile based on CMC623 variant and
board revision. `MLCD_ON` and `BL_RESET` GPIO assignments vary by revision,
and the legacy backlight depends on the board callback
`set_backlight_pwm(level)`. Those dependencies are not ported. The Tegra DC
node therefore remains disabled; a successful I2C probe is not evidence that
the LCD can be powered safely.

The dedicated Linux 6.12.121 ARM32 compile and Device Tree binding workflow
previously passed, validating the transport objects only. The full P5 kernel
integration build is tracked separately. No physical P5 hardware test has
been performed.
