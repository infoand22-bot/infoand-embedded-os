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

## Current implementation (0.2)

- Native LVGL application, 1280×800, InfoAND palette.
- DM Sans (interface) and Space Grotesk (titles) with Latin-1 glyphs, so Portuguese accents render. Licenses are in `src/fonts/`.
- Sidebar, clickable home shortcuts, back button with history, date and time.
- Arquivos: read-only folder browser (first 100 entries); symlinks are not followed.
- Rede: interfaces, link state and IPv4 address reported by the kernel.
- Configurações: kernel, memory, storage, uptime and battery, only when the kernel reports them.
- Browser and Andy are integration placeholders, not connected services.

| Variable | Default | Purpose |
| --- | --- | --- |
| `INFOAND_FILES_ROOT` | `$HOME`, else `/root` | Top folder shown in Arquivos |
| `INFOAND_SYSFS` | `/sys` | sysfs location |
| `INFOAND_PROCFS` | `/proc` | procfs location |

## Tests

```sh
cmake -S shell -B build -DINFOAND_TESTS=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
sh tests/test-p5-shell-init.sh
```

`test-ui` renders off screen; `./build/test-ui <folder>` also saves raw RGB565 frames.

## Known gaps

- No P5 DTS or working kernel integration.
- No verified framebuffer or touchscreen on the tablet.
- No Wi-Fi setup, audio, brightness, suspend, persistent settings or browser engine.
- No file opening, copying or deleting.
- The clock shows system time; the image has no time zone data or network time sync.
- This simulator is not an installable tablet image.

## P5 rootfs candidate and hardware bring-up

The Buildroot product rootfs now has a guarded init integration for the native LVGL shell. The shell starts only when the configured framebuffer node is present; otherwise the normal console boot path remains available. Its init script has a host-side regression test at `tests/test-p5-shell-init.sh`.

The rootfs is still only a candidate and is not a bootable tablet image. Kernel, P5 DTB, CMC623 panel, and bootloader integration remain separate gates. See [CMC623 P5 power sequence](../docs/k3-cmc623-power-sequence-p5.md) before changing display or power code.
