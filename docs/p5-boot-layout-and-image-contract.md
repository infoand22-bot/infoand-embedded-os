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

## Current upstream kernel candidate

The active implementation path is Linux 6.12.121 ARM32/Tegra20 with P5-specific
Melfas and CMC623 modules plus the draft `tegra20-p5-infoand.dtb`. The kernel
workflow produces:

- `zImage`: compressed ARM kernel.
- `tegra20-p5-infoand.dtb`: P5 device tree draft.
- `zImage-p5-appended`: zImage padded to a 4-byte boundary followed by the DTB,
  requiring `CONFIG_ARM_APPENDED_DTB=y`.

The appended-DTB format is a candidate for the legacy Android boot-image v0
container. It has not been compared with an extracted stock P7300 boot image or
tested with the tablet bootloader. Do not assume header v0, offsets, or appended
DTB behavior are accepted until that comparison is complete.

## Root filesystem and eMMC

Legacy P5 board code maps internal eMMC to Tegra SDMMC4/SDHCI id 3, 8-bit,
non-removable, powered by TPS6586x LDO5 (`vcore_mmc`, 3.3 V). The current DTS
records the controller, supply and pinmux but keeps PMIC and eMMC nodes disabled.
The PMIC's legacy SM0/SM1 PWM_ONLY and slew configuration is not yet represented
in the upstream regulator path.

Therefore `root=/dev/mmcblk0p4` remains a historical candidate, not a verified
root device. The modern kernel's MMC enumeration and the actual partition table
must be confirmed on the target before setting the final command line.
The ROM packager has no default root path: it requires `INFOAND_P5_ROOT_DEVICE`
with the verified `/dev/mmcblkXpY` node or `PARTUUID=...` selector. It writes that
explicit value into the boot command line and validates it in the boot header.

## Release gates

A flashable P5 package must not be published until all of these pass:

1. P5 DTB, PMIC regulator behavior, eMMC SDMMC4 and display/panel sequencing are
   validated against the actual GT-P7300 board revision.
2. Buildroot produces a valid ARM32 ext4 system image within 699744256 bytes.
3. The original boot image is extracted to confirm header version, offsets, page
   size, command line and any Samsung-specific trailer/signature.
4. The appended-DTB kernel format and generated boot image are verified against
   those extracted parameters.
5. The target model and actual boot/system partition capacities are checked before
   writing.
6. Recovery installation and first boot are validated on a spare/recoverable device.

No bootloader, recovery, or tablet partition is modified by the build workflows.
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
