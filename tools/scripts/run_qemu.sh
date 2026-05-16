#!/usr/bin/env bash
set -euo pipefail

ISO="build/mcsos.iso"
LOG="build/qemu-serial.log"
OVMF_VARS="build/OVMF_VARS.fd"

find_first() {
  for f in "$@"; do
    if [ -f "$f" ]; then
      printf '%s\n' "$f"
      return 0
    fi
  done
  return 1
}

OVMF_CODE="$(find_first \
  /usr/share/OVMF/OVMF_CODE_4M.fd \
  /usr/share/OVMF/OVMF_CODE.fd \
  /usr/share/edk2/ovmf/OVMF_CODE.fd \
  /usr/share/qemu/OVMF_CODE.fd || true)"

OVMF_VARS_TEMPLATE="$(find_first \
  /usr/share/OVMF/OVMF_VARS_4M.fd \
  /usr/share/OVMF/OVMF_VARS.fd \
  /usr/share/edk2/ovmf/OVMF_VARS.fd \
  /usr/share/qemu/OVMF_VARS.fd || true)"

if [ ! -f "$ISO" ]; then
  echo "ERROR: $ISO tidak ditemukan." >&2
  exit 1
fi

if [ -z "$OVMF_CODE" ]; then
  echo "ERROR: OVMF_CODE tidak ditemukan." >&2
  exit 1
fi

rm -f "$LOG"
mkdir -p build

if [ -n "$OVMF_VARS_TEMPLATE" ]; then
  cp "$OVMF_VARS_TEMPLATE" "$OVMF_VARS"
  timeout 15s qemu-system-x86_64 \
    -machine q35 \
    -cpu qemu64 \
    -m 512M \
    -chardev "file,id=ser0,path=$LOG" \
    -device isa-serial,chardev=ser0,index=0 \
    -display none \
    -monitor none \
    -no-reboot \
    -no-shutdown \
    -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
    -drive "if=pflash,format=raw,file=$OVMF_VARS" \
    -cdrom "$ISO" || true
else
  timeout 15s qemu-system-x86_64 \
    -machine q35 \
    -cpu qemu64 \
    -m 512M \
    -chardev "file,id=ser0,path=$LOG" \
    -device isa-serial,chardev=ser0,index=0 \
    -display none \
    -monitor none \
    -no-reboot \
    -no-shutdown \
    -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
    -cdrom "$ISO" || true
fi

if [ ! -s "$LOG" ]; then
  echo "ERROR: serial log kosong: $LOG" >&2
  exit 1
fi

grep -q 'MCSOS 260502 M2 boot path entered' "$LOG" || { echo "ERROR: marker 1 tidak ditemukan"; exit 1; }
grep -q '\[M2\] early serial online' "$LOG" || { echo "ERROR: marker 2 tidak ditemukan"; exit 1; }
grep -q '\[M2\] kernel reached controlled halt loop' "$LOG" || { echo "ERROR: marker 3 tidak ditemukan"; exit 1; }

echo "OK: QEMU serial log valid: $LOG"
