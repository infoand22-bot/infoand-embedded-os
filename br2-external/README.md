# InfoAND Buildroot external tree

This tree adds the InfoAND native shell and its pinned LVGL dependency to Buildroot.

## Build

From the repository root, with Buildroot 2025.02.20 checked out:

```sh
make -C /path/to/buildroot BR2_EXTERNAL="$PWD/br2-external" p5_shell_candidate_defconfig
make -C /path/to/buildroot BR2_EXTERNAL="$PWD/br2-external" olddefconfig
make -C /path/to/buildroot BR2_EXTERNAL="$PWD/br2-external" -j2
```

## Scope and limitations

- ARMv7-A / Cortex-A9 / EABI soft-float remains provisional.
- LVGL 9.2.2 is pinned to commit `7f07a129e8d77f4984fff8e623fd5be18ff42e74`.
- The shell is built for Linux framebuffer; no SDL or GPU acceleration is enabled.
- Touchscreen input uses LVGL evdev and scans `/dev/input/event0`–`event31` for ABS_X/ABS_Y + BTN_TOUCH; `INFOAND_TOUCH_DEVICE` can override the detected node. P5 kernel input events and calibration still require hardware validation.
- No P5-specific kernel, device tree, bootloader, CMC623/panel sequence, Wi-Fi firmware/NVRAM, audio or power management is included.
- The resulting rootfs TAR is a cross-build validation artifact, not a bootable tablet image. Do not flash it.
