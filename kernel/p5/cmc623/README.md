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
