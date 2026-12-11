# Hardware map from the legacy P7300 kernel

Source audited: `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`.
This is a legacy Linux 3.x Android kernel tree. Its board files are valuable hardware evidence, not a ready-to-boot modern kernel.

## Confirmed in source code

### Internal LCD / display path

File: `arch/arm/mach-tegra/board-p5-panel.c`

- Internal panel is described as a Samsung PLS LCD.
- Internal output is `TEGRA_DC_OUT_RGB`, not the DSI output.
- Panel timing alternatives are 74.666667 MHz and 76 MHz pixel clock.
- Timing active area is 800 × 1280 in the legacy driver; the board framebuffer marker is 1280 × 800. Treat this as panel/native scan orientation plus framebuffer rotation, not a contradiction to the tablet's user-visible 1280 × 800 orientation.
- 24-bit output, MSB alignment, red/blue order, ordered dithering.
- Panel power / backlight handling and CMC623 backlight device are board-specific.
- Tegra display controller and host1x are registered by the board code.

Implication: do not model the P7300 internal LCD as a generic Tegra DSI panel. The legacy source describes an RGB parallel output path and exact timing/power details that need translation to the current DRM bridge/panel framework.

### Touchscreen

File: `arch/arm/mach-tegra/board-p5.c`

- Driver/device name: `melfas-ts`.
- I2C address: `0x48`, bus 0.
- IRQ is connected to `GPIO_TOUCH_INT`.
- Power enable uses `GPIO_TOUCH_EN`.
- Reported coordinate maxima: X=799, Y=1279.
- The board source also has a hardware touch-ID GPIO for revision variants.
- Legacy config enables `CONFIG_TOUCHSCREEN_MELFAS` conditionally.

Implication: the P7300 touch controller is identified in this kernel source as Melfas, not Atmel MXT. Do not select an Atmel touchscreen driver based only on the old header include; the registered I2C device is Melfas.

### Power management

File: `arch/arm/mach-tegra/board-p5-power.c`

- Board uses TPS6586x PMIC at I2C address `0x74`.
- Multiple PMIC regulator rails are named and associated with board consumers.
- Display, touch, MMC, camera, audio and other devices depend on correct rails and sequencing.
- Suspend/resume callbacks are board-specific.

Implication: power rails and sequencing are a major part of device-tree porting. A display driver that probes without the correct regulator/GPIO sequence may still leave the panel dark or risk unstable operation.

### Kernel configuration evidence

File: `arch/arm/configs/tegra_android_defconfig`

Relevant legacy options include:
- `CONFIG_ARCH_TEGRA`, `CONFIG_TEGRA_GRHOST`, `CONFIG_TEGRA_DC`, `CONFIG_TEGRA_DSI`
- `CONFIG_FB_TEGRA` (verify exact symbol in this tree before porting)
- `CONFIG_TOUCHSCREEN_MELFAS` (board source conditionally uses it)
- `CONFIG_BCMDHD`, cfg80211 and Broadcom Wi-Fi support
- `CONFIG_MFD_TPS6586X` and regulator support
- Tegra I2C, SDHCI, USB, audio and sensor options

The presence of `CONFIG_TEGRA_DSI` in a generic Android defconfig does not mean the P7300 internal panel uses DSI; the p5 board panel source explicitly configures its internal display output as RGB.

## Porting decision for InfoAND Embedded OS

Initial bring-up should be staged:

1. **Boot and serial/console evidence:** prove boot chain and kernel entry without overwriting Android.
2. **Storage and root filesystem:** identify the exact MMC/eMMC layout and read-only access requirements.
3. **Display:** port the P7300-specific RGB timing, panel enable sequence, CMC623/backlight and regulator dependencies into the modern DRM/bridge/panel model. Do not assume the generic Tegra20 DTS is enough.
4. **Touch:** identify or port Melfas support and reproduce the board's I2C, interrupt, enable and touch-ID wiring.
5. **Wi-Fi:** verify the actual Broadcom chip and firmware/module compatibility; do not transplant Android kernel modules into a different kernel.
6. **Power / battery / suspend:** port PMIC regulators and validate before enabling suspend.

For the first visual prototype, use a simple framebuffer/DRM console and a lightweight 2D UI. Defer 3D acceleration, camera, modem, GPS and hardware video decoding.

## References

- Legacy kernel source: https://github.com/figue/android_kernel_samsung_p5_decatf/tree/aosp-lollipop-stable
- Panel board file: https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-panel.c
- Touch / board file: https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5.c
- PMIC / power file: https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-power.c
- Legacy config: https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/configs/tegra_android_defconfig
- Mainline Tegra DRM documentation: https://docs.kernel.org/gpu/tegra.html

## Safety status

This document records source inspection only. No image was built, no kernel was flashed, and no tablet partition or setting was changed.
