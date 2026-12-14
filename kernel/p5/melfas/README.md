# P5 Melfas driver — first integration draft

## Files

- `p5_melfas_parser.[ch]`: pure five-byte report decoder and host tests.
- `p5_melfas_i2c.c`: Linux I2C/input driver; event reads only.
- `Kconfig.fragment` / `Makefile.fragment`: integration entries for
  `drivers/input/touchscreen/`.
- `samsung,p5-melfas.yaml`: provisional DT binding.

## Protocol and coordinate contract

The legacy P5 parser accepts the board limits in legacy axis naming
(`max_x=799`, `max_y=1279`) and returns display-oriented coordinates:
X=0..1279 and Y=0..799 for the landscape 1280x800 UI. The driver therefore
sets ABS_MT_POSITION_X to 1279 and ABS_MT_POSITION_Y to 799.

## Deliberate limitations

- No firmware update, controller configuration writes, reset, GPIO bit-banging,
  automatic power-cycle or suspend/resume behavior.
- No touchscreen power-enable GPIO is driven yet. The old board code indicates
  PJ2/GPIO 74 active-high, but the final DT pinmux, polarity, regulator rail and
  board revision still need confirmation.
- The binding is provisional. Its interrupt specifier and GPIO controller
  phandle must be taken from the final Tegra20 P5 DTS; the numeric legacy GPIO
  offset must not be copied blindly as a DT interrupt specifier.
- The driver is not yet enabled in a P5 DTS and has not been tested on hardware.

## Integration

Copy the two C files into the kernel's
`drivers/input/touchscreen/`, append the Kconfig and Makefile fragments to
the corresponding upstream files, and enable `CONFIG_TOUCHSCREEN_P5_MELFAS`.
The CI job in this repository performs this integration against the pinned
Linux source before compiling.
