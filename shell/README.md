# InfoAND native shell

First executable shell implementation for the InfoAND Embedded OS product.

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
- Vertical touch scrolling for content pages that exceed the 800-pixel display height.
- Dashboard telemetry reads Linux memory, root filesystem capacity, uptime, battery-capacity and network-interface sysfs/procfs data; refreshes every 5 seconds.
- Network page displays the detected interface link state; it does not claim Wi-Fi authentication or internet reachability.
- Header clock uses UTC until the target image configures a device timezone.
- Framebuffer event loop sleeps between 1 and 20 ms to avoid a zero-delay CPU busy loop.
- Explicit pending states; no fake hardware status or simulated disk/network operations.
- Browser and Andy are integration placeholders, not yet connected services.
- The first-boot `S98infoand-diagnostics` service writes a read-only hardware inventory to volatile `/run/infoand-hardware-report.txt`.
- After a test boot, inspect it with `cat /run/infoand-hardware-report.txt`; the report disappears on reboot.

## Known gaps

- No P5 DTS or working kernel integration.
- No verified framebuffer or touchscreen on the tablet; evdev code is implemented but not hardware-validated.
- No persistent settings, file manager, Wi-Fi manager, audio, power management or browser engine integration.
- No Buildroot product image.
- This simulator is not an installable tablet image.
