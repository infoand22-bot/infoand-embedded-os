#!/usr/bin/env bash
set -Eeuo pipefail

KERNEL="${1:?Uso: $0 zImage rootfs.ext4 tegra20-p5-infoand.dtb mkbootimg-dir output-dir kernel.config kernel-source-commit.txt [rootfs.cpio.gz] [readonly-marker] [patched-melfas.c] kernel-release.txt}"
SYSTEM_IMAGE="${2:?Informe rootfs.ext4}"
DTB="${3:?Informe tegra20-p5-infoand.dtb}"
MKBOOTIMG_DIR="${4:?Informe a pasta android_system_tools_mkbootimg}"
OUT="${5:?Informe a pasta de saída}"
KERNEL_CONFIG="${6:-}"
KERNEL_SOURCE_COMMIT="${7:-}"
INITRAMFS="${8:-}"
READONLY_MARKER="${9:-}"
PATCHED_MELFAS="${10:-}"
KERNEL_RELEASE_FILE="${11:-}"
ROOT_DEVICE="${INFOAND_P5_ROOT_DEVICE:-}"

[[ "$ROOT_DEVICE" =~ ^/dev/mmcblk[0-9]+p[0-9]+$ || "$ROOT_DEVICE" =~ ^PARTUUID=[A-Fa-f0-9-]+$ ]] || {
  echo "ERRO: defina INFOAND_P5_ROOT_DEVICE somente após validar o dispositivo root real no tablet." >&2
  exit 27
}
[[ -s "$KERNEL_RELEASE_FILE" && "$(cat "$KERNEL_RELEASE_FILE")" == "6.12.121" ]] || {
  echo "ERRO: forneça kernel-release.txt com a versão exata 6.12.121." >&2
  exit 29
}
[[ -s "$KERNEL" && -s "$SYSTEM_IMAGE" && -s "$DTB" && -s "$MKBOOTIMG_DIR/mkbootimg.py" && -s "$MKBOOTIMG_DIR/unpack_bootimg.py" ]] || {
  echo "ERRO: kernel, system image, DTB ou ferramentas mkbootimg ausentes." >&2
  exit 2
}
command -v dtc >/dev/null
command -v tune2fs >/dev/null
command -v zip >/dev/null
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

DTB_DTS="$OUT/tegra20-p5-infoand.dts"
dtc -I dtb -O dts "$DTB" > "$DTB_DTS"
python3 - "$DTB_DTS" <<'PY'
from pathlib import Path
import re
import sys

text = Path(sys.argv[1]).read_text(encoding="utf-8")

def node_block(name):
    match = re.search(r"\b" + re.escape(name) + r"\s*\{", text)
    if not match:
        raise SystemExit("Required DT node missing: " + name)
    start = match.end()
    depth = 1
    for pos in range(start, len(text)):
        if text[pos] == "{":
            depth += 1
        elif text[pos] == "}":
            depth -= 1
            if depth == 0:
                return text[start:pos]
    raise SystemExit("Unclosed DT node: " + name)

pmic = node_block("pmic@74")
pmic_header = pmic.split("regulators", 1)[0]
emmc = node_block("mmc@c8000600")
ldo5 = node_block("ldo5")
display = node_block("dc@54200000")
cmc623 = node_block("image-converter@38")
if not re.search(r'status\s*=\s*"okay"', pmic_header):
    raise SystemExit("ROM packaging blocked: TPS6586x PMIC node is disabled.")
if not re.search(r'status\s*=\s*"okay"', emmc):
    raise SystemExit("ROM packaging blocked: eMMC SDMMC4 node is disabled.")
if not re.search(r'status\s*=\s*"okay"', display):
    raise SystemExit("ROM packaging blocked: Tegra display controller node is disabled.")
if not re.search(r'status\s*=\s*"okay"', cmc623):
    raise SystemExit("ROM packaging blocked: CMC623 node is disabled.")
if not re.search(r'reg\s*=\s*<0x0*74>', pmic_header):
    raise SystemExit("ROM packaging blocked: TPS6586x address is not legacy 0x74.")
irq = re.search(r'interrupts\s*=\s*<([^>]*)>', pmic_header)
if not irq or [int(x, 0) for x in irq.group(1).split()][1:] != [86, 8]:
    raise SystemExit("ROM packaging blocked: PMIC IRQ must be GIC SPI 86, level-low.")
if not re.search(r'bus-width\s*=\s*<0x0*8>', emmc):
    raise SystemExit("ROM packaging blocked: eMMC must use the legacy 8-bit bus.")
if "non-removable" not in emmc or "vmmc-supply" not in emmc or "pinctrl-0" not in emmc:
    raise SystemExit("ROM packaging blocked: eMMC supply or pinmux is incomplete.")
if 'regulator-name = "p5-vcore-mmc"' not in ldo5:
    raise SystemExit("ROM packaging blocked: LDO5 is not mapped as vcore_mmc.")
for prop in ("regulator-min-microvolt", "regulator-max-microvolt"):
    value = re.search(r"\b" + prop + r"\s*=\s*<([^>]*)>", ldo5)
    if not value or 3300000 not in [int(x, 0) for x in value.group(1).split()]:
        raise SystemExit("ROM packaging blocked: LDO5 must be fixed at 3.3 V.")
print("P5 PMIC and eMMC DT nodes are enabled and structurally mapped.")
PY

KERNEL_IMAGE="$OUT/zImage-p5-appended"
python3 - "$KERNEL" "$DTB" "$KERNEL_IMAGE" <<'PY'
from pathlib import Path
import sys

kernel = Path(sys.argv[1]).read_bytes()
dtb = Path(sys.argv[2]).read_bytes()
offset = (len(kernel) + 3) & ~3
image = kernel + (b"\0" * (offset - len(kernel))) + dtb
if image[offset:offset + 4] != bytes.fromhex("d00dfeed"):
    raise SystemExit("DTB magic missing at appended offset")
Path(sys.argv[3]).write_bytes(image)
print(f"Appended DTB at aligned offset {offset}; kernel image size {len(image)}")
PY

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
  CONFIG_ARCH_TEGRA=y \
  CONFIG_OF=y \
  CONFIG_ARM_APPENDED_DTB=y \
  CONFIG_DRM=y \
  CONFIG_COMMON_CLK=y \
  CONFIG_PINCTRL_TEGRA20=y \
  CONFIG_DRM_TEGRA=y \
  CONFIG_DRM_FBDEV_EMULATION=y \
  CONFIG_FB=y \
  CONFIG_I2C=y \
  CONFIG_I2C_TEGRA=y \
  CONFIG_INPUT=y \
  CONFIG_INPUT_EVDEV=y \
  CONFIG_GPIOLIB=y \
  CONFIG_GPIO_TEGRA=y \
  CONFIG_DEVTMPFS=y \
  CONFIG_DEVTMPFS_MOUNT=y \
  CONFIG_EXT4_FS=y \
  CONFIG_MMC=y \
  CONFIG_MMC_SDHCI=y \
  CONFIG_MMC_SDHCI_PLTFM=y \
  CONFIG_MMC_SDHCI_TEGRA=y \
  CONFIG_MMC_BLOCK=y \
  CONFIG_INFOAND_P5_CMC623=m \
  CONFIG_TOUCHSCREEN_P5_MELFAS=m \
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

CMDLINE="console=ttyS0,115200n8 earlyprintk root=$ROOT_DEVICE rootfstype=ext4 rootwait init=/sbin/init"
python3 "$MKBOOTIMG_DIR/mkbootimg.py" \
  --kernel "$KERNEL_IMAGE" \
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
python3 - "$OUT/boot.img" "$KERNEL_IMAGE" "$ROOT_DEVICE" <<'PY'
from pathlib import Path
import struct
import sys
image = Path(sys.argv[1]).read_bytes()
kernel_size = Path(sys.argv[2]).stat().st_size
root_device = sys.argv[3]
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
for required in (f"root={root_device}", "rootfstype=ext4", "rootwait", "init=/sbin/init"):
    if required not in cmdline:
        raise SystemExit("Missing boot command line setting: " + required)
print("Android boot header v0 validated structurally.")
PY

mkdir -p "$OUT/package"
cp "$OUT/boot.img" "$OUT/package/boot.img"
cp "$SYSTEM_IMAGE" "$OUT/package/system.img"
cp "$KERNEL" "$OUT/package/zImage"
cp "$KERNEL_IMAGE" "$OUT/package/zImage-p5-appended"
cp "$DTB" "$OUT/package/tegra20-p5-infoand.dtb"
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
cat > "$OUT/package/INSTALLATION-STATUS.txt" <<EOF
InfoAND P5 native Linux — ROM candidate bundle

INSTALLATION-STATUS: NOT YET CLEARED FOR FLASHING

Included:
- boot.img: Android boot header v0 candidate containing zImage with the P5 DTB appended.
- system.img: Buildroot ARM32 ext4 root filesystem.
- Kernel root selector: $ROOT_DEVICE (caller-supplied; physical device mapping must be verified).

Device facts used:
- GT-P7300 / p5.
- Boot base 0x10000000 and page size 2048 are legacy-derived candidate values, not yet compared with the stock boot image.
- Historical P5 /system partition p4 size reference: 699744256 bytes; not an authoritative mapping for the installed tablet.
- Recovery installer requires explicit INFOAND_P5_BOOT_PART and INFOAND_P5_SYSTEM_PART block-device paths; no partition path is hardcoded.

NOT YET CLEARED FOR FLASHING:
- The generated boot header and appended-DTB layout have not been compared with an extracted stock P7300 boot.img.
- Actual boot and system partition capacities have not been measured on the target tablet.
- The archive build does not flash the tablet. The recovery installer verifies hashes, backs up both original partitions to external SD, and requires explicit typed confirmation before writing.
- No physical boot, display, touch, suspend/resume, Wi-Fi or audio test has passed.
- Wi-Fi/Bluetooth firmware and audio routing are not integrated or validated in this candidate.
EOF
(
  cd "$OUT/package"
  sha256sum boot.img system.img zImage zImage-p5-appended tegra20-p5-infoand.dtb > SHA256SUMS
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
