#!/usr/bin/env bash
set -Eeuo pipefail

BUILDROOT_DIR="${1:?Uso: $0 /caminho/buildroot-2025.02.20 [output-dir]}"
OUTPUT_DIR="${2:-$PWD/output-p5-shell}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFCONFIG="$REPO_ROOT/configs/p5_shell_candidate_defconfig"
EXTERNAL="$REPO_ROOT/br2-external"
VERSION="2025.02.20"

[[ -f "$BUILDROOT_DIR/Makefile" ]] || { echo "ERRO: árvore Buildroot inválida." >&2; exit 2; }
grep -Fqx "export BR2_VERSION := $VERSION" "$BUILDROOT_DIR/Makefile" || {
  echo "ERRO: esperado Buildroot $VERSION; build cancelado." >&2
  exit 2
}
[[ -f "$DEFCONFIG" && -f "$EXTERNAL/external.desc" ]] || {
  echo "ERRO: defconfig ou árvore br2-external ausente." >&2
  exit 2
}

mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"

echo "== InfoAND P5 shell rootfs candidate =="
echo "== Buildroot $VERSION =="
echo "== ARMv7-A/Cortex-A9, EABI soft-float, uClibc-ng =="
echo "== Sem kernel, DTB, bootloader ou imagem de flash =="

make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_EXTERNAL="$EXTERNAL" BR2_DEFCONFIG="$DEFCONFIG" defconfig
make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_EXTERNAL="$EXTERNAL" olddefconfig

for symbol in \
  BR2_arm BR2_cortex_a9 BR2_ARM_EABI BR2_ARM_SOFT_FLOAT \
  BR2_TOOLCHAIN_BUILDROOT_UCLIBC BR2_TOOLCHAIN_BUILDROOT_CXX \
  BR2_PACKAGE_INFOAND_SHELL BR2_PACKAGE_INFOAND_LVGL \
  BR2_TARGET_ROOTFS_TAR BR2_TARGET_ROOTFS_CPIO BR2_TARGET_ROOTFS_CPIO_GZIP \
  BR2_TARGET_ROOTFS_EXT2 BR2_TARGET_ROOTFS_EXT2_4; do
  grep -qx "$symbol=y" "$OUTPUT_DIR/.config" || {
    echo "ERRO: opção obrigatória ausente: $symbol" >&2
    exit 3
  }
done
grep -Fqx 'BR2_PRIMARY_SITE="https://ftp.gnu.org/gnu/gcc/gcc-13.4.0/"' "$OUTPUT_DIR/.config" || {
  echo "ERRO: espelho primário GNU FTP não configurado." >&2
  exit 15
}
grep -Fqx 'BR2_TARGET_ROOTFS_EXT2_MKFS_OPTIONS="-O ^64bit,^metadata_csum,^metadata_csum_seed,^orphan_file,^fast_commit,^casefold,^encrypt,^verity,^inline_data,^project"' "$OUTPUT_DIR/.config" || {
  echo "ERRO: opções ext4 incompatíveis com Linux 3.1.10." >&2
  exit 13
}
grep -Fqx 'BR2_TARGET_ROOTFS_EXT2_SIZE="512M"' "$OUTPUT_DIR/.config" || {
  echo "ERRO: imagem ext4 deve ser limitada a 512M." >&2
  exit 12
}

if grep -q '^BR2_LINUX_KERNEL=y' "$OUTPUT_DIR/.config"; then
  echo "ERRO: kernel não deve ser gerado neste artefato." >&2
  exit 4
fi

python3 - "$BUILDROOT_DIR/support/download/wget" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
old = '    eval ${WGET} "${@}"'
new = '    eval ${WGET} --timeout=30 --read-timeout=30 --continue "${@}"'
if old not in s:
    raise SystemExit("Buildroot wget helper changed; refusing unverified patch")
p.write_text(s.replace(old, new, 1))
PY
export WGET="wget --timeout=30 --read-timeout=30 -nd -t 3 --connect-timeout=10"
make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_EXTERNAL="$EXTERNAL" -j"${JOBS:-2}" rootfs-tar rootfs-cpio rootfs-ext2

ROOTFS="$OUTPUT_DIR/images/rootfs.tar"
INITRAMFS="$OUTPUT_DIR/images/rootfs.cpio.gz"
SYSTEM_IMAGE="$OUTPUT_DIR/images/rootfs.ext4"
[[ -s "$ROOTFS" ]] || { echo "ERRO: rootfs.tar não foi gerado." >&2; exit 5; }
[[ -s "$INITRAMFS" ]] || { echo "ERRO: rootfs.cpio.gz não foi gerado." >&2; exit 9; }
[[ -s "$SYSTEM_IMAGE" ]] || { echo "ERRO: rootfs.ext4 não foi gerado." >&2; exit 10; }
[[ "$(stat -c %s "$SYSTEM_IMAGE")" -le 699744256 ]] || { echo "ERRO: system image excede a partição P5 /system conhecida." >&2; exit 11; }
EXT4_FEATURES="$(tune2fs -l "$SYSTEM_IMAGE" | awk -F: '/Filesystem features/ { print $2 }')"
for feature in 64bit metadata_csum metadata_csum_seed orphan_file fast_commit casefold encrypt verity inline_data project; do
  if grep -qw "$feature" <<<"$EXT4_FEATURES"; then
    echo "ERRO: recurso ext4 incompatível com Linux 3.1.10: $feature" >&2
    exit 14
  fi
done
gzip -t "$INITRAMFS"
cpio -it < <(gzip -dc "$INITRAMFS") >/dev/null

echo
CHECK_DIR="$OUTPUT_DIR/shell-rootfs-check"
mkdir -p "$CHECK_DIR"
tar -xf "$ROOTFS" -C "$CHECK_DIR"
SHELL_BIN="$CHECK_DIR/usr/bin/infoand-shell"
[[ -x "$SHELL_BIN" ]] || { echo "ERRO: infoand-shell não foi instalado no rootfs." >&2; exit 6; }
INIT_SCRIPT="$CHECK_DIR/etc/init.d/S99infoand-shell"
[[ -x "$INIT_SCRIPT" ]] || { echo "ERRO: serviço S99infoand-shell não foi instalado no rootfs." >&2; exit 8; }
readelf -h "$SHELL_BIN" | grep -Eq 'Machine:.*ARM' || {
  echo "ERRO: infoand-shell não é ELF ARM." >&2
  file "$SHELL_BIN" >&2
  exit 7
}
file "$SHELL_BIN" | tee "$OUTPUT_DIR/infoand-shell-elf.txt"

echo "ROOTFS CANDIDATO GERADO: $ROOTFS"
echo "INITRAMFS CANDIDATO GERADO: $INITRAMFS"
echo "SYSTEM EXT4 CANDIDATE: $SYSTEM_IMAGE"
sha256sum "$ROOTFS" "$INITRAMFS" "$SYSTEM_IMAGE"
echo "Não inicializável no P5. Não gravar no tablet."
