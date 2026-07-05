#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."

rm -rf build/iso_root
mkdir -p build/iso_root/boot/limine
mkdir -p build/iso_root/EFI/BOOT

cp build/kernel.elf           build/iso_root/boot/kernel.elf
cp limine/limine-bios.sys     build/iso_root/boot/limine/
cp limine/limine-bios-cd.bin  build/iso_root/boot/limine/
cp limine/limine-uefi-cd.bin  build/iso_root/boot/limine/
cp limine/BOOTX64.EFI         build/iso_root/EFI/BOOT/

printf 'timeout=3\n\n:MCSOS M9\n    protocol=limine\n    kernel_path=boot():/boot/kernel.elf\n    kaslr=no\n' \
  > build/iso_root/boot/limine/limine.conf

cp build/iso_root/boot/limine/limine.conf build/iso_root/limine.conf

xorriso -as mkisofs \
  -b boot/limine/limine-bios-cd.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part --efi-boot-image \
  -isohybrid-gpt-basdat \
  -o build/mcsos.iso \
  build/iso_root

limine/limine bios-install build/mcsos.iso
echo "[OK] ISO siap: build/mcsos.iso"
