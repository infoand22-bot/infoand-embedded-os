#!/usr/bin/env bash
set -Eeuo pipefail

VERSION="2025.02.20"
BASE_URL="https://buildroot.org/downloads"
ARCHIVE="buildroot-${VERSION}.tar.xz"
WORKDIR="${1:-$PWD/.buildroot-src}"
mkdir -p "$WORKDIR"
WORKDIR="$(cd "$WORKDIR" && pwd)"
DEST="${WORKDIR}/buildroot-${VERSION}"

for cmd in curl xz tar gpg sha256sum; do
  command -v "$cmd" >/dev/null 2>&1 || {
    printf 'ERRO: comando obrigatório ausente: %s\n' "$cmd" >&2
    exit 1
  }
done

cd "$WORKDIR"

if [[ ! -s "$ARCHIVE" ]]; then
  curl --fail --location --retry 3 --output "$ARCHIVE" "$BASE_URL/$ARCHIVE"
fi
if [[ ! -s "$ARCHIVE.sign" ]]; then
  curl --fail --location --retry 3 --output "$ARCHIVE.sign" "$BASE_URL/$ARCHIVE.sign"
fi

printf '\nVerificando assinatura OpenPGP do arquivo oficial...\n'
if ! gpg --verify "$ARCHIVE.sign" "$ARCHIVE"; then
  printf '\nERRO: assinatura não validada pela chave presente no keyring GPG.\n' >&2
  printf 'Importe e confira a impressão digital da chave Buildroot por canal oficial; não ignore esta falha.\n' >&2
  exit 2
fi

printf '\nSHA-256 do arquivo validado:\n'
sha256sum "$ARCHIVE"

if [[ -d "$DEST" ]]; then
  printf '\nFonte já extraída: %s\n' "$DEST"
else
  tar -xJf "$ARCHIVE"
  test -f "$DEST/Makefile"
  printf '\nFonte preparada: %s\n' "$DEST"
fi

printf '\nNenhuma configuração de toolchain/ABI foi escolhida.\n'
printf 'Nenhum kernel, DTB, imagem de boot ou arquivo do tablet foi alterado.\n'
printf 'Esta etapa apenas prepara e autentica a fonte Buildroot.\n'
