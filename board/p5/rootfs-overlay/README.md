# P5 product rootfs overlay

This overlay adds first-session integration for the native InfoAND shell.

- `/etc/init.d/S99infoand-shell` starts the LVGL shell after `/dev/fb0` appears.
- It waits up to 45 seconds and preserves console boot if framebuffer is absent.
- Runtime output is written to `/var/log/infoand-shell.log`.

This does not prove P5 framebuffer/panel operation and does not provide a kernel,
DTB, bootloader, touchscreen driver or bootable image. Do not flash it.
