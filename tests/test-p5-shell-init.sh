#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
INIT="$ROOT/board/p5/rootfs-overlay/etc/init.d/S99infoand-shell"

test -f "$INIT"
sh -n "$INIT"
grep -Fq 'test ! -c /dev/fb0' "$INIT" || grep -Fq '[ ! -c /dev/fb0 ]' "$INIT"
grep -Fq '/usr/bin/infoand-shell' "$INIT"
grep -Fq 'start-stop-daemon' "$INIT"
grep -Fq 'INFOAND_FBDEV_DEVICE=/dev/fb0' "$INIT"
grep -Fq 'rm -f /run/infoand-shell.pid' "$INIT"

UI="$ROOT/shell/src/ui.c"
test -f "$UI"
grep -Fq 'refresh_system_status' "$UI"
grep -Fq '"/proc/meminfo"' "$UI"
grep -Fq '"/proc/uptime"' "$UI"
grep -Fq '"/sys/class/power_supply/battery/capacity"' "$UI"
grep -Fq 'lv_timer_create(refresh_system_status, 5000, NULL)' "$UI"
grep -Fq 'system_status_label = NULL;' "$UI"
grep -Fq '/sys/class/net' "$UI"
grep -Fq 'network_state()' "$UI"
grep -Fq 'gmtime(&now)' "$UI"
grep -Fq 'update_clock, 1000, NULL' "$UI"
grep -Fq 'lv_obj_set_scroll_dir(content, LV_DIR_VER)' "$UI"
grep -Fq 'lv_obj_set_scrollbar_mode(content, LV_SCROLLBAR_MODE_AUTO)' "$UI"

BUILD="$ROOT/scripts/buildroot-p5-shell.sh"
test -f "$BUILD"
bash -n "$BUILD"
grep -Fq 'DL_DIR="${BR2_DL_DIR:-$BUILDROOT_DIR/dl}"' "$BUILD"
grep -Fq 'BR2_DL_DIR="$DL_DIR"' "$BUILD"

PACKAGE="$ROOT/scripts/package-p5-rom-candidate.sh"
test -f "$PACKAGE"
bash -n "$PACKAGE"
grep -Fq 'Linux 6.12.121' "$PACKAGE"
grep -Fq 'e2fsck -fn "$SYSTEM_IMAGE"' "$PACKAGE"
! grep -Fq 'incompatível com Linux 3.1.10' "$PACKAGE"

echo "PASS: init script syntax, guarded framebuffer startup and live telemetry hooks"
