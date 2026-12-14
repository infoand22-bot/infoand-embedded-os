# P5 boot image and system partition contract

This document records the device-specific boot packaging facts recovered from the
legacy Samsung/LineageOS P5 configuration. It is a build contract, not a claim that
a boot image has been validated on physical hardware.

## Device identity

- Target: Samsung Galaxy Tab 8.9 GT-P7300, codename `p5`.
- Legacy kernel source: `figue/android_kernel_samsung_p5_decatf`, commit
  `7f68c1e8eaa1b9d6d4aa7aaf48fc10a07d564ce5`, Linux 3.1.10.
- Board configuration reference: `LineageOS/android_device_samsung_p5`, branch
  `ics`, plus `LineageOS/android_device_samsung_p5-common`, branch `ics`.

## Confirmed Android boot-image parameters

From `device/samsung/p5-common/BoardConfigCommon.mk`:

- `BOARD_KERNEL_BASE := 0x10000000`
- `BOARD_PAGE_SIZE := 2048`
- ARMv7-A / Cortex-A9 / VFPv3-D16 / SMP.

The legacy BoardConfig does not declare custom kernel, ramdisk, second-stage, or tags
offsets. Standard mkbootimg defaults are therefore only candidates; they must be
compared with an extracted original P7300 boot image before producing a flashable
boot partition image.

## Confirmed partition mapping

From `device/samsung/p5/recovery.fstab`:

- `/recovery`: `/dev/block/mmcblk0p2`
- `/boot`: `/dev/block/mmcblk0p3`
- `/system`: `/dev/block/mmcblk0p4`
- `/cache`: `/dev/block/mmcblk0p5`
- `/data`: `/dev/block/mmcblk0p8`

From `p5-common/BoardConfigCommon.mk`:

- `BOARD_SYSTEMIMAGE_PARTITION_SIZE := 699744256` bytes.

The Buildroot ext4 system image is capped below this known system partition size.
The actual boot partition capacity must be read from the target before writing any
boot image; this repository must not assume a size for `mmcblk0p3`.

## Preserved-kernel boot contract

The product path retains the Samsung P5 Linux 3.1.10 board kernel, including its
built-in Tegra, Melfas, TPS6586x, framebuffer/CMC623, MMC and ext4 support. It does
not substitute an upstream generic Tegra DTB for the P5 board file.

Candidate kernel command line for a Buildroot ext4 root filesystem:

```
console=ttyS0,115200n8 earlyprintk mem=448M@0M root=/dev/mmcblk0p4 rootfstype=ext4 rootwait init=/sbin/init
```

This command line is a packaging candidate and still requires a serial-console boot
test. The legacy defconfig's debug `init=/bin/ash` is not appropriate for the final
system startup.

## Release gates

A flashable P5 package must not be published until all of these pass:

1. Exact P5 legacy kernel compiles with its original board drivers enabled.
2. Buildroot produces a valid ARM32 ext4 system image within 699744256 bytes.
3. The original boot image is unpacked to confirm header version, offsets, page size,
   command line and any Samsung-specific trailer/signature.
4. A new boot image is built and verified against those extracted parameters.
5. The package checks the target model and both partition capacities before writing.
6. Recovery installation and first boot are validated on a spare/ recoverable device.

No bootloader, recovery, or tablet partition is modified by the build workflows.
