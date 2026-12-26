#!/usr/bin/env bash
set -Eeuo pipefail

BUILDROOT_DIR="${1:?Uso: $0 /caminho/buildroot-2025.02.20 [output-dir]}"
OUTPUT_DIR="${2:-$PWD/output-p5-shell}"
KERNEL_ARTIFACT_DIR="${3:-${INFOAND_KERNEL_ARTIFACT_DIR:-}}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFCONFIG="$REPO_ROOT/configs/p5_shell_candidate_defconfig"
EXTERNAL="$REPO_ROOT/br2-external"
VERSION="2025.02.20"
DL_DIR="${BR2_DL_DIR:-$BUILDROOT_DIR/dl}"
mkdir -p "$DL_DIR"

[[ -f "$BUILDROOT_DIR/Makefile" ]] || { echo "ERRO: árvore Buildroot inválida." >&2; exit 2; }
grep -Fqx "export BR2_VERSION := $VERSION" "$BUILDROOT_DIR/Makefile" || {
  echo "ERRO: esperado Buildroot $VERSION; build cancelado." >&2
  exit 2
}
[[ -n "$KERNEL_ARTIFACT_DIR" && -d "$KERNEL_ARTIFACT_DIR" ]] || {
  echo "ERRO: informe o diretório do artefato Linux 6.12.121 como terceiro argumento." >&2
  exit 18
}
[[ -s "$KERNEL_ARTIFACT_DIR/System.map" && -s "$KERNEL_ARTIFACT_DIR/kernel-release.txt" && -s "$KERNEL_ARTIFACT_DIR/modules/p5_cmc623.ko" && -s "$KERNEL_ARTIFACT_DIR/modules/p5_melfas.ko" ]] || {
  echo "ERRO: artefato de kernel incompleto (System.map/CMC623/Melfas)." >&2
  exit 19
}
[[ "$(cat "$KERNEL_ARTIFACT_DIR/kernel-release.txt")" == "6.12.121" ]] || {
  echo "ERRO: kernel-release.txt não corresponde ao kernel 6.12.121." >&2
  exit 28
}
[[ "$(cat "$KERNEL_ARTIFACT_DIR/kernel-tag.txt")" == "v6.12.121" ]] || {
  echo "ERRO: artefato não corresponde exatamente ao Linux v6.12.121." >&2
  exit 24
}
export INFOAND_KERNEL_ARTIFACT_DIR="$(cd "$KERNEL_ARTIFACT_DIR" && pwd)"
[[ -f "$DEFCONFIG" && -f "$EXTERNAL/external.desc" ]] || {
  echo "ERRO: defconfig ou árvore br2-external ausente." >&2
  exit 2
}

mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"

echo "== InfoAND P5 shell rootfs candidate =="
echo "== Buildroot $VERSION =="
echo "== ARMv7-A/Cortex-A9, EABI soft-float, uClibc-ng =="
echo "== Rootfs Buildroot + módulos P5 do kernel 6.12.121 =="

make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_EXTERNAL="$EXTERNAL" BR2_DL_DIR="$DL_DIR" BR2_DEFCONFIG="$DEFCONFIG" defconfig
make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_EXTERNAL="$EXTERNAL" BR2_DL_DIR="$DL_DIR" olddefconfig

for symbol in \
  BR2_arm BR2_cortex_a9 BR2_ARM_EABI BR2_ARM_SOFT_FLOAT \
  BR2_TOOLCHAIN_BUILDROOT_UCLIBC \
  BR2_PACKAGE_INFOAND_SHELL BR2_PACKAGE_INFOAND_LVGL BR2_PACKAGE_KMOD \
  BR2_TARGET_ROOTFS_TAR BR2_TARGET_ROOTFS_CPIO BR2_TARGET_ROOTFS_CPIO_GZIP \
  BR2_TARGET_ROOTFS_EXT2 BR2_TARGET_ROOTFS_EXT2_4; do
  grep -qx "$symbol=y" "$OUTPUT_DIR/.config" || {
    echo "ERRO: opção obrigatória ausente: $symbol" >&2
    exit 3
  }
done
if grep -qx 'BR2_TOOLCHAIN_BUILDROOT_CXX=y' "$OUTPUT_DIR/.config"; then
  echo "ERRO: C++ runtime não deve ser construído; LVGL foi corrigido para C/ASM." >&2
  exit 26
fi

grep -q '^BR2_ROOTFS_POST_BUILD_SCRIPT=.*p5-install-kernel-modules.sh' "$OUTPUT_DIR/.config" || {
  echo "ERRO: hook de instalação dos módulos P5 não está configurado." >&2
  exit 25
}
# Rootfs is paired with Linux 6.12.121; do not force ext4 feature exclusions for 3.1.10.
grep -Fqx 'BR2_TARGET_ROOTFS_EXT2_SIZE="512M"' "$OUTPUT_DIR/.config" || {
  echo "ERRO: imagem ext4 deve ser limitada a 512M." >&2
  exit 12
}

if grep -q '^BR2_LINUX_KERNEL=y' "$OUTPUT_DIR/.config"; then
  echo "ERRO: kernel não deve ser gerado neste artefato." >&2
  exit 4
fi

# Prefetch GCC in bounded HTTP ranges. The runner connection can stall on
# a single 84 MiB transfer; Buildroot will consume this verified dl cache file.
GCC_VERSION="13.4.0"
GCC_SIZE="88530720"
GCC_SHA512="9b4b83ecf51ef355b868608b8d257b2fa435c06d2719cb86657a7c2c2a0828ff4ce04e9bac1055bbcad8ed5b4da524cafaef654785e23a50233d95d89201e35f"
GCC_URL="https://ftp.gnu.org/gnu/gcc/gcc-${GCC_VERSION}/gcc-${GCC_VERSION}.tar.xz"
GCC_CACHE="$DL_DIR/gcc/gcc-${GCC_VERSION}.tar.xz"
mkdir -p "$(dirname "$GCC_CACHE")"
if [[ ! -s "$GCC_CACHE" ]] || ! echo "$GCC_SHA512  $GCC_CACHE" | sha512sum -c - >/dev/null 2>&1; then
  rm -f "$GCC_CACHE" "$GCC_CACHE.part"
  CHUNK_SIZE=10485760
  for ((start=0; start<GCC_SIZE; start+=CHUNK_SIZE)); do
    end=$((start + CHUNK_SIZE - 1))
    (( end >= GCC_SIZE )) && end=$((GCC_SIZE - 1))
    part="$RUNNER_TEMP/gcc-${start}.part"
    curl --fail --location --retry 5 --retry-all-errors --connect-timeout 15 --max-time 180 \
      --range "${start}-${end}" "$GCC_URL" --output "$part"
    expected=$((end - start + 1))
    actual="$(stat -c %s "$part")"
    [[ "$actual" -eq "$expected" ]] || {
      echo "ERRO: chunk GCC inválido (${start}-${end}: ${actual}/${expected})." >&2
      exit 16
    }
    cat "$part" >> "$GCC_CACHE.part"
    rm -f "$part"
  done
  [[ "$(stat -c %s "$GCC_CACHE.part")" -eq "$GCC_SIZE" ]] || {
    echo "ERRO: tamanho final do GCC incorreto." >&2
    exit 17
  }
  echo "$GCC_SHA512  $GCC_CACHE.part" | sha512sum -c -
  mv "$GCC_CACHE.part" "$GCC_CACHE"
fi

# zlib.net served a 12 KiB HTML page instead of the pinned archive in CI.
# Prefetch the official upstream GitHub release and keep Buildroot's SHA-256 gate.
ZLIB_VERSION="1.4"
ZLIB_SHA256="4f11c512053d7bab8d9e9b89bde3575add3e4c50a383b42ef6cb837035fc5a7c"
ZLIB_URL="https://github.com/madler/zlib/releases/download/v1.4/zlib-1.4.tar.xz"
ZLIB_CACHE="$DL_DIR/libzlib/zlib-${ZLIB_VERSION}.tar.xz"
mkdir -p "$(dirname "$ZLIB_CACHE")"
if [[ ! -s "$ZLIB_CACHE" ]] || ! echo "$ZLIB_SHA256  $ZLIB_CACHE" | sha256sum -c - >/dev/null 2>&1; then
  rm -f "$ZLIB_CACHE" "$ZLIB_CACHE.part"
  curl --fail --location --retry 5 --retry-all-errors --connect-timeout 15 --max-time 180 \
    "$ZLIB_URL" --output "$ZLIB_CACHE.part"
  echo "$ZLIB_SHA256  $ZLIB_CACHE.part" | sha256sum -c -
  mv "$ZLIB_CACHE.part" "$ZLIB_CACHE"
fi
# Keep the alternate default DL subdirectory populated for host/target package variants.
ZLIB_ALT_CACHE="$DL_DIR/zlib/zlib-${ZLIB_VERSION}.tar.xz"
mkdir -p "$(dirname "$ZLIB_ALT_CACHE")"
if [[ ! -s "$ZLIB_ALT_CACHE" ]] || ! echo "$ZLIB_SHA256  $ZLIB_ALT_CACHE" | sha256sum -c - >/dev/null 2>&1; then
  cp "$ZLIB_CACHE" "$ZLIB_ALT_CACHE"
fi

make -C "$BUILDROOT_DIR" O="$OUTPUT_DIR" BR2_EXTERNAL="$EXTERNAL" BR2_DL_DIR="$DL_DIR" -j"${JOBS:-2}" rootfs-tar rootfs-cpio rootfs-ext2

ROOTFS="$OUTPUT_DIR/images/rootfs.tar"
INITRAMFS="$OUTPUT_DIR/images/rootfs.cpio.gz"
SYSTEM_IMAGE="$OUTPUT_DIR/images/rootfs.ext4"
[[ -s "$ROOTFS" ]] || { echo "ERRO: rootfs.tar não foi gerado." >&2; exit 5; }
[[ -s "$INITRAMFS" ]] || { echo "ERRO: rootfs.cpio.gz não foi gerado." >&2; exit 9; }
[[ -s "$SYSTEM_IMAGE" ]] || { echo "ERRO: rootfs.ext4 não foi gerado." >&2; exit 10; }
[[ "$(stat -c %s "$SYSTEM_IMAGE")" -le 699744256 ]] || { echo "ERRO: system image excede a partição P5 /system conhecida." >&2; exit 11; }
EXT4_FEATURES="$(tune2fs -l "$SYSTEM_IMAGE" | awk -F: '/Filesystem features/ { print $2 }')"
echo "EXT4 features for Linux 6.12.121: $EXT4_FEATURES"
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
