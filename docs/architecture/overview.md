# Architecture Overview MCSOS 260502

## Target
- Arsitektur: x86_64
- Host: Windows 11 x64, WSL 2
- Emulator: QEMU q35 + OVMF
- Bootloader: Limine binary release

## Boot Path M2
OVMF -> Limine -> kernel.elf -> kmain -> serial_init -> serial_write -> halt_forever

## Komponen Awal
- kernel/arch/x86_64/include/mcsos/arch/io.h — port I/O
- kernel/core/serial.c — UART COM1 driver
- kernel/lib/memory.c — memset/memcpy/memmove minimal
- kernel/core/kmain.c — kernel entry point
EOF
