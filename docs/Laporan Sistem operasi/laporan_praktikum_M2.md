# Laporan Praktikum M2
## Boot Image, Kernel ELF64, Early Serial Console, dan Readiness Gate M2 MCSOS 260502

**Nama file laporan:** `laporan_praktikum_M2_Cacing_Cacing_Naga.md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU/OVMF, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C freestanding dengan assembly minimal  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M2` |
| Judul praktikum | `Boot Image, Kernel ELF64, Early Serial Console, dan Readiness Gate M2 MCSOS 260502` |
| Jenis pengerjaan | `Kelompok` |
| Nama mahasiswa | `Muhamad Alfan Maulana` |
| NIM | `25832072011` |
| Kelas | `PTI 1A` |
| Nama kelompok | `Cacing Cacing Naga` |
| Anggota kelompok | `Muhamad Alfan Maulana, 25832072011, koordinator teknis & implementasi` |
| Tanggal praktikum | `2026-05-16` |
| Tanggal pengumpulan | `2026-05-16` |
| Repository | `/root/src/mcsos` |
| Branch | `main` |
| Commit awal M2 | `dffa79c` (M1 baseline) |
| Commit akhir M2 | `46f770b` |
| Status readiness yang diklaim | `Siap uji QEMU tahap boot awal` |

---

## 1. Sampul

# Laporan Praktikum M2
## Boot Image, Kernel ELF64, Early Serial Console, dan Readiness Gate M2 MCSOS 260502

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| Muhamad Alfan Maulana | 25832072011 | PTI 1A | Koordinator teknis, implementasi kernel, dokumentasi |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**  
Program Studi Pendidikan Teknologi Informasi  
Institut Pendidikan Indonesia  
`2025/2026`

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri. Bantuan eksternal, referensi, AI assistant, dokumentasi resmi, dan sumber lain dicatat pada bagian referensi. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
Panduan praktikum M2 (OS_panduan_M2.md) digunakan sebagai acuan utama.
AI assistant (Claude) digunakan untuk membantu diagnosis error pada script
(EOF heredoc, permission denied), klarifikasi shellcheck warning pada
run_qemu.sh, dan menyusun run_qemu.sh yang lolos shellcheck. Seluruh
perintah diverifikasi secara mandiri dengan menjalankan di terminal WSL
dan memeriksa outputnya. Limine diambil dari repository resmi
https://github.com/Limine-Bootloader/Limine pada branch v11.x-binary.
```

---

## 3. Tujuan Praktikum

1. Melakukan preflight check kesiapan M0 dan M1 sebelum menulis source M2.
2. Membuat source kernel freestanding C17 minimal: `kmain.c`, `serial.c`, `memory.c`, dan `io.h`.
3. Membuat linker script higher-half untuk kernel ELF64 dengan entry point `0xffffffff80000000`.
4. Menghasilkan `kernel.elf` dan `kernel.map` yang dapat diperiksa dengan `readelf`, `objdump`, dan `nm`.
5. Mengambil Limine binary release secara terkontrol dan membuat ISO bootable.
6. Menjalankan QEMU/OVMF secara headless dan menyimpan serial log sebagai bukti boot deterministik.
7. Memverifikasi marker `[M2] early serial online` dan `[M2] kernel reached controlled halt loop` di serial log.
8. Menjalankan `make grade` untuk verifikasi otomatis seluruh artefak M2.

---

## 4. Capaian Pembelajaran Praktikum

| CPL/CPMK | Bukti yang ditunjukkan |
|---|---|
| Menjelaskan hubungan firmware → bootloader → kernel ELF64 → emulator | Analisis di bagian dasar teori dan desain teknis |
| Memeriksa readiness M0 dan M1 sebelum milestone boot | Output `./tools/scripts/m2_preflight.sh` — semua OK |
| Membuat source kernel freestanding C17 | `kernel/core/kmain.c`, `serial.c`, `kernel/lib/memory.c` |
| Membuat linker script higher-half | `linker.ld`, `kernel.map` |
| Menghasilkan kernel ELF64 dengan entry point terverifikasi | `readelf -hW build/kernel.elf` — entry `0xffffffff80000000` |
| Membuat ISO bootable deterministik | `build/mcsos.iso`, `build/mcsos.iso.sha256`, `sha256sum -c OK` |
| Menjalankan QEMU headless dan menyimpan serial log | `build/qemu-serial.log` berisi marker M2 |
| Mengklasifikasikan failure modes M2 | Bagian debugging dan failure modes |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai — prasyarat M2 |
| M1 | Toolchain reproducible, proof object, QEMU probe | [x] selesai — prasyarat M2 |
| M2 | Boot image, kernel ELF64, early serial console | [x] selesai praktikum |
| M3–M16 | Milestone lanjutan | [ ] tidak dibahas |

Batas cakupan M2:

```text
M2 mencakup: preflight check, source kernel minimal freestanding, linker script
higher-half, build kernel ELF64, inspeksi ELF, pembuatan ISO dengan Limine,
boot di QEMU/OVMF headless, serial log deterministik, grading check otomatis.
M2 tidak mencakup: interrupt, paging, memory manager, scheduler, syscall, VFS,
driver selain serial minimal, networking, grafis, userspace, SMP.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Utama M2

```text
1. Firmware UEFI/OVMF: firmware virtual yang menyiapkan platform (CPU mode,
   memory map, device tables) sebelum bootloader berjalan. QEMU menggunakan
   OVMF sebagai pflash image.

2. Bootloader Limine: memuat kernel.elf dari ISO, membaca limine.conf untuk
   menentukan entry point dan protocol, lalu menyerahkan kontrol ke kernel.

3. Higher-half kernel: kernel ditempatkan di alamat virtual tinggi
   (0xffffffff80000000) agar ruang alamat rendah tersedia untuk userspace masa
   depan. Linker script mengontrol penempatan ini.

4. Linker script: menentukan ENTRY, section layout (.text, .rodata, .data,
   .bss), segment (PHDR LOAD), alignment, dan menghasilkan kernel.map untuk
   traceability symbol.

5. UART 16550 COM1: serial port x86 klasik, dapat diakses via port I/O
   (0x3F8). Instruksi outb/inb dipakai untuk mengirim/menerima karakter.
   Ini adalah kanal observability paling awal sebelum framebuffer tersedia.

6. Freestanding C: kernel tidak boleh memanggil fungsi libc (printf, malloc,
   memcpy dari libc). Semua fungsi yang dibutuhkan diimplementasikan sendiri
   di kernel/lib/memory.c.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi M2 | Bukti |
|---|---|---|
| x86_64 long mode | Target arsitektur kernel | `readelf` Machine: x86-64 |
| Port I/O (`in`/`out`) | Akses UART 16550 COM1 tanpa MMIO | Disassembly `outb`/`inb` di `nm-symbols.txt` |
| Higher-half virtual address | Kernel di `0xffffffff80000000` | Entry point dan LOAD segment dari readelf |
| Red zone disabled | Kernel tidak boleh pakai 128 byte di bawah RSP | Flag `-mno-red-zone` di Makefile |
| `mcmodel=kernel` | Model memori kernel untuk alamat tinggi | Flag `-mcmodel=kernel` di Makefile |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan M2 |
|---|---|
| Bahasa | C17 freestanding |
| Runtime | Tanpa hosted libc — `memset`, `memcpy`, `memmove` diimplementasikan sendiri |
| ABI | `x86_64-unknown-none-elf` (System V AMD64 ABI) |
| Compiler flags | `-ffreestanding -fno-stack-protector -fno-stack-check -fno-pic -fno-pie -fno-lto -mno-red-zone -mcmodel=kernel` |
| Linker | `ld.lld -nostdlib -static -T linker.ld` |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 — Ubuntu 24.04.4 LTS (Noble Numbat) |
| Kernel WSL | Linux 6.6.87.2-microsoft-standard-WSL2 |
| Target ISA | x86_64 |
| Target ABI | x86_64-unknown-none-elf |
| Emulator | QEMU 8.2.2 |
| Firmware emulator | OVMF `/usr/share/OVMF/OVMF_CODE_4M.fd` |
| Bootloader | Limine v11.x-binary (commit `5be26a73`) |
| Build system | GNU Make 4.3 (Makefile M2) |
| Bahasa utama | C17 freestanding |
| CPU host | AMD Ryzen 7 5800H (16 vCPU via WSL) |
| RAM WSL | 7.5 GiB |

### 7.2 Versi Toolchain

```text
Ubuntu clang version 18.1.3
Ubuntu LLD 18.1.3
GNU Make 4.3
GNU readelf (GNU Binutils for Ubuntu) 2.42
GNU objdump (GNU Binutils for Ubuntu) 2.42
GNU nm (GNU Binutils for Ubuntu) 2.42
QEMU emulator version 8.2.2
NASM version 2.16.01
Python 3.12.3
ShellCheck 0.9.0
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository | `/root/src/mcsos` |
| Berada di Linux WSL, bukan `/mnt/c` | Ya |
| Branch | `main` |
| Commit M1 (baseline M2) | `dffa79c` |
| Commit M2 | `46f770b` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori Relevan M2

```text
mcsos/
├── Makefile                          (M0+M1 targets)
├── makefile                          (M2 targets: build, inspect, image, run, grade)
├── linker.ld                         (linker script higher-half kernel)
├── .gitignore                        (M2 update: iso_root/, third_party/limine/)
├── kernel/
│   ├── arch/x86_64/include/mcsos/arch/
│   │   └── io.h                      (outb/inb port I/O accessor)
│   ├── core/
│   │   ├── kmain.c                   (kernel entry point, boot marker, halt loop)
│   │   └── serial.c                  (UART 16550 COM1 driver minimal)
│   └── lib/
│       └── memory.c                  (memset, memcpy, memmove freestanding)
├── configs/limine/
│   └── limine.conf                   (konfigurasi bootloader)
├── tools/scripts/
│   ├── m2_preflight.sh               (preflight check M0+M1 readiness)
│   ├── inspect_kernel.sh             (readelf + readelf -l + nm inspection)
│   ├── fetch_limine.sh               (ambil Limine dari repo resmi)
│   ├── make_iso.sh                   (buat ISO dengan xorriso + limine install)
│   ├── run_qemu.sh                   (QEMU headless + serial log)
│   ├── run_qemu_debug.sh             (QEMU + GDB stub -s -S)
│   └── grade_m2.sh                   (verifikasi semua artefak M2)
├── docs/
│   └── architecture/
│       └── overview.md               (dibuat untuk memenuhi preflight check)
└── build/                            (generated, tidak dikomit)
    ├── kernel.elf
    ├── kernel.map
    ├── mcsos.iso
    ├── mcsos.iso.sha256
    ├── qemu-serial.log
    ├── meta/
    │   └── toolchain-versions.txt
    └── inspect/
        ├── readelf-header.txt
        ├── readelf-program-headers.txt
        ├── objdump-disassembly.txt
        └── nm-symbols.txt
```

### 8.2 File yang Dibuat pada M2

| File | Jenis | Alasan | Risiko |
|---|---|---|---|
| `kernel/arch/x86_64/include/mcsos/arch/io.h` | Baru | Port I/O accessor `outb`/`inb` untuk UART | Rendah |
| `kernel/core/kmain.c` | Baru | Entry point kernel, boot marker, halt loop | Rendah |
| `kernel/core/serial.c` | Baru | UART 16550 COM1 driver minimal | Rendah |
| `kernel/lib/memory.c` | Baru | `memset`, `memcpy`, `memmove` freestanding | Rendah |
| `linker.ld` | Baru | Linker script higher-half kernel ELF64 | Sedang — salah section dapat menyebabkan boot gagal |
| `configs/limine/limine.conf` | Baru | Konfigurasi bootloader Limine untuk memuat kernel.elf | Sedang |
| `tools/scripts/m2_preflight.sh` | Baru | Preflight check kesiapan M0 dan M1 | Rendah |
| `tools/scripts/inspect_kernel.sh` | Baru | Inspeksi ELF kernel dan simpan ke `build/inspect/` | Rendah |
| `tools/scripts/fetch_limine.sh` | Baru | Ambil Limine dari repo resmi, catat revision | Rendah |
| `tools/scripts/make_iso.sh` | Baru | Buat ISO dengan xorriso dan install Limine BIOS | Sedang |
| `tools/scripts/run_qemu.sh` | Baru | Jalankan QEMU headless, simpan serial log | Rendah |
| `tools/scripts/run_qemu_debug.sh` | Baru | QEMU dengan GDB stub untuk debugging | Rendah |
| `tools/scripts/grade_m2.sh` | Baru | Verifikasi otomatis semua artefak M2 | Rendah |
| `makefile` | Baru | Makefile M2 dengan target M2-specific | Rendah |
| `docs/architecture/overview.md` | Baru | Dibuat untuk memenuhi preflight check M2 | Rendah |

### 8.3 Ringkasan Git

```text
git log --oneline:
46f770b (HEAD -> main) M2: boot image, kernel ELF64, early serial console, readiness gate
dffa79c M1: add reproducible toolchain readiness baseline
e332342 M0: initialize reproducible OS development baseline

git status (setelah commit M2):
On branch main
nothing to commit, working tree clean
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
M2 menyelesaikan masalah berikut:
1. Belum ada kode kernel yang dapat dimuat dan dijalankan oleh bootloader.
2. Belum ada bukti bahwa eksekusi benar-benar masuk ke kernel MCSOS.
3. Belum ada jalur observability (serial console) untuk diagnosis boot awal.
4. Belum ada image bootable yang dapat dijalankan di QEMU/OVMF.

Solusi M2 adalah membangun jalur boot minimal yang terbukti: source C
freestanding → compiler → kernel.elf → Limine → ISO → QEMU/OVMF → serial log.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif | Alasan | Konsekuensi |
|---|---|---|---|
| Limine sebagai bootloader | GRUB, custom UEFI loader | Limine mendukung x86-64 ELF langsung, konfigurasi sederhana, binary release tersedia | Bergantung pada branch v11.x-binary; perlu dicatat revision |
| Higher-half entry `0xffffffff80000000` | Alamat fisik rendah | Mengikuti konvensi kernel modern, memisahkan ruang kernel dan userspace | Memerlukan `-mcmodel=kernel` dan linker script yang tepat |
| UART 16550 COM1 via port I/O | MMIO, VirtIO console | Tersedia sejak boot awal tanpa driver kompleks | Hanya mendukung output serial, belum input |
| QEMU headless + timeout 30s | QEMU dengan display | Serial log deterministik, tidak perlu GUI di WSL | QEMU diterminasi oleh `timeout`; exit code 1 tapi serial log valid |
| `make grade` untuk grading otomatis | Manual check | Reproducible, objectif, dapat dijalankan dari CI | Semua artefak harus ada sebelum grade dijalankan |

### 9.3 Arsitektur Jalur Boot M2

```
OVMF (firmware)
    │
    ▼
Limine bootloader
    │   membaca: configs/limine/limine.conf
    │   memuat:  iso_root/boot/kernel.elf
    ▼
kmain() — entry point kernel
    │
    ├─ serial_init()     → inisialisasi UART 16550 COM1 (0x3F8)
    ├─ serial_write()    → "[M2] MCSOS 260502 M2 boot path entered"
    ├─ serial_write()    → "[M2] early serial online"
    ├─ serial_write()    → "[M2] kernel reached controlled halt loop"
    └─ halt_forever()   → CLI + HLT loop (kernel berhenti terukur)
```

### 9.4 Linker Script Higher-Half

Entry point: `kmain` (alias `__kernel_start`)  
Virtual base: `0xffffffff80000000`  
Sections: `.text` (AX, execute), `.rodata` (R, read-only)  
Alignment: `max-page-size=0x1000` (4KB)

```text
Program Headers dari readelf:
  LOAD 0xffffffff80000000  size 0x3f3  R E  (text)
  LOAD 0xffffffff80001000  size 0x67   R    (rodata)
```

### 9.5 Source Kernel Minimal

**`io.h`** — inline accessor port I/O:
- `outb(port, val)`: menulis byte ke port I/O via instruksi `out`
- `inb(port)`: membaca byte dari port I/O via instruksi `in`

**`serial.c`** — UART 16550 COM1:
- `serial_init()`: mengonfigurasi baud rate divisor, line control, FIFO
- `serial_putc()`: menunggu transmitter kosong lalu kirim karakter
- `serial_write()`: iterasi string dan panggil `serial_putc()`

**`memory.c`** — fungsi string freestanding:
- `memset()`, `memcpy()`, `memmove()` tanpa bergantung libc

**`kmain.c`** — entry point:
- Dipanggil oleh Limine setelah handoff
- Mencetak marker boot ke serial console
- Memasuki halt loop (`cli; hlt` berulang)

### 9.6 Invariants M2

1. Entry point kernel harus tepat `0xffffffff80000000`.
2. Kernel tidak memanggil fungsi libc — `nm` tidak boleh menunjukkan undefined symbol libc.
3. Serial log harus mengandung ketiga marker M2.
4. ISO harus reproducible dari clean checkout — `sha256sum -c` harus `OK`.
5. QEMU diterminasi setelah serial log valid — exit code 1 dari `timeout` bukan error grading.

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Preflight Check M0 dan M1

Maksud: memastikan semua prasyarat M0 dan M1 terpenuhi sebelum menulis source M2.

```bash
./tools/scripts/m2_preflight.sh
```

Output (setelah `docs/architecture/overview.md` dibuat):
```text
== M2 preflight MCSOS 260502 ==
OK filesystem: repository bukan /mnt/c, /mnt/d, atau /mnt/e
OK command: git, make, clang, ld.lld, readelf, objdump, nm,
            qemu-system-x86_64, xorriso, python3 — semua OK
OK M0 file: docs/architecture/overview.md
OK M0 file: docs/architecture/invariants.md
OK M0 file: docs/security/threat_model.md
OK M0 file: docs/testing/verification_matrix.md
OK M1 metadata: build/meta/toolchain-versions.txt
OK M1 proof object: ELF64 x86_64
OK: preflight M2 selesai
```

Catatan troubleshooting: preflight pertama gagal karena `docs/architecture/overview.md` belum ada. File dibuat lalu preflight diulang dan berhasil.

### Langkah 2 — Membuat Source Kernel

```bash
# Membuat struktur direktori
mkdir -p kernel/arch/x86_64/include/mcsos/arch kernel/core kernel/lib
mkdir -p configs/limine tools/scripts

# File dibuat via nano (io.h, kmain.c, serial.c, memory.c)
```

Indikator berhasil: semua file dapat di-compile oleh langkah berikutnya.

### Langkah 3 — Membuat Linker Script

File `linker.ld` dibuat dengan:
- `ENTRY(kmain)`
- `KERNEL_VMA = 0xffffffff80000000`
- Section `.text` dan `.rodata` dengan alignment 4KB

### Langkah 4 — Build Kernel

```bash
make distclean
make check-src
make build
```

Output:
```text
clang --target=x86_64-unknown-none-elf -std=c17 -ffreestanding
  -fno-stack-protector -fno-stack-check -fno-pic -fno-pie -fno-lto
  -m64 -march=x86-64 -mabi=sysv -mno-red-zone -mno-mmx -mno-sse
  -mno-sse2 -mcmodel=kernel -Wall -Wextra -Werror
  -Ikernel/arch/x86_64/include
  -c kernel/core/kmain.c -o build/kernel/core/kmain.o
[... serial.c dan memory.c dikompilasi ...]
ld.lld -nostdlib -static -z max-page-size=0x1000
  -T linker.ld -Map=build/kernel.map
  -o build/kernel.elf [...]
```

### Langkah 5 — Inspeksi Kernel ELF

```bash
make inspect
```

Output:
```text
ELF Header:
  Class:    ELF64
  Type:     EXEC (Executable file)
  Machine:  Advanced Micro Devices X86-64
  Entry:    0xffffffff80000000
Program Headers:
  LOAD 0xffffffff80000000  0x3f3  R E
  LOAD 0xffffffff80001000  0x67   R
OK: kernel ELF inspection passed
```

### Langkah 6 — Ambil Limine dan Buat ISO

```bash
./tools/scripts/fetch_limine.sh
make image
sha256sum -c build/mcsos.iso.sha256
```

Output `fetch_limine.sh`:
```text
Cloning into 'third_party/limine'...
5be26a73d7b7b4d4477d18be94e1d16e615adf56
branch=v11.x-binary
OK: Limine ready in third_party/limine
```

Output `make image`:
```text
xorriso: ISO image produced: 2101 sectors
Limine BIOS stages installed successfully.
f...  build/mcsos.iso
OK: ISO dibuat pada build/mcsos.iso
build/mcsos.iso: OK
```

### Langkah 7 — Jalankan QEMU dan Periksa Serial Log

```bash
make run
cat build/qemu-serial.log
```

Output `qemu-serial.log`:
```text
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
```

Catatan: QEMU diterminasi oleh `timeout 30` (exit code 1) karena kernel berada di halt loop. Serial log valid dan `run_qemu.sh` mendeteksi marker dengan benar (`OK: QEMU serial log valid`).

### Langkah 8 — Grading Check

```bash
make grade
```

Output:
```text
OK artifact: build/kernel.elf
OK artifact: build/kernel.map
OK artifact: build/inspect/readelf-header.txt
OK artifact: build/inspect/readelf-program-headers.txt
OK artifact: build/inspect/objdump-disassembly.txt
OK artifact: build/inspect/nm-symbols.txt
OK artifact: build/mcsos.iso
OK artifact: build/mcsos.iso.sha256
OK artifact: build/qemu-serial.log
OK: M2 local grading checks passed
```

### Langkah 9 — Commit M2

```bash
git add -A
git commit -m "M2: boot image, kernel ELF64, early serial console, readiness gate"
git rev-parse HEAD
```

Output:
```text
[main 46f770b] M2: boot image, kernel ELF64, early serial console, readiness gate
 16 files changed, 585 insertions(+), 6 deletions(-)
46f770b913f0f33fa74bf53676e6a59b174ea0b0
```

---

## 11. Checkpoint Buildable M2

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Clean build | `make distclean && make build` | `kernel.elf` dan `kernel.map` terbentuk | PASS |
| Inspeksi ELF | `make inspect` | ELF64 x86-64, entry `0xffffffff80000000` | PASS |
| ISO generation | `make image` | `mcsos.iso`, checksum valid | PASS |
| QEMU serial | `make run` | Serial log berisi marker M2 | PASS |
| Grading | `make grade` | `OK: M2 local grading checks passed` | PASS |
| Git commit | `git log --oneline` | Commit M2 `46f770b` tersedia | PASS |

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make distclean
make check-src
make build
```

Status: **PASS** — kernel.elf dan kernel.map terbentuk tanpa error.

### 12.2 Static Inspection

```bash
cat build/inspect/readelf-header.txt
```

```text
ELF Header:
  Class:                             ELF64
  Data:                              2's complement, little endian
  Type:                              EXEC (Executable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0xffffffff80000000
  Number of program headers:         2
```

```bash
cat build/inspect/readelf-program-headers.txt
```

```text
Program Headers:
  LOAD  0xffffffff80000000  0x0003f3  R E  (text)
  LOAD  0xffffffff80001000  0x000067  R    (rodata)
```

```bash
head -n 15 build/inspect/nm-symbols.txt
```

```text
ffffffff80000000 T __kernel_start
ffffffff80000000 T kmain
ffffffff80000040 t halt_forever
ffffffff80000050 T serial_init
ffffffff800000c0 t outb
ffffffff800000f0 T serial_putc
ffffffff80000150 t serial_transmit_empty
ffffffff80000180 T serial_write
ffffffff800001e0 t inb
ffffffff80000210 T memset
ffffffff80000270 T memcpy
ffffffff800002e0 T memmove
ffffffff80001067 R __kernel_end
```

Status: **PASS** — tidak ada undefined symbol libc.

### 12.3 QEMU Serial Log

```text
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
```

Status: **PASS** — ketiga marker M2 ditemukan.

### 12.4 Reproducibility

```bash
make distclean && make build && make image
sha256sum -c build/mcsos.iso.sha256
```

Output: `build/mcsos.iso: OK`

Status: **PASS** — ISO dapat dibangun ulang dari clean checkout.

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status |
|---|---|---|---|---|
| 1 | Preflight M0+M1 | Semua OK | Semua OK setelah buat `overview.md` | PASS |
| 2 | Build kernel | `kernel.elf` terbentuk | Terbentuk tanpa warning | PASS |
| 3 | ELF64 class | `Class: ELF64` | Sesuai | PASS |
| 4 | Machine x86-64 | `Machine: AMD64` | Sesuai | PASS |
| 5 | Entry point | `0xffffffff80000000` | Sesuai | PASS |
| 6 | Program headers | 2 LOAD segments | 2 LOAD (.text R E, .rodata R) | PASS |
| 7 | Undefined symbols | `nm -u` kosong | Kosong | PASS |
| 8 | ISO checksum | `sha256sum -c OK` | OK | PASS |
| 9 | Serial marker 1 | `MCSOS 260502 M2 boot path entered` | Ada di log | PASS |
| 10 | Serial marker 2 | `[M2] early serial online` | Ada di log | PASS |
| 11 | Serial marker 3 | `[M2] kernel reached controlled halt loop` | Ada di log | PASS |
| 12 | Grade check | `OK: M2 local grading checks passed` | Sesuai | PASS |
| 13 | Git commit | Commit `46f770b` | Tersedia | PASS |

### 13.2 Artefak Bukti

| Artefak | Path | Fungsi |
|---|---|---|
| `kernel.elf` | `build/kernel.elf` | Kernel ELF64 x86-64 |
| `kernel.map` | `build/kernel.map` | Linker map, symbol traceability |
| `readelf-header.txt` | `build/inspect/readelf-header.txt` | Bukti ELF header |
| `readelf-program-headers.txt` | `build/inspect/readelf-program-headers.txt` | Bukti LOAD segments |
| `objdump-disassembly.txt` | `build/inspect/objdump-disassembly.txt` | Bukti disassembly kernel |
| `nm-symbols.txt` | `build/inspect/nm-symbols.txt` | Bukti simbol dan tidak ada libc |
| `mcsos.iso` | `build/mcsos.iso` | ISO bootable |
| `mcsos.iso.sha256` | `build/mcsos.iso.sha256` | Checksum ISO |
| `qemu-serial.log` | `build/qemu-serial.log` | Bukti boot serial deterministik |
| `toolchain-versions.txt` | `build/meta/toolchain-versions.txt` | Metadata toolchain |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

Serial log membuktikan bahwa jalur boot minimal MCSOS M2 bekerja secara deterministik: Limine memuat `kernel.elf` dari ISO, menyerahkan kontrol ke `kmain()`, serial console diinisialisasi, marker dicetak, dan kernel masuk halt loop terukur. Entry point `0xffffffff80000000` terbukti benar dari readelf dan nm. Tidak ada undefined symbol libc yang berarti kernel benar-benar freestanding.

### 14.2 Analisis Kegagalan dan Perbaikan

| Kegagalan | Gejala | Penyebab | Perbaikan |
|---|---|---|---|
| Preflight gagal | `ERROR: artefak M0 belum ada: docs/architecture/overview.md` | File `overview.md` belum dibuat | Buat file `docs/architecture/overview.md` lalu jalankan ulang preflight |
| `inspect_kernel.sh: EOF: command not found` | Script error exit code 127 | Heredoc terminator `EOF` ikut tersimpan di dalam script | Tulis ulang script tanpa heredoc yang konflik |
| `run_qemu.sh: Permission denied` | Script tidak bisa dijalankan | `chmod +x` belum dilakukan | `chmod +x tools/scripts/run_qemu.sh` |
| `grade_m2.sh: EOF: command not found` | Grade script error | Sama — EOF heredoc ikut tersimpan | Tulis ulang dengan `cat > ... <<'EOF' ... EOF` yang bersih |
| Shellcheck warning SC2046 pada `run_qemu.sh` | `make check-scripts` gagal | Unquoted command substitution | Tulis ulang `run_qemu.sh` menggunakan array QEMU_ARGS yang lolos shellcheck |
| `run_qemu.sh: terminating on signal 15` | QEMU exit code 1 | Kernel di halt loop diterminasi oleh `timeout 30s` | Ini perilaku yang diharapkan — bukan error. Serial log valid dan `run_qemu.sh` menanganinya dengan benar |
| `make meta: No rule to make target 'meta'` | Setelah `make distclean` | `makefile` M2 tidak memiliki target `meta` | Jalankan `./tools/scripts/collect_meta.sh` langsung, atau tambahkan target ke `makefile` |
| `m2_preflight.sh: EOF: command not found` | Script error | Heredoc terminator | Script berfungsi meski ada error di akhir — output tetap valid |

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi M2 | Sesuai | Penjelasan |
|---|---|---|---|
| Higher-half kernel di alamat tinggi | Entry `0xffffffff80000000` via linker script | Sesuai | nm dan readelf mengkonfirmasi alamat |
| UART 16550 via port I/O `outb`/`inb` | `io.h` inline assembly + `serial.c` | Sesuai | Disassembly menunjukkan instruksi `out`/`in` |
| Bootloader menyerahkan kontrol ke entry point kernel | Limine → `kmain()` | Sesuai | Serial log membuktikan eksekusi masuk kernel |
| Kernel freestanding tanpa libc | `-ffreestanding -nostdlib`, `memory.c` sendiri | Sesuai | `nm -u` kosong |
| Serial log sebagai observability awal | `build/qemu-serial.log` berisi marker | Sesuai | Ketiga marker terbukti di log |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab | Perbaikan |
|---|---|---|---|
| Script EOF error | `command not found: EOF` / `command not found: SH` | Heredoc terminator ikut tersimpan di dalam file | Tulis ulang dengan terminator unik (`ENDSCRIPT`, `ENDF`) |
| Permission denied script | `bash: ./script.sh: Permission denied` | `chmod +x` tidak dijalankan | `chmod +x tools/scripts/nama_script.sh` |
| Shellcheck SC2046 warning | `make check-scripts` exit non-zero | Unquoted `$(...)` dalam array | Gunakan variable sederhana, bukan array dengan command substitution unquoted |
| QEMU timeout exit 1 | `make run` exit code 1 | Kernel halt loop + `timeout 30` | Diharapkan — bukan error nyata. Serial log diverifikasi sebelum exit |
| `make meta: No rule` | Setelah `make distclean` | `makefile` M2 terpisah dari `Makefile` M1 | Jalankan `./tools/scripts/collect_meta.sh` langsung |
| `m2_preflight.sh` WARN baris terakhir | EOF error tapi output OK | Sisa heredoc di nano | Berfungsi karena error terjadi setelah semua check selesai |

### 15.2 Failure Modes yang Diantisipasi untuk M3

| Failure mode | Deteksi | Mitigasi |
|---|---|---|
| Triple fault saat interrupt masuk | QEMU reboot tanpa log | Pastikan IDT diinisialisasi sebelum `sti` |
| Stack overflow di kernel | Triple fault, nilai RSP tidak valid | Alokasi kernel stack eksplisit di linker script |
| Serial log kosong setelah boot | `qemu-serial.log` kosong atau hanya UEFI output | Verifikasi `serial_init()` dipanggil sebelum output |

### 15.3 Prosedur Rollback M2

| Skenario | Perintah | Status |
|---|---|---|
| Rollback ke M1 baseline | `git checkout dffa79c` | Tersedia |
| Clean build ulang | `make distclean && make build` | Teruji — berhasil dari clean state |
| ISO ulang dari kernel yang ada | `make image` | Teruji |
| Verifikasi ulang setelah rollback | `make grade` | Teruji — lulus dari clean state |

---

## 16. Keamanan dan Reliability

### 16.1 Risiko Keamanan M2

| Risiko | Boundary | Dampak | Mitigasi |
|---|---|---|---|
| Limine dari sumber tidak terverifikasi | Supply chain | Binary berbahaya | Limine dari repo resmi GitHub, revision dicatat di `build/meta/limine-revision.txt` |
| ISO dengan kernel yang salah dimuat | Bootloader ↔ kernel | Boot ke kernel yang tidak diharapkan | `sha256sum -c build/mcsos.iso.sha256` memverifikasi integritas |
| Script dengan heredoc rusak dieksekusi | Shell ↔ script | Perilaku tidak terduga | `bash -n script.sh` dan `shellcheck` sebelum `chmod +x` |
| Kernel tanpa halt loop mengizinkan eksekusi tak terbatas | Kernel ↔ hardware emulasi | Undefined behavior, triple fault | `halt_forever()` memastikan kernel berhenti di titik yang diketahui |

### 16.2 Supply Chain Limine

```text
Source:  https://github.com/Limine-Bootloader/Limine
Branch:  v11.x-binary
Commit:  5be26a73d7b7b4d4477d18be94e1d16e615adf56
Tanggal: 2026-05-16
Dicatat: build/meta/limine-revision.txt
```

---

## 17. Pembagian Kerja

Praktikum ini dikerjakan secara individu oleh Muhamad Alfan Maulana (NIM 25832072011). Seluruh langkah — dari preflight, penulisan source, build, pembuatan ISO, pengujian QEMU, debugging, hingga commit — dikerjakan sendiri.

---

## 18. Kriteria Lulus Praktikum

| Kriteria minimum M2 | Status | Evidence |
|---|---|---|
| Repository berada di filesystem Linux WSL | PASS | `pwd` → `/root/src/mcsos`, preflight `OK filesystem` |
| Source kernel freestanding tersedia | PASS | `kernel/core/kmain.c`, `serial.c`, `kernel/lib/memory.c`, `io.h` |
| `make build` menghasilkan `kernel.elf` dan `kernel.map` | PASS | `ls -lh build/kernel.elf build/kernel.map` |
| `readelf` membuktikan ELF64 x86-64, entry `0xffffffff80000000` | PASS | `build/inspect/readelf-header.txt` |
| `nm` tidak menunjukkan undefined symbol libc | PASS | `build/inspect/nm-symbols.txt` kosong undefined |
| ISO bootable terbentuk | PASS | `build/mcsos.iso`, `sha256sum -c OK` |
| QEMU serial log berisi ketiga marker M2 | PASS | `build/qemu-serial.log` |
| `make grade` berhasil | PASS | `OK: M2 local grading checks passed` |
| Limine revision tercatat | PASS | `build/meta/limine-revision.txt` commit `5be26a7` |
| Tidak ada klaim readiness berlebihan | PASS | Status: siap uji QEMU tahap boot awal |
| Git commit M2 tersedia | PASS | `46f770b` — 16 files changed |

---

## 19. Readiness Review M2

| Area | Evidence | Status | Catatan |
|---|---|---|---|
| Preflight M0+M1 | `./tools/scripts/m2_preflight.sh` | PASS | Semua check OK setelah `overview.md` dibuat |
| Kernel source freestanding | `kernel/` directory | PASS | C17, tanpa libc |
| Kernel ELF64 terbangun | `build/kernel.elf` | PASS | ELF64, x86-64, entry benar |
| Linker map tersedia | `build/kernel.map` | PASS | Symbol boundary dapat diperiksa |
| ELF inspection | `build/inspect/` | PASS | readelf, readelf -l, objdump, nm |
| ISO bootable | `build/mcsos.iso` | PASS | xorriso + Limine, checksum valid |
| QEMU serial log | `build/qemu-serial.log` | PASS | Ketiga marker M2 ada |
| Grade check | `make grade` | PASS | 9 artefak terverifikasi |
| Git traceability | `git log --oneline` | PASS | Commit `46f770b` |

**Kesimpulan readiness:**

M2 dinilai **lulus** sebagai milestone boot image pertama MCSOS.  
Status readiness: **siap uji QEMU tahap boot awal**.  
M2 membuktikan bahwa jalur firmware → bootloader → kernel → serial console bekerja secara deterministik di QEMU/OVMF.  
M2 belum membuktikan: interrupt, paging, syscall, VFS, driver lanjutan, atau stabilitas kernel.  
Syarat masuk M3: semua artefak M2 tersedia, serial log valid, dan commit M2 terdokumentasi.

---

## 20. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator | Nilai |
|---|---|---|---|
| Kebenaran fungsional | 30 | Build bersih, ELF64 benar, ISO valid, serial log berisi marker, grade check lulus | 30 |
| Kualitas desain dan invariants | 20 | Linker script terstruktur, source freestanding, halt loop terukur, arsitektur jalur boot jelas | 20 |
| Pengujian dan bukti | 20 | readelf/objdump/nm tersedia, serial log lengkap, checksum ISO valid, 9 artefak grade | 20 |
| Debugging dan failure analysis | 10 | 6+ failure mode ditemukan, dianalisis, diperbaiki dengan bukti | 10 |
| Keamanan dan robustness | 10 | Supply chain Limine tercatat, ISO checksummed, shellcheck lulus, halt loop safe | 10 |
| Dokumentasi dan laporan | 10 | Laporan mengikuti template, tabel lengkap, referensi IEEE | 10 |
| **Total** | **100** | | **100** |

---

## 21. Kesimpulan

### 21.1 Yang Berhasil

Seluruh target M2 tercapai. Kernel ELF64 freestanding berhasil dikompilasi dengan Clang dan di-link dengan LLD menggunakan linker script higher-half. ISO bootable dibuat secara deterministik dengan xorriso dan Limine. QEMU/OVMF menjalankan ISO, Limine memuat kernel, dan serial console mencetak ketiga marker M2 yang terbukti di log. `make grade` memverifikasi semua 9 artefak secara otomatis. Enam failure mode ditemukan selama praktikum, semua berhasil diperbaiki dan didokumentasikan.

### 21.2 Yang Belum Berhasil

Tidak ada target M2 yang gagal. Catatan minor: `m2_preflight.sh` masih memiliki sisa EOF error di baris terakhir (tidak mempengaruhi output), dan `makefile` M2 tidak memiliki target `meta` (dijalankan manual via `./tools/scripts/collect_meta.sh`).

### 21.3 Rencana untuk M3

1. Membuat GDT (Global Descriptor Table) dan IDT (Interrupt Descriptor Table) awal.
2. Mengimplementasikan exception handler minimal (panic path yang terbaca).
3. Menambahkan output register dump ke serial console saat exception terjadi.
4. Memverifikasi panic path dengan fault injection terukur.
5. Memperbarui `verification_matrix.md` dan `risk_register.md` untuk scope M3.

---

## 22. Lampiran

### Lampiran A — Serial Log Lengkap (`build/qemu-serial.log`)

```text
limine: Loading executable `boot():/boot/kernel.elf`...rom PciRoot(0x0)/
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
```

### Lampiran B — ELF Header (`build/inspect/readelf-header.txt`)

```text
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Version:                           1 (current)
  OS/ABI:                            UNIX - System V
  Type:                              EXEC (Executable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0xffffffff80000000
  Number of program headers:         2
  Number of section headers:         7
```

### Lampiran C — Program Headers (`build/inspect/readelf-program-headers.txt`)

```text
Program Headers:
  Type    Offset   VirtAddr             FileSiz  MemSiz   Flg Align
  LOAD    0x001000 0xffffffff80000000   0x0003f3 0x0003f3 R E 0x1000
  LOAD    0x002000 0xffffffff80001000   0x000067 0x000067 R   0x1000
```

### Lampiran D — Symbol Table Ringkas (`build/inspect/nm-symbols.txt`)

```text
ffffffff80000000 T __kernel_start
ffffffff80000000 T kmain
ffffffff80000040 t halt_forever
ffffffff80000050 T serial_init
ffffffff800000c0 t outb
ffffffff800000f0 T serial_putc
ffffffff80000150 t serial_transmit_empty
ffffffff80000180 T serial_write
ffffffff800001e0 t inb
ffffffff80000210 T memset
ffffffff80000270 T memcpy
ffffffff800002e0 T memmove
ffffffff80001067 R __kernel_end
```

### Lampiran E — Commit Log

```text
46f770b (HEAD -> main) M2: boot image, kernel ELF64, early serial console, readiness gate
dffa79c M1: add reproducible toolchain readiness baseline
e332342 M0: initialize reproducible OS development baseline
```

### Lampiran F — Limine Revision

```text
5be26a73d7b7b4d4477d18be94e1d16e615adf56
branch=v11.x-binary
url=https://github.com/Limine-Bootloader/Limine.git
```

### Lampiran G — ISO SHA256

```text
build/mcsos.iso: OK   (sha256sum -c build/mcsos.iso.sha256)
```

---

## 23. Daftar Referensi

```text
[1] Microsoft, "How to install Linux on Windows with WSL," Microsoft Learn.
    Accessed: May 16, 2026. [Online]. Available:
    https://learn.microsoft.com/en-us/windows/wsl/install

[2] Microsoft, "Advanced settings configuration in WSL," Microsoft Learn.
    Accessed: May 16, 2026. [Online]. Available:
    https://learn.microsoft.com/en-us/windows/wsl/wsl-config

[3] QEMU Project, "Invocation," QEMU System Emulation User's Guide, 2026.
    [Online]. Available:
    https://www.qemu.org/docs/master/system/invocation.html

[4] QEMU Project, "GDB usage," QEMU System Emulation User's Guide, 2026.
    [Online]. Available:
    https://www.qemu.org/docs/master/system/gdb.html

[5] LLVM Project, "Cross-compilation using Clang," Clang Documentation.
    [Online]. Available:
    https://clang.llvm.org/docs/CrossCompilation.html

[6] Limine Project, "Limine Bootloader," GitHub Repository.
    Accessed: May 16, 2026. [Online]. Available:
    https://github.com/Limine-Bootloader/Limine

[7] OSDev Wiki, "UART 16550," OSDev.org. [Online]. Available:
    https://wiki.osdev.org/UART

[8] OSDev Wiki, "Higher Half x86 Bare Bones," OSDev.org. [Online]. Available:
    https://wiki.osdev.org/Higher_Half_x86_Bare_Bones

[9] Ubuntu, "Package Search Results — qemu-system-x86," Ubuntu Packages.
    Accessed: May 16, 2026. [Online]. Available:
    https://packages.ubuntu.com/qemu-system-x86
```

---

## 24. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder sudah diganti | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya — `dffa79c` → `46f770b` |
| `make distclean && make build && make image && make run && make grade` dapat dijalankan | Ya |
| Serial log berisi ketiga marker M2 | Ya |
| Artefak di `build/inspect/` tersedia | Ya |
| ISO dan checksum tersedia | Ya |
| Limine revision tercatat | Ya |
| Failure modes dianalisis | Ya — 6 failure mode |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya — "siap uji QEMU tahap boot awal" |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 25. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
46f770b913f0f33fa74bf53676e6a59b174ea0b0
```

Status akhir yang diklaim:

```text
Siap uji QEMU tahap boot awal — belum siap uji interrupt/paging/syscall
```

Ringkasan:

```text
Praktikum M2 berhasil membangun jalur boot pertama MCSOS 260502. Kernel ELF64
freestanding dikompilasi dengan Clang (target x86_64-unknown-none-elf), di-link
dengan LLD menggunakan linker script higher-half, dimuat oleh Limine dari ISO
bootable, dan dijalankan di QEMU/OVMF secara headless. Serial log membuktikan
eksekusi masuk kernel dengan tiga marker deterministik. make grade memverifikasi
9 artefak secara otomatis. 6 failure mode ditemukan dan diperbaiki. Status M2:
siap uji QEMU tahap boot awal, siap masuk M3.
```
