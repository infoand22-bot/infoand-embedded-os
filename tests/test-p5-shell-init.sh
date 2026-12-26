#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
INIT="$ROOT/board/p5/rootfs-overlay/etc/init.d/S99infoand-shell"
DIAG="$ROOT/board/p5/rootfs-overlay/etc/init.d/S98infoand-diagnostics"
UI="$ROOT/shell/src/ui.c"
MAIN="$ROOT/shell/src/main.c"
BUILD="$ROOT/scripts/buildroot-p5-shell.sh"
MODULE_INSTALLER="$ROOT/scripts/p5-install-kernel-modules.sh"
PACKAGE="$ROOT/scripts/package-p5-rom-candidate.sh"
INSTALLER="$ROOT/scripts/install-p5-rom-from-recovery.sh"
DEFCONFIG="$ROOT/configs/p5_shell_candidate_defconfig"
LVGL_PATCH="$ROOT/br2-external/package/infoand-lvgl/0001-cmake-build-C-and-ASM-only.patch"
KERNEL_WORKFLOW="$ROOT/.github/workflows/p5-kernel-integration.yml"
ROOTFS_WORKFLOW="$ROOT/.github/workflows/p5-shell-rootfs.yml"
DTS="$ROOT/board/p5/tegra20-p5-infoand.dts"
MELFAS="$ROOT/kernel/p5/melfas/p5_melfas_i2c.c"
MELFAS_BINDING="$ROOT/kernel/p5/melfas/samsung,p5-melfas.yaml"
MELFAS_PARSER="$ROOT/kernel/p5/melfas/p5_melfas_parser.c"

# Read-only diagnostics and shell startup.
test -f "$DIAG"
sh -n "$DIAG"
grep -Fq "Report is volatile" "$DIAG"
grep -Fq "/run/infoand-hardware-report.txt" "$DIAG"
! grep -Eq '(^|[[:space:]])(dd|mkfs|mount|umount|mkswap|flash_erase)([[:space:]]|$)' "$DIAG"

test -f "$INIT"
sh -n "$INIT"
grep -Fq 'test ! -c /dev/fb0' "$INIT" || grep -Fq '[ ! -c /dev/fb0 ]' "$INIT"
grep -Fq '/usr/bin/infoand-shell' "$INIT"
grep -Fq 'start-stop-daemon' "$INIT"
grep -Fq 'INFOAND_FBDEV_DEVICE=/dev/fb0' "$INIT"
grep -Fq 'rm -f /run/infoand-shell.pid' "$INIT"

# Native UI telemetry and bounded refresh.
test -f "$UI"
grep -Fq 'refresh_system_status' "$UI"
grep -Fq '"/proc/meminfo"' "$UI"
grep -Fq '"/proc/uptime"' "$UI"
grep -Fq 'statvfs("/", &fs)' "$UI"
grep -Fq 'Armazenamento: %s' "$UI"
grep -Fq '"/sys/class/power_supply/battery/capacity"' "$UI"
grep -Fq 'lv_timer_create(refresh_system_status, 5000, NULL)' "$UI"
grep -Fq 'system_status_label = NULL;' "$UI"
grep -Fq '/sys/class/net' "$UI"
grep -Fq 'network_state()' "$UI"
grep -Fq 'network_status_label = NULL;' "$UI"
grep -Fq 'if(system_status_label != NULL) lv_label_set_text(system_status_label, status);' "$UI"
grep -Fq 'gmtime(&now)' "$UI"
grep -Fq 'update_clock, 1000, NULL' "$UI"
grep -Fq 'lv_obj_set_scroll_dir(content, LV_DIR_VER)' "$UI"
grep -Fq 'lv_obj_set_scrollbar_mode(content, LV_SCROLLBAR_MODE_AUTO)' "$UI"
grep -Fq 'if(wait_ms < 1) wait_ms = 1;' "$MAIN"
grep -Fq 'if(wait_ms > 20) wait_ms = 20;' "$MAIN"

# Buildroot C-only toolchain and verified source prefetches.
test -f "$BUILD"
bash -n "$BUILD"
grep -Fq 'DL_DIR="${BR2_DL_DIR:-$BUILDROOT_DIR/dl}"' "$BUILD"
grep -Fq 'BR2_DL_DIR="$DL_DIR"' "$BUILD"
test "$(grep -Fc 'BR2_DL_DIR="$DL_DIR"' "$BUILD")" -eq 3
! grep -Fq 'BR2_DL_DIR="$BUILDROOT_DIR/dl"' "$BUILD"
grep -Fq 'C++ runtime não deve ser construído' "$BUILD"
grep -Fq 'ZLIB_SHA256="4f11c512053d7bab8d9e9b89bde3575add3e4c50a383b42ef6cb837035fc5a7c"' "$BUILD"
grep -Fq 'https://github.com/madler/zlib/releases/download/v1.4/zlib-1.4.tar.xz' "$BUILD"
grep -Fq 'ZLIB_CACHE="$DL_DIR/libzlib/' "$BUILD"
grep -Fq 'ZLIB_ALT_CACHE="$DL_DIR/zlib/' "$BUILD"
grep -Fq 'GCC_CACHE="$DL_DIR/gcc/' "$BUILD"
grep -Fq 'sha256sum -c' "$BUILD"

test -f "$LVGL_PATCH"
grep -Fq 'project(lvgl LANGUAGES C ASM' "$LVGL_PATCH"
grep -Fq 'C/ASM only; no target C++ runtime is needed' "$DEFCONFIG"
! grep -Fq 'BR2_TOOLCHAIN_BUILDROOT_CXX=y' "$DEFCONFIG"
grep -Fq '# BR2_TOOLCHAIN_BUILDROOT_CXX is not set' "$DEFCONFIG"

# ROM packager syntax and embedded Python syntax.
test -f "$PACKAGE"
bash -n "$PACKAGE"
python3 - "$PACKAGE" <<'PY'
from pathlib import Path
import re
import sys
source = Path(sys.argv[1]).read_text(encoding="utf-8")
blocks = re.findall(r"^python3 - [^\n]*<<'PY'\n(.*?)^PY$", source, re.M | re.S)
assert len(blocks) == 3, f"expected 3 embedded Python blocks, found {len(blocks)}"
for block in blocks:
    compile(block, "<package-p5-rom-candidate>", "exec")
PY

# Kernel workflow embedded Python syntax.
python3 - "$KERNEL_WORKFLOW" <<'PY'
from pathlib import Path
import re
import sys
import textwrap
source = Path(sys.argv[1]).read_text(encoding="utf-8")
blocks = re.findall(r"^[ ]+python3 - <<'PY'\n(.*?)^[ ]+PY$", source, re.M | re.S)
assert len(blocks) == 2, f"expected 2 kernel workflow Python blocks, found {len(blocks)}"
for block in blocks:
    compile(textwrap.dedent(block), "<p5-kernel-workflow>", "exec")
PY

grep -Fq 'Linux 6.12.121' "$PACKAGE"
grep -Fq 'e2fsck -fn "$SYSTEM_IMAGE"' "$PACKAGE"
grep -Fq '/etc/init.d/S98infoand-diagnostics' "$PACKAGE"
grep -Fq 'kernel.config P5 é obrigatório' "$PACKAGE"
grep -Fq 'KERNEL_RELEASE_FILE="${11:-}"' "$PACKAGE"
grep -Fq 'kernel-release.txt com a versão exata 6.12.121' "$PACKAGE"
grep -Fq 'CONFIG_ARCH_TEGRA=y' "$PACKAGE"
grep -Fq 'CONFIG_DRM_TEGRA=y' "$PACKAGE"
grep -Fq 'CONFIG_ARM_APPENDED_DTB=y' "$PACKAGE"
grep -Fq 'DTB="${3:?Informe tegra20-p5-infoand.dtb}"' "$PACKAGE"
grep -Fq 'PMIC node is disabled' "$PACKAGE"
grep -Fq 'Tegra display controller node is disabled' "$PACKAGE"
grep -Fq 'CMC623 node is disabled' "$PACKAGE"
grep -Fq 'pmic_header = pmic.split("regulators", 1)[0]' "$PACKAGE"
grep -Fq 'eMMC SDMMC4 node is disabled' "$PACKAGE"
grep -Fq 'LDO5 must be fixed at 3.3 V' "$PACKAGE"
grep -Fq 'p5-vcore-mmc' "$PACKAGE"
grep -Fq -- '--kernel "$KERNEL_IMAGE"' "$PACKAGE"
grep -Fq 'zImage-p5-appended' "$PACKAGE"
grep -Fq 'INFOAND_P5_ROOT_DEVICE' "$PACKAGE"
grep -Fq 'root=$ROOT_DEVICE' "$PACKAGE"
! grep -Fq 'root=/dev/mmcblk0p4' "$PACKAGE"
grep -Fq 'INSTALLATION-STATUS: NOT YET CLEARED FOR FLASHING' "$PACKAGE"
! grep -Fq 'INSTALLATION-STATUS: CLEARED FOR FLASHING' "$PACKAGE"

# Recovery installer requires verified target partitions, verified backups and two gates.
test -f "$INSTALLER"
sh -n "$INSTALLER"
grep -Fq 'INSTALLATION-STATUS: CLEARED FOR FLASHING' "$INSTALLER"
grep -Fq 'INSTALL-INFOAND-P5' "$INSTALLER"
grep -Fq 'INFOAND_P5_BOOT_PART' "$INSTALLER"
grep -Fq 'INFOAND_P5_SYSTEM_PART' "$INSTALLER"
grep -Fq 'sha256sum -c SHA256SUMS' "$INSTALLER"
! grep -Fq 'BOOT_PART="/dev/block/mmcblk0p3"' "$INSTALLER"
! grep -Fq 'SYSTEM_PART="/dev/block/mmcblk0p4"' "$INSTALLER"
MARKER_LINE="$(grep -nF 'INSTALLATION-STATUS: CLEARED FOR FLASHING' "$INSTALLER" | cut -d: -f1)"
CONFIRM_LINE="$(grep -nF '[ "$CONFIRM" = "INSTALL-INFOAND-P5" ]' "$INSTALLER" | cut -d: -f1)"
WRITE_LINE="$(grep -nF 'dd if="$BOOT_IMG" of="$BOOT_PART"' "$INSTALLER" | cut -d: -f1)"
[ "$MARKER_LINE" -lt "$WRITE_LINE" ]
[ "$CONFIRM_LINE" -lt "$WRITE_LINE" ]

# Kernel and rootfs artifact contracts.
grep -Fq 'CONFIG_ARM_APPENDED_DTB' "$KERNEL_WORKFLOW"
grep -Fq 'make -j4 ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- zImage modules' "$KERNEL_WORKFLOW"
! grep -Fq 'zImage modules dtbs' "$KERNEL_WORKFLOW"
grep -Fq 'zImage-p5-appended' "$ROOTFS_WORKFLOW"
grep -Fq 'kernel-release.txt' "$KERNEL_WORKFLOW"
grep -Fq 'scripts/config --disable CONFIG_LOCALVERSION_AUTO' "$KERNEL_WORKFLOW"
grep -Fq 'kernelrelease > ../out/kernel-release.txt' "$KERNEL_WORKFLOW"

grep -Fq 'kernel-release.txt' "$ROOTFS_WORKFLOW"
grep -Fq 'kernel-release.txt' "$BUILD"
grep -Fq 'kernel-release.txt' "$MODULE_INSTALLER"
grep -Fq 'KERNEL_RELEASE="$(cat "$KERNEL_RELEASE_FILE")"' "$MODULE_INSTALLER"
grep -Fq 'test -s "$RUNNER_TEMP/p5-kernel-artifact/zImage-p5-appended"' "$ROOTFS_WORKFLOW"
grep -Fq 'cp .config ../out/kernel.config' "$KERNEL_WORKFLOW"
grep -Fq 'samsung,gt-p7300' "$KERNEL_WORKFLOW"
grep -Fq 'scripts/config --enable CONFIG_MMC_SDHCI_TEGRA' "$KERNEL_WORKFLOW"
grep -Fq 'scripts/config --enable CONFIG_MMC_SDHCI_PLTFM' "$KERNEL_WORKFLOW"
grep -Fq 'scripts/config --enable CONFIG_DRM_TEGRA' "$KERNEL_WORKFLOW"
grep -Fq 'scripts/config --enable CONFIG_DRM_FBDEV_EMULATION' "$KERNEL_WORKFLOW"
grep -Fq 'CONFIG_INFOAND_P5_CMC623=m' "$KERNEL_WORKFLOW"
grep -Fq 'CONFIG_TOUCHSCREEN_P5_MELFAS=m' "$KERNEL_WORKFLOW"
grep -Fq 'samsung,p5-melfas.yaml' "$KERNEL_WORKFLOW"
grep -Fq '0x40000000' "$KERNEL_WORKFLOW"
grep -Fq 'legacy SDIO4 pinmux state missing' "$KERNEL_WORKFLOW"
grep -Fq 'eMMC must remain disabled pending PMIC validation' "$KERNEL_WORKFLOW"
grep -Fq 'tegra20-p5-infoand.compiled.dts' "$ROOTFS_WORKFLOW"
grep -Fq 'kernel.config' "$ROOTFS_WORKFLOW"
grep -Fq 'test -s "$RUNNER_TEMP/p5-kernel-artifact/kernel.config"' "$ROOTFS_WORKFLOW"
grep -Fq 'CONFIG_DRM_TEGRA=y' "$ROOTFS_WORKFLOW"
grep -Fq 'CONFIG_TOUCHSCREEN_P5_MELFAS=m' "$ROOTFS_WORKFLOW"

# P5 board mapping and driver power control.
grep -Fq 'pinctrl-0' "$DTS"
grep -Fq '&{/mmc@c8000600}' "$DTS"
grep -Fq 'bus-width = <8>;' "$DTS"
grep -Fq 'nvidia,pins = "atb", "gma", "gme";' "$DTS"
grep -Fq 'nvidia,function = "sdio4";' "$DTS"
grep -Fq 'nvidia,pull = <TEGRA_PIN_PULL_UP>;' "$DTS"
grep -Fq 'pinctrl-0 = <&p5_sdmmc4_default>;' "$DTS"
grep -Fq 'pinctrl-0 = <&p5_i2c1_default>;' "$DTS"
grep -Fq 'pinctrl-0 = <&p5_dvc_i2c_default>;' "$DTS"
grep -Fq 'nvidia,function = "i2c1";' "$DTS"
grep -Fq 'nvidia,function = "i2cp";' "$DTS"
grep -Fq 'vmmc-supply = <&ldo5_reg>;' "$DTS"
grep -Fq 'enable-gpios = <&gpio TEGRA_GPIO(J, 2) GPIO_ACTIVE_HIGH>;' "$DTS"
grep -Fq 'status = "disabled";' "$DTS"
grep -Fq 'pmic: pmic@74' "$DTS"
grep -Fq 'reg = <0x74>;' "$DTS"
grep -Fq 'GIC_SPI 86 IRQ_TYPE_LEVEL_LOW' "$DTS"
! grep -Fq 'pmic@34' "$DTS"

grep -Fq 'devm_gpiod_get(dev, "enable", GPIOD_OUT_HIGH)' "$MELFAS"
grep -Fq '#include <linux/input/touchscreen.h>' "$MELFAS"
grep -Fq 'touchscreen_parse_properties(input, true, &ts->prop)' "$MELFAS"
grep -Fq 'touchscreen_report_pos(ts->input, &ts->prop' "$MELFAS"
grep -Fq 'devm_add_action_or_reset(dev, p5_melfas_power_off, enable)' "$MELFAS"
grep -Fq 'gpiod_set_value_cansleep(data, 0)' "$MELFAS"
grep -Fq 'enable-gpios:' "$MELFAS_BINDING"
grep -Fq '  - enable-gpios' "$MELFAS_BINDING"
grep -Fq 'event->y = max_x - raw_y;' "$MELFAS_PARSER"
grep -Fq 'COOD_ROTATE_270' "$DTS"
grep -Fq 'touchscreen-size-x = <1280>;' "$DTS"
grep -Fq 'touchscreen-size-y = <800>;' "$DTS"

PARSER_TEST_BIN="$(mktemp)"
trap 'rm -f "$PARSER_TEST_BIN"' EXIT HUP INT TERM
cc -std=c11 -Wall -Wextra -Werror -I "$ROOT/kernel/p5/melfas" \
  "$MELFAS_PARSER" "$ROOT/tests/test-p5-melfas-parser.c" -o "$PARSER_TEST_BIN"
"$PARSER_TEST_BIN"

echo "PASS: shell, telemetry, P5 drivers, DT mappings and ROM safety gates"
