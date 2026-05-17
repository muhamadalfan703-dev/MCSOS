
OBJ := $(patsubst %.c,$(BUILD_DIR)/normal/%.o,$(SRC_C))
PANIC_OBJ := $(patsubst %.c,$(BUILD_DIR)/panic/%.o,$(SRC_C))

.PHONY: all build panic inspect audit iso run test clean distclean

all: build inspect

build: $(KERNEL)

panic: $(PANIC_KERNEL)

$(BUILD_DIR)/normal/%.o: %.c
>mkdir -p $(dir $@)
>$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/panic/%.o: %.c
>mkdir -p $(dir $@)
>$(CC) $(PANIC_CFLAGS) -c $< -o $@

$(KERNEL): $(OBJ) linker.ld
>mkdir -p $(BUILD_DIR)
>$(LD) $(LDFLAGS) -Map=$(MAP) -o $@ $(OBJ)

$(PANIC_KERNEL): $(PANIC_OBJ) linker.ld
>mkdir -p $(BUILD_DIR)
>$(LD) $(LDFLAGS) -Map=$(PANIC_MAP) -o $@ $(PANIC_OBJ)

inspect: $(KERNEL)
>$(READELF) -h $(KERNEL) > $(BUILD_DIR)/kernel.readelf.header.txt
>$(READELF) -l $(KERNEL) > $(BUILD_DIR)/kernel.readelf.programs.txt
>$(NM) -n $(KERNEL) > $(SYMS)
>$(OBJDUMP) -d -Mintel $(KERNEL) > $(DISASM)

audit: inspect panic
>! $(NM) -u $(KERNEL) | grep .
>! $(NM) -u $(PANIC_KERNEL) | grep .

iso: $(KERNEL)
>./tools/scripts/make_iso.sh

run: iso
>./tools/scripts/run_qemu.sh

test: run

clean:
>rm -rf $(BUILD_DIR)

distclean: clean
>rm -rf iso_root limine
EOF

head -5 Makefile
make clean
make build
make panic
make inspect
make audit
clang ... -c kernel/core/kmain.c
clang -c kernel/core/kmain.c
clang -Iinclude -c kernel/core/kmain.c
clang -ffreestanding -m64 -Iinclude -c kernel/core/kmain.c -o kmain.o
find . -name cpu.h
clang -Ikernel/arch/x86_64/include -c kernel/core/kmain.c
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -c kernel/core/kmain.c -o kmain.o
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -Ikernel/include -c kernel/core/kmain.c -o kmain.o
find kernel/include -type f
find kernel/arch/x86_64/include -type f
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -Ikernel/include -c kernel/core/kmain.c -o kmain.o
ls -lh kmain.o
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -Ikernel/include -c kernel/core/log.c -o log.o
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -Ikernel/include -c kernel/core/panic.c -o panic.o
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -Ikernel/include -c kernel/core/serial.c -o serial.o
clang -ffreestanding -m64 -Ikernel/arch/x86_64/include -Ikernel/include -c kernel/lib/memory.c -o memory.o
readelf -h kernel.elf
make clean
make build
ls build/
readelf -h build/kernel.elf
make inspect
make audit
grep -n 'kmain\|kernel_panic_at' build/kernel.syms.txt
grep -n 'cli\|hlt' build/kernel.disasm.txt | head
make clean
make build
make panic
make inspect
make audit
nano tools/scripts/m3_audit_elf.sh
chmod +x tools/scripts/m3_audit_elf.sh
make build
./tools/scripts/m3_audit_elf.sh build/kernel.elf
nano tools/scripts/m3_qemu_run.sh
./tools/scripts/m3_qemu_run.sh build/mcsos.iso build/m3_serial.log
chmod +x tools/scripts/*.sh
./tools/scripts/m3_qemu_run.sh build/mcsos.iso build/m3_serial.log
ls build/
./tools/scripts/fetch_limine.sh
make image
cat Makefile
make iso
./tools/scripts/m3_qemu_run.sh build/mcsos.iso build/m3_serial.log
find /usr/share -name 'OVMF*.fd' 2>/dev/null | sort
cat tools/scripts/m3_qemu_run.sh
OVMF_CODE=/usr/share/OVMF/OVMF_CODE_4M.fd OVMF_VARS=/usr/share/OVMF/OVMF_VARS_4M.fd ./tools/scripts/m3_qemu_run.sh build/mcsos.iso build/m3_serial.log
cat build/m3_serial.log
cat configs/limine/limine.conf
grep -r "M3" kernel/core/kmain.c
cat > configs/limine/limine.conf <<'EOF'
timeout: 3
serial: yes

/MCSOS 260502 M3
    protocol: limine
    path: boot():/boot/kernel.elf
    cmdline: mcsos.version=260502 mcsos.milestone=M3 console=serial
EOF

make iso
OVMF_CODE=/usr/share/OVMF/OVMF_CODE_4M.fd OVMF_VARS=/usr/share/OVMF/OVMF_VARS_4M.fd ./tools/scripts/m3_qemu_run.sh build/mcsos.iso build/m3_serial.log
cat kernel/core/kmain.c
cat kernel/core/log.c
cat kernel/include/mcsos/kernel/log.h
cat kernel/core/log.c
cat kernel/include/mcsos/kernel/log.h
cat kernel/core/serial.c
cat linker.ld
readelf -h build/kernel.elf | grep -E 'Entry|Class|Machine'
grep -r "limine" kernel/ --include="*.c" --include="*.h" -l
mkdir -p kernel/arch/x86_64
cat > kernel/arch/x86_64/limine_requests.c <<'EOF'
#include <stdint.h>

/* Limine base revision — wajib ada agar Limine v11 memuat kernel */
__attribute__((used, section(".limine_reqs")))
static volatile uint64_t limine_base_revision[3] = {
    0xf9562b2d5c95a6c8ULL,
    0x6a7b384944536bfcULL,
    3ULL   /* revision 3 */
};

/* Terminal/framebuffer request tidak dipakai M3 — hanya base revision */
EOF

cat > linker.ld <<'EOF'
OUTPUT_FORMAT(elf64-x86-64)
ENTRY(kmain)

PHDRS
{
    text PT_LOAD FLAGS(5);
    rodata PT_LOAD FLAGS(4);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0xffffffff80000000;
    __kernel_start = .;

    .text : ALIGN(4096)
    {
        *(.text .text.*)
    } :text

    .rodata : ALIGN(4096)
    {
        *(.rodata .rodata.*)
        *(.limine_reqs)
    } :rodata

    .data : ALIGN(4096)
    {
        *(.data .data.*)
    } :data

    .bss : ALIGN(4096)
    {
        *(COMMON)
        *(.bss .bss.*)
    } :data

    __kernel_end = .;
}
EOF

make distclean
make build
make iso
OVMF_CODE=/usr/share/OVMF/OVMF_CODE_4M.fd OVMF_VARS=/usr/share/OVMF/OVMF_VARS_4M.fd MCSOS_QEMU_TIMEOUT=20 ./tools/scripts/m3_qemu_run.sh build/mcsos.iso build/m3_serial.log
git add kernel/arch/x86_64/limine_requests.c linker.ld configs/limine/limine.conf
git status --short
git commit -m "M3: add Limine base revision request, fix linker script, update limine.conf"
git rev-parse HEAD
make test
cat tools/scripts/run_qemu.sh
cat > tools/scripts/run_qemu.sh <<'EOF'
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
  timeout 20s qemu-system-x86_64 \
    -machine q35 \
    -cpu qemu64 \
    -m 512M \
    -serial "file:$LOG" \
    -display none \
    -monitor none \
    -no-reboot \
    -no-shutdown \
    -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
    -drive "if=pflash,format=raw,file=$OVMF_VARS" \
    -cdrom "$ISO" || true
else
  timeout 20s qemu-system-x86_64 \
    -machine q35 \
    -cpu qemu64 \
    -m 512M \
    -serial "file:$LOG" \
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

grep -q 'MCSOS 260502 M3 kernel entered' "$LOG" || { echo "ERROR: marker 1 tidak ditemukan"; exit 1; }
grep -q '\[M3\] selftest: basic invariants passed' "$LOG" || { echo "ERROR: marker 2 tidak ditemukan"; exit 1; }
grep -q '\[M3\] ready for QEMU smoke test and GDB audit' "$LOG" || { echo "ERROR: marker 3 tidak ditemukan"; exit 1; }

echo "OK: QEMU serial log valid: $LOG"
EOF

make test
git add kernel/arch/x86_64/limine_requests.c         linker.ld         configs/limine/limine.conf         tools/scripts/run_qemu.sh         tools/scripts/m3_qemu_run.sh
git status --short
git commit -m "M3: fix Limine base revision, linker script, limine.conf, dan run_qemu markers"
git rev-parse HEAD
cat .gitignore
cat > .gitignore <<'EOF'
# Generated build output
build/
iso_root/

# Third party (fetched at build time)
third_party/limine/

# Object and binary files
*.o
*.d

# Configs dikecualikan dari ignore
!configs/
!configs/**
EOF

git add .gitignore
git add -f configs/limine/limine.conf
git add kernel/arch/x86_64/limine_requests.c
git add kernel/arch/x86_64/include/mcsos/arch/cpu.h
git add kernel/core/log.c
git add kernel/core/panic.c
git add kernel/include/
git add tools/scripts/m3_audit_elf.sh
git add tools/scripts/m3_preflight.sh
git add linker.ld
git status --short
git add -f configs/limine/limine.conf
git add kernel/arch/x86_64/limine_requests.c
git add Makefile
git status --short
git check-ignore -v configs/limine/limine.conf
git check-ignore -v kernel/arch/x86_64/limine_requests.c
git ls-files configs/limine/limine.conf
git ls-files kernel/arch/x86_64/limine_requests.c
ls -la configs/limine/
ls -la kernel/arch/x86_64/
git commit -m "M3: add source files, headers, scripts, fix Makefile dan gitignore"
git rev-parse HEAD
git log --oneline -5
make distclean
make build
make iso
make test
pwd
ls -la
test -d .git && echo "OK: repository Git ditemukan"
test -f Makefile && echo "OK: Makefile ditemukan"
test -f linker.ld && echo "OK: linker.ld ditemukan"
git status --short
git log --oneline -5
ls docs 2>/dev/null || true
ls evidence 2>/dev/null || true
cd ~/src
ls -la
test -d .git && echo "OK: Git ditemukan"

























nano kern
nano kernel/arch/x86_64/idt.c
nano kernel/arch/x86_64/isr.S
nano kernel/core/trap.c
nano kernel/core/kmain.c
cat kernel/arch/x86_64/include/mcsos/arch/idt.h | grep -c "uint64_t"
cat kernel/arch/x86_64/include/mcsos/arch/isr.h
nano kernel/core/kmain.c
nano kernel/include/mcsos/kernel/version.h
nano Makefile
grep -c "x86_64_idt_set_gate" kernel/arch/x86_64/idt.c
grep "lidt\|IDT loaded" kernel/arch/x86_64/idt.c
nano kernel/arch/x86_64/isr.S
grep -c "isr_stub_" kernel/arch/x86_64/isr.S
grep "iretq\|isr_common\|x86_64_exception_stubs" kernel/arch/x86_64/isr.S
nano nano kernel/core/trap.c
grep "x86_64_trap_dispatch\|KERNEL_PANIC\|vector == 3" kernel/core/trap.c
nano kernel/core/kmain.c
nano kernel/include/mcsos/kernel/version.h
grep "M4\|idt_init\|idt_limit" kernel/core/kmain.c
grep "MILESTONE" kernel/include/mcsos/kernel/version.h
grep -n "SRC_S\|%.S\|breakpoint\|panic\|iretq\|lidt" Makefile
nano Makefile
grep -n "SRC_S\|%.S\|breakpoint\|iretq\|lidt" Makefile
make clean
make build
cat -A Makefile | sed -n '40,50p'
cat -A Makefile | sed -n '1,5p'
sed -i '1s/^RECIPEPREFIX/.RECIPEPREFIX/' Makefile
cat -A Makefile | sed -n '1,3p'
make clean
make build
make breakpoint
make panic
make inspect
nm -n build/kernel.elf | grep -E 'x86_64_idt_init|x86_64_trap_dispatch|x86_64_exception_stubs|isr_stub_14'
objdump -d -Mintel build/kernel.elf | grep -E 'lidt|iretq' | head -10
nm -u build/kernel.elf
ls tools/scripts/
ls limine/ 2>/dev/null || echo "limine dir tidak ada"
cat limine.conf 2>/dev/null || find . -name "limine.conf" | head -5
cat tools/scripts/make_iso.sh
ls iso_root/boot/limine/
bash tools/scripts/make_iso.sh
nano tools/scripts/m4_qemu_run.sh
chmod +x tools/scripts/m4_qemu_run.sh
tools/scripts/m4_qemu_run.sh
cat build/m4-qemu-serial.log
make clean && make audit
nano tools/scripts/m4_collect_evidence.sh
chmod +x tools/scripts/m4_collect_evidence.sh
tools/scripts/m4_collect_evidence.sh
cat evidence/M4/manifest.txt
git add kernel/arch/x86_64/idt.c
git add kernel/arch/x86_64/isr.S
git add kernel/arch/x86_64/include/mcsos/arch/idt.h
git add kernel/arch/x86_64/include/mcsos/arch/isr.h
git add kernel/core/trap.c
git add kernel/core/kmain.c
git add kernel/include/mcsos/kernel/version.h
git add Makefile
git add tools/scripts/
git add evidence/M4/
git status --short
rm nano
git commit -m "M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence"
git log --oneline -4
cp build/kernel.breakpoint.elf iso_root/boot/kernel.elf
bash tools/scripts/make_iso.sh
tools/scripts/m4_qemu_run.sh build/mcsos.iso build/m4-breakpoint.log
cat build/m4-breakpoint.log
cp build/kernel.breakpoint.elf iso_root/boot/kernel.elf
xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image --protective-msdos-label   iso_root -o build/mcsos-bp.iso
third_party/limine/limine bios-install build/mcsos-bp.iso
tools/scripts/m4_qemu_run.sh build/mcsos-bp.iso build/m4-breakpoint2.log
cat build/m4-breakpoint2.log
cp build/m4-breakpoint2.log evidence/M4/m4-breakpoint.log
git add evidence/M4/m4-breakpoint.log
git commit -m "M4: add breakpoint exception path evidence log"
git log --oneline -3
cd ~/src/mcsos
git status --short
git branch
git checkout -b praktikum/m5-timer-irq
git branch --show-current
make clean
mkdir -p include src scripts
touch include/io.h
touch include/pic.h
touch include/pit.h
touch src/pic.c
touch src/pit.c
nano include/io.h
nano include/pic.h
nano src/pic.c
nano include/pit.h
nano src/pit.c
nano Makefile
make clean
make all
find kernel -name "*.c"
find kernel -name "*.h"
mkdir -p kernel/arch/x86_64/include/mcsos/arch
nano kernel/arch/x86_64/include/mcsos/arch/pic.h
nano kernel/arch/x86_64/include/mcsos/arch/pit.h
nano kernel/arch/x86_64/pic.c
nano kernel/arch/x86_64/pit.c
nano Makefile
make clean
make all
nl -ba Makefile | sed -n '100,120p'
nano Makefile
grep -n "pic.c\|pit.c\|isr.S" Makefile
nl -ba Makefile | sed -n '1,80p'
find kernel -name "pic.c" -o -name "pit.c"
make clean
make all
nano kernel/arch/x86_64/pit.c
void timer_on_irq0(void) {
}
void timer_on_irq0(void) {
}
nano kernel/arch/x86_64/pit.c
make clean
make all
sed -n '1,240p' kernel/arch/x86_64/isr.S
sed -n '1,240p' kernel/core/trap.c
sed -n '1,240p' kernel/arch/x86_64/idt.c
sed -n '1,240p' kernel/core/kmain.c
nano kernel/arch/x86_64/isr.S
nano kernel/arch/x86_64/include/mcsos/arch/isr.h
nano kernel/arch/x86_64/idt.c
make clean
make all
nano kernel/arch/x86_64/idt.c
make clean
make all
.global x86_64_irq_stubs
.type x86_64_irq_stubs, @object
.align 8
x86_64_irq_stubs:
.size x86_64_irq_stubs, . - x86_64_irq_stubs
nano kernel/arch/x86_64/isr.S
make clean
make all
nano kernel/arch/x86_64/isr.S
make clean
make all
nano kernel/arch/x86_64/isr.S
make clean
make all
tail -n 60 kernel/arch/x86_64/isr.S
nano kernel/arch/x86_64/isr.S
make clean
make all
nm -n build/kernel.elf | grep irq
nm -n build/kernel.elf | grep pit
nm -n build/kernel.elf | grep pic
qemu-system-x86_64 -kernel build/kernel.elf -serial stdio
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
mkdir -p build/iso_root/boot
mkdir -p build/iso_root/boot/limine
cp build/kernel.elf build/iso_root/boot/
ls limine
apt update
apt install -y git clang lld xorriso make nasm
cd ~/src/mcsos
git clone https://github.com/limine-bootloader/limine.git --branch=v7.x-binary --depth=1
cd limine
make
cd ~/src/mcsos
ls limine
mkdir -p build/iso_root/boot
mkdir -p build/iso_root/boot/limine
cp build/kernel.elf build/iso_root/boot/
nano build/iso_root/boot/limine/limine.conf
cp limine/limine-bios.sys build/iso_root/boot/limine/
cp limine/limine-bios-cd.bin build/iso_root/boot/limine/
cp limine/limine-uefi-cd.bin build/iso_root/boot/limine/
xorriso -as mkisofs -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table --efi-boot boot/limine/limine-uefi-cd.bin -efi-boot-part -efi-boot-image --protective-msdos-label build/iso_root -o build/mcsos.iso
./limine/limine bios-install build/mcsos.iso
ls build
xorriso -as mkisofs -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table --efi-boot boot/limine/limine-uefi-cd.bin -efi-boot-part -efi-boot-image --protective-msdos-label build/iso_root -o build/mcsos.iso
ls build/iso_root/boot/limine
cp limine/limine-bios.sys build/iso_root/boot/limine/
cp limine/limine-bios-cd.bin build/iso_root/boot/limine/
cp limine/limine-uefi-cd.bin build/iso_root/boot/limine/
ls -lah build/iso_root/boot/limine
./limine/limine bios-install build/mcsos.iso
ls -lah build/mcsos.iso
xorriso -as mkisofs -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
ls -lah build/mcsos.iso
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
cp build/iso_root/boot/limine/limine.conf build/iso_root/boot/
rm -f build/mcsos.iso
xorriso -as mkisofs -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
cat build/iso_root/boot/limine.conf
tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
ls -lah build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio -no-reboot -no-shutdown
/limine.conf
cp build/iso_root/boot/limine.conf build/iso_root/
tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio -no-reboot -no-shutdown
nano  build/iso_root/limine.conf
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
rm -f build/mcsos.iso
cat build/iso_root/limine.conf
cp build/iso_root/limine.conf build/iso_root/boot/limine.conf
tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
ls -lah build/mcsos.iso
xorriso -indev build/mcsos.iso -find /
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
nano build/iso_root/limine.conf
cp build/iso_root/limine.conf build/iso_root/boot/limine.conf
rm -rf build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
stat build/mcsos.iso
cat > build/iso_root/limine.conf << 'EOF'
TIMEOUT=5

: MCSOS
PROTOCOL=limine
KERNEL_PATH=boot:///boot/kernel.elf
EOF

cp build/iso_root/limine.conf build/iso_root/boot/limine.conf
cat build/iso_root/limine.conf
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
rm -f build/iso_root/limine.conf
rm -f build/iso_root/boot/limine.conf
cat > build/iso_root/boot/limine/limine.conf << 'EOF'
TIMEOUT=5

: MCSOS
PROTOCOL=limine
KERNEL_PATH=boot:///boot/kernel.elf
EOF

tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
rm -f build/iso_root/limine.conf
rm -f build/iso_root/boot/limine.conf
cat > build/iso_root/boot/limine/limine.conf << 'EOF'
TIMEOUT=5

: MCSOS
PROTOCOL=limine
KERNEL_PATH=boot:///boot/kernel.elf
EOF

rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
nano build/iso_root/boot/limine/limine.conf
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
xorriso -indev build/mcsos.iso -find /
xorriso -indev build/mcsos.iso -cat /boot/limine/limine.conf
TIMEOUT=0
ENTRY MCSOS {
}
nano build/iso_root/boot/limine/limine.conf
cat build/iso_root/boot/limine/limine.conf
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
nano build/iso_root/boot/limine/limine.conf 
cat build/iso_root/boot/limine/limine.conf
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
/* cpu_sti(); */
x86_64_idt_init();
cpu_sti();
qemu-system-x86_64 -cdrom build/mcsos.iso -boot d -serial stdio
/boot/limine/limine.conf
cat > build/iso_root/boot/limine/limine.conf << 'EOF'
TIMEOUT=0

/MCSOS
    PROTOCOL=limine
    KERNEL_PATH=boot:///boot/kernel.elf
EOF

rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
./limine/limine --version
nano build/iso_root/boot/limine/limine.conf
rm -f build/iso_root/limine.conf
tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table -o build/mcsos.iso build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio
cat build/iso_root/boot/limine/limine.conf
timeout: 5
/MCSOS M5
cat > build/iso_root/boot/limine/limine.conf << 'EOF'
timeout: 5

/MCSOS M5
    protocol: limine
    kernel_path: boot():/boot/kernel.elf
    kaslr: no
EOF

cat build/iso_root/boot/limine/limine.conf
rm -f build/mcsos.iso
xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -o build/mcsos.iso   build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64   -M q35   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
ls -la limine/
# Salin limine-bios.sys ke root iso_root juga
cp limine/limine-bios.sys build/iso_root/
# Cek struktur sekarang
tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   --protective-msdos-label   -o build/mcsos.iso   build/iso_root
./limine/limine bios-install build/mcsos.iso
qemu-system-x86_64   -M q35   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
ls /usr/share/ovmf/ 2>/dev/null || ls /usr/share/qemu/ 2>/dev/null | grep -i ovmf
rm -f build/mcsos.iso
xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -eltorito-alt-boot   -e boot/limine/limine-uefi-cd.bin   -no-emul-boot   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
cp build/iso_root/boot/limine/limine.conf build/iso_root/limine.conf
tree build/iso_root
rm -f build/mcsos.iso
xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -eltorito-alt-boot   -e boot/limine/limine-uefi-cd.bin   -no-emul-boot   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -eltorito-alt-boot   -e boot/limine/limine-uefi-cd.bin   -no-emul-boot   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root && echo "=== ISO BUILT ===" && ls -lah build/mcsos.iso && cat build/iso_root/limine.conf && qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
# Buat struktur EFI yang benar
mkdir -p build/iso_root/EFI/BOOT
cp limine/BOOTX64.EFI build/iso_root/EFI/BOOT/
# Cek apakah file EFI tersedia
ls limine/*.EFI 2>/dev/null || ls limine/*.efi 2>/dev/null || echo "File EFI tidak ditemukan, cek folder limine/"
ls -la limine/
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -eltorito-alt-boot   -e boot/limine/limine-uefi-cd.bin   -no-emul-boot   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root && qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -drive file=build/mcsos.iso,media=cdrom,if=ide   -serial stdio   -no-reboot   -no-shutdown
tree build/iso_root
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -o build/mcsos.iso   build/iso_root && ./limine/limine bios-install build/mcsos.iso && qemu-system-x86_64   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
file build/iso_root/boot/kernel.elf
readelf -h build/iso_root/boot/kernel.elf | head -15
cat > build/iso_root/limine.conf << 'EOF'
serial: yes
timeout: 5

/MCSOS M5
    protocol: limine
    kernel_path: boot():/boot/kernel.elf
    kaslr: no
EOF

rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -o build/mcsos.iso   build/iso_root && ./limine/limine bios-install build/mcsos.iso && qemu-system-x86_64   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
./limine/limine bios-install --dry-run build/mcsos.iso 2>&1 || true
ls -lah build/mcsos.iso
isoinfo -l -i build/mcsos.iso | grep -i limine
qemu-system-x86_64   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -monitor telnet:127.0.0.1:1234,server,nowait   2>&1
telnet 127.0.0.1 1234
./limine/limine --version
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -hfsplus   -apm-block-size 2048   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part   --efi-boot-image   --protective-msdos-label   build/iso_root   -o build/mcsos.iso && ./limine/limine bios-install build/mcsos.iso && qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -debugcon stdio   -no-reboot   -no-shutdown
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -display sdl
cp limine/limine-bios.sys build/iso_root/
cp build/iso_root/boot/limine/limine.conf build/iso_root/limine.conf
tree build/iso_root
cat build/iso_root/limine.conf
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -hfsplus   -apm-block-size 2048   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part   --efi-boot-image   --protective-msdos-label   build/iso_root   -o build/mcsos.iso && ./limine/limine bios-install build/mcsos.iso && qemu-system-x86_64   -M q35   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -display sdl
file build/iso_root/EFI/BOOT/BOOTX64.EFI
sha256sum build/iso_root/EFI/BOOT/BOOTX64.EFI
sha256sum limine/BOOTX64.EFI
xorriso --version
xorriso -as mkisofs --help 2>&1 | grep -i hfsplus
dd if=/dev/zero of=build/mcsos.img bs=1M count=64
sgdisk -n 1:2048:131071 -t 1:ef00 -c 1:"EFI System" build/mcsos.img
LOOP=$(losetup -f --show -P build/mcsos.img)
echo "Loop device: $LOOP"
mkfs.fat -F 32 ${LOOP}p1
mkdir -p /tmp/esp
mount ${LOOP}p1 /tmp/esp
mkdir -p /tmp/esp/EFI/BOOT
mkdir -p /tmp/esp/boot/limine
cp limine/BOOTX64.EFI /tmp/esp/EFI/BOOT/
cp limine/limine-bios.sys /tmp/esp/
cp build/iso_root/boot/limine/limine.conf /tmp/esp/limine.conf
cp build/iso_root/boot/kernel.elf /tmp/esp/boot/kernel.elf
cat /tmp/esp/limine.conf
umount /tmp/esp
losetup -d $LOOP
./limine/limine bios-install build/mcsos.img
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -drive file=build/mcsos.img,format=raw   -serial stdio   -no-reboot   -no-shutdown   -display sdl
command -v sgdisk || echo "sgdisk tidak ada"
fdisk -l build/mcsos.img
sudo apt install -y gdisk
rm -f build/mcsos.img
dd if=/dev/zero of=build/mcsos.img bs=1M count=64
sgdisk -n 1:2048:131071 -t 1:ef00 build/mcsos.img
fdisk -l build/mcsos.img
(echo g; echo n; echo 1; echo 2048; echo 131039; echo t; echo 1; echo w) | fdisk build/mcsos.img
fdisk -l build/mcsos.img
sudo apt install -y mtools
rm -f build/mcsos.img
dd if=/dev/zero of=build/mcsos.img bs=1M count=64
mformat -i build/mcsos.img -F ::
mmd -i build/mcsos.img ::EFI
mmd -i build/mcsos.img ::EFI/BOOT
mmd -i build/mcsos.img ::boot
mmd -i build/mcsos.img ::boot/limine
# Copy file-file penting
mcopy -i build/mcsos.img limine/BOOTX64.EFI ::EFI/BOOT/BOOTX64.EFI
mcopy -i build/mcsos.img limine/limine-bios.sys ::limine-bios.sys
mcopy -i build/mcsos.img build/iso_root/limine.conf ::limine.conf
mcopy -i build/mcsos.img build/iso_root/boot/kernel.elf ::boot/kernel.elf
# Verifikasi isi image
mdir -i build/mcsos.img ::
ls -lah build/iso_root/boot/kernel.elf
mdir -i build/mcsos.img ::boot/
mcopy -v -i build/mcsos.img build/iso_root/boot/kernel.elf ::boot/kernel.elf
mdir -i build/mcsos.img ::boot/
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -drive file=build/mcsos.img,format=raw,if=ide   -serial stdio   -no-reboot   -no-shutdown   -display sdl
nano limine.conf
xorriso -indev myos.iso -ls /
7z l myos.iso
rm -f build/mcsos.iso build/mcsos.img
tree build/iso_root
cat build/iso_root/limine.conf
cat build/iso_root/boot/limine/limine.conf
nano limine.conf
cat -A build/iso_root/limine.conf
nano build/iso_root/limine.conf
cat > build/iso_root/limine.conf << 'EOF'
timeout: 5

/MCSOS M5
    protocol: limine
    kernel_path: boot():/boot/kernel.elf
EOF

cp build/iso_root/limine.conf build/iso_root/boot/limine/limine.conf
cat -A build/iso_root/limine.conf
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -hfsplus   -apm-block-size 2048   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part   --efi-boot-image   --protective-msdos-label   build/iso_root   -o build/mcsos.iso && ./limine/limine bios-install build/mcsos.iso && qemu-system-x86_64   -M q35   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -display sdl
strings build/mcsos.iso | grep -A5 "timeout"
strings build/mcsos.iso | grep -A5 "MCSOS"
strings build/mcsos.iso | grep "kernel_path"
rm -f build/mcsos.img
dd if=/dev/zero of=build/mcsos.img bs=1M count=64
printf "o\nn\np\n1\n2048\n\na\nt\nb\nw\n" | fdisk build/mcsos.img
sudo losetup -o 1048576 /dev/loop0 build/mcsos.img
sudo mkfs.fat -F 32 /dev/loop0
sudo mkdir -p /mnt/mcsos
sudo mount /dev/loop0 /mnt/mcsos
sudo mkdir -p /mnt/mcsos/EFI/BOOT
sudo mkdir -p /mnt/mcsos/boot/limine
sudo cp limine/BOOTX64.EFI /mnt/mcsos/EFI/BOOT/
sudo cp limine/limine-bios.sys /mnt/mcsos/
sudo cp build/iso_root/limine.conf /mnt/mcsos/
sudo cp build/iso_root/boot/kernel.elf /mnt/mcsos/boot/
ls -la /mnt/mcsos/
cat /mnt/mcsos/limine.conf
sudo umount /mnt/mcsos
sudo losetup -d /dev/loop0
./limine/limine bios-install build/mcsos.img
qemu-system-x86_64   -M q35   -m 256M   -bios /usr/share/ovmf/OVMF.fd   -drive file=build/mcsos.img,format=raw   -serial stdio   -no-reboot   -no-shutdown   -display sdl
git branch --show-current
ls src/
ls include/
make grade 2>&1 | tail -30
ls src/
ls include/
cat Makefile
find . -name "*.c" -o -name "*.S" -o -name "*.h" | grep -v build | grep -v limine | grep -v ".git"
make clean && make all 2>&1
cp build/kernel.elf build/iso_root/boot/kernel.elf
mkdir -p build/iso_root/boot/limine
mkdir -p build/iso_root/EFI/BOOT
cp build/kernel.elf build/iso_root/boot/kernel.elf
cp limine/limine-bios-cd.bin build/iso_root/boot/limine/
cp limine/limine-bios.sys build/iso_root/boot/limine/
cp limine/limine-uefi-cd.bin build/iso_root/boot/limine/
cp limine/BOOTX64.EFI build/iso_root/EFI/BOOT/
cp limine/limine-bios.sys build/iso_root/
cat > build/iso_root/limine.conf << 'EOF'
timeout: 5

/MCSOS M5
    protocol: limine
    kernel_path: boot():/boot/kernel.elf

cat > build/iso_root/limine.conf << 'EOF'
timeout: 5

/MCSOS M5
    protocol: limine
    kernel_path: boot():/boot/kernel.elf
EOF

cat > build/iso_root/limine.conf << 'EOF'
timeout: 5

/MCSOS M5
    protocol: limine
    kernel_path: boot():/boot/kernel.elf
EOF

cp build/iso_root/limine.conf build/iso_root/boot/limine/limine.conf
tree build/iso_root
rm -f build/mcsos.iso && xorriso -as mkisofs   -R -r -J   -b boot/limine/limine-bios-cd.bin   -no-emul-boot   -boot-load-size 4   -boot-info-table   -hfsplus   -apm-block-size 2048   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part   --efi-boot-image   --protective-msdos-label   build/iso_root   -o build/mcsos.iso && ./limine/limine bios-install build/mcsos.iso && qemu-system-x86_64   -M q35   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -display sdl
rm -rf limine
git clone https://github.com/limine-bootloader/limine.git   --branch=v5.x-branch-binary   --depth=1
make -C limine
./limine/limine --version
ls limine/limine
ls limine/limine-deploy
limine.cfg
boot/limine/
build/mcsos.iso
tree -L 3 ~/src/mcsos
src/
build/
limine/
kernel/
limine.cfg
Makefile
ls -R
ls build
ls kernel
ls src
cat limine.cfg
ls -R
ls
ls build
cat limine.cfg
cat Makefile
ls build
/boot/kernel.elf
ls iso_root/boot
qemu-system-x86_64 -cdrom build/mcsos.iso -m 512M -debugcon stdio
ls build
cat limine.cfg
Branch praktikum/m5-timer-irq sudah dibuat
cd ~/mcsos
git checkout -b praktikum/m5-timer-irq
find ~ -name ".git" -maxdepth 4 -type d 2>/dev/null
ls ~
cd ~/src/mcsos
git status --short
git checkout -b praktikum/m5-timer-irq
git checkout praktikum/m5-timer-irq
git branch --show-current
make clean && make all 2>&1 | tail -20
nm -u build/kernel.elf
nm -n build/kernel.elf | grep -E "pic_remap|pit_configure|timer_on_irq0|isr_stub_32"
objdump -d -Mintel build/kernel.elf | grep -E "outb|sti|hlt" | head -10
objdump -d -Mintel build/kernel.elf | grep -E "^\s+[0-9a-f]+:\s+(fb|f4)\s" | head -10
cat kernel/core/kmain.c
cat kernel/arch/x86_64/include/mcsos/arch/cpu.h
sed -i 's/static inline void cpu_cli/static inline void cpu_sti(void) {\n    __asm__ volatile ("sti" : : : "memory");\n}\nstatic inline void cpu_cli/' kernel/arch/x86_64/include/mcsos/arch/cpu.h
cat kernel/arch/x86_64/include/mcsos/arch/pic.h
cat kernel/arch/x86_64/include/mcsos/arch/pit.h
nano kernel/core/kmain.c
make clean && make all 2>&1 | tail -5
objdump -d -Mintel build/kernel.elf | grep -E "sti|hlt"
make run 2>&1 | head -30
cat Makefile | grep -E "^run|^qemu"
ls build/
grep -E "iso|limine|xorriso" Makefile | head -20
command -v xorriso && echo "OK" || echo "TIDAK ADA"
ls limine/
cat limine.conf
mkdir -p build/iso_root/boot/limine
mkdir -p build/iso_root/EFI/BOOT
cp build/kernel.elf build/iso_root/boot/kernel.elf
cp limine/limine-bios.sys limine/limine-bios-cd.bin limine/limine-uefi-cd.bin build/iso_root/boot/limine/
cp limine/BOOTX64.EFI build/iso_root/EFI/BOOT/
cat > build/iso_root/boot/limine/limine.conf << 'EOF'
timeout=5

/MCSOS M5
    PROTOCOL=limine
    KERNEL_PATH=boot:///boot/kernel.elf
    KASLR=no
EOF

xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -5
ls -lah build/mcsos.iso
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -display none 2>&1 | head -40
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
ls build/iso_root/
ls build/iso_root/boot/limine/
cp build/iso_root/boot/limine/limine.conf build/iso_root/limine.conf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown   -display none 2>&1 | head -40
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
cat build/iso_root/limine.conf
cat > build/iso_root/limine.conf << 'EOF'
timeout=5

[MCSOS M5]
protocol=limine
kernel_path=boot:///boot/kernel.elf
kaslr=no
EOF

cat build/iso_root/limine.conf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
ls limine/
./limine/limine bios-install build/mcsos.iso 2>&1 || true
./limine/limine --version 2>&1 || limine/limine --version 2>&1 || true
cp build/iso_root/limine.conf build/iso_root/boot/limine/limine.conf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
xorriso -indev build/mcsos.iso -find / -type f 2>/dev/null | grep -v "^xorriso"
./limine/limine bios-install build/mcsos.iso 2>&1
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
cat build/iso_root/limine.conf
echo "---"
cat build/iso_root/boot/limine/limine.conf
echo "---"
cat kernel/core/kmain.c
echo "---"
ls -la build/iso_root/
ls -la build/iso_root/boot/
ls -la build/iso_root/boot/limine/
cat limine/CONFIG.md 2>/dev/null | head -30 || find limine/ -name "*.md" | head -5
find limine/ -name "*.txt" -o -name "*.cfg" -o -name "*.conf" 2>/dev/null
grep -r "config" limine/limine.h | head -20
cp build/iso_root/limine.conf build/iso_root/limine.cfg
cp build/iso_root/limine.conf build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
cat > build/iso_root/limine.cfg << 'EOF'
timeout=5

:MCSOS M5
    protocol=limine
    kernel_path=boot:///boot/kernel.elf
    kaslr=no
EOF

cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
cat > build/iso_root/limine.cfg << 'EOF'
timeout=5

:MCSOS M5
    protocol=limine
    kernel_path=boot:///boot/kernel.elf
    kaslr=no
EOF

cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -20
printf 'timeout=5\n\n:MCSOS M5\nprotocol=limine\nkernel_path=boot:///boot/kernel.elf\nkaslr=no\n' > build/iso_root/limine.cfg
cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
cat build/iso_root/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
printf 'timeout=5\n\n:MCSOS M5\nPROTOCOL=limine\nKERNEL_PATH=boot:///boot/kernel.elf\nKASLR=no\n' > build/iso_root/limine.cfg
cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
cat kernel/core/trap.c
cat > kernel/core/trap.c << 'EOF'
#include <stdint.h>
#include <mcsos/arch/idt.h>
#include <mcsos/arch/pic.h>
#include <mcsos/arch/pit.h>
#include <mcsos/kernel/log.h>
#include <mcsos/kernel/panic.h>

static const char *exception_names[32] = {
    "#DE Divide Error",
    "#DB Debug",
    "NMI Interrupt",
    "#BP Breakpoint",
    "#OF Overflow",
    "#BR Bound Range Exceeded",
    "#UD Invalid Opcode",
    "#NM Device Not Available",
    "#DF Double Fault",
    "Coprocessor Segment Overrun",
    "#TS Invalid TSS",
    "#NP Segment Not Present",
    "#SS Stack Segment Fault",
    "#GP General Protection Fault",
    "#PF Page Fault",
    "Reserved",
    "#MF x87 Floating-Point Exception",
    "#AC Alignment Check",
    "#MC Machine Check",
    "#XM SIMD Floating-Point Exception",
    "#VE Virtualization Exception",
    "#CP Control Protection Exception",
    "Reserved", "Reserved", "Reserved", "Reserved",
    "Reserved", "Reserved",
    "#HV Hypervisor Injection Exception",
    "#VC VMM Communication Exception",
    "#SX Security Exception",
    "Reserved"
};

static uint64_t trap_count;

static const char *trap_name(uint64_t vector) {
    if (vector < 32u) return exception_names[vector];
    return "external-irq";
}

uint64_t m4_trap_count_for_test(void) { return trap_count; }

static void log_trap_frame(const x86_64_trap_frame_t *frame) {
    log_key_value_hex64("trap_vector", frame->vector);
    log_key_value_hex64("trap_rip",    frame->rip);
}

void x86_64_trap_dispatch(x86_64_trap_frame_t *frame) {
    KERNEL_ASSERT(frame != (x86_64_trap_frame_t *)0);
    ++trap_count;

    if (frame->vector == 3u) {
        log_writeln("[M5] breakpoint handled; returning");
        return;
    }

    if (frame->vector >= 32u && frame->vector <= 47u) {
        uint8_t irq = (uint8_t)(frame->vector - 32u);
        if (irq == 0u) {
            timer_on_irq0();
        }
        pic_send_eoi(irq);
        return;
    }

    log_write("[M5] exception: ");
    log_writeln(trap_name(frame->vector));
    log_trap_frame(frame);
    KERNEL_PANIC("unrecoverable CPU exception", frame->vector);
}
EOF

make clean && make all 2>&1 | tail -5
cp build/kernel.elf build/iso_root/boot/kernel.elf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
mkdir -p build/iso_root/boot/limine
mkdir -p build/iso_root/EFI/BOOT
cp build/kernel.elf build/iso_root/boot/kernel.elf
cp limine/limine-bios.sys limine/limine-bios-cd.bin limine/limine-uefi-cd.bin build/iso_root/boot/limine/
cp limine/BOOTX64.EFI build/iso_root/EFI/BOOT/
printf 'timeout=5\n\n:MCSOS M5\nPROTOCOL=limine\nKERNEL_PATH=boot:///boot/kernel.elf\nKASLR=no\n' > build/iso_root/limine.cfg
cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
cat kernel/arch/x86_64/pit.c
cat > kernel/arch/x86_64/pit.c << 'EOF'
#include <mcsos/arch/io.h>
#include <mcsos/arch/pit.h>
#include <mcsos/kernel/log.h>

#define PIT_BASE_FREQUENCY 1193182
#define PIT_CHANNEL0 0x40
#define PIT_COMMAND  0x43

static volatile uint64_t g_ticks = 0;

void pit_configure_hz(uint32_t hz) {
    uint32_t divisor = PIT_BASE_FREQUENCY / hz;
    outb(PIT_COMMAND, 0x36);
    outb(PIT_CHANNEL0, divisor & 0xFF);
    outb(PIT_CHANNEL0, (divisor >> 8) & 0xFF);
}

void timer_on_irq0(void) {
    g_ticks++;
    if ((g_ticks % 100) == 0) {
        log_write("[MCSOS:TIMER] ticks=");
        log_write_dec64(g_ticks);
        log_writeln("");
    }
}
EOF

grep -r "dec64\|write_dec" kernel/include/ kernel/core/
grep -r "^void log_" kernel/include/ kernel/core/
cat > kernel/arch/x86_64/pit.c << 'EOF'
#include <mcsos/arch/io.h>
#include <mcsos/arch/pit.h>
#include <mcsos/kernel/log.h>

#define PIT_BASE_FREQUENCY 1193182
#define PIT_CHANNEL0 0x40
#define PIT_COMMAND  0x43

static volatile uint64_t g_ticks = 0;

void pit_configure_hz(uint32_t hz) {
    uint32_t divisor = PIT_BASE_FREQUENCY / hz;
    outb(PIT_COMMAND, 0x36);
    outb(PIT_CHANNEL0, divisor & 0xFF);
    outb(PIT_CHANNEL0, (divisor >> 8) & 0xFF);
}

void timer_on_irq0(void) {
    g_ticks++;
    if ((g_ticks % 100) == 0) {
        log_key_value_hex64("[MCSOS:TIMER] ticks", g_ticks);
    }
}
EOF

make clean && make all 2>&1 | tail -5
mkdir -p build/iso_root/boot/limine build/iso_root/EFI/BOOT
cp build/kernel.elf build/iso_root/boot/kernel.elf
cp limine/limine-bios.sys limine/limine-bios-cd.bin limine/limine-uefi-cd.bin build/iso_root/boot/limine/
cp limine/BOOTX64.EFI build/iso_root/EFI/BOOT/
printf 'timeout=5\n\n:MCSOS M5\nPROTOCOL=limine\nKERNEL_PATH=boot:///boot/kernel.elf\nKASLR=no\n' > build/iso_root/limine.cfg
cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -40
git add -A
git commit -m "M5: add PIC remap, PIT 100Hz, IRQ0 timer tick, update trap dispatcher"
git log --oneline -3
git rm --cached limine
git commit -m "M5: remove limine embedded repo from index, use as plain directory"
readelf -h build/kernel.elf > build/readelf-header.txt
readelf -S build/kernel.elf > build/readelf-sections.txt
nm -u build/kernel.elf > build/undefined.txt
nm -n build/kernel.elf > build/symbols.txt
cat build/readelf-header.txt | grep -E "Class|Machine|Entry"
cat build/undefined.txt
mkdir -p build/iso_root/boot/limine build/iso_root/EFI/BOOT
cp build/kernel.elf build/iso_root/boot/kernel.elf
cp limine/limine-bios.sys limine/limine-bios-cd.bin limine/limine-uefi-cd.bin build/iso_root/boot/limine/
cp limine/BOOTX64.EFI build/iso_root/EFI/BOOT/
printf 'timeout=5\n\n:MCSOS M5\nPROTOCOL=limine\nKERNEL_PATH=boot:///boot/kernel.elf\nKASLR=no\n' > build/iso_root/limine.cfg
cp build/iso_root/limine.cfg build/iso_root/boot/limine/limine.cfg
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -o build/mcsos.iso build/iso_root 2>&1 | tail -3
./limine/limine bios-install build/mcsos.iso 2>&1 | tail -3
qemu-system-x86_64   -M q35   -m 512M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | head -50 | tee build/m5-qemu.log
cat build/m5-qemu.log
git add build/readelf-header.txt build/readelf-sections.txt build/undefined.txt build/symbols.txt build/m5-qemu.log
git commit -m "M5: add evidence - readelf, symbols, undefined, QEMU log"
git log --oneline -3
mkdir -p evidence
cp build/readelf-header.txt build/readelf-sections.txt build/undefined.txt build/symbols.txt build/m5-qemu.log evidence/
git add evidence/
git commit -m "M5: add evidence - readelf, symbols, undefined, QEMU log"
git log --oneline -3
nm -n build/kernel.elf | grep isr_stub | head -5
nm -n build/kernel.elf | grep isr_stub | tail -5
nm -n build/kernel.elf | grep isr_stub | wc -l
cp /path/ke/m5-failure-analysis.md evidence/m5-failure-analysis.md
git add evidence/m5-failure-analysis.md
git commit -m "M5: add failure mode analysis"
nano evidence/m5-failure-analysis.md
# paste isi file, lalu Ctrl+O, Enter, Ctrl+X
git add evidence/m5-failure-analysis.md
git commit -m "M5: add failure mode analysis"
git log --oneline -4
cat > evidence/m5-failure-analysis.md << 'ENDOFFILE'
# Analisis Failure Mode Praktikum M5
## MCSOS — External Interrupt, PIC Remap, dan PIT Timer Tick

**Nama mata kuliah**: Praktikum Sistem Operasi Lanjut  
**Milestone**: M5  
**Sistem**: MCSOS versi 260502  

---

## Failure Mode 1 — IRQ0 Masuk Sebelum IDT Valid (Triple Fault)

### Deskripsi
Jika `cpu_sti()` dipanggil sebelum `x86_64_idt_init()` selesai, interrupt IRQ0 dari PIT dapat masuk ke prosesor saat IDT belum dimuat atau gate vector 32 belum terdaftar. Prosesor tidak menemukan handler yang valid, menyebabkan exception lain (double fault), dan jika handler double fault pun tidak valid, terjadi **triple fault** yang menyebabkan QEMU reset tanpa pesan apapun.

### Gejala
- QEMU langsung reboot atau layar hitam tanpa log serial.
- Dengan flag `-no-reboot -no-shutdown`, QEMU berhenti tanpa output.
- Tidak ada log `[M5] idt: loaded` yang muncul sebelum reboot.

### Mitigasi
Urutan boot yang benar:

cat > evidence/m5-failure-analysis.md << 'EOF'
# Analisis Failure Mode Praktikum M5

## Failure Mode 1 — Triple Fault Sebelum IDT Valid

Deskripsi: Jika cpu_sti() dipanggil sebelum x86_64_idt_init() selesai, IRQ0 masuk saat IDT belum siap, menyebabkan double fault lalu triple fault, QEMU reset tanpa log.

Gejala: QEMU reboot tanpa output serial. Tidak ada log [M5] idt: loaded sebelum reboot.

Mitigasi: Urutan boot wajib: cpu_cli -> idt_init -> pic_remap -> pic_mask_all -> pic_unmask_irq(0) -> pit_configure_hz -> cpu_sti. Sudah diimplementasikan di kmain.c MCSOS M5.

---

## Failure Mode 2 — EOI Tidak Dikirim (Tick Hanya Sekali)

Deskripsi: Jika pic_send_eoi() tidak dipanggil setelah handler IRQ0, PIC memblokir semua IRQ berikutnya sehingga tick hanya muncul satu kali.

Gejala: Serial log hanya menampilkan ticks=0x64 satu kali lalu berhenti, kernel tidak panic tapi timer mati.

Mitigasi: pic_send_eoi(irq) wajib dipanggil di akhir setiap handler IRQ di trap.c. Sudah diimplementasikan, terbukti tick terus bertambah di QEMU log.

---

## Failure Mode 3 — PIC Belum Diremap atau IRQ0 Masked

Deskripsi: Jika PIC belum diremap, IRQ0 masuk vector 8 (double fault) dan kernel panic. Jika pic_unmask_irq(0) tidak dipanggil, IRQ0 diblokir PIC dan tidak ada tick sama sekali.

Gejala: Kondisi A: kernel panic dengan panic_code=0x08 setelah cpu_sti(). Kondisi B: log berhenti di [M5] sti: enabling interrupts tanpa tick.

Mitigasi: Urutan lengkap: pic_remap -> pic_mask_all -> pic_unmask_irq(0) -> pit_configure_hz -> cpu_sti. Sudah benar di MCSOS M5, dibuktikan tick periodik muncul di QEMU log.

---

## Ringkasan

Failure Mode 1: Triple fault sebelum IDT valid - STATUS: Dimitigasi
Failure Mode 2: EOI tidak dikirim, tick hanya sekali - STATUS: Dimitigasi  
Failure Mode 3: PIC belum remap atau IRQ0 masked - STATUS: Dimitigasi
EOF

git add evidence/m5-failure-analysis.md
git commit -m "M5: add failure mode analysis"
git log --oneline -4
cd ~/mcsos
sudo apt install -y grub-pc-bin grub-common grub2-common xorriso mtools
mkdir -p isodir/boot/grub
cat > isodir/boot/grub/grub.cfg <<'EOF'
set timeout=0
set default=0

menuentry "MCSOS M6" {
    multiboot2 /boot/kernel.elf
    boot
}
EOF

cp build/kernel.elf isodir/boot/kernel.elf
grub-mkrescue -o build/mcsos.iso isodir 2>&1
cat >> Makefile <<'EOF'

build/mcsos.iso: build/kernel.elf
	mkdir -p isodir/boot/grub
	cp build/kernel.elf isodir/boot/kernel.elf
	cp isodir/boot/grub/grub.cfg isodir/boot/grub/grub.cfg 2>/dev/null || true
	grub-mkrescue -o build/mcsos.iso isodir 2>&1

run-qemu-smoke: build/mcsos.iso
	qemu-system-x86_64 \
		-cdrom build/mcsos.iso \
		-serial stdio \
		-display none \
		-no-reboot \
		-m 128M 2>&1 | tee build/m6_qemu.log
EOF

make clean && make all
mkdir -p isodir/boot/grub
cat > isodir/boot/grub/grub.cfg <<'EOF'
set timeout=0
set default=0

menuentry "MCSOS M6" {
    multiboot2 /boot/kernel.elf
    boot
}
EOF

cp build/kernel.elf isodir/boot/kernel.elf
grub-mkrescue -o build/mcsos.iso isodir 2>&1
qemu-system-x86_64     -cdrom build/mcsos.iso     -serial stdio     -display none     -no-reboot     -m 128M 2>&1 | tee build/m6_qemu.log
cat build/m6_qemu.log
readelf -h build/kernel.elf
grep -c "multiboot2" isodir/boot/grub/grub.cfg
objdump -d build/kernel.elf | head -30
qemu-system-x86_64     -cdrom build/mcsos.iso     -serial stdio     -display none     -no-reboot     -m 128M     -machine q35 2>&1 | tee build/m6_qemu.log
cat build/m6_qemu.log
cat > src/boot.S <<'EOF'
.set MB2_MAGIC,      0xe85250d6
.set MB2_ARCH,       0
.set MB2_HEADER_LEN, (mb2_header_end - mb2_header_start)
.set MB2_CHECKSUM,   -(MB2_MAGIC + MB2_ARCH + MB2_HEADER_LEN)

.section .multiboot2, "a"
.align 8
mb2_header_start:
    .long MB2_MAGIC
    .long MB2_ARCH
    .long MB2_HEADER_LEN
    .long MB2_CHECKSUM
    .short 0
    .short 0
    .long  8
mb2_header_end:

.section .bss
.align 4096
pml4:   .space 4096
pdpt:   .space 4096
pd:     .space 4096

.align 16
stack_bottom:
    .space 16384
stack_top:

.section .text
.code32
.global _start
_start:
    /* Setup page tables: identity map first 1GB */
    movl $pdpt, %eax
    orl  $3, %eax
    movl %eax, pml4

    movl $pd, %eax
    orl  $3, %eax
    movl %eax, pdpt

    /* Map 512 x 2MB pages = 1GB */
    movl $0, %ecx
.fill_pd:
    movl %ecx, %eax
    shll $21, %eax
    orl  $0x83, %eax
    movl %eax, pd(,%ecx,8)
    incl %ecx
    cmpl $512, %ecx
    jne  .fill_pd

    /* Load PML4 into CR3 */
    movl $pml4, %eax
    movl %eax, %cr3

    /* Enable PAE */
    movl %cr4, %eax
    orl  $0x20, %eax
    movl %eax, %cr4

    /* Enable long mode in EFER */
    movl $0xC0000080, %ecx
    rdmsr
    orl  $0x100, %eax
    wrmsr

    /* Enable paging + protected mode */
    movl %cr0, %eax
    orl  $0x80000001, %eax
    movl %eax, %cr0

    /* Jump to 64-bit code */
    lgdt gdt_ptr
    ljmp $0x08, $_start64

.code64
_start64:
    movw $0x10, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %fs
    movw %ax, %gs
    movw %ax, %ss
    movabsq $stack_top, %rsp
    call kernel_main
.hang:
    hlt
    jmp .hang

.section .data
.align 8
gdt:
    .quad 0x0000000000000000   /* null */
    .quad 0x00af9a000000ffff   /* code 64-bit */
    .quad 0x00cf92000000ffff   /* data */
gdt_ptr:
    .word gdt_ptr - gdt - 1
    .long gdt
EOF

make clean && make all
cp build/kernel.elf isodir/boot/kernel.elf
grub-mkrescue -o build/mcsos.iso isodir 2>&1
qemu-system-x86_64     -cdrom build/mcsos.iso     -serial stdio     -display none     -no-reboot     -m 128M 2>&1 | tee build/m6_qemu.log
cd ~/mcsos
git add .
git commit -m "m6: QEMU smoke test PASS - PMM bitmap allocator lengkap"
git log --oneline
cat > .gitignore <<'EOF'
build/
isodir/boot/kernel.elf
EOF

git add .gitignore
git commit -m "m6: tambah .gitignore"
# Cek file ada atau tidak
find . -name "pmm.h" -o -name "pmm.c" -o -name "test_pmm_host.c" -o -name "check_m6_static.sh" | sort
# Jalankan audit statis
./scripts/check_m6_static.sh 2>&1
# Cek unresolved symbol
nm -u build/pmm.o 2>&1
# Cek git status
git log --oneline -5
git diff --stat HEAD~1 2>/dev/null || git status --short
# Konfirmasi nm kosong
nm -u build/pmm.o
# Konfirmasi log QEMU ada
grep -E "\[m6\]|pmm" build/m6_qemu.log 2>/dev/null | head -10
# Konfirmasi readelf
readelf -h build/*.elf 2>/dev/null | grep "Type\|Entry"
sed -n '23,27p' scripts/check_m6_static.sh | cat -A
cat -n scripts/check_m6_static.sh
# Hapus baris 25 dan 26
sed -i '25,26d' scripts/check_m6_static.sh
# Verifikasi hasilnya
cat -n scripts/check_m6_static.sh
chmod +x scripts/check_m6_static.sh
./scripts/check_m6_static.sh
git add scripts/check_m6_static.sh
git commit -m "m6: fix stray EOF and chmod in check_m6_static.sh"
git log --oneline -3
cd ~/mcsos
git switch -c m7-vmm
git log --oneline -3
nano include/vmm.h
sed -n '1,60p' include/vmm.h
nano src/vmm.c
sed -n '1,30p' src/vmm.c
nano tests/test_vmm_host.c
grep -n "vmm_map_page\|vmm_query_page\|vmm_unmap_page" tests/test_vmm_host.c
cat -n Makefile
nano Makefile
cat >> Makefile <<'EOF'

# === M7 VMM targets ===
HOSTCC_M7_FLAGS := -std=c17 -Wall -Wextra -Werror -DMCSOS_HOST_TEST -Iinclude

build/vmm.o: src/vmm.c include/vmm.h include/types.h
	mkdir -p build
	$(CC) $(CFLAGS) -c src/vmm.c -o build/vmm.o

build/test_vmm_host: src/vmm.c tests/test_vmm_host.c include/vmm.h include/types.h
	mkdir -p build
	$(HOSTCC) $(HOSTCC_M7_FLAGS) src/vmm.c tests/test_vmm_host.c -o build/test_vmm_host

check-m7: build/vmm.o build/test_vmm_host
	./build/test_vmm_host
	nm -u build/vmm.o | tee build/vmm.undefined.txt
	@test ! -s build/vmm.undefined.txt || (echo "[FAIL] unresolved symbols di vmm.o" && exit 1)
	objdump -dr build/vmm.o > build/vmm.objdump.txt
	@grep -q "invlpg" build/vmm.objdump.txt || (echo "[FAIL] invlpg tidak ditemukan" && exit 1)
	@grep -q "cr3" build/vmm.objdump.txt || (echo "[FAIL] cr3 tidak ditemukan" && exit 1)
	@echo "[PASS] M7 check selesai"
EOF

tail -20 Makefile
make check-m7 2>&1
cat include/types.h
root@LAPTOP-A0PN3R7C:~/mcsos# cat include/types.h
#ifndef MCSOS_TYPES_H
#define MCSOS_TYPES_H
typedef __SIZE_TYPE__ size_t;
typedef unsigned char uint8_t;
typedef unsigned short uint16_t;
typedef unsigned int uint32_t;
typedef unsigned long long uint64_t;
typedef long long int64_t;
typedef int bool;
#define true 1
#define false 0
#ifndef NULL
#define NULL ((void *)0)
#endif
sed -i 's/#ifndef NULL/#define UINT64_MAX 0xffffffffffffffffULL\n\n#ifndef NULL/' include/types.h
cat include/types.h
make check-m7 2>&1
nano scripts/grade_m7.sh
chmod +x scripts/grade_m7.sh
./scripts/grade_m7.sh
sed -i 's/mkdir -p build\/evidence/mkdir -p build\/evidence\n mkdir -p build/' scripts/grade_m7.sh
cat > scripts/grade_m7.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/evidence
make check-m7 2>&1 | tee build/evidence/m7_make_check.log
readelf -h build/vmm.o > build/evidence/m7_vmm_readelf_header.txt
readelf -S build/vmm.o > build/evidence/m7_vmm_readelf_sections.txt
nm -u build/vmm.o > build/evidence/m7_vmm_nm_undefined.txt
objdump -dr build/vmm.o > build/evidence/m7_vmm_objdump.txt
if [ -s build/evidence/m7_vmm_nm_undefined.txt ]; then
  echo "[FAIL] unresolved symbol ditemukan pada build/vmm.o" >&2
  exit 1
fi
grep -q "invlpg" build/evidence/m7_vmm_objdump.txt
grep -q "cr3" build/evidence/m7_vmm_objdump.txt
echo "[PASS] static grade M7 selesai"
EOF

chmod +x scripts/grade_m7.sh
./scripts/grade_m7.sh
ls -lh build/evidence/
git add include/vmm.h src/vmm.c tests/test_vmm_host.c scripts/grade_m7.sh Makefile include/types.h
git commit -m "m7: add VMM core, host unit test, grade script, and UINT64_MAX to types.h"
git log --oneline -4
cat -n src/kernel.c
nano src/kernel.c
sed -i 's/KERNEL_OBJS := build\/boot.o build\/pmm.o/KERNEL_OBJS := build\/boot.o build\/pmm.o build\/vmm.o/' Makefile
grep "KERNEL_OBJS" Makefile
make clean
make all 2>&1
tail -10 src/kernel.c
wc -l src/kernel.c
sed -i '57,58d' src/kernel.c
tail -5 src/kernel.c
nano src/kernel.c 
wc -l src/kernel.c
tail -8 src/kernel.c
sed -i '/^KERNELEOF$/d' src/kernel.c
tail -5 src/kernel.c
wc -l src/kernel.c
make clean
make all 2>&1
make run-qemu-smoke 2>&1 | tee build/m7_qemu.log
git add src/kernel.c Makefile
git commit -m "m7: integrate VMM into kernel, QEMU smoke test PASS"
git log --oneline -4
cat -n Makefile | grep -n "run-qemu-smoke"
sed -n '35,48p' Makefile
sed -i '37,46d' Makefile
cat -n Makefile | grep -n "run-qemu-smoke"
make clean
make all 2>&1 | tail -5
git add Makefile
git commit -m "m7: fix duplicate run-qemu-smoke target in Makefile"
git log --oneline -4
sed -n '12p' Makefile
# Jalankan semua ini, lalu copy paste hasilnya
uname -a
clang --version | head -1
ld.lld --version | head -1
qemu-system-x86_64 --version | head -1
git log --oneline -5
cat build/evidence/m7_make_check.log
cat build/m7_qemu.log
make all 2>&1
make run-qemu-smoke 2>&1 | tee build/m7_qemu.log
./scripts/grade_m7.sh 2>&1
sed -i 's/tee build\/m6_qemu.log/tee build\/m7_qemu.log/' Makefile
grep "tee build" Makefile
make run-qemu-smoke 2>&1
./scripts/grade_m7.sh 2>&1
git add Makefile
git commit -m "m7: fix QEMU log filename to m7_qemu.log"
git log --oneline -5
uname -a
cat /etc/os-release
clang --version || true
gcc --version || true
ld.lld --version || true
ld --version | head -n 1 || true
make --version | head -n 1
qemu-system-x86_64 --version || true
gdb --version | head -n 1 || true
readelf --version | head -n 1
objdump --version | head -n 1
nm --version | head -n 1
git --version
git status --short
make m6-all || true
make m7-all || true
find build -maxdepth 3 -type f \( -name '*.log' -o -name '*.map' -o -name '*.txt' \) | sort | tail -n 50
git init
git add .
git commit -m "M8: initial commit"
git status --short
git switch -c praktikum-m8-kernel-heap
mkdir -p include/mcsos kernel/mm tests scripts build/m8
git branch --show-current
find include kernel tests scripts -maxdepth 3 -type d | sort
nano include/mcsos/kmem.h
$EDITOR include/mcsos/kmem.h
nano kernel/mm/kmem.c
nano tests/test_kmem.c
Makefile
cat include/mcsos/kmem.h | head -5
cat kernel/mm/kmem.c | head -5
cat tests/test_kmem.c | head -5
pwd
ls ~/mcsos/ 2>/dev/null || echo "mcsos kosong atau tidak ada"
wc -l include/mcsos/kmem.h kernel/mm/kmem.c tests/test_kmem.c
cat Makefile | head -20
cat include/mcsos/kmem.h
echo "=== kmem.c ==="
cat kernel/mm/kmem.c
echo "=== test_kmem.c ==="
cat tests/test_kmem.c
nano CC ?= clang
CFLAGS_COMMON := -std=c17 -Wall -Wextra -Werror -Iinclude
CFLAGS_KERNEL := $(CFLAGS_COMMON) -ffreestanding -fno-builtin -fno-stack-protector -mno-red-zone
BUILD_DIR := build/m8
.PHONY: m8-clean m8-kmem-host-test m8-kmem-freestanding m8-audit m8-all
m8-clean:
	$(RM) -r $(BUILD_DIR)
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)
m8-kmem-freestanding: | $(BUILD_DIR)
	$(CC) $(CFLAGS_KERNEL) -c kernel/mm/kmem.c -o $(BUILD_DIR)/kmem.freestanding.o
m8-kmem-host-test: | $(BUILD_DIR)
	$(CC) $(CFLAGS_COMMON) tests/test_kmem.c kernel/mm/kmem.c -o $(BUILD_DIR)/test_kmem
	./$(BUILD_DIR)/test_kmem | tee $(BUILD_DIR)/test_kmem.log
m8-audit: m8-kmem-freestanding
	nm -u $(BUILD_DIR)/kmem.freestanding.o | tee $(BUILD_DIR)/nm_u.txt
	test ! -s $(BUILD_DIR)/nm_u.txt
	readelf -h $(BUILD_DIR)/kmem.freestanding.o > $(BUILD_DIR)/readelf_h.txt
	objdump -dr $(BUILD_DIR)/kmem.freestanding.o > $(BUILD_DIR)/kmem.objdump.txt
m8-all: m8-kmem-host-test m8-audit
nano Makefile
nano scripts/check_m8_kmem.sh
chmod +x scripts/check_m8_kmem.sh
make m8-kmem-host-test
mkdir -p build/m8
clang -std=c17 -Wall -Wextra -Werror -Iinclude   tests/test_kmem.c kernel/mm/kmem.c -o build/m8/test_kmem
./build/m8/test_kmem | tee build/m8/test_kmem.log
make m8-audit
mkdir -p build/m8
clang -std=c17 -Wall -Wextra -Werror -ffreestanding -fno-builtin   -Iinclude -c kernel/mm/kmem.c -o build/m8/kmem.freestanding.o
nm -u build/m8/kmem.freestanding.o | tee build/m8/nm_u.txt
readelf -h build/m8/kmem.freestanding.o | tee build/m8/readelf_h.txt
objdump -dr build/m8/kmem.freestanding.o > build/m8/kmem.objdump.txt
test ! -s build/m8/nm_u.txt
git add include/mcsos/kmem.h kernel/mm/kmem.c tests/test_kmem.c         Makefile scripts/check_m8_kmem.sh         build/m8/test_kmem.log build/m8/nm_u.txt build/m8/readelf_h.txt
git commit -m "M8: add early kernel heap allocator (host test PASS, freestanding audit PASS)"
git log --oneline -3
bash scripts/check_m8_kmem.sh
nano kernel/main.c
# Lihat dulu struktur kernel yang ada
ls kernel/
cat kernel/mm/ 2>/dev/null || ls kernel/mm/
cat kernel/main.c
ls kernel/mm/
find kernel include -name "*.h" | sort
nano kernel/main.c
cat > kernel/main.c << 'EOF'
#include "mcsos/kmem.h"

/* Logging minimal freestanding — ganti dengan serial logger kernel jika ada */
static void klog(const char *msg) {
    (void)msg;
    /* TODO: serial_puts(msg); */
}

/* Arena heap statis untuk early kernel */
static unsigned char early_heap[4096u * 64u]
    __attribute__((aligned(16)));

static void heap_init_early(void) {
    int ret = kmem_init(early_heap, sizeof(early_heap));
    if (ret != 0) {
        klog("[PANIC] kmem_init failed\n");
        while (1) {} /* halt */
    }
    klog("[M8] heap initialized\n");

    kmem_stats_t st;
    kmem_get_stats(&st);
    (void)st;
    /* serial_printf("[M8] heap total=%zu free=%zu blocks=%zu\n",
                     st.total_bytes, st.free_bytes, st.free_count); */
}

void kernel_main(void) {
    /* TODO: pmm_init() dari M6 */
    /* TODO: vmm_init() dari M7 */
    heap_init_early();

    /* Smoke test alokasi */
    void *p = kmem_alloc(64);
    if (p != (void *)0) {
        klog("[M8] kmem_alloc smoke test PASS\n");
        kmem_free_checked(p);
    } else {
        klog("[M8] kmem_alloc smoke test FAIL\n");
    }

    while (1) {}
}
EOF

make m8-kmem-freestanding 2>&1
# Kompilasi main.c sekalian untuk cek syntax:
cc -std=c17 -Wall -Wextra -Werror -Iinclude    -ffreestanding -fno-builtin -c    kernel/main.c -o build/m8/main.o && echo "main.c OK"
git add kernel/main.c
git commit -m "M8: integrate early heap into kernel_main"
# Jalankan full check sekali lagi untuk bukti final
make m8-all 2>&1 | tee build/m8/final_build.log
bash scripts/check_m8_kmem.sh
# Ringkasan readiness gate
echo "=== M8 Readiness Gates ==="
echo "G0 freestanding compile : $(test -f build/m8/kmem.freestanding.o && echo PASS || echo FAIL)"
echo "G1 host unit test       : $(grep -q PASS build/m8/test_kmem.log && echo PASS || echo FAIL)"
echo "G2 nm -u kosong         : $(test ! -s build/m8/nm_u.txt && echo PASS || echo FAIL)"
echo "G3 ELF64 x86-64         : $(grep -q X86-64 build/m8/readelf_h.txt && echo PASS || echo FAIL)"
echo "G6 git commit           : $(git log --oneline -1)"
cat kernel/main.c
make              # build kernel image
make run 2>&1 | tee build/m8/qemu_m8.log
# 1. Cek nama target QEMU yang tersedia
grep -n "^[a-zA-Z].*:" Makefile | head -30
# 2. Buat ulang folder build/m8 dulu
mkdir -p build/m8
# 3. Cek apakah QEMU tersedia
qemu-system-x86_64 --version 2>/dev/null || echo "QEMU tidak ditemukan"
# 4. Lihat isi Makefile bagian run/qemu
grep -n -i "qemu\|run\|iso\|cdrom" Makefile | head -20
# Cek struktur repo secara keseluruhan
ls -la
# Cari file ISO atau kernel ELF yang mungkin sudah dibuat di modul sebelumnya
find . -name "*.iso" -o -name "*.elf" -o -name "kernel.bin" 2>/dev/null | grep -v ".git"
# Cek apakah ada Makefile lain atau build system dari M2-M7
find . -name "Makefile" -o -name "GNUmakefile" 2>/dev/null | grep -v ".git"
# Cek isi direktori build (selain build/m8)
ls -la build/ 2>/dev/null || echo "folder build tidak ada selain build/m8"
# Cek target di Makefile mcsos
grep -n "^[a-zA-Z].*:" mcsos/Makefile | head -30
# Cek target di Makefile src/mcsos
grep -n "^[a-zA-Z].*:" src/mcsos/Makefile | head -30
# Cek apakah ISO bisa langsung dijalankan
ls -lh mcsos/build/mcsos.iso src/mcsos/build/mcsos.iso 2>/dev/null
# Lihat isi lengkap target run-qemu-smoke di mcsos/Makefile
sed -n '46,60p' mcsos/Makefile
# Cek apakah kmem.h dan kmem.c sudah ada di mcsos/
find mcsos -name "kmem.*" 2>/dev/null
ls mcsos/include/ mcsos/src/ 2>/dev/null
# Langkah 1: Copy kmem ke mcsos
cp include/mcsos/kmem.h mcsos/include/kmem.h
cp kernel/mm/kmem.c mcsos/src/kmem.c
# Langkah 2: Lihat isi kernel.c untuk tahu di mana harus menambahkan heap bootstrap
cat mcsos/src/kernel.c
# Langkah 3: Tambahkan integrasi M8 ke kernel.c
cat >> mcsos/src/kernel.c << 'PATCH'

/* ===== M8: Early Kernel Heap ===== */
#include "kmem.h"

#define M8_BOOT_HEAP_SIZE (64u * 1024u)
static unsigned char m8_boot_heap[M8_BOOT_HEAP_SIZE] __attribute__((aligned(4096)));

static void m8_heap_bootstrap(void) {
    int rc = kmem_init(m8_boot_heap, sizeof(m8_boot_heap));
    if (rc != 0) {
        panic("M8: kmem_init failed");
    }
    serial_write("[m8] kmem_init OK\n");

    void *probe = kmem_alloc(128);
    if (probe == 0) {
        panic("M8: kmem_alloc probe failed");
    }
    serial_write("[m8] kmem_alloc probe OK\n");

    if (kmem_free_checked(probe) != 0) {
        panic("M8: kmem_free_checked probe failed");
    }
    serial_write("[m8] kmem_free_checked probe OK\n");

    kmem_stats_t st;
    kmem_get_stats(&st);
    serial_write("[m8] kmem initialized total=");
    serial_write_u64_hex((uint64_t)st.total_bytes);
    serial_write(" free=");
    serial_write_u64_hex((uint64_t)st.free_bytes);
    serial_write(" largest=");
    serial_write_u64_hex((uint64_t)st.largest_free);
    serial_write(" blocks=");
    serial_write_u64_hex((uint64_t)st.block_count);
    serial_write("\n");
}
PATCH

sed -i 's/serial_write("\[m7\] kernel_main done\\n");/serial_write("[m7] kernel_main done\\n");\n    m8_heap_bootstrap();\n    serial_write("[m8] checkpoint reached\\n");/' mcsos/src/kernel.c
# Pastikan semua bagian ada
grep -n "m8\|kmem\|heap" mcsos/src/kernel.c
# Langkah 4: Tambahkan kmem.o ke KERNEL_OBJS di Makefile mcsos
sed -i 's/KERNEL_OBJS :=\(.*\)/KERNEL_OBJS :=\1 build\/kmem.o/' mcsos/Makefile
# Verifikasi
grep "KERNEL_OBJS" mcsos/Makefile
# Langkah 5: Build ulang ISO
cd mcsos && make clean && make build/mcsos.iso 2>&1 | tail -20
# Kembali ke root dulu
cd ~
# Fix 1: Ganti include di kmem.h agar pakai types.h mcsos, bukan stdint.h standar
# Lihat dulu isi kmem.h yang sudah di-copy
cat mcsos/include/kmem.h
# Fix 2: Lihat baris 108-120 kernel.c untuk pastikan posisi yang benar
sed -n '105,125p' mcsos/src/kernel.c
# Fix kmem.h: ganti stdint.h dan stddef.h dengan types.h milik mcsos
sed -i 's/#include <stddef.h>//' mcsos/include/kmem.h
sed -i 's/#include <stdint.h>/#include "types.h"/' mcsos/include/kmem.h
# Verifikasi
head -10 mcsos/include/kmem.h
# Fix urutan fungsi: pindahkan deklarasi m8_heap_bootstrap ke atas kernel_main
# Tambahkan forward declaration sebelum kernel_main
sed -i 's/void kernel_main(void)/static void m8_heap_bootstrap(void);\n\nvoid kernel_main(void)/' mcsos/src/kernel.c
# Verifikasi baris sekitar kernel_main
grep -n "m8_heap_bootstrap\|kernel_main" mcsos/src/kernel.c
# Build ulang
cd mcsos && make clean && make build/mcsos.iso 2>&1 | tail -20
cd ~
# Fix include path di kmem.c yang sudah di-copy ke mcsos
sed -i 's|#include "mcsos/kmem.h"|#include "kmem.h"|' mcsos/src/kmem.c
# Verifikasi
head -3 mcsos/src/kmem.c
# Build ulang
cd mcsos && make clean && make build/mcsos.iso 2>&1 | tail -20
cd ~
cat mcsos/include/types.h
# Cek apakah SIZE_MAX juga ada
grep -n "uintptr\|size_t\|SIZE_MAX" mcsos/include/types.h
# Tambahkan uintptr_t dan size_t ke types.h jika belum ada
cat >> mcsos/include/types.h << 'EOF'

/* M8 additions */
#ifndef _UINTPTR_T_DEFINED
typedef unsigned long uintptr_t;
#define _UINTPTR_T_DEFINED
#endif

#ifndef _SIZE_T_DEFINED
typedef unsigned long size_t;
#define _SIZE_T_DEFINED
#endif

#ifndef SIZE_MAX
#define SIZE_MAX (~(size_t)0)
#endif
EOF

# Verifikasi
tail -15 mcsos/include/types.h
# Build ulang
cd mcsos && make clean && make build/mcsos.iso 2>&1 | tail -20
cd ~
# Tambahkan UINTPTR_MAX sebelum #endif penutup types.h
sed -i 's|#ifndef SIZE_MAX|#ifndef UINTPTR_MAX\n#define UINTPTR_MAX (~(uintptr_t)0)\n#endif\n\n#ifndef SIZE_MAX|' mcsos/include/types.h
# Verifikasi
grep -n "UINTPTR_MAX\|SIZE_MAX" mcsos/include/types.h
# Build ulang
cd mcsos && make clean && make build/mcsos.iso 2>&1 | tail -20
cd ~/mcsos
mkdir -p ../build/m8
make run-qemu-smoke 2>&1 | tee ../build/m8/qemu_m8.log
# Lihat isi log
cat ../build/m8/qemu_m8.log
cd ~
# Salin log QEMU ke lokasi yang benar (saat ini tersimpan di mcsos/build/m7_qemu.log juga)
cp mcsos/build/m7_qemu.log build/m8/qemu_m8.log
# Simpan git diff sebagai bukti lampiran laporan
git diff HEAD > build/m8/git_diff.patch
# Jalankan preflight check sekali lagi sebagai bukti final
bash scripts/check_m8_kmem.sh
# Commit final sesuai panduan bagian 22
git add include/mcsos/kmem.h kernel/mm/kmem.c tests/test_kmem.c
git add scripts/check_m8_kmem.sh Makefile
git add mcsos/src/kmem.c mcsos/src/kernel.c mcsos/include/kmem.h mcsos/include/types.h mcsos/Makefile
git add build/m8/test_kmem.log build/m8/nm_u.txt build/m8/readelf_h.txt build/m8/qemu_m8.log || true
git commit -m "M8: add early kernel heap allocator and QEMU integration"
# Verifikasi semua gate
echo "=== M8 Readiness Gates ==="
echo "G0 freestanding compile : $(test -f build/m8/kmem.freestanding.o && echo PASS || echo FAIL)"
echo "G1 host unit test       : $(grep -q PASS build/m8/test_kmem.log && echo PASS || echo FAIL)"
echo "G2 nm -u kosong         : $(test ! -s build/m8/nm_u.txt && echo PASS || echo FAIL)"
echo "G3 ELF64 x86-64         : $(grep -q X86-64 build/m8/readelf_h.txt && echo PASS || echo FAIL)"
echo "G4 QEMU log             : $(grep -q 'kmem initialized' build/m8/qemu_m8.log && echo PASS || echo FAIL)"
echo "G5 laporan              : PERLU DITULIS"
echo "G6 git commit           : $(git log --oneline -1)"
# Commit perubahan mcsos sebagai submodule secara terpisah
cd mcsos
git add src/kmem.c src/kernel.c include/kmem.h include/types.h Makefile
git commit -m "M8: integrate kmem allocator into mcsos kernel"
cd ~
# Update pointer submodule di repo utama
git add mcsos
git commit -m "M8: update mcsos submodule pointer to include heap integration"
git log --oneline -3
uname -a
cat /etc/os-release | head -5
qemu-system-x86_64 --version | head -1
gdb --version 2>/dev/null | head -1 || echo "tidak ada"
git log --oneline | grep -i "m8"
