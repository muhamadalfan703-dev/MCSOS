# MCSOS — Kernel Development Project

Bare-metal x86_64 kernel dari nol, dikerjakan bertahap per milestone (M0–M16)
untuk praktikum Sistem Operasi.

## Peta Branch per Milestone

| Milestone | Branch                          | Deskripsi                              |
|-----------|----------------------------------|-----------------------------------------|
| M0–M3     | `main`                           | Baseline toolchain, boot image, kernel ELF64 |
| M4        | `m4-idt-exception-path`          | IDT, exception handling                 |
| M5        | `praktikum/m5-timer-irq`         | PIT timer, IRQ0                         |
| M8        | `m8-kernel-heap`                 | Kernel heap allocator                   |
| M9        | `m9-scheduler`                   | Kernel threads & scheduler              |
| M10       | `praktikum/m10-syscall-abi`      | Syscall ABI dispatcher                  |
| M11       | `m11-elf-loader`                 | ELF64 user loader                       |
| M12       | `m12-sync-root`                  | Spinlock, mutex, sync primitives        |
| M13       | `m13-vfs-ramfs`                  | VFS & RAMFS                             |
| M14       | `m14-block-device`               | Block device layer                      |
| M15       | `m15-mcsfs1`                     | MCSFS1 filesystem                       |
| M16       | `m16-journal-recovery`           | Journal recovery, MCSFS1J               |
| —         | `root-main`                      | History gabungan tambahan               |

## Cara checkout milestone tertentu
​```bash
git checkout <nama-branch>
​```
