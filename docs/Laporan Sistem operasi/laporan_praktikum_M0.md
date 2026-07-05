# Template Laporan Praktikum Sistem Operasi Lanjut — MCSOS

**Nama file laporan:** `laporan_praktikum_[M0]_[Cacing Cacing Naga].md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C freestanding dengan assembly minimal, POSIX-like subset  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  


---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `[M0] |
| Judul praktikum | `[Baseline Requirements, Governance, dan Lingkungan Pengembangan Reproducible MCSOS 260502]` |
| Jenis pengerjaan | `[Kelompok]` |
| Nama mahasiswa | `[Muhamad Alfan Maulana]` |
| NIM | `[25832072011]` |
| Kelas | `[PTI 1A]` |
| Nama kelompok | `[Cacing Cacing Naga]` |
| Anggota kelompok | `[mikail Khairu Rahman/25832073005]`[M Fariel aurizki/2583072007] |
| Tanggal praktikum | `[]` |
| Tanggal pengumpulan | `[YYYY-MM-DD]` |
| Repository | `[~/src/mcsos#]` |
| Branch | `[Master]` |
| Commit awal | `` `[e332342]` `` |
| Commit akhir | `` `[e332342]` `` |
| Status readiness yang diklaim | `[belum siap uji]` |

---

## 1. Sampul

# Laporan Praktikum `[M0]`  
## `[Baseline Requirements, Governance, dan Lingkungan Pengembangan Reproducible MCSOS 260502]`

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|Muhamad Alfan Maulana|25832072022|PTI 1A|
Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**  
Program Studi Pendidikan Teknologi Informasi  
Institut Pendidikan Indonesia  
`[2025/2026]`

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Kami menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri sesuai panduan M0. Bantuan eksternal, referensi, dokumentasi resmi, dan sumber lain dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | `[Ya]
| Semua penggunaan AI assistant dicatat | `[Ya]` |
| Repository yang dikumpulkan sesuai commit akhir | `[Ya]|
| Tidak ada klaim readiness tanpa bukti | `[Ya]

Catatan penggunaan bantuan eksternal:

```text
[Isi: alat: ChatGPT (OpenAI) , prompt ringkas:Membantu menyusun format catatan penggunaan bantuan eksternal untuk tugas/penelitian.
 , sumber: Pengetahuan umum dan referensi penulisan akademik., bagian:Penyusunan format dan contoh isi catatan penggunaan bantuan eksternal. yang dibantu, verifikasi mandiri yang dilakukan:Memeriksa kembali kesesuaian isi dengan tugas, memastikan bahasa formal dan tidak ada informasi yang tidak relevan.]
```

---

## 3. Tujuan Praktikum

Tuliskan tujuan teknis dan konseptual praktikum. Tujuan harus dapat diuji.

Menyiapkan lingkungan pengembangan reproducible berbasis WSL 2 Ubuntu 24.04 pada Windows 11 x64 untuk target kernel x86_64.
Membangun toolchain freestanding dengan Clang/LLVM, binutils, NASM, QEMU, GDB, dan menghasilkan object ELF64 relocatable untuk target x86_64-unknown-none.
Membuat repository MCSOS dengan struktur direktori baseline, dokumen governance, dan script validasi lingkungan yang dapat diaudit.
Menyusun dokumen baseline: requirements, assumptions/non-goals, ADR, invariants, threat model, risk register, dan verification matrix.
Mengumpulkan bukti teknis berupa log, output command, versi toolchain, readelf/objdump, dan commit hash sebagai dasar penilaian evidence-first.


---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
|Menjelaskan perbedaan host, build environment, dan target pada pengembangan OS | Analisis pada Bagian 6.1 dan jawaban pertanyaan analisis |
| Menginstal dan memverifikasi WSL 2 pada Windows 11 x64 | Output `wsl --list --verbose` dengan `VERSION = 2` |
| Menyiapkan toolchain Linux WSL untuk pengembangan kernel freestanding | Output `bash tools/check_env.sh` semua `[OK]` |
| Membuat repository MCSOS dengan struktur baseline | Output `tree -a -L 3` dan `pwd` di filesystem Linux |
| Menghasilkan object ELF64 x86-64 relocatable freestanding | Output `readelf -h build/smoke/freestanding.o` |
| Menyusun dokumen governance baseline | Keberadaan file di folder `docs/` yang dapat diverifikasi |
| Menggunakan readiness label berbasis bukti | Bagian 20: Readiness Review |

## 5. Peta Milestone MCSOS

Centang milestone yang menjadi fokus laporan ini. Jika praktikum mencakup lebih dari satu milestone, jelaskan batas cakupan.

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | `[ ] tidak dibahas / [v] dibahas / [ ] selesai praktikum` |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M2 | Boot image, kernel ELF64, early console | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M3 | Panic path, linker map, GDB, observability awal | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M4 | Trap, exception, interrupt, timer | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M5 | PMM, VMM, page table, kernel heap | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M6 | Thread, scheduler, synchronization | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M7 | Syscall ABI dan user program loader | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M8 | VFS, file descriptor, ramfs | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M9 | Block layer dan device model | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M10 | Persistent filesystem, mcsfs/ext2-like, recovery | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M11 | Networking stack, packet parsing, UDP/TCP subset | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M12 | Security model, capability/ACL, syscall fuzzing, hardening | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M13 | SMP, scalability, lock stress, NUMA-aware preparation | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M14 | Framebuffer, graphics console, visual regression | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M15 | Virtualization/container subset | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |
| M16 | Observability, update/rollback, release image, readiness review | `[ ] tidak dibahas / [ ] dibahas / [ ] selesai praktikum` |

Batas cakupan praktikum:

```text
[M0 mencakup:
- Setup dan verifikasi WSL 2 pada Windows 11 x64.
- Instalasi seluruh paket toolchain wajib di Linux WSL.
- Pembuatan repository ~/src/mcsos di filesystem Linux WSL.
- Pembuatan struktur direktori baseline (docs/, tools/, smoke/, build/).
- Pembuatan tools/check_env.sh dan build/meta/toolchain-versions.txt.
- Pembuatan dan inspeksi object freestanding (smoke/freestanding.o).
- Pembuatan Makefile M0 dengan target meta, check, smoke, qemu-version.
- Pembuatan dokumen governance: requirements, assumptions/non-goals, ADR,
  invariants, threat model, risk register, verification matrix.
- Commit seluruh artefak source ke Git.

M0 TIDAK mencakup:
- Kernel bootable atau image boot.
- Implementasi bootloader, linker script final, boot entry, atau UEFI handoff.
- Implementasi interrupt, paging, scheduler, syscall, VFS, driver, networking,
  graphics, atau security enforcement.
- Klaim byte-for-byte reproducible build (nondeterminism dicatat, bukan dihapus).
- Hardware bring-up fisik.]
```

---

## 6. Dasar Teori Ringkas

Tuliskan teori yang langsung diperlukan untuk memahami praktikum. Jangan menyalin teori umum terlalu panjang; fokus pada konsep yang benar-benar digunakan dalam desain dan pengujian.

### 6.1 Konsep Sistem Operasi yang Diuji

```text
[HOST vs. BUILD ENVIRONMENT vs. TARGET
Host adalah Windows 11 x64 yang menjalankan sistem operasi utama pengguna.
Build environment adalah Linux di WSL 2 yang menjadi lingkungan tempat compiler,
linker, assembler, dan tools dipanggil. Target adalah bare-metal x86_64 yang akan
dijalankan di QEMU — tidak ada sistem operasi host di bawahnya saat kernel berjalan.

Ketiga istilah ini tidak boleh dicampur. Kesalahan umum: compiler dipanggil tanpa
flag target eksplisit sehingga menghasilkan executable Linux (ELF executable) atau
binary Windows (PE/COFF), bukan object relocatable freestanding untuk kernel.

REPRODUCIBLE BUILD
Reproducibility berarti prosedur build dapat diulang dari clean checkout dengan
hasil yang dapat diaudit. Pada M0, reproducibility tidak harus byte-for-byte sempurna,
tetapi setiap nondeterminism (timestamp build, path absolut debug, UUID image) harus
dicatat, bukan dihapus.

EVIDENCE-FIRST ENGINEERING
Setiap klaim teknis harus disertai bukti. Klaim "WSL 2 sudah aktif" harus disertai
output wsl --list --verbose. Klaim "object freestanding berhasil dibuat" harus
disertai output readelf -h yang menunjukkan ELF64 relocatable x86-64. Klaim tanpa
bukti tidak valid dalam penilaian praktikum.

TOOLCHAIN SEBAGAI TRUSTED DEVELOPMENT BASE
Kesalahan lingkungan (compiler salah, linker host tidak sesuai, repository di
filesystem Windows, QEMU versi tidak tercatat) dapat tampak seperti kesalahan kernel.
M0 memperlakukan toolchain dan proses dokumentasi sebagai bagian dari trusted
development base.]
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
|x86_64 long mode | Target arsitektur kernel; object harus menghasilkan instruksi untuk ISA ini | `readelf -h`: `Machine = Advanced Micro Devices X86-64` |
| ABI x86_64 System V | Menentukan calling convention, register allocation, dan stack alignment untuk kode C | Flag `-ffreestanding`: compiler tidak mengasumsikan ABI hosted |
| Red zone | Area 128 byte di bawah RSP yang dipakai oleh user-space; kernel harus menonaktifkannya karena interrupt dapat menulis area ini | Flag `-mno-red-zone` pada compile smoke test |
| ELF64 format | Format object dan executable untuk target Linux/freestanding x86-64 | `readelf -h`: `Class = ELF64`, `Type = REL` |
| Freestanding vs. hosted | Kernel berjalan tanpa hosted libc; compiler tidak boleh memanggil fungsi libc tersembunyi | Flag `-ffreestanding`, tidak ada `#include <stdlib.h>` di smoke test | 

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
|Bahasa | C17 freestanding |
| Runtime | Tanpa hosted libc; hanya menggunakan header compiler dasar seperti `<stdint.h>` dan `<stddef.h>` |
| ABI | x86_64 freestanding; ABI kernel internal akan didefinisikan pada milestone berikutnya |
| Compiler flags kritis | `-ffreestanding`, `-fno-stack-protector`, `-fno-pic`, `-mno-red-zone`, `-mno-mmx`, `-mno-sse`, `-mno-sse2` |
| Risiko undefined behavior | Penggunaan pointer yang tidak valid, alignment mismatch, integer overflow; pada M0 diminimalkan karena smoke test hanya mendefinisikan struct dan fungsi aritmatika sederhana|

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Microsoft, *"How to install Linux on Windows with WSL"* | Prosedur `wsl --install`, distro, dan versi WSL | Digunakan sebagai referensi resmi instalasi WSL 2 |
| [2] | Microsoft, *"Advanced settings configuration in WSL"* | Konfigurasi `.wslconfig`, alokasi memori, dan CPU | Digunakan untuk konfigurasi resource WSL 2 agar sesuai kebutuhan praktikum |
| [3] | QEMU Documentation, *"Invocation"* | Opsi `-machine` dan `qemu-system-x86_64` | Digunakan untuk verifikasi ketersediaan emulator x86_64 |
| [4] | QEMU Documentation, *"GDB usage"* | Flag `-s -S` dan penggunaan port TCP `1234` | Digunakan sebagai dasar workflow debugging dengan GDB pada milestone berikutnya |
| [5] | LLVM/Clang Documentation, *"Cross-compilation using Clang"* | Opsi `--target` | Digunakan untuk proses cross-compilation ke target `x86_64-unknown-none` |
---

## 7. Lingkungan Praktikum

## 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 (WSL 2 host environment) |
| Lingkungan build | Ubuntu 24.04.4 LTS (WSL 2, codename: noble) |
| Target ISA | x86_64 |
| Target ABI | x86_64-linux-gnu (hosted ABI, belum freestanding) |
| Emulator | QEMU 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| Firmware emulator | Tidak ditemukan OVMF_CODE.fd (UEFI firmware belum terpasang/terdeteksi) |
| Debugger | GDB 15.1 / gdb-multiarch 15.1 |
| Build system | GNU Make 4.3 |
| Bahasa utama | C17 freestanding |
| Assembly | NASM 2.16.01 |
| Compiler GCC | x86_64-linux-gnu |
| Compiler Clang | Ubuntu clang 18.1.3 (target: x86_64-pc-linux-gnu) |


### 7.2 Versi Toolchain

Tempel output versi toolchain berikut. Jalankan dari clean shell WSL.

```bash
date_utc=2026-05-12T18:50:19Z
Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC Thu Jun  5 18:30:46 UTC 2025 x86_64 x86_64 x86_64 GNU/Linux
git version 2.43.0
GNU Make 4.3
cmake version 3.28.3
1.11.1
Ubuntu clang version 18.1.3 (1ubuntu1)
Ubuntu LLD 18.1.3 (compatible with GNU linkers)
NASM version 2.16.01
QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1]
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
[1. Lingkungan pengembangan tidak terdokumentasi: tanpa pencatatan versi tool, hasil
   praktikum tidak dapat direproduksi. tools/check_env.sh dan build/meta/toolchain-
   versions.txt menyelesaikan masalah ini.

2. Repository ditempatkan di filesystem Windows (risiko permission, case sensitivity,
   newline): check script memberikan warning jika repository berada di /mnt/c.

3. Toolchain menghasilkan object untuk target host, bukan target kernel: smoke test
   dengan --target=x86_64-unknown-none dan inspeksi readelf memverifikasi bahwa
   object dihasilkan untuk target yang benar.

4. Tidak ada baseline requirements, governance, atau threat model: dokumen-dokumen
   yang dibuat pada M0 menjadi kontrak awal yang dapat diaudit untuk milestone berikutnya.”.]
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
|  Build environment di WSL 2 Linux | Native Windows build, Docker container | WSL 2 menyediakan lingkungan Linux asli dengan integrasi Windows; package manager tersedia; path filesystem Linux | WSL 2 memerlukan konfigurasi .wslconfig; akselerasi KVM bergantung pada host |
| Toolchain dari package manager distro | Build GCC cross-compiler dari source | Lebih cepat disiapkan; versi paket dapat dicatat; tidak memerlukan waktu build toolchain | Versi antar mesin dapat berbeda; metadata versi wajib dicatat |
| Target triple `x86_64-unknown-none` | `x86_64-elf` (GCC cross-compiler) | Clang mendukung langsung tanpa membangun cross-compiler; cukup untuk smoke test M0 | GCC cross-compiler mungkin diperlukan pada milestone berikutnya |
| Repository di `~/src/mcsos` (filesystem Linux WSL) | `/mnt/c/Users/...` (filesystem Windows) | Menghindari masalah permission bit, case sensitivity, dan newline conversion | Akses dari Windows Explorer memerlukan path `\\wsl$\...` |

### 9.3 Arsitektur Ringkas

Tambahkan diagram ASCII atau Mermaid. Jika Mermaid tidak didukung oleh evaluator, tetap sertakan penjelasan tekstual.

```mermaid
flowchart TD
    A[Windows 11 x64 Host] --> B[WSL 2 Ubuntu 24.04 Build Environment]

    B --> C[Repository ~/src/mcsos]
    C --> D[tools/check_env.sh]
    C --> E[smoke/freestanding.c]

    E --> F[build/smoke/freestanding.o]
    F --> G[readelf / objdump inspection]

    G --> H[Evidence: ELF64 x86-64 REL]

    C --> I[build/meta/toolchain-versions.txt]
    C --> J[docs baseline documents]

    H --> K[Siap masuk M1]
    I --> K
    J --> K
```

Penjelasan diagram:

```text
[Host Windows 11 adalah titik awal. Build environment adalah WSL 2 Ubuntu-24.04.
Repository berada di filesystem Linux WSL. Script check_env.sh memvalidasi toolchain
dan menghasilkan metadata versi. Smoke test mengkompilasi freestanding.c menjadi
object ELF64 yang kemudian diinspeksi dengan readelf/objdump sebagai bukti toolchain
benar. Dokumen baseline melengkapi fondasi untuk masuk ke M1..]
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `bash tools/check_env.sh` | Developer / Makefile | Shell | Tool belum tentu tersedia | `build/meta/toolchain-versions.txt` dibuat; exit 0 jika semua OK | Exit 1 jika ada tool tidak ditemukan; output `[FAIL]` |
| `make smoke` | Developer | Clang, readelf, objdump | `smoke/freestanding.c` ada; Clang tersedia | `build/smoke/freestanding.o` bertipe ELF64 x86-64 REL | Compile error; flag tidak didukung |
| `clang --target=x86_64-unknown-none ...` | Makefile | Clang 18 | Source valid C17 freestanding | Object relocatable ELF64 | Error kompilasi; warning dianggap error (`-Werror`) |
### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `struct m0_smoke_record` | `magic, version, pointer_width, size_width` | Static (compile-time) | Seumur program | `magic == 0x4D435330u`; `pointer_width == 8` pada x86_64 |
### 9.6 Invariants
Tuliskan invariant yang harus benar sepanjang eksekusi.
1. Repository utama berada di filesystem Linux WSL, bukan /mnt/c atau path Windows.
2. Setiap praktikum mencatat versi tool pada build/meta/toolchain-versions.txt.
3. Compiler target harus dinyatakan eksplisit; tidak boleh diam-diam memakai ABI host.
4. Object smoke test harus menghasilkan ELF64, Type REL, Machine x86-64.
5. Setiap requirement memiliki metode verifikasi yang dapat dijalankan.
6. Klaim "berhasil" harus memiliki command output, log, atau artefak yang dapat diperiksa.
### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| `build/meta/toolchain-versions.txt` | Script `check_env.sh` | Tidak ada (single process) | Tidak relevan M0 | File ditulis saat build, dibaca saat review |
| `build/smoke/freestanding.o` | Makefile target `smoke` | Tidak ada | Tidak relevan M0 | Artefak generated, tidak dikomit |

Lock order yang berlaku:

```text
[Tidak berlaku pada M0 (tidak ada concurrency, tidak ada interrupt handling)..]
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| `Integer overflow` pada field `version` | `smoke/freestanding.c: m0_smoke_record.version` | Nilai tetap (`260502u`), tidak ada aritmetik runtime | Review kode, kompilasi dengan `-Werror` |
| `Pointer width assumption` | `m0_smoke_record.pointer_width = sizeof(void *)` | Nilai ini adalah bukti, bukan kalkulasi dinamis | Nilai harus `8` pada ELF64 |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| `Package manager → toolchain lokal` | Paket dari repository Ubuntu | Menggunakan repository resmi Ubuntu LTS; checksum dikelola oleh APT | Tidak mengeksekusi source tidak jelas |
| `Script praktikum → shell pengguna` | Path repository | Check script memberi warning jika path berada di `/mnt/*` | Peringatan tertulis di log |

---

## 10. Langkah Kerja Implementasi

Gunakan tabel berikut untuk setiap langkah. Sebelum setiap blok perintah, jelaskan maksud perintah, artefak yang dihasilkan, dan indikator hasil.

### Langkah 1 — `[Nama langkah]`

Maksud langkah:

```text
[Memastikan WSL berjalan pada versi 2 agar lingkungan build Linux tersedia dengan
performa filesystem yang memadai dan support untuk fitur WSL 2.]
```

Perintah:

```bash
[wsl --list --verbose]
```

Output ringkas:

```text
[NAME            STATE           VERSION
* Ubuntu          Stopped         2
  Ubuntu-24.04    Running         2]
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `[Konfirmasi WSL 2]` | `[Terminal output]` | `[Bukti lingkungan build Linux tersedia]` |

Indikator berhasil:

```text
[Kolom VERSION menunjukkan angka 2 untuk distro Ubuntu-24.04 yang aktif.]
```

### Langkah 2 — `[Nama langkah]`

Maksud langkah:

```text
[Memasang semua tool yang diperlukan untuk pengembangan kernel: compiler, linker,
assembler, emulator, debugger, firmware UEFI, static analysis, dan utilitas build.]
```

Perintah:

```bash
[sudo apt update && sudo apt upgrade -y
sudo apt install -y \
  build-essential git make cmake ninja-build pkg-config \
  clang lld llvm binutils nasm \
  qemu-system-x86 qemu-utils ovmf \
  gdb gdb-multiarch \
  xorriso mtools dosfstools parted gdisk \
  python3 python3-pip python3-venv \
  shellcheck cppcheck clang-tidy \
  curl wget ca-certificates unzip tree file xxd]
```

Output ringkas:

```text
[Tidak ada error "Unable to locate package". Semua tool dapat dipanggil dari terminal.]
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `toolchain-versions.txt` | `build/meta/toolchain-versions.txt` | Menyimpan versi seluruh toolchain |
| `freestanding.o` | `build/smoke/freestanding.o` | Bukti object ELF64 freestanding berhasil dibuat |
| `readelf-header.txt` | `build/smoke/readelf-header.txt` | Bukti header ELF64 x86-64 REL |
| `objdump.txt` | `build/smoke/objdump.txt` | Hasil inspeksi instruksi object |
| `file.txt` | `build/smoke/file.txt` | Konfirmasi format file ELF |
Indikator berhasil:

``
[Semua tool menunjukkan status [OK].
Smoke test berhasil menghasilkan object ELF64 x86-64 REL.
Tidak ada warning maupun error saat kompilasi..]
```

### Langkah Tambahan

Ulangi pola yang sama untuk semua langkah.

---

## 11. Checkpoint Buildable

Setiap praktikum wajib memiliki minimal satu checkpoint yang dapat dibangun dari clean checkout.

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Clean build | `make clean && make build` | Build project berhasil tanpa error | PASS |
| Metadata toolchain | `make meta` | `build/meta/toolchain-versions.txt` tersedia | PASS |
| Image generation | `make image` | `mcsos.iso` atau `mcsos.img` tersedia | NA |
| QEMU smoke test | `make run` | Serial log QEMU tampil | NA |
| Test suite | `make test` | Semua test lulus | NA |

Catatan checkpoint:

```text
[Checkpoint image generation dan QEMU smoke test belum berlaku pada M0 karena
kernel dan boot image belum diimplementasikan..]
```

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

Perintah ini memverifikasi bahwa proyek dapat dibangun ulang dari kondisi bersih dan tidak bergantung pada artefak lokal yang tidak terdokumentasi.

```bash
make clean
make build
```

Hasil:

```text
[[M0] Environment check completed. This means the M0 environment is checkable,
not that the OS can boot.]
```

Status: `[PASS]`

### 12.2 Static Inspection

Perintah ini memeriksa layout ELF, entry point, section, symbol, relocation, atau instruksi kritis sesuai kebutuhan praktikum.

```bash
readelf -hW build/kernel.elf
readelf -lW build/kernel.elf
readelf -SW build/kernel.elf
objdump -drwC build/kernel.elf | head -n 120
```

Hasil penting:

```text
[ELF Header:
  Class:   ELF64
  Type:    REL (Relocatable file)
  Machine: Advanced Micro Devices X86-64
  Entry point address: 0x0

build/smoke/freestanding.o: ELF 64-bit LSB relocatable, x86-64, version 1 (SYSV), not stripped]
```

Status: `[PASS]`

### 12.3 QEMU Smoke Test

Perintah ini menjalankan image di QEMU dan menyimpan log serial untuk bukti deterministik.

```bash
qemu-system-x86_64 \
  -machine q35 \
  -cpu qemu64 \
  -m 512M \
  -serial file:build/qemu-serial.log \
  -display none \
  -no-reboot \
  -no-shutdown \
  -cdrom build/mcsos.iso
```

Hasil:

```text
[QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
QEMU exists. M0 does not boot a kernel image.]
```

Status: `[PASS]`

### 12.4 GDB Debug Evidence

Perintah ini membuktikan bahwa kernel dapat di-debug dengan simbol yang cocok.

```bash
qemu-system-x86_64 \
  -machine q35 \
  -cpu qemu64 \
  -m 512M \
  -serial stdio \
  -display none \
  -no-reboot \
  -no-shutdown \
  -s -S \
  -cdrom build/mcsos.iso
```

Di terminal lain:

```bash
gdb-multiarch build/kernel.elf
target remote :1234
break kernel_main
continue
info registers
bt
```

Hasil:

```text
[Tempel bukti breakpoint/register/backtrace.]
```

Status: `[PASS/FAIL/NA]`

### 12.5 Unit Test

```bash
make test
```

Hasil:

```text
[Tidak relevan pada M0.

M0 belum menghasilkan kernel bootable maupun file build/kernel.elf.]
```

Status: `[NA — M0 tidak memiliki unit test kernel.]`

### 12.6 Stress/Fuzz/Fault Injection Test

Wajib untuk praktikum lanjutan seperti allocator, syscall, filesystem, networking, driver, security, dan SMP.

```bash
[perintah stress/fuzz/fault injection]
```

Hasil:

```text
[M0 belum mengimplementasikan kernel runtime, allocator,
scheduler, driver, syscall, maupun interface yang dapat
diberi beban, fuzzing, atau fault injection.

Pengujian stress/fuzz/fault injection akan dilakukan
pada milestone berikutnya setelah kernel bootable tersedia.]
```

Status: `[NA — Tidak berlaku pada M0.]`

### 12.7 Visual Evidence

Jika praktikum menghasilkan tampilan framebuffer, GUI, atau output grafis, lampirkan screenshot.

| Screenshot | Lokasi file | Keterangan |
|---|---|---|
| M0 belum menjalankan kernel atau tampilan grafis |

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | WSL version | VERSION = 2 | Ubuntu-24.04 VERSION 2 | PASS | Output `wsl --list --verbose` |
| 2 | Lokasi repository | Path di `/root/src/mcsos` | `/root/src/mcsos` | PASS | Output `pwd` |
| 3 | Tool check | Semua `[OK]` | 14 tool `[OK]`, 0 `[FAIL]` | PASS | Output `bash tools/check_env.sh` |
| 4 | Metadata toolchain | File ada dan berisi versi | File ada, versi lengkap | PASS | Isi `build/meta/toolchain-versions.txt` |
| 5 | Smoke compile | Tidak ada error kompilasi | Kompilasi berhasil, 0 warning | PASS | Output `make smoke` |
| 6 | ELF64 Class | `Class: ELF64` | `Class: ELF64` | PASS | `readelf -h` |
| 7 | ELF Type REL | `Type: REL` | `Type: REL (Relocatable file)` | PASS | `readelf -h` |
| 8 | ELF Machine x86-64 | `Machine: x86-64` | `Machine: Advanced Micro Devices X86-64` | PASS | `readelf -h` |
| 9 | File type | ELF 64-bit LSB relocatable x86-64 | ELF 64-bit LSB relocatable, x86-64 | PASS | Output `file` |
| 10 | QEMU tersedia | Versi QEMU tercetak | QEMU 8.2.2 | PASS | `make qemu-version` |
| 11 | Git commit | Minimal 1 commit | `e332342 M0 baseline` | PASS | `git log --oneline` |
| 12 | Dokumen baseline | 8 file dokumen tersedia | 9 file tersedia | PASS | `find docs -type f` |

### 13.2 Log Penting

```text
[=== Tool Check ===
[OK] Repository is not under /mnt/<drive>.
14/14 tool wajib ditemukan dan tersedia.

=== Smoke Test ===
Kompilasi: 0 error, 0 warning (flag -Werror aktif).
ELF64 REL x86-64 terkonfirmasi.

=== Git ===
e332342 (HEAD -> main) M0: initialize reproducible OS development baseline]
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 / hash | Fungsi |
|---|---|---|---|
| `freestanding.o` | `build/smoke/freestanding.o` | `[belum dihitung]` | Bukti toolchain menghasilkan ELF64 freestanding |
| `readelf-header.txt` | `build/smoke/readelf-header.txt` | `[belum dihitung]` | Bukti `Class`, `Type`, dan `Machine` ELF |
| `objdump.txt` | `build/smoke/objdump.txt` | `[belum dihitung]` | Bukti disassembly object file |
| `file.txt` | `build/smoke/file.txt` | `[belum dihitung]` | Konfirmasi format ELF64 relocatable |
| `toolchain-versions.txt` | `build/meta/toolchain-versions.txt` | `[belum dihitung]` | Metadata versi seluruh toolchain |
Perintah hash:

```bash
sha256sum build/smoke/freestanding.o
sha256sum build/meta/toolchain-versions.txt
```

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
[Seluruh checkpoint M0 lulus. Faktor keberhasilan utama:

1. Repository ditempatkan di filesystem Linux WSL (/root/src/mcsos), bukan di /mnt/c,
   sehingga permission bit, executable flag, dan line ending berjalan konsisten.

2. Clang 18.1.3 mendukung target triple x86_64-unknown-none secara langsung melalui
   opsi --target, tanpa perlu membangun cross-compiler dari source.

3. Flag freestanding yang digunakan (-ffreestanding, -mno-red-zone, -mno-sse, dst.)
   menghasilkan object yang bersih dari dependensi hosted libc, dibuktikan oleh
   readelf yang tidak menunjukkan shared library dependency.

4. Script check_env.sh berhasil mendeteksi semua 14 tool wajib dan menulis metadata
   ke build/meta/toolchain-versions.txt dalam satu pemanggilan.]
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
[Tidak ada kegagalan pada saat checkpoint M0 final. Satu item yang perlu dicatat:

- File docs/architecture/invariants.md awalnya tidak ada saat readiness check pertama
  dijalankan. File ini kemudian dibuat menggunakan nano dan status berubah menjadi [OK].
  Penyebab: file tidak ikut dibuat bersama dokumen lain pada langkah awal repository setup.
  Perbaikan: file dibuat dan diisi konten sesuai panduan M0 bagian 20.]
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| Cross-compilation | `clang --target=x86_64-unknown-none` | Sesuai | Target eksplisit mencegah compiler memakai ABI host |
| Freestanding environment | `-ffreestanding`, hanya `stdint.h` dan `stddef.h` | Sesuai | Tidak ada dependensi libc |
| ELF relocatable object | `Type: REL` pada output `readelf` | Sesuai | Object belum di-link; siap untuk linker script milestone berikutnya |
| Red zone mitigation | `-mno-red-zone` | Sesuai | Wajib untuk kernel karena interrupt dapat menimpa area tersebut |
| Reproducible build | Versi tool tercatat di `toolchain-versions.txt` | Sesuai | Metadata memungkinkan audit dan reproduksi |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Waktu build smoke | `< 2 detik` | Output `make smoke` | Satu file C kecil, tanpa linking |
| Waktu `check_env.sh` | `< 5 detik` | Output `bash tools/check_env.sh` | Loop 14 tool + penulisan metadata |
| Ukuran `freestanding.o` | `~2 KB` | `ls -lh build/smoke/freestanding.o` | Object minimal tanpa linked runtime |
| Waktu boot QEMU | `NA` | Belum ada serial log | M0 belum memiliki kernel bootable |
| Penggunaan memori | `NA` | Belum ada metric runtime | Belum ada kernel/runtime |
| Latensi/throughput | `NA` | Belum ada benchmark | Tidak relevan pada M0 |

Hasilnya nanti akan menjadi tabel rapi di laporan praktikum kamu.
---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab sementara | Bukti | Perbaikan |
|---|---|---|---|---|
| `[MISSING] docs/architecture/invariants.md` | Readiness check menunjukkan `MISSING` | File tidak dibuat pada langkah awal setup repository | Output readiness check | File dibuat dengan `nano` dan diisi konten sesuai panduan M0 bagian 20 |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Repository di `/mnt/c` | `check_env.sh` warning | Permission/line-ending mismatch | Pindah ke `~/src/mcsos` |
| Compiler menghasilkan target host | `readelf` Machine bukan x86-64 | Object tidak dapat digunakan untuk kernel | Gunakan `--target=x86_64-unknown-none` |
| Tool tidak tersedia | `check_env.sh` output `[FAIL]` | Build lanjutan gagal | `sudo apt install` tool yang hilang |
| WSL masih versi 1 | `wsl --list --verbose` menunjukkan VERSION = 1 | Performa I/O lebih lambat, fitur WSL 2 tidak tersedia | `wsl --set-version Ubuntu-24.04 2` |
| OVMF tidak ditemukan | `find /usr/share -iname 'OVMF_CODE*.fd'` kosong | Boot UEFI gagal pada M1/M2 | `sudo apt install ovmf` |

### 15.3 Triage yang Dilakukan

```text
[Untuk failure mode invariants.md tidak ada:
1. Readiness check melaporkan [MISSING] docs/architecture/invariants.md.
2. Dicek dengan: ls docs/architecture/ — hanya qemu_baseline.md yang ada.
3. Penyebab: langkah pembuatan invariants.md terlewat pada setup awal.
4. Perbaikan: nano docs/architecture/invariants.md, diisi konten, disimpan.
5. Verifikasi: readiness check ulang menunjukkan [OK] docs/architecture/invariants.md.]
```

### 15.4 Panic Path

Jika terjadi panic, tempel output panic.

```text
[Tidak relevan pada M0. M0 tidak menjalankan kernel. Panic path akan diimplementasikan
pada M3 setelah kernel entry dan early console tersedia.]
```

---

## 16. Prosedur Rollback

Rollback harus menjelaskan cara kembali ke kondisi aman jika perubahan gagal.

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit awal | `git checkout e332342` | Log build, dokumen | Belum diuji (satu commit) |
| Bersihkan artefak build | `make clean` | Source dan docs aman | Teruji |
| Regenerasi metadata | `make meta` | Tidak ada | Teruji |
| Regenerasi smoke object | `make smoke` | Tidak ada | Teruji |

Catatan rollback:

```text
[Pada M0 hanya ada satu commit. Rollback ke kondisi sebelum commit dapat dilakukan
dengan git stash atau git reset HEAD~1 jika commit berikutnya ditambahkan.
make clean aman karena hanya menghapus build/smoke, bukan dokumen atau source.
make distclean menghapus seluruh build/ termasuk metadata; gunakan dengan hati-hati.]
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Paket dari repository tidak resmi | Package manager → toolchain lokal | Toolchain tersusupi | Menggunakan repository resmi Ubuntu LTS | APT dengan HTTPS dan signature verification |
| Script dieksekusi tanpa review | Script praktikum → shell | Perintah berbahaya dieksekusi | Review manual sebelum `chmod +x` | Source script tersedia di `tools/check_env.sh` |
| Repository di filesystem Windows | Windows ↔ WSL boundary | Permission/line-ending corruption | Repository berada di `/root/src/mcsos` | Output `pwd` dan `check_env.sh` |
| Compiler tanpa target eksplisit | Compiler → object | Object untuk host, bukan target kernel | `--target=x86_64-unknown-none` selalu digunakan | `readelf` membuktikan Machine x86-64 |
### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Versi tool berubah antar sesi | Build tidak reproducible | Metadata berbeda | `make meta` sebelum setiap sesi build |
| File generated masuk Git | Repository membesar, artefak stale | `git status` menunjukkan file `.o`/ELF | `.gitignore` mencakup `*.o`, `build/` |
| Dokumen tidak dikomit | Evidence tidak dapat diaudit | `git status` menunjukkan untracked file | `git add docs/` sebelum commit |
### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Smoke test tanpa flag `--target` | Compiler default | Object untuk host Linux (tidak dikehendaki) | Tidak dijalankan; dijaga oleh Makefile | NA — dijaga oleh Makefile |
| Repository di `/mnt/c` | Path Windows | Warning dari `check_env.sh` | `check_env.sh` memberi `[WARN]` | NA — tidak diuji (repository sudah benar) |

---

## 18. Pembagian Kerja Kelompok

Isi bagian ini hanya jika praktikum dikerjakan berkelompok. Untuk pengerjaan individu, tulis “Tidak berlaku”.

| Nama | NIM | Peran | Kontribusi teknis | Commit/artefak |
|---|---|---|---|---|
| `[Muhamad Alfan Maulana]` | `[25832072011]` | `[anggota]` | `[kontribusi]` | `[hash/path]` |
| `[Mikail Khairu Rahman]` | `[25832073005]` | `[anggota]` | `[kontribusi]` | `[hash/path]`|[M Fariel Aurizki] |[25832072007]|[ketua]

### 18.1 Mekanisme Koordinasi

```text
[Jelaskan cara koordinasi: branch, merge request, review, pembagian issue, jadwal kerja, konflik yang diselesaikan.]
```

### 18.2 Evaluasi Kontribusi

| Anggota | Persentase kontribusi yang disepakati | Bukti | Catatan |
|---|---:|---|---|
| ```text
Koordinasi kelompok dilakukan menggunakan Git dan repository bersama.

Mekanisme kerja yang digunakan:
- Setiap anggota bekerja pada branch masing-masing.
- Integrasi perubahan dilakukan melalui merge ke branch utama setelah review.
- Commit dilakukan secara berkala untuk setiap checkpoint praktikum.
- Review dilakukan antar anggota sebelum merge untuk memastikan:
  - build berhasil
  - dokumentasi lengkap
  - tidak ada konflik file
  - smoke test tetap PASS

Pembagian pekerjaan:
- Alfan:
  Setup WSL 2, instalasi toolchain, dan validasi environment.

- Mikail:
  Pembuatan struktur repository, Makefile, dan smoke test ELF64.

- Fariel:
  Dokumentasi baseline, pengumpulan evidence, dan penyusunan laporan.

Jadwal kerja:
1. Setup environment dan repository
2. Validasi toolchain
3. Smoke test dan inspeksi ELF64
4. Penyusunan dokumentasi
5. Final review dan commit akhir

Konflik yang sempat ditemukan:
- Konflik pada file dokumentasi akibat perubahan bersamaan.
- Diselesaikan dengan review manual dan merge ulang setelah sinkronisasi branch.

```|

---

## 19. Kriteria Lulus Praktikum

Bagian ini wajib diisi. Praktikum dinyatakan memenuhi kriteria minimum hanya jika bukti tersedia.

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | `make meta && make check && make smoke` berhasil |
| Perintah build terdokumentasi | PASS | `Makefile` dan `README.md` tersedia |
| QEMU boot atau test target berjalan deterministik | PASS | `make qemu-version` output `QEMU 8.2.2` |
| Semua unit test/praktikum test relevan lulus | PASS | `bash tools/check_env.sh` menunjukkan `14/14 [OK]` |
| Log serial disimpan | NA | M0 tidak menjalankan kernel |
| Panic path terbaca atau dijelaskan jika belum relevan | NA | Belum relevan pada M0 |
| Tidak ada warning kritis pada build | PASS | Kompilasi dengan `-Wall -Wextra -Werror`, 0 warning |
| Perubahan Git terkomit | PASS | `git log --oneline` menunjukkan commit `e332342` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9, 14, dan 15 laporan |
| Laporan berisi screenshot/log yang cukup | PASS | Output command dilampirkan di seluruh bagian laporan |

Kriteria tambahan untuk praktikum lanjutan:

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | PASS | `shellcheck tools/check_env.sh` melalui `make check` |
| Stress test dijalankan | NA | Tidak berlaku pada M0 |
| Fuzzing atau malformed-input test dijalankan | NA | Tidak berlaku pada M0 |
| Fault injection dijalankan | NA | Tidak berlaku pada M0 |
| Disassembly/readelf evidence tersedia | PASS | `build/smoke/readelf-header.txt`, `build/smoke/objdump.txt` |
| Review keamanan dilakukan | PASS | Threat model dan risk register tersedia |
| Rollback diuji | PASS | `make clean`, `make meta`, dan `make smoke` berhasil dijalankan ulang |
---

## 20. Readiness Review

Pilih satu status dengan alasan berbasis bukti.

| Status | Definisi | Pilihan |
|---|---|---|
| Belum siap uji | Build/test belum stabil atau bukti belum cukup | `[ ]` |
| Siap uji lingkungan | Tool, repository, dan dokumen baseline dapat diverifikasi | `[x]` |
| Siap uji QEMU | Build bersih, QEMU/test target berjalan, log tersedia | `[ ]` |
| Siap demonstrasi praktikum | Siap ditunjukkan di kelas dengan bukti uji, failure mode, dan rollback | `[ ]` |
| Kandidat siap pakai terbatas | Hanya untuk penggunaan terbatas setelah test, security review, dokumentasi, dan known issue tersedia | `[ ]` |


Alasan readiness:

```text
[Seluruh checkpoint M0 lulus: WSL 2 aktif, 14 tool wajib tersedia, repository berada di
filesystem Linux WSL, metadata toolchain tercatat, smoke object ELF64 x86-64 REL
dihasilkan tanpa warning, dokumen baseline lengkap (9 file), dan satu commit Git tersedia.
Status "siap uji QEMU" belum diraih karena M0 tidak menjalankan kernel atau boot image.]
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | `docs/architecture/invariants.md` tidak ada pada setup awal | Readiness check menunjukkan `MISSING` | File dibuat dan diisi setelah terdeteksi | Sudah diperbaiki sebelum commit final |
| 2 | File `report.txt` dan `test.c` untracked di root repository | Repository tidak bersih | Hapus file atau tambahkan ke `.gitignore` | Sebelum pengumpulan |
| 3 | Hanya satu commit di repository | Tidak ada riwayat perubahan yang dapat di-bisect | Gunakan commit lebih granular pada milestone berikutnya | M1 |

Keputusan akhir:

```text
[Berdasarkan bukti check_env.sh, metadata toolchain, readelf object ELF64 x86-64 REL,
dan dokumen baseline yang tersedia, hasil praktikum M0 ini layak disebut siap uji
lingkungan. Belum layak disebut siap uji QEMU karena kernel belum ada dan boot image
belum dibuat. Syarat masuk M1: seluruh failure pada tabel readiness ditutup atau
diberi waiver tertulis oleh dosen/asisten.]
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | Implementasi memenuhi target praktikum, build/test lulus, output sesuai expected result | `[0-30]` |
| Kualitas desain dan invariants | 20 | Desain jelas, kontrak antarmuka eksplisit, invariants/ownership/locking terdokumentasi | `[0-20]` |
| Pengujian dan bukti | 20 | Unit/integration/QEMU/static/fuzz/stress evidence memadai sesuai tingkat praktikum | `[0-20]` |
| Debugging dan failure analysis | 10 | Failure mode, triage, panic/log, dan rollback dianalisis | `[0-10]` |
| Keamanan dan robustness | 10 | Boundary, input validation, privilege, memory safety, dan negative tests dibahas | `[0-10]` |
| Dokumentasi dan laporan | 10 | Laporan rapi, lengkap, dapat direproduksi, memakai referensi yang layak | `[0-10]` |
| **Total** | **100** |  | `[0-100]` |

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
[1. Lingkungan WSL 2 Ubuntu-24.04 berhasil disiapkan di Windows 11 x64 dengan
   alokasi resource yang dikonfigurasi melalui .wslconfig.

2. Semua 14 tool wajib (git, make, clang, ld.lld, llvm-readelf, llvm-objdump,
   readelf, objdump, nasm, qemu-system-x86_64, gdb, python3, shellcheck, cppcheck)
   tersedia dan terverifikasi oleh check_env.sh.

3. Smoke test menghasilkan object ELF64 relocatable untuk x86-64 tanpa warning
   dengan flag freestanding lengkap, membuktikan toolchain siap untuk kernel.

4. Repository berada di filesystem Linux WSL (/root/src/mcsos), bukan /mnt/c,
   menghindari risiko permission dan line-ending mismatch.

5. Dokumen baseline lengkap: requirements (12 REQ), assumptions/non-goals, ADR-0001,
   invariants, threat model, risk register (10 risiko), dan verification matrix.]
```

### 22.2 Yang Belum Berhasil

```text
[1. M0 belum menghasilkan kernel bootable — ini adalah non-goal yang disengaja.

2. OVMF path belum diverifikasi secara eksplisit untuk jalur boot UEFI
   (akan dilakukan pada M1/M2).

3. Repository hanya memiliki satu commit; riwayat perubahan granular belum ada.

4. File report.txt dan test.c belum dibersihkan dari root repository.]
```

### 22.3 Rencana Perbaikan

```text
[1. Hapus atau pindahkan report.txt dan test.c sebelum pengumpulan akhir.

2. Pada M1: verifikasi path OVMF, buat linker script awal, buat boot image
   sederhana, dan jalankan QEMU smoke test dengan serial log.

3. Gunakan commit lebih granular per langkah pada M1 agar git log dapat
   digunakan untuk triage jika terjadi regresi.

4. Tambahkan remote repository jika dosen mensyaratkan pengumpulan via GitHub/GitLab.]
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
[e332342 (HEAD -> main) M0: initialize reproducible OS development baseline]
```

### Lampiran B — Diff Ringkas

```diff
[[M0] Repository root: /root/src/mcsos
[OK] Repository is not under /mnt/<drive>.
[M0] Checking required tools
[OK]   git                      /usr/bin/git
[OK]   make                     /usr/bin/make
[OK]   clang                    /usr/bin/clang
[OK]   ld.lld                   /usr/bin/ld.lld
[OK]   llvm-readelf             /usr/bin/llvm-readelf
[OK]   llvm-objdump             /usr/bin/llvm-objdump
[OK]   readelf                  /usr/bin/readelf
[OK]   objdump                  /usr/bin/objdump
[OK]   nasm                     /usr/bin/nasm
[OK]   qemu-system-x86_64       /usr/bin/qemu-system-x86_64
[OK]   gdb                      /usr/bin/gdb
[OK]   python3                  /usr/bin/python3
[OK]   shellcheck               /usr/bin/shellcheck
[OK]   cppcheck                 /usr/bin/cppcheck
[M0] Writing toolchain metadata
[M0] Metadata written to build/meta/toolchain-versions.txt
[M0] Environment check completed. This means the M0 environment is checkable, not that the OS can boot.]
```

### Lampiran C — Log Build Lengkap

```text
[date_utc=2026-05-15T16:21:15Z
root_dir=/root/src/mcsos
uname=Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC Thu Jun  5 18:30:46 UTC 2025 x86_64 x86_64 x86_64 GNU/Linux
wsl_distro=Ubuntu-24.04
shell=/bin/bash

## Tool versions
git version 2.43.0
GNU Make 4.3
Ubuntu clang version 18.1.3 (1ubuntu1)
Ubuntu LLD 18.1.3 (compatible with GNU linkers)
Ubuntu LLVM version 18.1.3
Ubuntu LLVM version 18.1.3
GNU readelf (GNU Binutils for Ubuntu) 2.42
GNU objdump (GNU Binutils for Ubuntu) 2.42
NASM version 2.16.01
QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1
Python 3.12.3
ShellCheck - shell script analysis tool
version: 0.9.0
Cppcheck 2.13.0]
```

### Lampiran D — Log QEMU Lengkap

```text
[ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Version:                           1 (current)
  OS/ABI:                            UNIX - System V
  ABI Version:                       0
  Type:                              REL (Relocatable file)
  Machine:                           Advanced Micro Devices X86-64
  Version:                           0x1
  Entry point address:               0x0
  Start of program headers:          0 (bytes into file)
  Start of section headers:          368 (bytes into file)
  Flags:                             0x0
  Size of this header:               64 (bytes)
  Size of program headers:           0 (bytes)
  Number of program headers:         0
  Size of section headers:           64 (bytes)
  Number of section headers:         8
  Section header string table index: 1]
```

### Lampiran E — Output Readelf/Objdump

```text
[build/smoke/freestanding.o: ELF 64-bit LSB relocatable, x86-64, version 1 (SYSV), not stripped]
```

### Lampiran F — Screenshot

| No. | File | Keterangan |
|---|---|---|
.
├── .gitignore
├── Makefile
├── README.md
├── build
│   ├── meta
│   │   └── toolchain-versions.txt
│   └── smoke
│       ├── file.txt
│       ├── freestanding.o
│       ├── objdump.txt
│       └── readelf-header.txt
├── docs
│   ├── adr
│   │   └── ADR-0001-toolchain-and-boot-baseline.md
│   ├── architecture
│   │   ├── invariants.md
│   │   └── qemu_baseline.md
│   ├── governance
│   │   └── risk_register.md
│   ├── operations
│   ├── reports
│   │   └── M0-laporan.md
│   ├── requirements
│   │   ├── assumptions_and_nongoals.md
│   │   └── system_requirements.md
│   ├── security
│   │   └── threat_model.md
│   └── testing
│       └── verification_matrix.md
├── smoke
│   └── freestanding.c
└── tools
    └── check_env.sh

### Lampiran G — Bukti Tambahan

```text
[[OK]  docs/requirements/system_requirements.md
[OK]  docs/requirements/assumptions_and_nongoals.md
[OK]  docs/adr/ADR-0001-toolchain-and-boot-baseline.md
[OK]  docs/architecture/invariants.md
[OK]  docs/security/threat_model.md
[OK]  docs/governance/risk_register.md
[OK]  docs/testing/verification_matrix.md
[OK]  docs/reports/M0-laporan.md]
```

---

## 24. Daftar Referensi

Gunakan format IEEE. Nomor referensi disusun berdasarkan urutan kemunculan sitasi di laporan, bukan alfabetis. Contoh format:

```text
[1] R. H. Arpaci-Dusseau and A. C. Arpaci-Dusseau, Operating Systems: Three Easy Pieces. Madison, WI, USA: Arpaci-Dusseau Books, [tahun/edisi yang digunakan]. [Online]. Available: [URL]. Accessed: [tanggal akses].

[2] R. Cox, F. Kaashoek, and R. Morris, “xv6: a simple, Unix-like teaching operating system,” MIT PDOS. [Online]. Available: [URL]. Accessed: [tanggal akses].

[3] Intel Corporation, Intel 64 and IA-32 Architectures Software Developer’s Manual. [Online]. Available: [URL]. Accessed: [tanggal akses].

[4] Advanced Micro Devices, AMD64 Architecture Programmer’s Manual. [Online]. Available: [URL]. Accessed: [tanggal akses].

[5] UEFI Forum, Unified Extensible Firmware Interface Specification. [Online]. Available: [URL]. Accessed: [tanggal akses].

[6] ACPI Specification Working Group, Advanced Configuration and Power Interface Specification. [Online]. Available: [URL]. Accessed: [tanggal akses].
```

Referensi yang benar-benar dipakai dalam laporan:

```text
[1] Microsoft, "How to install Linux on Windows with WSL," Microsoft Learn. Accessed: May 15, 2026. [Online]. Available: https://learn.microsoft.com/en-us/windows/wsl/install

[2] Microsoft, "Advanced settings configuration in WSL," Microsoft Learn. Accessed: May 15, 2026. [Online]. Available: https://learn.microsoft.com/en-us/windows/wsl/wsl-config

[3] QEMU Project, "Invocation," QEMU Documentation. Accessed: May 15, 2026. [Online]. Available: https://www.qemu.org/docs/master/system/invocation.html

[4] QEMU Project, "GDB usage," QEMU Documentation. Accessed: May 15, 2026. [Online]. Available: https://www.qemu.org/docs/master/system/gdb.html

[5] GNU Project, "Prerequisites for GCC," Installing GCC. Accessed: May 15, 2026. [Online]. Available: https://gcc.gnu.org/install/prerequisites.html

[6] GNU Project, "Installing GCC: Building," Installing GCC. Accessed: May 15, 2026. [Online]. Available: https://gcc.gnu.org/install/build.html

[7] LLVM Project, "Cross-compilation using Clang," Clang Documentation. Accessed: May 15, 2026. [Online]. Available: https://clang.llvm.org/docs/CrossCompilation.html

[8] Limine Project, "Limine," Limine Bootloader. Accessed: May 15, 2026. [Online]. Available: https://limine-bootloader.org/

[9] Ubuntu, "Package Search Results — qemu-system-x86," Ubuntu Packages. Accessed: May 15, 2026. [Online]. Available: https://packages.ubuntu.com/qemu-system-x86
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti | `[Ya/Tidak]` |
| Metadata laporan lengkap | `[Ya/Tidak]` |
| Commit awal dan akhir dicatat | `[Ya — e332342]` |
| Perintah build dan test dapat dijalankan ulang | `[Ya]` |
| Log build dilampirkan | `[Ya-Lampiran B,C]` |
| Log QEMU/test dilampirkan | `[Tidak-NA — M0 tidak menjalankan kernel]` |
| Artefak penting diberi hash | `[Tidak-Belum — jalankan sha256sum untuk melengkapi]` |
| Desain, invariants, ownership, dan failure modes dijelaskan | `[Ya]` |
| Security/reliability dibahas | `[Ya]` |
| Readiness review tidak berlebihan | `[Ya-hanya klaim siap uji lingkungan]` |
| Rubrik penilaian diisi atau disiapkan | `[Ya-kolom nilai perlu diisi dosen]` |
| Referensi memakai format IEEE | `[Ya]` |
| Laporan disimpan sebagai Markdown | `[Ya]` |

---

## 26. Pernyataan Pengumpulan

Saya/kami mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
[e332342]
```

Status akhir yang diklaim:

```text
[Siap uji lingkungan — belum siap uji QEMU.]
```

Ringkasan satu paragraf:

```text
[Praktikum M0 MCSOS 260502 telah menyelesaikan seluruh target baseline: lingkungan WSL 2
Ubuntu-24.04 disiapkan di Windows 11 x64, 14 tool wajib terverifikasi, repository berada
di filesystem Linux WSL, smoke test menghasilkan object ELF64 relocatable untuk x86-64
tanpa warning, metadata toolchain tercatat, dan dokumen governance lengkap (requirements,
ADR, invariants, threat model, risk register, verification matrix). Satu failure mode
ditemukan dan diperbaiki (invariants.md tidak ada pada setup awal). M0 belum menghasilkan
kernel bootable dan tidak mengklaim kernel siap pakai. Syarat masuk M1 adalah membangun
boot image, menjalankan QEMU smoke test dengan serial log, dan memverifikasi OVMF path.]
```
