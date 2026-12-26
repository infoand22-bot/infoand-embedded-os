#!/usr/bin/env bash
set -Eeuo pipefail

TARGET_DIR="${1:?Buildroot post-build: TARGET_DIR ausente}"
ARTIFACT_DIR="${INFOAND_KERNEL_ARTIFACT_DIR:?Defina INFOAND_KERNEL_ARTIFACT_DIR}"
KERNEL_RELEASE_FILE="$ARTIFACT_DIR/kernel-release.txt"
[[ -s "$KERNEL_RELEASE_FILE" ]] || { echo "ERRO: kernel-release.txt ausente." >&2; exit 24; }
KERNEL_RELEASE="$(cat "$KERNEL_RELEASE_FILE")"
[[ "$KERNEL_RELEASE" == "6.12.121" ]] || { echo "ERRO: release do kernel incompatível: $KERNEL_RELEASE" >&2; exit 25; }
MODULE_DIR="$TARGET_DIR/lib/modules/$KERNEL_RELEASE"
SYSTEM_MAP="$ARTIFACT_DIR/System.map"

[[ -s "$SYSTEM_MAP" ]] || { echo "ERRO: System.map do kernel $KERNEL_RELEASE ausente." >&2; exit 20; }
[[ -s "$ARTIFACT_DIR/modules/p5_cmc623.ko" ]] || { echo "ERRO: p5_cmc623.ko ausente." >&2; exit 21; }
[[ -s "$ARTIFACT_DIR/modules/p5_melfas.ko" ]] || { echo "ERRO: p5_melfas.ko ausente." >&2; exit 22; }

install -d "$MODULE_DIR/extra"
install -m 0644 "$ARTIFACT_DIR/modules/p5_cmc623.ko" "$MODULE_DIR/extra/"
install -m 0644 "$ARTIFACT_DIR/modules/p5_melfas.ko" "$MODULE_DIR/extra/"
install -m 0644 "$SYSTEM_MAP" "$MODULE_DIR/System.map"

DEPMOD="${HOST_DIR:-}/sbin/depmod"
if [[ ! -x "$DEPMOD" ]]; then
  DEPMOD="${HOST_DIR:-}/bin/depmod"
fi
if [[ ! -x "$DEPMOD" ]]; then
  DEPMOD="$(command -v depmod || true)"
fi
[[ -n "$DEPMOD" && -x "$DEPMOD" ]] || {
  echo "ERRO: depmod do host Buildroot não encontrado; habilite BR2_PACKAGE_KMOD." >&2
  exit 23
}

"$DEPMOD" -b "$TARGET_DIR" -F "$SYSTEM_MAP" "$KERNEL_RELEASE"
test -s "$MODULE_DIR/modules.dep"
grep -q 'p5_cmc623.ko' "$MODULE_DIR/modules.dep"
grep -q 'p5_melfas.ko' "$MODULE_DIR/modules.dep"
echo "P5_MODULES_INSTALLED=$MODULE_DIR"
