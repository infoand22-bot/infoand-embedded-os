#!/usr/bin/env bash
set -Eeuo pipefail

KERNEL="${1:?Uso: $0 zImage rootfs.ext4 mkbootimg-dir output-dir kernel.config [rootfs.cpio.gz] [readonly-marker] [patched-melfas.c] kernel-source-commit.txt}"
SYSTEM_IMAGE="${2:?Informe rootfs.ext4}"
MKBOOTIMG_DIR="${3:?Informe a pasta android_system_tools_mkbootimg}"
OUT="${4:?Informe a pasta de saída}"
KERNEL_CONFIG="${5:-}"
INITRAMFS="${6:-}"
READONLY_MARKER="${7:-}"
PATCHED_MELFAS="${8:-}"
KERNEL_SOURCE_COMMIT="${9:-}"

[[ -s "$KERNEL" && -s "$SYSTEM_IMAGE" && -s "$MKBOOTIMG_DIR/mkbootimg.py" && -s "$MKBOOTIMG_DIR/unpack_bootimg.py" ]] || {
  echo "ERRO: kernel, system image ou ferramentas mkbootimg ausentes." >&2
  exit 2
}
command -v tune2fs >/dev/null
command -v zip >/dev/null
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

SYSTEM_BYTES="$(stat -c %s "$SYSTEM_IMAGE")"
[[ "$SYSTEM_BYTES" -le 699744256 ]] || {
  echo "ERRO: rootfs.ext4 excede os 699744256 bytes da partição /system P5." >&2
  exit 3
}
EXT4_FEATURES="$(tune2fs -l "$SYSTEM_IMAGE" | awk -F: '/Filesystem features/ { print $2 }')"
[[ -n "$EXT4_FEATURES" ]] || {
  echo "ERRO: não foi possível identificar os recursos ext4 de system.img." >&2
  exit 7
}
# This candidate rootfs is paired with the Linux 6.12.121 build, not the
# tablet's legacy Android 3.1.10 kernel. Do not reject modern ext4 features
# using assumptions from the stock kernel; validate filesystem integrity
# here and validate feature support against the exact packaged kernel later.
command -v e2fsck >/dev/null
e2fsck -fn "$SYSTEM_IMAGE" || {
  echo "ERRO: verificação estrutural do system.img falhou." >&2
  exit 7
}
command -v debugfs >/dev/null
for required_path in /sbin/init /etc/init.d/rcS /etc/init.d/S98infoand-diagnostics /etc/init.d/S99infoand-shell /usr/bin/infoand-shell; do
  debugfs -R "stat $required_path" "$SYSTEM_IMAGE" 2>&1 | grep -q "Inode:" || {
    echo "ERRO: arquivo obrigatório ausente no system.img: $required_path" >&2
    exit 6
  }
done

[[ -n "$KERNEL_CONFIG" && -s "$KERNEL_CONFIG" ]] || {
  echo "ERRO: kernel.config P5 é obrigatório; não empacotar zImage genérico." >&2
  exit 4
}
for setting in \
  CONFIG_MACH_SAMSUNG_P5=y \
  CONFIG_DEVTMPFS=y \
  CONFIG_DEVTMPFS_MOUNT=y \
  CONFIG_EXT4_FS=y \
  CONFIG_MMC_SDHCI_TEGRA=y \
  CONFIG_MMC_BLOCK=y \
  CONFIG_FB_TEGRA_CMC623=y \
  CONFIG_TOUCHSCREEN_MELFAS=y \
  "# CONFIG_CMDLINE_FORCE is not set"; do
  grep -Fqx "$setting" "$KERNEL_CONFIG" || {
    echo "ERRO: configuração do kernel P5 ausente: $setting" >&2
    exit 4
  }
done
if grep -q '^CONFIG_CMDLINE=.*init=/bin/ash' "$KERNEL_CONFIG"; then
  echo "ERRO: kernel ainda força o shell de depuração como init." >&2
  exit 5
fi

[[ -n "$KERNEL_SOURCE_COMMIT" && -s "$KERNEL_SOURCE_COMMIT" ]] || {
  echo "ERRO: commit exato da fonte do kernel é obrigatório no pacote." >&2
  exit 8
}
grep -Eq '^[0-9a-fA-F]{40}$' "$KERNEL_SOURCE_COMMIT" || {
  echo "ERRO: kernel-source-commit.txt deve conter um SHA Git de 40 caracteres." >&2
  exit 8
}

CMDLINE="console=ttyS0,115200n8 earlyprintk root=/dev/mmcblk0p4 rootfstype=ext4 rootwait init=/sbin/init"
python3 "$MKBOOTIMG_DIR/mkbootimg.py" \
  --kernel "$KERNEL" \
  --base 0x10000000 \
  --kernel_offset 0x00008000 \
  --ramdisk_offset 0x01000000 \
  --second_offset 0x00f00000 \
  --tags_offset 0x00000100 \
  --pagesize 2048 \
  --header_version 0 \
  --board p5 \
  --cmdline "$CMDLINE" \
  --output "$OUT/boot.img"

python3 "$MKBOOTIMG_DIR/unpack_bootimg.py" --boot_img "$OUT/boot.img" --out "$OUT/unpacked" > "$OUT/boot-image-info.txt"
python3 - "$OUT/boot.img" "$KERNEL" <<'PY'
from pathlib import Path
import struct
import sys
image = Path(sys.argv[1]).read_bytes()
kernel_size = Path(sys.argv[2]).stat().st_size
if image[:8] != b"ANDROID!":
    raise SystemExit("Invalid Android boot image magic")
fields = struct.unpack_from("<9I", image, 8)
k_size, k_addr, r_size, r_addr, second_size, second_addr, tags_addr, page_size, header_version = fields
if k_size != kernel_size:
    raise SystemExit("Kernel size in boot header does not match zImage")
if (k_addr, r_size, r_addr, second_size, second_addr, tags_addr, page_size, header_version) != (
    0x10008000, 0, 0, 0, 0, 0x10000100, 2048, 0
):
    raise SystemExit("Unexpected P5 boot header fields")
cmdline = image[64:576].split(bytes([0]), 1)[0].decode("ascii", "strict")
for required in ("root=/dev/mmcblk0p4", "rootfstype=ext4", "rootwait", "init=/sbin/init"):
    if required not in cmdline:
        raise SystemExit("Missing boot command line setting: " + required)
print("Android boot header v0 validated structurally.")
PY

mkdir -p "$OUT/package"
cp "$OUT/boot.img" "$OUT/package/boot.img"
cp "$SYSTEM_IMAGE" "$OUT/package/system.img"
cp "$KERNEL" "$OUT/package/zImage"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "$SCRIPT_DIR/install-p5-rom-from-recovery.sh" "$OUT/package/install-p5-rom-from-recovery.sh"
chmod 0755 "$OUT/package/install-p5-rom-from-recovery.sh"
[[ -z "$KERNEL_CONFIG" ]] || cp "$KERNEL_CONFIG" "$OUT/package/kernel.config"
[[ -z "$INITRAMFS" ]] || cp "$INITRAMFS" "$OUT/package/rootfs.cpio.gz"
[[ -z "$READONLY_MARKER" ]] || cp "$READONLY_MARKER" "$OUT/package/MELFAS-READONLY-ENFORCED.txt"
[[ -z "$PATCHED_MELFAS" ]] || cp "$PATCHED_MELFAS" "$OUT/package/melfas_ts.c"
[[ -z "$KERNEL_SOURCE_COMMIT" ]] || cp "$KERNEL_SOURCE_COMMIT" "$OUT/package/kernel-source-commit.txt"
cat > "$OUT/package/LEIA-ME-INSTALACAO.txt" <<'EOF'
InfoAND P5 — instalação manual pelo recovery

1. Inicialize o GT-P7300 no recovery.
2. Monte o cartão microSD externo e extraia todo este ZIP para uma pasta nele.
3. Abra o Terminal do recovery na pasta extraída.
4. Execute: sh install-p5-rom-from-recovery.sh
5. O instalador verifica o aparelho, os tamanhos das partições e os hashes.
6. Ele salva boot e system originais no microSD antes de qualquer gravação.
7. Só grava depois de você digitar INSTALL-INFOAND-P5.

Não remova o backup original do microSD.
EOF
cat > "$OUT/package/INSTALLATION-STATUS.txt" <<'EOF'
InfoAND P5 native Linux — ROM candidate bundle

Included:
- boot.img: Samsung P5 legacy-kernel Android boot header v0 candidate.
- system.img: Buildroot ARM32 ext4 root filesystem for /dev/block/mmcblk0p4.

Device facts used:
- GT-P7300 / p5.
- Boot base 0x10000000, page size 2048.
- /boot = /dev/block/mmcblk0p3.
- /system = /dev/block/mmcblk0p4, known partition size 699744256 bytes.

NOT YET CLEARED FOR FLASHING:
- The generated boot header has not been compared with an extracted stock P7300 boot.img.
- The actual mmcblk0p3 capacity has not been measured on the target tablet.
- The archive build does not flash the tablet. The included recovery installer checks the device and partition sizes, verifies hashes, backs up both original partitions to external SD, and requires explicit typed confirmation before writing.
- No physical boot, display, touch, suspend/resume, Wi-Fi or audio test has passed.
- Wi-Fi/Bluetooth firmware and audio routing are not integrated or validated in this candidate.
EOF
(
  cd "$OUT/package"
  sha256sum boot.img system.img zImage > SHA256SUMS
  [[ ! -f kernel.config ]] || sha256sum kernel.config >> SHA256SUMS
  [[ ! -f rootfs.cpio.gz ]] || sha256sum rootfs.cpio.gz >> SHA256SUMS
  [[ ! -f MELFAS-READONLY-ENFORCED.txt ]] || sha256sum MELFAS-READONLY-ENFORCED.txt >> SHA256SUMS
  [[ ! -f melfas_ts.c ]] || sha256sum melfas_ts.c >> SHA256SUMS
  [[ ! -f kernel-source-commit.txt ]] || sha256sum kernel-source-commit.txt >> SHA256SUMS
  sha256sum install-p5-rom-from-recovery.sh >> SHA256SUMS
  sha256sum INSTALLATION-STATUS.txt >> SHA256SUMS
  zip -9 -q -r "$OUT/InfoAND-P5-Linux-ROM-candidate.zip" .
)
echo "Candidate bundle: $OUT/InfoAND-P5-Linux-ROM-candidate.zip"
sha256sum "$OUT/InfoAND-P5-Linux-ROM-candidate.zip"
 "$KERNEL_SOURCE_COMMIT" || {
  echo "ERRO: kernel-source-commit.txt deve conter um SHA Git de 40 caracteres." >&2
  exit 8
}

CMDLINE="console=ttyS0,115200n8 earlyprintk root=/dev/mmcblk0p4 rootfstype=ext4 rootwait init=/sbin/init"
python3 "$MKBOOTIMG_DIR/mkbootimg.py" \
  --kernel "$KERNEL" \
  --base 0x10000000 \
  --kernel_offset 0x00008000 \
  --ramdisk_offset 0x01000000 \
  --second_offset 0x00f00000 \
  --tags_offset 0x00000100 \
  --pagesize 2048 \
  --header_version 0 \
  --board p5 \
  --cmdline "$CMDLINE" \
  --output "$OUT/boot.img"

python3 "$MKBOOTIMG_DIR/unpack_bootimg.py" --boot_img "$OUT/boot.img" --out "$OUT/unpacked" > "$OUT/boot-image-info.txt"
python3 - "$OUT/boot.img" "$KERNEL" <<'PY'
from pathlib import Path
import struct
import sys
image = Path(sys.argv[1]).read_bytes()
kernel_size = Path(sys.argv[2]).stat().st_size
if image[:8] != b"ANDROID!":
    raise SystemExit("Invalid Android boot image magic")
fields = struct.unpack_from("<9I", image, 8)
k_size, k_addr, r_size, r_addr, second_size, second_addr, tags_addr, page_size, header_version = fields
if k_size != kernel_size:
    raise SystemExit("Kernel size in boot header does not match zImage")
if (k_addr, r_size, r_addr, second_size, second_addr, tags_addr, page_size, header_version) != (
    0x10008000, 0, 0, 0, 0, 0x10000100, 2048, 0
):
    raise SystemExit("Unexpected P5 boot header fields")
cmdline = image[64:576].split(bytes([0]), 1)[0].decode("ascii", "strict")
for required in ("root=/dev/mmcblk0p4", "rootfstype=ext4", "rootwait", "init=/sbin/init"):
    if required not in cmdline:
        raise SystemExit("Missing boot command line setting: " + required)
print("Android boot header v0 validated structurally.")
PY

mkdir -p "$OUT/package"
cp "$OUT/boot.img" "$OUT/package/boot.img"
cp "$SYSTEM_IMAGE" "$OUT/package/system.img"
cp "$KERNEL" "$OUT/package/zImage"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "$SCRIPT_DIR/install-p5-rom-from-recovery.sh" "$OUT/package/install-p5-rom-from-recovery.sh"
chmod 0755 "$OUT/package/install-p5-rom-from-recovery.sh"
[[ -z "$KERNEL_CONFIG" ]] || cp "$KERNEL_CONFIG" "$OUT/package/kernel.config"
[[ -z "$INITRAMFS" ]] || cp "$INITRAMFS" "$OUT/package/rootfs.cpio.gz"
[[ -z "$READONLY_MARKER" ]] || cp "$READONLY_MARKER" "$OUT/package/MELFAS-READONLY-ENFORCED.txt"
[[ -z "$PATCHED_MELFAS" ]] || cp "$PATCHED_MELFAS" "$OUT/package/melfas_ts.c"
[[ -z "$KERNEL_SOURCE_COMMIT" ]] || cp "$KERNEL_SOURCE_COMMIT" "$OUT/package/kernel-source-commit.txt"
cat > "$OUT/package/LEIA-ME-INSTALACAO.txt" <<'EOF'
InfoAND P5 — instalação manual pelo recovery

1. Inicialize o GT-P7300 no recovery.
2. Monte o cartão microSD externo e extraia todo este ZIP para uma pasta nele.
3. Abra o Terminal do recovery na pasta extraída.
4. Execute: sh install-p5-rom-from-recovery.sh
5. O instalador verifica o aparelho, os tamanhos das partições e os hashes.
6. Ele salva boot e system originais no microSD antes de qualquer gravação.
7. Só grava depois de você digitar INSTALL-INFOAND-P5.

Não remova o backup original do microSD.
EOF
cat > "$OUT/package/INSTALLATION-STATUS.txt" <<'EOF'
InfoAND P5 native Linux — ROM candidate bundle

Included:
- boot.img: Samsung P5 legacy-kernel Android boot header v0 candidate.
- system.img: Buildroot ARM32 ext4 root filesystem for /dev/block/mmcblk0p4.

Device facts used:
- GT-P7300 / p5.
- Boot base 0x10000000, page size 2048.
- /boot = /dev/block/mmcblk0p3.
- /system = /dev/block/mmcblk0p4, known partition size 699744256 bytes.

NOT YET CLEARED FOR FLASHING:
- The generated boot header has not been compared with an extracted stock P7300 boot.img.
- The actual mmcblk0p3 capacity has not been measured on the target tablet.
- The archive build does not flash the tablet. The included recovery installer checks the device and partition sizes, verifies hashes, backs up both original partitions to external SD, and requires explicit typed confirmation before writing.
- No physical boot, display, touch, suspend/resume, Wi-Fi or audio test has passed.
- Wi-Fi/Bluetooth firmware and audio routing are not integrated or validated in this candidate.
EOF
(
  cd "$OUT/package"
  sha256sum boot.img system.img zImage > SHA256SUMS
  [[ ! -f kernel.config ]] || sha256sum kernel.config >> SHA256SUMS
  [[ ! -f rootfs.cpio.gz ]] || sha256sum rootfs.cpio.gz >> SHA256SUMS
  [[ ! -f MELFAS-READONLY-ENFORCED.txt ]] || sha256sum MELFAS-READONLY-ENFORCED.txt >> SHA256SUMS
  [[ ! -f melfas_ts.c ]] || sha256sum melfas_ts.c >> SHA256SUMS
  [[ ! -f kernel-source-commit.txt ]] || sha256sum kernel-source-commit.txt >> SHA256SUMS
  sha256sum install-p5-rom-from-recovery.sh >> SHA256SUMS
  sha256sum INSTALLATION-STATUS.txt >> SHA256SUMS
  zip -9 -q -r "$OUT/InfoAND-P5-Linux-ROM-candidate.zip" .
)
echo "Candidate bundle: $OUT/InfoAND-P5-Linux-ROM-candidate.zip"
sha256sum "$OUT/InfoAND-P5-Linux-ROM-candidate.zip"
