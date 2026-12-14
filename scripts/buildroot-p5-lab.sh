#!/usr/bin/env bash
set -Eeuo pipefail

BUILDROOT_DIR="${1:?Uso: $0 /caminho/buildroot-2025.02.20 [output-dir]}"
OUTPUT_DIR="${2:-$PWD/output-p5-lab}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFCONFIG="$REPO_ROOT/configs/p5_lab_defconfig"
VERSION="2025.02.20"

[[ -f "$BUILDROOT_DIR/Makefile" ]] || { echo "ERRO: árvore Buildroot inválida: $BUILDROOT_DIR" >&2; exit 2; }
grep -Fqx "export BR2_VERSION := $VERSION" "$BUILDROOT_DIR/Makefile" || {
  echo "ERRO: esperado Buildroot $VERSION; build cancelado." >&2
  exit 2
}
[[ -f "$DEFCONFIG" ]] || { echo "ERRO: defconfig ausente: $DEFCONFIG" >&2; exit 2; }

mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"

echo "== Buildroot $VERSION =="
echo "== Perfil: laboratório ARMv7-A/Cortex-A9, EABI soft-float provisório =="
echo "== Somente rootfs TAR; sem kernel/DTB/boot/flash =="

make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_DEFCONFIG="$DEFCONFIG" defconfig
make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" olddefconfig

grep -qx 'BR2_arm=y' "$OUTPUT_DIR/.config"
grep -qx 'BR2_cortex_a9=y' "$OUTPUT_DIR/.config"
grep -qx 'BR2_ARM_EABI=y' "$OUTPUT_DIR/.config"
grep -qx 'BR2_ARM_SOFT_FLOAT=y' "$OUTPUT_DIR/.config"
grep -qx 'BR2_TARGET_ROOTFS_TAR=y' "$OUTPUT_DIR/.config"
if grep -q '^BR2_LINUX_KERNEL=y' "$OUTPUT_DIR/.config"; then
  echo "ERRO: kernel inesperadamente habilitado no build de laboratório." >&2
  exit 3
fi

make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" -j"${JOBS:-2}" rootfs-tar

ROOTFS="$OUTPUT_DIR/images/rootfs.tar"
[[ -s "$ROOTFS" ]] || { echo "ERRO: rootfs.tar não foi gerado." >&2; exit 4; }

echo
echo "ROOTFS GERADO: $ROOTFS"
sha256sum "$ROOTFS"
echo "Build concluído. Este TAR é um rootfs de laboratório, não inicializável sozinho."
