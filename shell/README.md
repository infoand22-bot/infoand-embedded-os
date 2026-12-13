# InfoAND native shell

First executable shell implementation for the InfoAND Embedded OS product.

## Release 0.1-unstable preparation

The first distributable milestone is an ARMv7 Buildroot rootfs candidate plus a separately built P5 kernel/DTB candidate. These artifacts must remain explicitly marked non-installable until the P5 DTS, CMC623 panel sequence, boot image layout and reversible boot path are validated. The release must never package a generic Tegra20 DTB as a P5 DTB.

## Desktop simulator

Requirements: CMake 3.16+, C11 compiler, SDL2 development package, Git.

```sh
cmake -S shell -B build -DINFOAND_DESKTOP=ON -DINFOAND_FBDEV=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
./build/infoand-shell
```

The build fetches LVGL **v9.2.2** from its upstream tag. The UI is rendered by LVGL's software renderer; SDL2 is only the desktop display/input adapter.

## Linux framebuffer target

The source contains an LVGL Linux framebuffer display adapter behind `INFOAND_FBDEV`. It is not yet a P5-ready target: the target toolchain, Buildroot package integration, evdev touchscreen adapter, panel initialization, and hardware validation remain open.

A future target build must use a cross toolchain and explicitly select:

```sh
cmake -S shell -B build-p5 -DINFOAND_DESKTOP=OFF -DINFOAND_FBDEV=ON
```

Do not run this configuration on the P7300 until its framebuffer device and panel sequence have been validated.

## Current implementation

- Native LVGL application, not an HTML wrapper.
- 1280×800 desktop simulator window.
- InfoAND navy/cyan/lime visual language.
- Touch-sized navigation for Painel, Browser, Andy, Arquivos, Rede and Configurações.
- Explicit pending states; no fake hardware status or simulated disk/network operations.
- Browser and Andy are integration placeholders, not yet connected services.

## Known gaps

- No P5 DTS or working kernel integration.
- No verified framebuffer or touchscreen on the tablet; evdev code is implemented but not hardware-validated.
- No persistent settings, file manager, Wi-Fi manager, audio, power management or browser engine integration.
- No Buildroot product image.
- This simulator is not an installable tablet image.


## P5 rootfs candidate and hardware bring-up

The Buildroot product rootfs now has a guarded init integration for the native LVGL shell. The shell starts only when the configured framebuffer node is present; otherwise the normal console boot path remains available. Its init script has a host-side regression test at `tests/test-p5-shell-init.sh`.

The rootfs is still only a candidate and is not a bootable tablet image. Kernel, P5 DTB, CMC623 panel, and bootloader integration remain separate gates. See [CMC623 P5 power sequence](../docs/k3-cmc623-power-sequence-p5.md) before changing display or power code.
