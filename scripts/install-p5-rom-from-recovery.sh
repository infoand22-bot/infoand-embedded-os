#!/sbin/sh
set -eu

BOOT_IMG="./boot.img"
SYSTEM_IMG="./system.img"
BOOT_PART="${INFOAND_P5_BOOT_PART:-}"
SYSTEM_PART="${INFOAND_P5_SYSTEM_PART:-}"
BACKUP_MOUNT="${BACKUP_MOUNT:-/external_sd}"

fail() {
  echo "ERRO: $*" >&2
  exit 1
}

[ "$(id -u)" = "0" ] || fail "execute como root no recovery."
command -v getprop >/dev/null 2>&1 || fail "getprop indisponível."
[ -n "$BOOT_PART" ] && [ -n "$SYSTEM_PART" ] || fail "defina INFOAND_P5_BOOT_PART e INFOAND_P5_SYSTEM_PART após validar o mapa real de partições."
[ "$BOOT_PART" != "$SYSTEM_PART" ] || fail "boot e system não podem apontar para a mesma partição."

DEVICE="$(getprop ro.product.device 2>/dev/null || true)"
MODEL="$(getprop ro.product.model 2>/dev/null || true)"
case "$DEVICE:$MODEL" in
  p5:*|*:GT-P7300*) ;;
  *) fail "dispositivo não confirmado como GT-P7300/p5 (device=$DEVICE model=$MODEL)." ;;
esac

[ -f "$BOOT_IMG" ] && [ -s "$BOOT_IMG" ] || fail "boot.img ausente."
[ -f "$SYSTEM_IMG" ] && [ -s "$SYSTEM_IMG" ] || fail "system.img ausente."
[ -b "$BOOT_PART" ] && [ -b "$SYSTEM_PART" ] || fail "partições P5 não encontradas."
command -v blockdev >/dev/null 2>&1 || fail "blockdev indisponível."
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum indisponível."
command -v dd >/dev/null 2>&1 || fail "dd indisponível."

BOOT_BYTES="$(blockdev --getsize64 "$BOOT_PART")"
SYSTEM_BYTES="$(blockdev --getsize64 "$SYSTEM_PART")"
BOOT_IMAGE_BYTES="$(wc -c < "$BOOT_IMG" | tr -d ' ')"
SYSTEM_IMAGE_BYTES="$(wc -c < "$SYSTEM_IMG" | tr -d ' ')"

[ "$BOOT_IMAGE_BYTES" -le "$BOOT_BYTES" ] || fail "boot.img excede a partição boot."
[ "$SYSTEM_IMAGE_BYTES" -le "$SYSTEM_BYTES" ] || fail "system.img excede a partição system."

[ -f ./SHA256SUMS ] || fail "SHA256SUMS ausente; execute na pasta extraída da ROM."
sha256sum -c ./SHA256SUMS || fail "falha na verificação SHA-256."

[ -f ./INSTALLATION-STATUS.txt ] || fail "INSTALLATION-STATUS.txt ausente."
grep -Fqx "INSTALLATION-STATUS: CLEARED FOR FLASHING" ./INSTALLATION-STATUS.txt || fail "pacote ainda não foi homologado para flash; nenhuma partição foi alterada."

grep -q ' /external_sd ' /proc/mounts || grep -q " $BACKUP_MOUNT " /proc/mounts || fail "cartão SD externo não está montado em $BACKUP_MOUNT."
[ -d "$BACKUP_MOUNT" ] || fail "ponto de backup inexistente: $BACKUP_MOUNT."
command -v df >/dev/null 2>&1 || fail "df indisponível."
FREE_KB="$(df -k "$BACKUP_MOUNT" | awk 'NR==2 {print $4}')"
NEEDED_KB="$(( (BOOT_BYTES + SYSTEM_BYTES) / 1024 + 65536 ))"
[ -n "$FREE_KB" ] && [ "$FREE_KB" -ge "$NEEDED_KB" ] || fail "espaço insuficiente no SD para backup integral."

if grep -q ' /system ' /proc/mounts; then
  umount /system || fail "não foi possível desmontar /system."
fi

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_MOUNT/InfoAND-P5-backup-$STAMP"
mkdir -p "$BACKUP_DIR"
echo "Backup original: $BACKUP_DIR"
dd if="$BOOT_PART" of="$BACKUP_DIR/boot-original.img" bs=1M
dd if="$SYSTEM_PART" of="$BACKUP_DIR/system-original.img" bs=1M
sync
[ "$(wc -c < "$BACKUP_DIR/boot-original.img" | tr -d ' ')" = "$BOOT_BYTES" ] || fail "backup boot incompleto."
[ "$(wc -c < "$BACKUP_DIR/system-original.img" | tr -d ' ')" = "$SYSTEM_BYTES" ] || fail "backup system incompleto."
sha256sum "$BACKUP_DIR/boot-original.img" "$BACKUP_DIR/system-original.img" > "$BACKUP_DIR/SHA256SUMS"
(cd "$BACKUP_DIR" && sha256sum -c SHA256SUMS) || fail "backup original não passou na verificação SHA-256."

echo
echo "Dispositivo: $DEVICE / $MODEL"
echo "boot.img: $BOOT_IMAGE_BYTES bytes / partição: $BOOT_BYTES bytes"
echo "system.img: $SYSTEM_IMAGE_BYTES bytes / partição: $SYSTEM_BYTES bytes"
echo "Backup concluído em: $BACKUP_DIR"
echo "Para gravar as imagens, digite exatamente INSTALL-INFOAND-P5:"
read CONFIRM
[ "$CONFIRM" = "INSTALL-INFOAND-P5" ] || fail "instalação cancelada; backup preservado."

if ! dd if="$BOOT_IMG" of="$BOOT_PART" bs=1M; then
  echo "Falha ao gravar boot; tentando restaurar backup." >&2
  dd if="$BACKUP_DIR/boot-original.img" of="$BOOT_PART" bs=1M || true
  sync
  fail "gravação do boot falhou; restauração tentada."
fi

if ! dd if="$SYSTEM_IMG" of="$SYSTEM_PART" bs=1M; then
  echo "Falha ao gravar system; restaurando partições originais." >&2
  dd if="$BACKUP_DIR/boot-original.img" of="$BOOT_PART" bs=1M || true
  dd if="$BACKUP_DIR/system-original.img" of="$SYSTEM_PART" bs=1M || true
  sync
  fail "gravação do system falhou; restauração tentada."
fi

sync
echo "Imagens gravadas. Backup original preservado em $BACKUP_DIR."
echo "Reinicie somente depois de confirmar que o recovery continua acessível."
