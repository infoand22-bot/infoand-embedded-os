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

echo "PASS: init script syntax and guarded framebuffer startup"
