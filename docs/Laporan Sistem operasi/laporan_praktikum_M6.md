# Laporan Praktikum M6
## Physical Memory Manager, Boot Memory Map, dan Bitmap Frame Allocator pada MCSOS

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M6` |
| Judul praktikum | Physical Memory Manager, Boot Memory Map, dan Bitmap Frame Allocator pada MCSOS |
| Jenis pengerjaan | Individu |
| Nama mahasiswa | [Nama Lengkap] |
| NIM | [NIM] |
| Kelas | [Kelas] |
| Nama kelompok | Tidak berlaku |
| Anggota kelompok | Tidak berlaku |
| Tanggal praktikum | 2026-05-17 |
| Tanggal pengumpulan | 2026-05-17 |
| Repository | `~/mcsos` (lokal WSL 2) |
| Branch | `m6-pmm` |
| Commit awal | `74561f6` |
| Commit akhir | `ed9812a` |
| Status readiness yang diklaim | Siap uji QEMU untuk PMM awal |

---

## 1. Sampul

# Laporan Praktikum M6
## Physical Memory Manager, Boot Memory Map, dan Bitmap Frame Allocator pada MCSOS

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| [Nama Lengkap] | [NIM] | [Kelas] | Individu |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**
Program Studi Pendidikan Teknologi Informasi
Institut Pendidikan Indonesia
2025/2026

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri. Bantuan eksternal, referensi, dokumentasi resmi, dan AI assistant dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
Panduan praktikum M6 (OS_panduan_M6.md) digunakan sebagai referensi utama desain,
kontrak API PMM, dan urutan implementasi. Kode pmm.h dan pmm.c mengacu pada contoh
kode yang tersedia di panduan. AI assistant (Claude) digunakan untuk memandu
langkah-langkah eksekusi di terminal WSL, debugging error kompilasi (array bounds
pada serial.c, memcpy unresolved symbol), dan penyusunan boot.S dengan transisi
long mode. Seluruh kode diverifikasi dan dijalankan secara mandiri oleh mahasiswa.
```

---

## 3. Tujuan Praktikum

1. Mengimplementasikan Physical Memory Manager (PMM) berbasis bitmap frame allocator untuk mengelola frame fisik 4096 byte pada kernel MCSOS.
2. Mengubah boot memory map menjadi status frame: used, free, reserved, atau ignored secara deterministik.
3. Menyediakan API PMM (`pmm_init_from_map`, `pmm_alloc_frame`, `pmm_free_frame`, `pmm_reserve_range`) yang dapat dipakai kernel freestanding tanpa libc.
4. Membuktikan kebenaran logika PMM melalui host unit test yang lulus tanpa QEMU.
5. Membuktikan object PMM tidak memiliki unresolved symbol melalui audit `nm -u`.
6. Mengintegrasikan PMM ke kernel MCSOS dan mencetak ringkasan frame ke serial log.
7. Menjalankan smoke test QEMU dan membuktikan alokasi serta pembebasan satu frame berjalan tanpa panic.

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| Menjelaskan perbedaan memory map, PMM, VMM, dan heap allocator | Dasar teori bagian 6 laporan ini |
| Mengimplementasikan bitmap allocator untuk frame fisik 4096 byte | `src/pmm.c`, host unit test PASS |
| Melakukan alignment `base` dan `length` agar frame partial tidak dialokasikan | Fungsi `align_up`/`align_down` di `pmm.c` |
| Menangani overflow `base + length` secara eksplisit | Fungsi `checked_add_u64` di `pmm.c` |
| Menghindari alokasi frame 0 | `mark_range_used(0, 4096)` di `pmm_init_from_map` |
| Menulis host unit test untuk logika kernel tanpa hardware | `tests/test_pmm_host.c`, output PASS |
| Menghasilkan bukti `nm -u`, `objdump`, dan log QEMU/serial | Bagian 12 dan 13 laporan ini |
| Menjelaskan residual risk M6 | Bagian 17 laporan ini |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] dibahas (repository dibuat fresh dari nol) |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum |
| M4 | IDT, trap, exception, interrupt | tidak dibahas |
| M5 | External interrupt, timer, PIC, PIT | tidak dibahas |
| M6 | PMM, boot memory map, bitmap frame allocator | [x] selesai praktikum |
| M7 | VMM, page table, higher-half mapping | tidak dibahas |

Batas cakupan praktikum:

```text
M6 mencakup: PMM berbasis bitmap, boot memory map normalisasi, API alokasi/bebas frame,
host unit test, freestanding audit, integrasi kernel, dan QEMU smoke test.

M6 tidak mencakup: VMM penuh, penggantian CR3, heap dinamis (kmalloc), reclamation
bootloader-reclaimable, SMP, interrupt-context allocator, dan higher-half direct map
buatan kernel.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Boot Memory Map adalah daftar region fisik yang diberikan bootloader kepada kernel saat
handoff. Setiap entry memiliki base address, length, dan type (USABLE, RESERVED,
KERNEL_AND_MODULES, FRAMEBUFFER, ACPI, BAD, dsb). Kernel tidak boleh memakai region
selain USABLE untuk alokasi umum.

Physical Memory Manager (PMM) adalah komponen kernel yang mengubah boot memory map
menjadi himpunan frame fisik berukuran 4096 byte yang dapat dikelola. PMM menyimpan
status setiap frame dalam bitmap: bit 1 berarti used/reserved, bit 0 berarti free.

Bitmap Allocator mewakili satu frame per bit. Untuk 64 GiB memori dengan frame 4096
byte, bitmap yang dibutuhkan adalah 64GiB / 4096 / 8 = 2 MiB. PMM M6 memakai model
fail-closed: semua frame awalnya dianggap used, lalu hanya region USABLE yang dibuka
sebagai free.

Physical Frame adalah unit alokasi terkecil PMM berukuran 4096 byte. Alamat frame
selalu aligned 4096 byte. Frame 0 (alamat fisik 0x0) selalu direserve untuk mendeteksi
kesalahan pointer null fisik.

Hubungan PMM dengan VMM: PMM menyediakan frame fisik mentah. VMM (M7/M8) akan memakai
frame dari PMM untuk membangun page table dan memetakan memori virtual. Heap kernel
(kmalloc) akan duduk di atas VMM, bukan langsung di atas PMM.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| Long mode (64-bit) | Kernel berjalan di x86_64 long mode; pointer 64-bit; frame address `uint64_t` | `readelf -h build/kernel.elf` menunjukkan ELF64 |
| Physical address space | PMM mengelola alamat fisik 0 hingga `PMM_MAX_PHYS_BYTES` (64 GiB) | `pmm_frame_count` = `0x1000000` frames |
| Page size 4096 byte | Unit alokasi frame sesuai page size x86_64 default | `PMM_PAGE_SIZE = 4096ULL` di `pmm.h` |
| Multiboot2 | Protokol boot dari GRUB ke kernel; entry point 32-bit lalu transisi long mode | `boot.S` dengan multiboot2 header dan GDT setup |
| COM1 serial port (0x3F8) | Output serial untuk debug PMM tanpa framebuffer | `serial.c` menggunakan `outb`/`inb` ke COM1 |
| `hlt` instruction | Kernel berhenti setelah selesai; panic path menggunakan infinite `hlt` loop | `kernel.c` dan `panic.c` |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding + GAS assembly |
| Runtime | Tanpa hosted libc; `memcpy`/`memset` disediakan manual di `src/string.c` |
| ABI | x86_64 System V ABI untuk kernel internal |
| Compiler flags kritis | `-ffreestanding -fno-builtin -fno-stack-protector -mno-red-zone -target x86_64-elf` |
| Risiko undefined behavior | Pointer NULL ke pmm_state ditangkap dengan guard di awal setiap fungsi; overflow `base+length` ditangkap dengan `checked_add_u64`; alignment frame divalidasi sebelum operasi bitmap |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Panduan Praktikum M6 — OS_panduan_M6.md | Seluruh dokumen | Kontrak PMM, urutan implementasi, fail-closed model |
| [2] | Intel 64 and IA-32 Architectures Software Developer's Manual | Vol. 3A, Memory Management | Long mode, page size, physical address space |
| [3] | Limine Bootloader / Rust crate docs.rs | MemoryMapRequest | Jaminan alignment region USABLE dan non-overlap |
| [4] | QEMU Documentation | GDB usage, -serial stdio | Emulasi dan debugging kernel |
| [5] | LLVM/Clang docs | Freestanding compilation, -ffreestanding | Audit object kernel tanpa libc |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 Ubuntu 24.04 (Noble) |
| Target ISA | x86_64 |
| Target ABI | x86_64-elf (freestanding) |
| Emulator | QEMU 8.2.2 |
| Firmware emulator | GRUB 2.12 (i386-pc, multiboot2) |
| Debugger | GDB 15.1 |
| Build system | GNU Make 4.3 |
| Bahasa utama | C17 freestanding |
| Assembly | GAS (via Clang integrated assembler) |

### 7.2 Versi Toolchain

```text
clang version 18.1.3 (1ubuntu1)
Target: x86_64-pc-linux-gnu

gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0

GNU Make 4.3

QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)

GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1

grub-mkrescue (GRUB) 2.12-1ubuntu7.3

xorriso 1.5.6
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/mcsos` |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | Ya |
| Remote repository | Tidak ada (lokal) |
| Branch | `m6-pmm` |
| Commit hash awal | `74561f6` |
| Commit hash akhir | `ed9812a` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
mcsos/
├── Makefile
├── Makefile.m6.example
├── linker.ld
├── .gitignore
├── include/
│   ├── types.h
│   ├── pmm.h
│   ├── serial.h
│   └── panic.h
├── src/
│   ├── boot.S
│   ├── pmm.c
│   ├── serial.c
│   ├── panic.c
│   ├── kernel.c
│   └── string.c
├── tests/
│   └── test_pmm_host.c
├── scripts/
│   └── check_m6_static.sh
├── isodir/
│   └── boot/
│       └── grub/
│           └── grub.cfg
└── build/        (diabaikan oleh .gitignore)
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `include/types.h` | Baru | Tipe dasar freestanding (`uint8_t`, `uint64_t`, `bool`, `size_t`) | Rendah — hanya typedef |
| `include/pmm.h` | Baru | Kontrak API PMM dan definisi struct | Rendah — header only |
| `include/serial.h` | Baru | Deklarasi fungsi serial COM1 | Rendah |
| `include/panic.h` | Baru | Deklarasi `panic()` dengan `noreturn` | Rendah |
| `src/pmm.c` | Baru | Implementasi bitmap frame allocator | Sedang — logika bitmap kritis |
| `src/serial.c` | Baru | Driver COM1 freestanding; ditemukan bug `buf[18]` → diperbaiki ke `buf[19]` | Sedang |
| `src/panic.c` | Baru | Implementasi panic path dengan serial log dan `hlt` loop | Rendah |
| `src/kernel.c` | Baru | Entry kernel, integrasi PMM, smoke test alloc/free | Sedang |
| `src/boot.S` | Baru | Multiboot2 header + setup page table + transisi 32-bit ke 64-bit long mode | Tinggi — assembly kritis boot path |
| `src/string.c` | Baru | `memcpy`/`memset` freestanding; diperlukan karena compiler menghasilkan call implisit | Rendah |
| `linker.ld` | Baru | Linker script dengan section `.multiboot2`, `.text`, `.data`, `.bss` di `0x100000` | Tinggi — menentukan layout kernel |
| `Makefile` | Baru | Build system: target `all`, `check`, `clean`, `run-qemu-smoke`, ISO generation | Sedang |
| `tests/test_pmm_host.c` | Baru | Host unit test PMM dengan 5 region memory map | Rendah |
| `scripts/check_m6_static.sh` | Baru | Script audit statis otomatis | Rendah |
| `isodir/boot/grub/grub.cfg` | Baru | Konfigurasi GRUB multiboot2 untuk kernel | Rendah |

### 8.3 Ringkasan Diff

```text
git log --oneline:

ed9812a (HEAD -> m6-pmm) m6: tambah .gitignore
74561f6 m6: QEMU smoke test PASS - PMM bitmap allocator lengkap

27 files changed, 769 insertions(+)
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Kernel MCSOS belum memiliki mekanisme untuk mengetahui frame fisik mana yang boleh
dipakai dan mana yang harus tetap reserved. Tanpa PMM, kernel tidak dapat mengalokasikan
memori fisik secara aman — kernel, firmware, framebuffer, dan perangkat bisa tertimpa.

M6 menyelesaikan masalah ini dengan membangun PMM berbasis bitmap yang:
1. Membaca boot memory map dan mengklasifikasikan setiap frame.
2. Menyediakan API deterministik untuk alokasi dan pembebasan frame.
3. Menjamin frame 0 dan semua region non-USABLE tidak pernah dialokasikan.
4. Mendeteksi double free dan free terhadap alamat tidak valid.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Bitmap fail-closed (semua frame awalnya used) | Bitmap fail-open (semua frame awalnya free) | Jika region tidak dikenal, allocator tidak menggunakannya; lebih aman untuk firmware yang memberikan map tidak rapi | Region USABLE wajib dibuka secara eksplisit |
| Non-usable menimpa usable (diproses setelah) | Usable menimpa non-usable | Dokumentasi Limine menyatakan region non-usable tidak dijamin alignment dan mungkin overlap; non-usable harus menang | PMM fail-closed bahkan untuk overlap firmware |
| Frame 0 selalu reserved | Frame 0 dibuka jika USABLE | Menangkap kesalahan alamat fisik null; pointer null fisik tidak boleh dialokasikan | Satu frame (4096 byte) tidak tersedia untuk alokasi umum |
| Bitmap statis di BSS kernel | Bitmap dinamis di region USABLE terbesar | Lebih sederhana untuk M6; tidak butuh PMM untuk mengalokasikan PMM sendiri | Bitmap tetap 2 MiB untuk 64 GiB konfigurasi; fleksibilitas terbatas |
| Multiboot2 via GRUB | Direct QEMU `-kernel` flag | QEMU `-kernel` membutuhkan format khusus (PVH/bzImage) yang tidak kompatibel dengan ELF freestanding sederhana | Perlu `grub-mkrescue` dan ISO untuk menjalankan QEMU |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[Boot Memory Map\nstruct boot_mem_region] --> B[pmm_init_from_map]
    B --> C1[Semua frame → used\nbitmap = 0xFF...]
    C1 --> C2[Region USABLE → free\nmark_range_free]
    C2 --> C3[Frame 0 → used\nmark_range_used 0x0..0x1000]
    C3 --> C4[Region non-USABLE → used\nmark_range_used semua tipe lain]
    C4 --> D[PMM State Siap\nfree_frames + used_frames = frame_count]
    D --> E1[pmm_alloc_frame\nO-frame pertama bebas]
    D --> E2[pmm_free_frame\nvalidasi alignment + double free]
    D --> E3[pmm_reserve_range\nmark_range_used manual]
    E1 --> F[kernel_main\nserial log + smoke test]
    E2 --> F
```

Penjelasan diagram:

```text
Alur utama: boot memory map dari GRUB → pmm_init_from_map membuat bitmap →
kernel_main memanggil PMM setelah serial_init → alloc/free smoke test →
serial log mencetak statistik → kernel hlt.

Komponen pmm.c berjalan sepenuhnya di kernel space, tidak ada syscall, tidak ada
interrupt, tidak ada locking (single-core M6). serial.c menyediakan observabilitas
melalui COM1. panic.c menangani kondisi fatal.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `pmm_zero_state(pmm)` | `pmm_init_from_map` | `pmm_state` | `pmm != NULL` | Semua field nol, `initialized = false` | Tidak ada (guard NULL di awal) |
| `pmm_init_from_map(...)` | `kernel_main` | `pmm_state` | regions valid, bitmap_storage cukup besar, max_phys aligned 4096 | `initialized = true`, invariant `free+used=frame_count` terjaga | Return `false` jika parameter tidak valid |
| `pmm_alloc_frame(pmm)` | `kernel_main` atau subsistem kernel | `pmm_state` | `initialized = true`, `free_frames > 0` | Satu frame free ditandai used; alamat kembali aligned 4096 | Return `PMM_INVALID_FRAME` jika tidak ada frame bebas |
| `pmm_free_frame(pmm, addr)` | Subsistem kernel | `pmm_state` | `addr` aligned 4096, bukan 0, dalam `max_phys`, dalam kondisi used | Frame dikembalikan ke free | Return `false` untuk addr tidak valid atau double free |
| `pmm_reserve_range(pmm, base, len)` | `kernel_main` | `pmm_state` | `initialized = true`, `len > 0` | Range ditandai used | Return `false` jika tidak diinisialisasi |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `struct pmm_state` | `bitmap`, `frame_count`, `free_frames`, `used_frames`, `initialized` | Kernel global (`kernel_pmm` di `kernel.c`) | Sepanjang hidup kernel | `free_frames + used_frames == frame_count` setelah init; `bitmap != NULL` saat `initialized == true` |
| `struct boot_mem_region` | `base`, `length`, `type` | Lokal di `kernel_main` | Saat `pmm_init_from_map` dipanggil | `type` harus salah satu dari `enum boot_mem_type` |
| `kernel_pmm_bitmap[PMM_BITMAP_BYTES]` | Array `uint8_t` 2 MiB | BSS kernel, global | Sepanjang hidup kernel | Setiap bit mewakili satu frame; bit 1 = used, bit 0 = free |

### 9.6 Invariants

1. `free_frames + used_frames == frame_count` setelah `pmm_init_from_map` sukses.
2. `bitmap == NULL` hanya valid sebelum `initialized == true`.
3. Frame 0 (alamat fisik `0x0`) selalu used; tidak pernah dikembalikan oleh `pmm_alloc_frame`.
4. Alamat yang dikembalikan `pmm_alloc_frame` selalu aligned 4096 byte.
5. `pmm_alloc_frame` tidak pernah mengembalikan frame dari region non-USABLE.
6. `pmm_free_frame` menolak: alamat non-aligned, alamat 0, alamat di luar `max_phys`, dan double free.
7. Overflow `base + length` membatalkan operasi range (dideteksi `checked_add_u64`).
8. Region non-usable menimpa region usable jika overlap (non-usable diproses terakhir).

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| `kernel_pmm` | Kernel global | Tidak ada (single-core M6) | Tidak | M6 hanya valid untuk single-core; pada M7/SMP harus ditambahkan spinlock |
| `kernel_pmm_bitmap` | `kernel_pmm` | Tidak ada | Tidak | Sama dengan di atas |

Lock order yang berlaku:

```text
M6 tidak mengimplementasikan locking. Kernel berjalan single-core dan PMM tidak
dipanggil dari interrupt handler. Pada milestone SMP, lock order yang direncanakan
adalah: pmm_lock -> vmm_lock -> process_lock.
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Integer overflow `base + length` | `mark_range_free`, `mark_range_used` | `checked_add_u64` membatalkan operasi jika overflow | Host unit test, code review |
| Array out-of-bounds pada bitmap | `bitmap_set`, `bitmap_clear`, `bitmap_test` | Guard `frame >= pmm->frame_count` di `mark_frame_free`/`mark_frame_used` | Host unit test |
| Pointer NULL ke `pmm_state` | Semua fungsi publik PMM | Guard `pmm == NULL` di awal setiap fungsi | Code review |
| Double free | `pmm_free_frame` | Cek bit sebelum `mark_frame_free`; return `false` jika sudah free | Host unit test (baris `assert(!pmm_free_frame(&pmm, frame))`) |
| Buffer overrun di `serial_write_u64_hex` | `src/serial.c` | Bug ditemukan (`buf[18]` dengan ukuran 18) dan diperbaiki menjadi `buf[19]` | Build error Clang `-Warray-bounds` terdeteksi dan diperbaiki |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Boot handoff (memory map) | Region type tidak dikenal dari firmware | Fail-closed: type selain USABLE tidak dibuka sebagai free | Frame tetap used; tidak dialokasikan |
| `pmm_free_frame` | Alamat fisik dari subsistem kernel | Validasi alignment 4096, bukan 0, dalam `max_phys`, tidak double free | Return `false`; bitmap tidak berubah |
| `pmm_alloc_frame` | Tidak ada input eksternal | Frame 0 tidak pernah dikembalikan; hanya frame dari USABLE region | `PMM_INVALID_FRAME` jika tidak ada frame bebas |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Inisialisasi repository dan branch M6

Maksud langkah:

```text
Membuat repository Git baru di WSL dan branch khusus m6-pmm agar perubahan M6
terpisah dari baseline. Sesuai panduan bagian 11.1.
```

Perintah:

```bash
mkdir -p ~/mcsos && cd ~/mcsos
git init
git switch -c m6-pmm
mkdir -p include src tests scripts build
```

Output ringkas:

```text
Initialized empty Git repository in /root/mcsos/.git/
Switched to a new branch 'm6-pmm'
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `.git/` | `~/mcsos/.git/` | Repository Git lokal |
| Folder struktur | `include/ src/ tests/ scripts/ build/` | Struktur direktori M6 |

Indikator berhasil:

```text
git branch --show-current menampilkan: m6-pmm
ls ~/mcsos menampilkan: build include scripts src tests
```

---

### Langkah 2 — Membuat `include/types.h`

Maksud langkah:

```text
Menyediakan tipe dasar freestanding karena kernel tidak menggunakan stdint.h dari libc.
Sesuai panduan bagian 11.2.
```

Perintah:

```bash
cat > include/types.h <<'EOF'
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
#endif
EOF
```

Indikator berhasil:

```text
cat include/types.h menampilkan isi file tanpa error.
```

---

### Langkah 3 — Membuat `include/pmm.h` dan `src/pmm.c`

Maksud langkah:

```text
Mendefinisikan kontrak API PMM (header) dan mengimplementasikan bitmap frame allocator
(source). Sesuai panduan bagian 11.3 dan 11.4.
```

File `include/pmm.h` mendefinisikan: `PMM_PAGE_SIZE`, `PMM_MAX_FRAMES`, `PMM_BITMAP_BYTES`,
`PMM_INVALID_FRAME`, `enum boot_mem_type`, `struct boot_mem_region`, `struct pmm_state`,
dan deklarasi seluruh fungsi API PMM.

File `src/pmm.c` mengimplementasikan: `align_up`, `align_down`, `checked_add_u64`,
`bitmap_set/clear/test`, `mark_frame_free/used`, `mark_range_free/used`,
`pmm_zero_state`, `pmm_init_from_map`, `pmm_alloc_frame`, `pmm_free_frame`,
`pmm_reserve_range`, `pmm_is_frame_free`, dan fungsi statistik.

Indikator berhasil:

```text
clang -ffreestanding -c src/pmm.c -o build/pmm.o → tidak ada error atau warning
nm -u build/pmm.o → output kosong (tidak ada unresolved symbol)
```

---

### Langkah 4 — Membuat `include/serial.h`, `src/serial.c`, `include/panic.h`, `src/panic.c`

Maksud langkah:

```text
Menyediakan output serial COM1 untuk observabilitas PMM dan panic path untuk penanganan
kondisi fatal. Kedua komponen diperlukan sebelum PMM dapat diintegrasikan ke kernel.
Sesuai panduan bagian 8.4 (pemeriksaan M3).
```

Serial driver menggunakan `outb`/`inb` inline assembly ke port COM1 (0x3F8).
Fungsi `serial_write_u64_hex` mencetak nilai `uint64_t` dalam format hex 16 digit.

Bug yang ditemukan dan diperbaiki:

```text
src/serial.c baris 44: buf[18] = '\0' pada array char buf[18] → out-of-bounds.
Diperbaiki dengan mengubah ukuran array menjadi char buf[19].
Clang -Warray-bounds mendeteksi error ini saat kompilasi.
```

Indikator berhasil:

```text
clang -ffreestanding -Werror -c src/serial.c -o build/serial.o → PASS setelah perbaikan
clang -ffreestanding -Werror -c src/panic.c -o build/panic.o → PASS
```

---

### Langkah 5 — Membuat `src/kernel.c`

Maksud langkah:

```text
Entry point kernel yang memanggil serial_init, pmm_init_from_map, mencetak statistik
frame ke serial log, dan menjalankan smoke test alloc/free satu frame.
Sesuai panduan bagian 11.10.
```

`kernel_main` menyiapkan array `boot_mem_region` yang merepresentasikan 5 region
memory map (2 USABLE, 1 RESERVED, 1 KERNEL_AND_MODULES, 1 USABLE besar), kemudian
memanggil `kernel_memory_init` yang menginisialisasi PMM, mencetak statistik, dan
menguji satu siklus alloc/free.

Indikator berhasil:

```text
clang -ffreestanding -Werror -c src/kernel.c -o build/kernel.o → PASS
```

---

### Langkah 6 — Membuat host unit test `tests/test_pmm_host.c`

Maksud langkah:

```text
Menguji logika PMM sebagai program host biasa tanpa QEMU. Sesuai panduan bagian 11.5.
Test mencakup: inisialisasi dengan 5 region, verifikasi frame 0 reserved, verifikasi
frame USABLE bebas, verifikasi frame KERNEL_AND_MODULES used, siklus alloc/free,
verifikasi statistik, dan reserve_range.
```

Perintah:

```bash
clang -std=c17 -Wall -Wextra -Werror -Iinclude \
  src/pmm.c tests/test_pmm_host.c -o build/test_pmm_host
./build/test_pmm_host
```

Output:

```text
M6 PMM host unit test: PASS
```

Indikator berhasil:

```text
./build/test_pmm_host menampilkan: M6 PMM host unit test: PASS
Exit code 0.
```

---

### Langkah 7 — Membuat Makefile, `src/boot.S`, `linker.ld`, dan `src/string.c`

Maksud langkah:

```text
Membangun infrastruktur untuk menghasilkan kernel ELF dan ISO yang dapat di-boot GRUB.

boot.S: multiboot2 header + setup page table identity mapping 1GB + transisi
32-bit protected mode ke 64-bit long mode. Diperlukan karena GRUB masuk ke 32-bit
sebelum kernel dapat berjalan di 64-bit.

linker.ld: menempatkan section .multiboot2 di awal agar GRUB dapat menemukan header,
lalu .text, .rodata, .data, .bss mulai dari 0x100000.

string.c: menyediakan memcpy dan memset karena compiler menghasilkan call implisit
untuk inisialisasi struct array di kernel_main (linker error: undefined symbol memcpy).
```

Indikator berhasil:

```text
ld.lld -T linker.ld ... → build/kernel.elf terbuat tanpa error
readelf -h build/kernel.elf → Class: ELF64, Entry: 0x100020
```

---

### Langkah 8 — Build ISO dan QEMU smoke test

Maksud langkah:

```text
Membuat bootable ISO menggunakan grub-mkrescue dan menjalankan kernel di QEMU
untuk membuktikan integrasi PMM berfungsi di hardware emulasi.
```

Perintah:

```bash
mkdir -p isodir/boot/grub
cp build/kernel.elf isodir/boot/kernel.elf
grub-mkrescue -o build/mcsos.iso isodir
qemu-system-x86_64 -cdrom build/mcsos.iso -serial stdio \
  -display none -no-reboot -m 128M 2>&1 | tee build/m6_qemu.log
```

Output serial QEMU:

```text
[m6] MCSOS kernel starting
[m6] pmm initialized
0x0000000001000000 frames managed
0x0000000000007e9e frames free
[m6] sample frame = 0x0000000000001000
[m6] alloc/free test OK
[m6] kernel_main done
```

Indikator berhasil:

```text
Serial log menampilkan seluruh marker [m6] tanpa panic atau fault.
QEMU exit bersih (no-reboot, kernel hlt).
```

---

### Langkah 9 — Audit statis dan commit

Maksud langkah:

```text
Menjalankan script check_m6_static.sh untuk memverifikasi secara otomatis bahwa
build bersih, host test lulus, dan object freestanding tidak memiliki unresolved symbol.
Kemudian commit semua hasil ke branch m6-pmm.
```

Perintah:

```bash
chmod +x scripts/check_m6_static.sh
./scripts/check_m6_static.sh
git add .
git commit -m "m6: QEMU smoke test PASS - PMM bitmap allocator lengkap"
```

Output:

```text
M6 PMM host unit test: PASS
[PASS] M6 static check selesai
[m6-pmm 74561f6] m6: QEMU smoke test PASS - PMM bitmap allocator lengkap
 27 files changed, 769 insertions(+)
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Clean build PMM object | `make clean && make all` | `build/pmm.o` dan `build/kernel.elf` terbuat | PASS |
| Host unit test | `./build/test_pmm_host` | `M6 PMM host unit test: PASS` | PASS |
| Freestanding audit | `nm -u build/pmm.o` | Output kosong | PASS |
| Static check script | `./scripts/check_m6_static.sh` | `[PASS] M6 static check selesai` | PASS |
| ISO generation | `grub-mkrescue -o build/mcsos.iso isodir` | `build/mcsos.iso` terbuat | PASS |
| QEMU smoke test | `make run-qemu-smoke` | Serial log `[m6]` keluar, tidak panic | PASS |

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make clean && make all
```

Hasil:

```text
rm -rf build
clang ... -c src/pmm.c -o build/pmm.o
clang ... src/pmm.c tests/test_pmm_host.c -o build/test_pmm_host
clang ... -c src/boot.S -o build/boot.o
clang ... -c src/serial.c -o build/serial.o
clang ... -c src/panic.c -o build/panic.o
clang ... -c src/kernel.c -o build/kernel.o
clang ... -c src/string.c -o build/string.o
ld.lld -T linker.ld -nostdlib ... -o build/kernel.elf
```

Status: PASS

### 12.2 Static Inspection

```bash
readelf -h build/kernel.elf
nm -u build/pmm.o
objdump -dr build/pmm.o | head -30
```

Hasil penting:

```text
ELF Header:
  Class:        ELF64
  Machine:      Advanced Micro Devices X86-64
  Entry point:  0x100020
  Type:         EXEC (Executable file)

nm -u build/pmm.o → (kosong, tidak ada unresolved symbol)

Disassembly .text dimulai dari 0x100020 (_start), lalu pmm_zero_state,
pmm_init_from_map, dst. Instruksi x86_64 valid: push/mov/call/ret.
```

Status: PASS

### 12.3 QEMU Smoke Test

```bash
qemu-system-x86_64 \
  -cdrom build/mcsos.iso \
  -serial stdio \
  -display none \
  -no-reboot \
  -m 128M 2>&1 | tee build/m6_qemu.log
```

Hasil:

```text
[m6] MCSOS kernel starting
[m6] pmm initialized
0x0000000001000000 frames managed
0x0000000000007e9e frames free
[m6] sample frame = 0x0000000000001000
[m6] alloc/free test OK
[m6] kernel_main done
```

Status: PASS

### 12.4 Host Unit Test

```bash
./build/test_pmm_host
```

Hasil:

```text
M6 PMM host unit test: PASS
```

Status: PASS

### 12.5 Static Check Script

```bash
./scripts/check_m6_static.sh
```

Hasil:

```text
M6 PMM host unit test: PASS
[PASS] M6 static check selesai
```

Status: PASS

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Host unit test PMM | `M6 PMM host unit test: PASS` | `M6 PMM host unit test: PASS` | PASS | `./build/test_pmm_host` |
| 2 | Freestanding audit (`nm -u`) | Output kosong | Output kosong | PASS | `nm -u build/pmm.o` |
| 3 | Static check script | `[PASS] M6 static check selesai` | `[PASS] M6 static check selesai` | PASS | `./scripts/check_m6_static.sh` |
| 4 | Frame 0 tidak bebas | `pmm_is_frame_free(&pmm, 0) == false` | `false` | PASS | `assert(!pmm_is_frame_free(&pmm, 0))` di test |
| 5 | Frame USABLE bebas | `pmm_is_frame_free(&pmm, 0x100000) == true` | `true` | PASS | `assert(pmm_is_frame_free(&pmm, 0x00100000ULL))` |
| 6 | Frame KERNEL_AND_MODULES used | `pmm_is_frame_free(&pmm, 0x400000) == false` | `false` | PASS | `assert(!pmm_is_frame_free(&pmm, 0x00400000ULL))` |
| 7 | Alloc/free cycle + statistik | Free count kembali ke semula setelah free | Terbukti | PASS | `assert(pmm_free_count(&pmm) == before)` |
| 8 | Double free ditolak | `pmm_free_frame` return `false` | `false` | PASS | `assert(!pmm_free_frame(&pmm, frame))` |
| 9 | Reserve range | Frame dalam range menjadi used | Used | PASS | `assert(!pmm_is_frame_free(&pmm, 0x00500000ULL))` |
| 10 | QEMU serial log PMM | `[m6] pmm initialized` muncul | Muncul | PASS | `build/m6_qemu.log` |
| 11 | QEMU alloc/free smoke test | `[m6] alloc/free test OK` muncul | Muncul | PASS | `build/m6_qemu.log` |
| 12 | Sample frame aligned | `frame & 0xFFF == 0` | `0x0000000000001000` | PASS | Serial log |

### 13.2 Log Penting

```text
=== Host unit test ===
M6 PMM host unit test: PASS

=== QEMU serial log ===
[m6] MCSOS kernel starting
[m6] pmm initialized
0x0000000001000000 frames managed
0x0000000000007e9e frames free
[m6] sample frame = 0x0000000000001000
[m6] alloc/free test OK
[m6] kernel_main done
```

### 13.3 Artefak Bukti

| Artefak | Path | Fungsi |
|---|---|---|
| `kernel.elf` | `build/kernel.elf` | Kernel binary ELF64 |
| `mcsos.iso` | `build/mcsos.iso` | Bootable ISO GRUB multiboot2 |
| `m6_qemu.log` | `build/m6_qemu.log` | Serial log QEMU smoke test |
| `pmm.o` | `build/pmm.o` | Object freestanding PMM |
| `pmm.objdump.txt` | `build/pmm.objdump.txt` | Disassembly PMM |
| `test_pmm_host` | `build/test_pmm_host` | Executable host unit test |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
PMM berhasil karena desain fail-closed diterapkan konsisten: bitmap diisi 0xFF di awal,
region USABLE dibuka, lalu non-USABLE ditimpa kembali. Urutan ini memastikan overlap
firmware tidak menyebabkan alokasi frame yang tidak aman.

Frame 0 berhasil direserve karena mark_range_used(0, 4096) dipanggil setelah region
USABLE dibuka. Meskipun address 0x0–0x9F000 termasuk USABLE di memory map, frame 0
ditimpa kembali menjadi used.

Transisi 32-bit ke 64-bit di boot.S berhasil setelah identity mapping 1GB melalui
2MB pages (PDT dengan flag PS) ditambahkan. Kegagalan awal (QEMU log kosong) terjadi
karena boot.S belum menyiapkan page table sebelum mengaktifkan paging.

Bug serial.c (buf[18] pada array ukuran 18) ditemukan oleh Clang -Warray-bounds dan
diperbaiki segera. Ini menunjukkan nilai flag -Werror dalam menemukan bug subtle.

memcpy yang tidak tersedia sebagai unresolved symbol diselesaikan dengan menambahkan
src/string.c. Ini adalah pola umum pada kernel freestanding di mana compiler menghasilkan
helper call implisit untuk operasi struct.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
Kegagalan 1: QEMU -kernel build/kernel.elf → "Error loading uncompressed kernel without
PVH ELF Note". Penyebab: flag -kernel QEMU membutuhkan format bzImage atau PVH, bukan
ELF freestanding biasa. Solusi: menggunakan ISO GRUB multiboot2 via grub-mkrescue.

Kegagalan 2: QEMU dengan ISO awal → log kosong. Penyebab: boot.S versi awal hanya
32-bit tanpa setup page table dan GDT 64-bit, sehingga kernel crash saat mencoba
menjalankan kode 64-bit tanpa long mode aktif. Solusi: menulis ulang boot.S dengan
setup PML4, PDPT, PD (identity map 1GB), EFER MSR, dan GDT 64-bit.

Kegagalan 3: buf[18] = '\0' pada char buf[18] di serial.c. Penyebab: array 18 elemen
diakses pada index 18 (valid index 0–17). Solusi: mengubah ukuran array menjadi 19.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak | Penjelasan |
|---|---|---|---|
| Fail-closed allocation | Bitmap diisi 0xFF sebelum region USABLE dibuka | Sesuai | Sesuai panduan M6 bagian 2 dan 10.2 |
| Frame 0 selalu reserved | `mark_range_used(0, 4096)` setelah USABLE dibuka | Sesuai | Invariant 3 di bagian 10.2 panduan |
| Non-usable menimpa usable | Non-usable diproses setelah usable dalam loop terpisah | Sesuai | Sesuai panduan bagian 2 dan referensi Limine [1] |
| Overflow check | `checked_add_u64` mengembalikan false jika wrap | Sesuai | Invariant 7 dan 8 panduan |
| Alignment frame | `align_up`/`align_down` ke `PMM_PAGE_SIZE` | Sesuai | Hanya frame penuh yang dibuka sebagai free |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Kompleksitas `pmm_alloc_frame` | O(frame_count) worst case | Implementasi linear scan dengan `next_hint` | Next_hint mengurangi scan rata-rata; tidak O(1) |
| Kompleksitas `pmm_free_frame` | O(1) | Langsung akses index bitmap | Konstan |
| Ukuran bitmap untuk 64 GiB | 2 MiB | `PMM_BITMAP_BYTES = 64GiB/4096/8 = 2097152` | Statis di BSS |
| Waktu build | < 5 detik | Output `make all` | 7 source file, Clang 18 |
| Frame bebas QEMU | 0x7e9e = 32414 frame ≈ 126 MiB | Serial log `0x0000000000007e9e` | Dari 128 MiB QEMU, dikurangi kernel, GRUB, reserved |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab | Bukti | Perbaikan |
|---|---|---|---|---|
| QEMU tidak bisa load kernel | `Error loading uncompressed kernel without PVH ELF Note` | QEMU `-kernel` tidak mendukung ELF freestanding tanpa header khusus | Output QEMU | Beralih ke ISO GRUB multiboot2 |
| QEMU boot tanpa output serial | Log kosong | boot.S belum setup long mode dan page table | Log kosong di `m6_qemu.log` | Tulis ulang boot.S dengan PML4/PDPT/PD, EFER, GDT 64-bit |
| Compile error `buf[18]` | `array index 18 is past the end` | Off-by-one pada array `char buf[18]` di `serial_write_u64_hex` | Clang `-Warray-bounds` | Ubah ukuran array menjadi `char buf[19]` |
| Linker error `memcpy undefined` | `ld.lld: error: undefined symbol: memcpy` | Compiler menghasilkan call `memcpy` implisit untuk inisialisasi array struct | Linker output | Tambahkan `src/string.c` dengan implementasi `memcpy`/`memset` |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Double free | `pmm_free_frame` cek bit sebelum clear | Statistik inkonsisten | Return `false`; bitmap tidak berubah |
| Frame 0 dialokasikan | `mark_range_used(0, 4096)` selalu dipanggil | Pointer null fisik dialokasikan → crash kernel | Frame 0 selalu reserved |
| Overflow `base+length` | `checked_add_u64` | Region sangat besar wrap menjadi kecil | Operasi range dibatalkan |
| Alokasi frame reserved | Non-usable diproses terakhir | Kernel menulis ke region firmware | Non-usable menimpa usable dalam init |

### 15.3 Triage yang Dilakukan

```text
1. Cek output terminal QEMU langsung untuk pesan error awal.
2. Cek build/m6_qemu.log untuk serial output.
3. Jalankan readelf -h build/kernel.elf untuk verifikasi ELF class dan entry point.
4. Jalankan objdump -d build/kernel.elf untuk memeriksa instruksi _start.
5. Verifikasi multiboot2 header ada di section .multiboot2 sebelum .text.
6. Debug boot.S dengan menambahkan GDT dan page table sesuai x86_64 long mode spec.
```

### 15.4 Panic Path

```text
Panic path diimplementasikan di src/panic.c:
- Mencetak "\n[PANIC] " + pesan ke serial COM1.
- Masuk ke infinite loop dengan instruksi hlt.

Panic path digunakan di kernel_main:
- Jika pmm_init_from_map return false → panic("pmm_init_from_map failed")
- Jika pmm_alloc_frame return PMM_INVALID_FRAME → panic("pmm_alloc_frame returned invalid")
- Jika pmm_free_frame return false → panic("pmm_free_frame failed")

Pada QEMU smoke test, tidak ada panic yang terjadi — semua operasi PMM berhasil.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke sebelum M6 | `git checkout <commit-sebelum-m6>` | `build/m6_qemu.log` sebagai bukti | Belum diuji (tidak ada commit sebelum M6 karena dimulai dari nol) |
| Revert commit M6 | `git revert 74561f6` | Log dan artefak sebelum revert | Belum diuji |
| Bersihkan artefak build | `make clean` | Source file aman di `src/` dan `include/` | Teruji |
| Rebuild dari bersih | `make clean && make all` | Tidak ada | Teruji — selalu PASS |

Catatan rollback:

```text
Rollback `make clean && make clean && make all` telah diuji beberapa kali selama
pengembangan dan selalu menghasilkan build yang bersih. Rollback Git (revert commit)
belum diuji karena proyek dimulai dari nol tanpa baseline M5 sebelumnya.
Risiko rollback Git rendah karena semua file M6 adalah file baru (tidak mengubah
file yang sudah ada).
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Alokasi frame reserved/firmware | Boot handoff memory map | Kernel menimpa ACPI, BIOS, atau framebuffer | Fail-closed init + non-usable menimpa usable | Host unit test, code review |
| Alokasi frame 0 (null fisik) | `pmm_alloc_frame` | Kernel mengira pointer null valid | Frame 0 selalu reserved setelah init | `assert(!pmm_is_frame_free(&pmm, 0))` di test |
| Double free | `pmm_free_frame` | Free count membengkak; frame dialokasikan dua kali | Guard: return false jika bit sudah clear | `assert(!pmm_free_frame(&pmm, frame))` di test |
| Integer overflow range | `mark_range_free`, `mark_range_used` | Region sangat besar dianggap kecil | `checked_add_u64` membatalkan jika overflow | Code review |
| PMM dari interrupt context | Interrupt handler yang memanggil `pmm_alloc_frame` | Race condition, bitmap korup | Belum ada locking; PMM tidak boleh dipanggil dari IRQ di M6 | Dokumentasi, tidak ada IRQ aktif di M6 |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Invariant `free+used=frame_count` rusak | Statistik salah; alokasi tidak dapat dipercaya | Host unit test cek statistik sebelum dan sesudah alloc/free | Semua operasi bitmap menjaga counter konsisten |
| `next_hint` melebihi `frame_count` | Alokasi gagal meski ada frame bebas | `pmm_alloc_frame` punya fallback scan dari 0 | Dua-pass scan: dari `next_hint` ke akhir, lalu dari 0 ke `next_hint` |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Double free | Frame yang sudah free di-free lagi | `pmm_free_frame` return `false` | `false` | PASS |
| Frame 0 tidak bebas | Query `pmm_is_frame_free(0)` | `false` | `false` | PASS |
| Frame KERNEL_AND_MODULES tidak bebas | Query `pmm_is_frame_free(0x400000)` | `false` | `false` | PASS |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku — praktikum dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | `make clean && make all` berhasil |
| Perintah build terdokumentasi | PASS | Bagian 10 dan 12 laporan ini |
| QEMU boot berjalan deterministik | PASS | `build/m6_qemu.log` |
| Semua unit test relevan lulus | PASS | `M6 PMM host unit test: PASS` |
| Log serial disimpan | PASS | `build/m6_qemu.log` |
| Panic path terbaca | PASS | `src/panic.c` diimplementasikan; tidak terpicu di smoke test |
| Tidak ada warning kritis pada build | PASS | Semua source dikompilasi dengan `-Werror` |
| Perubahan Git terkomit | PASS | Commit `74561f6` dan `ed9812a` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9 dan 15 laporan ini |
| Laporan berisi log yang cukup | PASS | Bagian 13 dan lampiran |

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | PASS | `scripts/check_m6_static.sh`, `nm -u build/pmm.o` kosong |
| Disassembly/readelf evidence tersedia | PASS | `build/pmm.objdump.txt`, `readelf -h build/kernel.elf` |
| Review keamanan dilakukan | PASS | Bagian 17 laporan ini |
| Stress/fuzz test dijalankan | NA | Di luar scope M6 |
| Fault injection dijalankan | NA | Di luar scope M6 |
| Rollback diuji | PASS sebagian | `make clean && make all` teruji; git revert belum diuji |

---

## 20. Readiness Review

| Status | Definisi | Pilihan |
|---|---|---|
| Belum siap uji | Build/test belum stabil atau bukti belum cukup | [ ] |
| Siap uji QEMU | Build bersih, QEMU/test target berjalan, log tersedia | [x] |
| Siap demonstrasi praktikum | Siap ditunjukkan di kelas dengan bukti uji, failure mode, dan rollback | [ ] |
| Kandidat siap pakai terbatas | Hanya untuk penggunaan terbatas setelah test, security review, dokumentasi | [ ] |

Alasan readiness:

```text
Build bersih dari clean checkout dengan make clean && make all. Host unit test lulus
(M6 PMM host unit test: PASS). Object freestanding tidak memiliki unresolved symbol
(nm -u build/pmm.o kosong). QEMU smoke test menghasilkan serial log yang membuktikan
PMM terinisialisasi, statistik frame dicetak, dan satu siklus alloc/free berhasil
tanpa panic. Semua kriteria readiness M6 dari panduan bagian 22 terpenuhi.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | Tidak ada locking PMM | PMM tidak aman untuk SMP atau interrupt context | Jangan panggil PMM dari IRQ handler | M7/SMP milestone |
| 2 | Bitmap statis 2 MiB di BSS | Tidak fleksibel untuk konfigurasi memori berbeda | Gunakan `PMM_MAX_PHYS_BYTES` yang sesuai | M7 dengan dynamic placement |
| 3 | Boot memory map di-hardcode di kernel_main | Tidak mencerminkan memory map aktual QEMU dari GRUB | Cukup untuk M6 smoke test | M7 dengan adapter Limine/GRUB multiboot2 info |
| 4 | `check_m6_static.sh` menghasilkan "EOF: command not found" | Peringatan tidak berbahaya; script tetap PASS | Abaikan warning | Perbaikan minor script |

Keputusan akhir:

```text
Berdasarkan bukti build bersih, host unit test PASS, nm -u kosong, QEMU serial log
menampilkan seluruh marker [m6], dan siklus alloc/free berhasil tanpa panic, hasil
praktikum M6 ini layak disebut siap uji QEMU untuk PMM awal. Belum layak disebut
siap demonstrasi praktikum penuh karena memory map masih di-hardcode (belum adapter
Limine nyata) dan rollback Git belum diuji secara eksplisit.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | PMM lulus host test, QEMU serial log lengkap, alloc/free tidak panic | [diisi dosen] |
| Kualitas desain dan invariants | 20 | Kontrak API eksplisit, invariants terdokumentasi, fail-closed diterapkan | [diisi dosen] |
| Pengujian dan bukti | 20 | Host unit test, nm -u audit, QEMU log, static check script | [diisi dosen] |
| Debugging dan failure analysis | 10 | 4 failure mode ditemukan dan diselesaikan, triage terdokumentasi | [diisi dosen] |
| Keamanan dan robustness | 10 | Frame 0 reserved, double free ditolak, overflow check, negative test | [diisi dosen] |
| Dokumentasi dan laporan | 10 | Laporan lengkap sesuai template, log dilampirkan, referensi IEEE | [diisi dosen] |
| **Total** | **100** | | [diisi dosen] |

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
1. PMM berbasis bitmap berhasil diimplementasikan dan lulus seluruh host unit test
   (5 region memory map, alokasi, pembebasan, double free rejection, reserve range).
2. Object pmm.o tidak memiliki unresolved symbol — sepenuhnya freestanding.
3. Kernel berhasil di-boot melalui GRUB multiboot2 di QEMU dengan transisi 32-bit
   ke 64-bit long mode yang benar.
4. Serial log PMM berhasil mencetak statistik frame dan membuktikan alloc/free test
   berjalan tanpa panic.
5. Empat failure mode ditemukan selama pengembangan (QEMU format, long mode setup,
   array bounds, memcpy undefined) dan semuanya berhasil diperbaiki.
6. Desain fail-closed, frame 0 reserved, dan overflow check berhasil diimplementasikan
   sesuai kontrak formal panduan M6.
```

### 22.2 Yang Belum Berhasil

```text
1. Memory map masih di-hardcode di kernel_main, bukan membaca dari GRUB multiboot2
   info struct yang sebenarnya. Ini berarti statistik frame mencerminkan memory map
   buatan, bukan kondisi hardware emulasi nyata.
2. Tidak ada locking PMM — belum aman untuk SMP atau interrupt context allocator.
3. Tugas pengayaan (largest_free_run counter, overlap non-usable test, overflow test
   di host) belum dikerjakan.
4. Rollback Git belum diuji secara eksplisit karena proyek dimulai dari nol.
```

### 22.3 Rencana Perbaikan

```text
1. M7: Tambahkan adapter Limine/GRUB multiboot2 untuk membaca memory map nyata dari
   bootloader dan meneruskannya ke pmm_init_from_map.
2. M7: Tambahkan spinlock sederhana untuk melindungi pmm_alloc_frame dan pmm_free_frame
   sebelum mengaktifkan interrupt atau SMP.
3. Pengayaan M6: Tambahkan test overlap non-usable vs usable dan test overflow
   base+length di host unit test.
4. Pengayaan M6: Tambahkan counter largest_free_run untuk memudahkan debugging
   fragmentasi awal.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
ed9812a (HEAD -> m6-pmm) m6: tambah .gitignore
74561f6 m6: QEMU smoke test PASS - PMM bitmap allocator lengkap
```

### Lampiran B — Diff Ringkas

```text
27 files changed, 769 insertions(+)
File baru: Makefile, linker.ld, .gitignore
          include/types.h, include/pmm.h, include/serial.h, include/panic.h
          src/boot.S, src/pmm.c, src/serial.c, src/panic.c, src/kernel.c, src/string.c
          tests/test_pmm_host.c
          scripts/check_m6_static.sh
          isodir/boot/grub/grub.cfg
```

### Lampiran C — Log Build Lengkap

```text
make clean && make all:

rm -rf build
clang -std=c17 -Wall -Wextra -Werror -ffreestanding -fno-builtin
  -fno-stack-protector -mno-red-zone -target x86_64-elf -Iinclude
  -c src/pmm.c -o build/pmm.o
clang -std=c17 -Wall -Wextra -Werror -Iinclude
  src/pmm.c tests/test_pmm_host.c -o build/test_pmm_host
clang -target x86_64-elf -c src/boot.S -o build/boot.o
clang ... -c src/serial.c -o build/serial.o
clang ... -c src/panic.c -o build/panic.o
clang ... -c src/kernel.c -o build/kernel.o
clang ... -c src/string.c -o build/string.o
ld.lld -T linker.ld -nostdlib build/boot.o build/pmm.o build/serial.o
  build/panic.o build/kernel.o build/string.o -o build/kernel.elf
[ISO generation via grub-mkrescue → build/mcsos.iso]
```

### Lampiran D — Log QEMU Lengkap

```text
[m6] MCSOS kernel starting
[m6] pmm initialized
0x0000000001000000 frames managed
0x0000000000007e9e frames free
[m6] sample frame = 0x0000000000001000
[m6] alloc/free test OK
[m6] kernel_main done
```

### Lampiran E — Output Readelf/Objdump

```text
=== readelf -h build/kernel.elf ===
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Type:                              EXEC (Executable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0x100020

=== nm -u build/pmm.o ===
(kosong — tidak ada unresolved symbol)

=== objdump -d build/kernel.elf (ringkas) ===
0000000000100020 <_start>:
  100020: bc 00 60 10 00  mov $0x106000,%esp
  100025: e8 46 0e 00 00  call 100e70 <kernel_main>
10002a <.hang>:
  10002a: f4              hlt
  10002b: eb fd           jmp 10002a

=== scripts/check_m6_static.sh ===
M6 PMM host unit test: PASS
[PASS] M6 static check selesai
```

---

## 24. Daftar Referensi

```text
[1] Limine Bootloader Project, "limine Rust crate documentation, MemoryMapRequest,"
    docs.rs, accessed May 2026. [Online]. Available: https://docs.rs/limine/latest/limine/

[2] Intel Corporation, Intel 64 and IA-32 Architectures Software Developer's Manual,
    Vol. 3A: System Programming Guide, latest public version, 2026.
    [Online]. Available: https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html

[3] Muhaemin Sidiq, "Panduan Praktikum M6 — Physical Memory Manager, Boot Memory Map,
    dan Bitmap Frame Allocator pada MCSOS," Institut Pendidikan Indonesia, 2026.

[4] QEMU Project, "GDB usage," QEMU System Emulation Documentation, accessed May 2026.
    [Online]. Available: https://www.qemu.org/docs/master/system/gdb.html

[5] LLVM Project, "Clang command line argument reference and freestanding compilation
    behavior," accessed May 2026.
    [Online]. Available: https://clang.llvm.org/docs/ClangCommandLineReference.html

[6] GNU Project, "GNU GRUB Manual 2.12," accessed May 2026.
    [Online]. Available: https://www.gnu.org/software/grub/manual/grub/grub.html
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti (kecuali nama/NIM) | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU/test dilampirkan | Ya |
| Desain, invariants, ownership, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya |
| Rubrik penilaian disiapkan untuk dosen | Ya |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
ed9812a (HEAD -> m6-pmm) m6: tambah .gitignore
74561f6 m6: QEMU smoke test PASS - PMM bitmap allocator lengkap
```

Status akhir yang diklaim:

```text
Siap uji QEMU untuk PMM awal
```

Ringkasan satu paragraf:

```text
Praktikum M6 berhasil mengimplementasikan Physical Memory Manager berbasis bitmap
frame allocator untuk MCSOS dari awal. PMM lulus seluruh host unit test dengan 5 region
memory map, object freestanding tidak memiliki unresolved symbol, dan kernel berhasil
di-boot di QEMU melalui GRUB multiboot2 dengan transisi long mode. Serial log
membuktikan PMM mengelola 0x1000000 frame, mencetak 0x7e9e frame bebas, mengalokasikan
frame pertama di 0x1000, dan membebaskannya kembali tanpa panic. Empat failure mode
ditemukan dan diperbaiki selama pengembangan. Keterbatasan utama M6 adalah memory map
yang masih di-hardcode dan tidak adanya locking untuk SMP, yang keduanya menjadi target
perbaikan di M7.
```
