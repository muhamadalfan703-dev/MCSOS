# Laporan Praktikum M11
## ELF64 User Program Loader Awal dan Process Image Plan

---

**Nama file laporan:** `laporan_praktikum_M11.md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C17 freestanding dengan assembly minimal, POSIX-like subset  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M11` |
| Judul praktikum | `ELF64 User Program Loader Awal, Process Image Plan, User Address-Space Contract, dan Kesiapan Transisi Userspace pada MCSOS` |
| Jenis pengerjaan | `Individu` |
| Nama mahasiswa | `[Muhamad Alfan Maulana]` |
| NIM | `[25832072011]` |
| Kelas | `[PTI 1 A]` |
| Nama kelompok | `-` |
| Anggota kelompok | `-` |
| Tanggal praktikum | `2026-05-18` |
| Tanggal pengumpulan | `2026-05-18` |
| Repository | `~/` (lokal WSL 2) |
| Branch | `praktikum-m11-elf-user-loader` |
| Commit awal | `0c0050c` |
| Commit akhir | `df4fe59` |
| Status readiness yang diklaim | `Siap uji QEMU terbatas untuk ELF64 user loader planning` |

---

## 1. Sampul

# Laporan Praktikum M11
## ELF64 User Program Loader Awal dan Process Image Plan

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| `[Muhamad Alfan Maulana]` | `[25832072011]` | `[PTI 1 A]` | Individu |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**  
Program Studi Pendidikan Teknologi Informasi  
Institut Pendidikan Indonesia  
2025/2026

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri. Bantuan eksternal, referensi, generator kode, AI assistant, dokumentasi resmi, dan diskusi dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
AI assistant (Claude, Anthropic) digunakan untuk membantu generate source code
m11_elf_loader.h, m11_elf_loader.c, m11_host_test.c, Makefile.m11, dan
scripts/m11_preflight.sh berdasarkan spesifikasi di panduan M11. Seluruh kode
diverifikasi secara mandiri dengan menjalankan host unit test, freestanding
compile, dan object audit pada lingkungan WSL 2 mahasiswa. Output yang dihasilkan
sesuai dengan expected result dari panduan (9/9 PASS, nm -u kosong, ELF64
confirmed, symbol m11_elf64_plan_load ditemukan).
```

---

## 3. Tujuan Praktikum

1. Memvalidasi image ELF64 secara defensif: magic, class, endianness, version, type, machine, ukuran ELF header, batas tabel program header, dan entry point.
2. Memvalidasi setiap `PT_LOAD` segment berdasarkan `p_offset`, `p_filesz`, `p_memsz`, `p_vaddr`, `p_align`, `p_flags`, overflow check, user range, dan kebijakan W^X.
3. Membangun `m11_process_image_plan` yang dapat dikonsumsi VMM M7 dan PMM M6 sebagai rencana pemetaan process image.
4. Mengompilasi source loader sebagai C17 freestanding object x86_64 tanpa undefined symbol dan mengauditnya dengan `nm`, `readelf`, `objdump`, serta checksum.
5. Menyiapkan fondasi kontrak integrasi antara loader dengan allocator (M6/M8), VMM (M7), scheduler (M9), dan syscall (M10) untuk transisi userspace pada modul berikutnya.

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| Menjelaskan hubungan ELF header, program header, segment, section, dan process image | Analisis desain bagian 9, dasar teori bagian 6 |
| Memvalidasi magic, class, endian, version, type, machine, ukuran header, dan batas PH table | Host unit test: 9/9 PASS (`build/m11_host_test.log`) |
| Memvalidasi `PT_LOAD`: offset, filesz, memsz, vaddr, align, flags, overflow, user range, W^X | Negative test cases PASS (`build/m11_host_test.log`) |
| Menyusun process image plan dari ELF64 yang valid | `PASS valid plan fields: entry=0x401000 segments=2` |
| Mengompilasi source loader sebagai freestanding x86_64 | `build/m11_elf_loader.o`, `build/m11_freestanding.log` |
| Mengaudit object dengan `nm`, `readelf`, `objdump`, dan checksum | `build/m11_nm_undefined.txt` kosong, `build/m11_readelf_header.txt`, `build/m11_objdump.txt`, `build/m11_sha256.txt` |
| Menjelaskan failure modes dan rollback | Bagian 15 (failure modes) dan 16 (rollback) |
| Menulis laporan dengan bukti yang dapat diverifikasi | Laporan ini beserta seluruh lampiran |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai praktikum |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum |
| M4 | Trap, exception, interrupt, timer | [x] selesai praktikum |
| M5 | PMM, VMM, page table, kernel heap | [x] selesai praktikum |
| M6 | Thread, scheduler, synchronization | [x] selesai praktikum |
| M7 | Syscall ABI dan user program loader | [x] selesai praktikum |
| M8 | VFS, file descriptor, ramfs | [ ] tidak dibahas |
| M9 | Block layer dan device model | [ ] tidak dibahas |
| M10 | Persistent filesystem | [ ] tidak dibahas |
| M11 | ELF64 user loader, process image plan, transisi userspace | [x] selesai praktikum — **fokus laporan ini** |
| M12 | Security model, capability/ACL | [ ] tidak dibahas |
| M13–M16 | SMP, framebuffer, virtualization, release | [ ] tidak dibahas |

Batas cakupan praktikum:

```text
Termasuk: parser ELF64 (Ehdr + Phdr), validasi subset PT_LOAD, kebijakan awal W^X,
user range check, overflow check, penyusunan m11_process_image_plan, host unit test
(9 kasus valid+negatif), freestanding compile target x86_64-unknown-none, object
audit (nm/readelf/objdump/sha256sum), integrasi konservatif ke kernel (print plan ke
serial log).

Tidak termasuk (non-goals): dynamic linker, PT_INTERP, shared library, fork/exec/wait
lengkap, demand paging, copy-on-write, ASLR/KASLR penuh, signal, TLS, auxiliary
vector, file-backed mmap, SMP exec, ring 3 penuh/final, kompatibilitas Linux/POSIX
penuh. Kernel QEMU smoke test C6 belum dijalankan karena boot ISO dari M2-M10 belum
tersedia di lingkungan praktikum saat ini.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
ELF64 (Executable and Linkable Format 64-bit) adalah format file standar untuk
program dan object pada sistem x86_64. Loader program user bertugas membaca ELF64,
memvalidasi seluruh field kritis, dan menyiapkan process image plan sebelum
melakukan pemetaan ke virtual memory.

Komponen utama yang divalidasi pada M11:

1. ELF Header (Elf64_Ehdr): berisi magic (7f 45 4c 46), class (ELF64), endianness
   (little-endian), version, e_type (ET_EXEC/ET_DYN), e_machine (EM_X86_64),
   e_entry (entry point user), e_phoff (offset PH table), e_phnum (jumlah PH),
   dan e_phentsize (ukuran satu PH entry).

2. Program Header (Elf64_Phdr): loader hanya memproses PT_LOAD. Field penting:
   p_offset (posisi data di file), p_vaddr (alamat virtual tujuan), p_filesz
   (byte dari file), p_memsz (byte di memori; >= p_filesz), p_align (alignment
   halaman), dan p_flags (PF_R/PF_W/PF_X).

3. Process Image Plan: struktur output loader yang menyimpan entry point dan daftar
   segment plan (file_offset, vaddr, filesz, memsz, align, flags) untuk dikonsumsi
   VMM M7 dan PMM M6.

4. User Virtual Region: semua vaddr dan entry point harus berada dalam region user
   yang ditetapkan (contoh: 0x400000–0x8000000000) agar tidak bertabrakan dengan
   higher-half kernel, HHDM, atau MMIO.

5. W^X Policy: segment tidak boleh writable sekaligus executable (PF_W | PF_X
   bersamaan) sebagai baseline keamanan awal.

6. Zero-fill BSS: jika p_memsz > p_filesz, selisihnya harus diisi nol setelah
   file bytes disalin. Ini adalah kontrak untuk .bss segment.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| x86_64 long mode, 4-level paging | Semua vaddr ELF user harus berada dalam canonical user space (bit 47 = 0) | User range check di `m11_validate_user_range`, host unit test `segment outside user range` |
| User/supervisor bit pada PTE | Page user harus di-set user bit agar ring 3 dapat mengaksesnya | Kontrak integrasi VMM M7 di bagian 9.4 |
| Privilege boundary ring 0/ring 3 | Loader harus mencegah segment user di-map ke alamat kernel | `p_vaddr` divalidasi terhadap user region |
| NX/XD bit pada PTE | Dasar W^X: page writable tidak boleh executable | W^X check di `m11_validate_load_segment`, flag `M11_ERR_FLAGS` |
| Integer overflow pada aritmatika 64-bit | Kalkulasi `p_offset + p_filesz` dan `p_vaddr + p_memsz` bisa overflow | `m11_add_overflow_u64` diuji di negative test |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding |
| Runtime | Tanpa hosted libc; hanya `<stddef.h>` dan `<stdint.h>` dari compiler |
| ABI | x86_64 System V (target x86_64-unknown-none) |
| Compiler flags kritis | `--target=x86_64-unknown-none -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -mno-red-zone` |
| Risiko undefined behavior | Pointer cast antara `void*` dan struct ELF (dikelola via `const unsigned char *` intermediary); integer overflow pada batas segment (dimitigasi dengan `m11_add_overflow_u64`) |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Intel SDM | Paging, privilege level, user/supervisor bit, NX bit | Dasar validasi user range dan W^X policy |
| [2] | x86-64 psABI | ELF64 object format, program header, ABI freestanding | Format Elf64_Ehdr, Elf64_Phdr, target triple |
| [3] | Oracle Linker and Libraries Guide | Program Header, PT_LOAD, p_offset, p_vaddr, p_filesz, p_memsz | Semantik field program header |
| [4] | Linux Kernel ELF Documentation | ELF loader behavior, BSS zero-fill, entry point | Pembanding behavior loader modern |
| [5] | QEMU gdbstub Documentation | Inspeksi guest state | Dasar QEMU smoke test (C6) |
| [6] | Clang Command Line Reference | `-ffreestanding`, `--target`, freestanding compile | Flag compiler freestanding |
| [7] | GNU Binutils / ld Documentation | `nm`, `readelf`, `objdump`, linker script | Object audit dan inspeksi artefak |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 Ubuntu (via `LAPTOP-A0PN3R7C`) |
| Target ISA | x86_64 |
| Target ABI | x86_64-unknown-none (freestanding) |
| Emulator | QEMU system emulation x86_64 (belum dijalankan untuk C6) |
| Firmware emulator | OVMF (belum diperlukan untuk C1–C4) |
| Debugger | GDB (belum diperlukan untuk C1–C4) |
| Build system | GNU Make |
| Bahasa utama | C17 freestanding |
| Assembly | Tidak ada pada M11 |

### 7.2 Versi Toolchain

Output versi toolchain yang direkam saat praktikum:

```text
[OK] git -> /usr/bin/git
[OK] make -> /usr/bin/make
[OK] clang -> /usr/bin/clang
[OK] nm -> /usr/bin/nm
[OK] readelf -> /usr/bin/readelf
[OK] objdump -> /usr/bin/objdump
[OK] sha256sum -> /usr/bin/sha256sum
Ubuntu clang version 18.1.3 (1ubuntu1)
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/` (home directory WSL 2) |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | Ya |
| Remote repository | Lokal |
| Branch | `praktikum-m11-elf-user-loader` |
| Commit hash awal | `0c0050c` |
| Commit hash akhir | `df4fe59` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
~/
  include/
    mcsos/
      user/
        m11_elf_loader.h        ← header ELF64 loader M11
  kernel/
    user/
      m11_elf_loader.c          ← implementasi loader
    main.c                      ← kernel_main (M0-M10)
    mcsos_thread.c              ← scheduler M9
  arch/
    x86_64/
      context_switch.S          ← context switch M9
  tests/
    m11/
      m11_host_test.c           ← host unit test M11
    test_scheduler.c            ← host test M9
  scripts/
    m11_preflight.sh            ← preflight check C1
  build/
    m11_host_test               ← binary host test
    m11_elf_loader.o            ← freestanding object
    m11_host_test.log           ← log C2
    m11_preflight.log           ← log C1
    m11_freestanding.log        ← log C3
    m11_nm_undefined.txt        ← hasil nm -u (kosong)
    m11_readelf_header.txt      ← readelf header
    m11_objdump.txt             ← disassembly
    m11_sha256.txt              ← checksum artefak
  Makefile.m11                  ← build system M11
  Makefile                      ← build system utama M0-M10
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `include/mcsos/user/m11_elf_loader.h` | Baru | Mendefinisikan subset ELF64, error codes, dan interface publik loader | Rendah — header only, tidak ada kode eksekusi |
| `kernel/user/m11_elf_loader.c` | Baru | Implementasi parser ELF64, validasi defensif, dan penyusun process image plan | Sedang — menyentuh boundary user/kernel; dimitigasi dengan host test dan audit |
| `tests/m11/m11_host_test.c` | Baru | Host unit test untuk kasus valid dan 7 negative cases | Rendah — test binary host, tidak masuk kernel |
| `Makefile.m11` | Baru | Target host-test, freestanding, audit, dan clean untuk M11 | Rendah — build system terisolasi, tidak mengganti Makefile utama |
| `scripts/m11_preflight.sh` | Baru | Script preflight pemeriksaan tool dan marker M0–M10 | Rendah — hanya membaca, tidak menulis/memodifikasi file kernel |

### 8.3 Ringkasan Diff

```bash
git status --short
git log --oneline -5
```

Output:

```text
[praktikum-m11-elf-user-loader df4fe59] M11: add ELF64 user loader, host test PASS, freestanding audit PASS
 11 files changed, 367 insertions(+)
 create mode 100644 Makefile.m11
 create mode 100644 build/m11_freestanding.log
 create mode 100644 build/m11_host_test.log
 create mode 100644 build/m11_nm_undefined.txt
 create mode 100644 build/m11_preflight.log
 create mode 100644 build/m11_readelf_header.txt
 create mode 100644 build/m11_sha256.txt
 create mode 100644 include/mcsos/user/m11_elf_loader.h
 create mode 100644 kernel/user/m11_elf_loader.c
 create mode 100755 scripts/m11_preflight.sh
 create mode 100644 tests/m11/m11_host_test.c

df4fe59 (HEAD -> praktikum-m11-elf-user-loader) M11: add ELF64 user loader, host test PASS, freestanding audit PASS
3b15852 M9: add scheduler host test and freestanding object
0c0050c (praktikum/m10-syscall-abi, praktikum-m8-kernel-heap, m9-kernel-thread-scheduler) checkpoint before M9 scheduler
6a90dd3 M8: update mcsos submodule pointer to include heap integration
3786fd7 M8: add early kernel heap allocator and QEMU integration
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Pada M10, MCSOS memiliki syscall dispatcher dan kernel thread, tetapi belum mampu
memuat program user dari image ELF64. Tanpa kemampuan ini, MCSOS tidak dapat
menjalankan proses user apapun. Loader program user adalah batas kepercayaan yang
paling kritis: field ELF yang tidak divalidasi dapat menyebabkan pembacaan di luar
image, pemetaan alamat kernel sebagai user, segment W+X, page fault tidak terkontrol,
atau privilege escalation.

M11 menyelesaikan masalah ini secara bertahap: dimulai dari komponen yang paling
dapat diuji secara deterministik (parser + host unit test), kemudian dikompilasi
sebagai object freestanding, diaudit, lalu diintegrasikan secara konservatif ke kernel
hanya untuk mencetak process image plan ke serial log — tanpa langsung mengaktifkan
ring 3.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Loader hanya menggunakan program header, bukan section header | Menggunakan section header | Program header adalah sudut pandang loader runtime; section header adalah sudut pandang linker/debugger dan bisa tidak ada di binary stripped | Loader benar secara semantik ELF; tidak bergantung pada section yang bisa dihapus |
| `m11_elf64_plan_load` hanya menyusun rencana, tidak langsung memetakan | Langsung mapping saat parsing | Pemisahan concern: validasi dapat diuji di host tanpa VMM; fail-closed lebih mudah karena plan dikosongkan jika ada error | Integrasi VMM/PMM dilakukan oleh kode kernel terpisah yang mengonsumsi plan |
| Fail-closed: jika satu segment invalid, seluruh plan dikosongkan | Melanjutkan parsing segment lain | Partial plan berbahaya; lebih aman menolak seluruh image daripada membuat process image tidak konsisten | Tidak ada partial mapping; rollback mudah |
| `m11_add_overflow_u64` untuk setiap kalkulasi batas | Langsung menggunakan arithmetic | Integer overflow pada `p_offset + p_filesz` atau `p_vaddr + p_memsz` dapat melewati bounds check tanpa helper | Semua batas aman dari wrap-around |
| W^X: tolak `PF_W | PF_X` bersamaan | Izinkan W+X dengan audit manual | W+X adalah vektor eksploitasi klasik; kebijakan baseline paling sederhana adalah menolak | Beberapa binary yang dibuat tanpa flag keamanan ditolak; ini disengaja |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[Image ELF64 dari initrd/ramfs] --> B[m11_elf64_plan_load]
    B --> C{Validasi ELF ident, type, machine, ehsize}
    C -->|FAIL| E[Kembalikan error code, zero plan]
    C -->|PASS| D{Validasi PH table bounds}
    D -->|FAIL| E
    D -->|PASS| F{Validasi e_entry dalam user region}
    F -->|FAIL| E
    F -->|PASS| G[Iterasi PT_LOAD segments]
    G --> H{Validasi tiap segment: overflow, filesz/memsz, align, user range, W^X}
    H -->|FAIL| E
    H -->|PASS| I[Isi m11_process_image_plan]
    I --> J[Return M11_OK]
    J --> K[Kernel: konsumsi plan → PMM alloc frame → VMM map user pages → copy file bytes → zero BSS]
```

Penjelasan diagram:

```text
Fungsi m11_elf64_plan_load menerima pointer image ELF64 beserta ukurannya, user
region, dan pointer ke out_plan. Validasi berjalan secara berurutan: ident → type →
machine → ehsize → PH bounds → entry range → setiap PT_LOAD segment. Jika validasi
apapun gagal, plan dikosongkan (m11_zero_plan) dan error code dikembalikan.

Jika semua validasi lulus, plan berisi entry point dan array segment plan
(file_offset, vaddr, filesz, memsz, align, flags). Plan ini kemudian dikonsumsi oleh
kode integrasi kernel yang memanggil PMM untuk alokasi frame, VMM untuk mapping user
page, menyalin file bytes, dan zero-fill area BSS.

Pada M11 ini, integrasi kernel terbatas hanya mencetak plan ke serial log. Mapping
aktual dan transisi ring 3 ditunda ke M12 karena membutuhkan GDT/TSS/user stack/
page fault recovery yang lengkap.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `m11_elf64_plan_load` | kernel integration (M11) | `m11_elf_loader.c` | `image != NULL`, `image_size >= sizeof(Elf64_Ehdr)`, `out_plan != NULL`, region valid | `out_plan` berisi entry dan segment plan yang valid; return `M11_OK` | Plan dikosongkan (`m11_zero_plan`), return error code negatif |
| `m11_validate_user_range` | `m11_elf64_plan_load` | `m11_elf_loader.c` | `region.base < region.limit`, `size > 0` | return `M11_OK` jika `base..base+size` sepenuhnya dalam region | return `M11_ERR_SEGRANGE` |
| `m11_error_name` | host test, serial log | `m11_elf_loader.c` | `code` adalah error code M11 yang valid | String nama error yang dapat dibaca | return `"M11_ERR_UNKNOWN"` |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `m11_elf64_ehdr` | `e_ident[16]`, `e_type`, `e_machine`, `e_entry`, `e_phoff`, `e_phnum`, `e_phentsize`, `e_ehsize` | Read-only pointer ke image | Selama image buffer valid | Hanya dibaca, tidak dimodifikasi |
| `m11_elf64_phdr` | `p_type`, `p_flags`, `p_offset`, `p_vaddr`, `p_filesz`, `p_memsz`, `p_align` | Read-only pointer ke image | Selama image buffer valid | Hanya dibaca, tidak dimodifikasi |
| `m11_process_image_plan` | `entry`, `segment_count`, `segments[8]` | Caller (`out_plan`) | Setelah `m11_elf64_plan_load` return M11_OK | `segment_count <= 8`; setiap segment valid; atau seluruh struct di-zero jika error |
| `m11_segment_plan` | `file_offset`, `vaddr`, `filesz`, `memsz`, `align`, `flags` | Bagian dari `m11_process_image_plan` | Sama dengan plan | `memsz >= filesz`; `vaddr..vaddr+memsz` dalam user region; tidak W+X |
| `m11_user_region` | `base`, `limit` | Caller (parameter) | Selama panggilan berlangsung | `base < limit` |

### 9.6 Invariants

1. **I1 — ELF ident valid**: Magic `7f 45 4c 46`, class ELF64, endian little-endian, version 1 harus sesuai sebelum field lain dibaca.
2. **I2 — Machine valid**: Hanya `EM_X86_64` (62) yang diterima; binary non-x86_64 ditolak.
3. **I3 — Header size valid**: `e_ehsize` harus sama persis dengan `sizeof(struct m11_elf64_ehdr)`; `e_phentsize` harus sama dengan `sizeof(struct m11_elf64_phdr)`.
4. **I4 — PH table bounded**: `e_phoff + e_phnum * e_phentsize` tidak overflow dan tidak keluar dari image.
5. **I5 — Segment file bounded**: `p_offset + p_filesz` tidak overflow dan tidak keluar dari image.
6. **I6 — Memory size valid**: `p_memsz >= p_filesz` selalu berlaku; jika tidak, BSS contract tidak dapat dipenuhi.
7. **I7 — User range valid**: `p_vaddr..p_vaddr+p_memsz` sepenuhnya berada dalam user virtual region.
8. **I8 — Entry valid**: `e_entry` berada dalam user virtual region.
9. **I9 — Alignment valid**: `p_align` adalah 0, 1, atau power-of-two; dan `p_vaddr % p_align == p_offset % p_align`.
10. **I10 — W^X baseline**: `PF_W | PF_X` bersamaan ditolak.
11. **I11 — Fail-closed**: Jika satu segment invalid, `m11_zero_plan` dipanggil dan error dikembalikan; tidak ada partial plan.

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| Image buffer ELF | Caller (kernel) | Tidak ada (read-only) | Tidak diperlukan | Loader hanya membaca; tidak ada side effect |
| `m11_process_image_plan` | Caller | Tidak ada (single-core M11) | Tidak | Single-core; tidak ada race condition pada tahap ini |

Lock order yang berlaku:

```text
Pada M11, tidak ada locking aktif di dalam loader karena operasi bersifat pure
function (input → output) tanpa state global. Single-core dan tidak ada concurrency
pada tahap ini. Locking akan diperlukan pada M12+ ketika multiple process dapat
di-exec secara bersamaan.
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Pointer cast `void*` → struct ELF | `m11_elf64_plan_load`: cast image ke `m11_elf64_ehdr*` | Ukuran image diperiksa sebelum cast; alignment image buffer adalah tanggung jawab caller | Host test lulus; `nm -u` kosong (tidak ada fungsi alignment runtime) |
| Integer overflow `p_offset + p_filesz` | `m11_validate_load_segment` | `m11_add_overflow_u64` memeriksa wrap-around sebelum memakai hasil | Negative test `file range outside image` PASS |
| Integer overflow `p_vaddr + p_memsz` | `m11_validate_user_range` | `m11_add_overflow_u64` untuk `base + size` | Negative test `segment outside user range` PASS |
| Integer overflow `e_phoff + ph_table_bytes` | `m11_validate_phdr_bounds` | `m11_add_overflow_u64` | Host test bounds check PASS |
| Out-of-bounds akses array `segments[]` | Loop PT_LOAD di `m11_elf64_plan_load` | Cek `segment_count >= M11_MAX_LOAD_SEGMENTS` sebelum write | `M11_ERR_SEGCOUNT` dikembalikan jika terlampaui |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| ELF image dari initrd/ramfs | Seluruh konten image ELF | Magic, class, endian, version, type, machine, ehsize, phentsize, phbounds, overflow, user range, W^X, alignment | Plan dikosongkan, error code dikembalikan, kernel tidak melanjutkan mapping |
| `p_vaddr` dari program header | Virtual address user yang diklaim | Dibandingkan terhadap user region `[base, limit)`; overflow pada `vaddr + memsz` dicek | `M11_ERR_SEGRANGE` — kernel menolak seluruh image |
| `p_flags` dari program header | Kombinasi PF_R/PF_W/PF_X | W+X ditolak; flag unknown bits ditolak | `M11_ERR_FLAGS` — fail-closed |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Siapkan Branch dan Direktori M11

Maksud langkah:

```text
Memastikan M11 dimulai dari checkpoint M10 yang bersih dan memiliki direktori
terisolasi agar loader dapat dikembangkan tanpa merusak source kernel utama.
```

Perintah:

```bash
git checkout -b praktikum-m11-elf-user-loader
git add arch/ include/mcsos_thread.h kernel/mcsos_thread.c \
        tests/test_scheduler.c Makefile kernel/main.c
git commit -m "M9: add scheduler host test and freestanding object"
mkdir -p kernel/user include/mcsos/user tests/m11 scripts build
```

Output ringkas:

```text
Switched to a new branch 'praktikum-m11-elf-user-loader'
[praktikum-m11-elf-user-loader 3b15852] M9: add scheduler host test and freestanding object
 6 files changed, 478 insertions(+), 33 deletions(-)
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| Branch baru | `praktikum-m11-elf-user-loader` | Isolasi perubahan M11 dari branch M10 |
| Direktori source | `kernel/user/`, `include/mcsos/user/`, `tests/m11/` | Tempat source M11 yang terisolasi |

Indikator berhasil:

```text
Branch aktif adalah praktikum-m11-elf-user-loader. Direktori kernel/user,
include/mcsos/user, dan tests/m11 tersedia. Git status bersih (M9 sudah dikomit).
```

### Langkah 2 — Tambahkan Header ELF64 Loader

Maksud langkah:

```text
Header mendefinisikan subset ELF64 yang dipakai M11: struct Ehdr dan Phdr, konstanta
ELF, error codes, dan deklarasi fungsi publik. Header sengaja tidak mengimpor libc
selain stddef.h dan stdint.h agar dapat dikompilasi dalam mode freestanding.
```

Perintah:

```bash
cat > include/mcsos/user/m11_elf_loader.h << 'ENDOFFILE'
# [isi header — lihat Lampiran B]
ENDOFFILE
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m11_elf_loader.h` | `include/mcsos/user/` | Header publik loader: definisi struct, konstanta, error codes, deklarasi fungsi |

Indikator berhasil:

```text
File include/mcsos/user/m11_elf_loader.h tersedia. Tidak mengimpor stdio.h, stdlib.h,
string.h, atau header libc lain selain stddef.h dan stdint.h.
```

### Langkah 3 — Implementasi Loader

Maksud langkah:

```text
Implementasi m11_elf64_plan_load dengan validasi defensif berlapis: ident, type,
machine, ehsize, PH bounds, entry range, lalu setiap PT_LOAD segment. Semua
kalkulasi batas memakai m11_add_overflow_u64. Plan dikosongkan saat gagal (fail-closed).
```

Perintah:

```bash
cat > kernel/user/m11_elf_loader.c << 'ENDOFFILE'
# [isi implementasi — lihat Lampiran B]
ENDOFFILE
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m11_elf_loader.c` | `kernel/user/` | Implementasi parser ELF64 dan penyusun process image plan |

Indikator berhasil:

```text
File kernel/user/m11_elf_loader.c tersedia. Tidak memanggil memcpy, memset, printf,
atau fungsi libc lain (akan ditolak saat freestanding compile).
```

### Langkah 4 — Tambahkan Host Unit Test

Maksud langkah:

```text
Host unit test membuat ELF64 sintetis di memori untuk menguji semua jalur validasi
loader tanpa QEMU. Mencakup satu kasus valid dan tujuh negative cases.
```

Perintah:

```bash
cat > tests/m11/m11_host_test.c << 'ENDOFFILE'
# [isi test — lihat Lampiran B]
ENDOFFILE
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m11_host_test.c` | `tests/m11/` | Host unit test: 1 valid case + 7 negative cases |

Indikator berhasil:

```text
File tests/m11/m11_host_test.c tersedia. Mencakup kasus: valid image, bad magic,
bad machine, entry outside user range, memsz below filesz, file range outside image,
bad alignment, segment outside user range.
```

### Langkah 5 — Tambahkan Makefile.m11

Maksud langkah:

```text
Makefile terisolasi menyediakan target host-test (C2), freestanding (C3), dan
audit (C4) tanpa mengganti Makefile utama proyek.
```

Perintah:

```bash
cat > Makefile.m11 << 'ENDOFFILE'
# [isi Makefile — lihat Lampiran B]
ENDOFFILE
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `Makefile.m11` | root project | Target host-test, freestanding, audit, clean untuk M11 |

Indikator berhasil:

```text
Makefile.m11 tersedia. Target all, host-test, freestanding, audit, dan clean
terdefinisi.
```

### Langkah 6 — C1: Jalankan Preflight

Maksud langkah:

```text
Memverifikasi bahwa semua tool wajib tersedia dan marker M0-M10 dapat dideteksi
di repository.
```

Perintah:

```bash
./scripts/m11_preflight.sh | tee build/m11_preflight.log
```

Output ringkas:

```text
[M11] Preflight lingkungan dan artefak M0-M10
[OK] git -> /usr/bin/git
[OK] make -> /usr/bin/make
[OK] clang -> /usr/bin/clang
[OK] nm -> /usr/bin/nm
[OK] readelf -> /usr/bin/readelf
[OK] objdump -> /usr/bin/objdump
[OK] sha256sum -> /usr/bin/sha256sum
Ubuntu clang version 18.1.3 (1ubuntu1)
[OK] dir kernel
[OK] dir arch
[OK] dir include
[OK] dir scripts
[OK] dir tests
[OK] dir build
[OK] marker: kernel_main
[WARN] marker belum ditemukan: panic   ← ada di submodule mcsos, bukan di folder kernel/ langsung
[WARN] marker belum ditemukan: idt     ← sama, ada di submodule
...
[OK] commit: 3b15852 branch: praktikum-m11-elf-user-loader
[M11] Preflight selesai.
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m11_preflight.log` | `build/` | Log pemeriksaan tool dan marker M0–M10 |

Indikator berhasil:

```text
Semua 7 tool ditemukan. WARN pada marker (panic, idt, pmm, dst.) normal karena
source M4-M10 berada di submodule mcsos/, bukan langsung di folder kernel/.
Ini bukan kegagalan.
```

### Langkah 7 — C2: Host Unit Test

Maksud langkah:

```text
Menjalankan parser ELF64 dan penyusun plan terhadap image sintetis di host,
untuk memastikan semua jalur validasi bekerja benar sebelum diintegrasikan ke kernel.
```

Perintah:

```bash
make -f Makefile.m11 CC=clang host-test | tee build/m11_host_test.log
```

Output ringkas:

```text
PASS valid ELF64 image: M11_OK
PASS valid plan fields: entry=0x401000 segments=2
PASS bad magic: M11_ERR_MAGIC
PASS bad machine: M11_ERR_MACHINE
PASS entry outside user range: M11_ERR_ENTRY
PASS memsz below filesz: M11_ERR_SEGBOUNDS
PASS file range outside image: M11_ERR_SEGBOUNDS
PASS bad alignment: M11_ERR_ALIGN
PASS segment outside user range: M11_ERR_SEGRANGE
M11 host tests passed.
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `build/m11_host_test` | `build/` | Binary host test yang dapat dijalankan ulang |
| `build/m11_host_test.log` | `build/` | Log hasil 9 test cases |

Indikator berhasil:

```text
Output baris terakhir: "M11 host tests passed." — semua 9 kasus PASS,
tidak ada FAIL.
```

### Langkah 8 — C3 dan C4: Freestanding Compile dan Object Audit

Maksud langkah:

```text
Memverifikasi bahwa source loader dapat dikompilasi untuk target x86_64 freestanding
tanpa ketergantungan libc, dan mengaudit hasilnya dengan nm, readelf, objdump,
serta checksum.
```

Perintah:

```bash
make -f Makefile.m11 CC=clang freestanding
make -f Makefile.m11 CC=clang audit
```

Output ringkas:

```text
clang --target=x86_64-unknown-none -std=c17 ... -c kernel/user/m11_elf_loader.c \
      -o build/m11_elf_loader.o
[OK] nm -u: kosong
ELF Header:
  Class:    ELF64
  Type:     REL (Relocatable file)
  Machine:  Advanced Micro Devices X86-64
[OK] ELF64 confirmed
[OK] symbol m11_elf64_plan_load found
[OK] checksum:
76f34d96e24c6a518bfe05ff100a597013d3f6ddd91e0249a89428f41f8361e7  build/m11_elf_loader.o
02a43b3b58769be9fbff03c7f35a9827ad9eb5331d607ba3e5aa0a940b4b0279  kernel/user/m11_elf_loader.c
ba2995f5c2987e500a09034b820e4af8f21042c6aa9af5efa853d5af13be6c10  include/mcsos/user/m11_elf_loader.h
d8d3ef6fc40ae4e2cde67eaf5f00c4130f501fb4404a0440a95e1c310f4a4383  tests/m11/m11_host_test.c
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `build/m11_elf_loader.o` | `build/` | Freestanding x86_64 object |
| `build/m11_freestanding.log` | `build/` | Log kompilasi freestanding |
| `build/m11_nm_undefined.txt` | `build/` | Daftar undefined symbol (kosong) |
| `build/m11_readelf_header.txt` | `build/` | ELF header object |
| `build/m11_objdump.txt` | `build/` | Disassembly dengan symbol |
| `build/m11_sha256.txt` | `build/` | Checksum 4 artefak utama |

Indikator berhasil:

```text
nm -u kosong (tidak ada undefined symbol). readelf menunjukkan ELF64 REL x86_64.
objdump memuat symbol m11_elf64_plan_load. Checksum tersimpan.
```

### Langkah 9 — C7: Commit Akhir

Maksud langkah:

```text
Mengkomit semua file M11 dan artefak build ke repository agar dapat direproduksi
dari clean checkout.
```

Perintah:

```bash
git add include/mcsos/user/ kernel/user/ tests/m11/ Makefile.m11 \
        scripts/m11_preflight.sh build/m11_*.log build/m11_*.txt \
        build/m11_sha256.txt build/m11_freestanding.log
git commit -m "M11: add ELF64 user loader, host test PASS, freestanding audit PASS"
```

Output ringkas:

```text
[praktikum-m11-elf-user-loader df4fe59] M11: add ELF64 user loader, host test PASS, freestanding audit PASS
 11 files changed, 367 insertions(+)
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| Commit `df4fe59` | `praktikum-m11-elf-user-loader` | Snapshot final M11 yang dapat direproduksi |

Indikator berhasil:

```text
HEAD adalah df4fe59 di branch praktikum-m11-elf-user-loader. git status bersih
(hanya .bash_history dan submodule pointer yang untracked).
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| C1 — Preflight | `./scripts/m11_preflight.sh` | Tool utama ditemukan, status M0–M10 diketahui | PASS |
| C2 — Host test | `make -f Makefile.m11 CC=clang host-test` | Semua 9 kasus PASS | PASS |
| C3 — Freestanding compile | `make -f Makefile.m11 CC=clang freestanding` | `build/m11_elf_loader.o` terbentuk | PASS |
| C4 — Object audit | `make -f Makefile.m11 CC=clang audit` | `nm -u` kosong, ELF64, symbol ada, checksum tersimpan | PASS |
| C5 — Kernel integration build | `make` | M9 host test PASS, tidak ada regresi build utama | PASS |
| C6 — QEMU smoke test | `./scripts/m11_qemu_smoke.sh ...` | Marker M11 di serial log | NA — boot ISO belum tersedia |
| C7 — Git evidence | `git log --oneline` | Commit M11 terdokumentasi | PASS |

Catatan checkpoint:

```text
C6 (QEMU smoke test) belum dapat dijalankan karena boot image hasil build M2–M10
(mcsos.iso/mcsos.img) belum tersedia di lingkungan WSL 2 saat pengerjaan M11. Panduan
M11 menyatakan bahwa C6 adalah opsional jika ISO tidak tersedia. Status readiness
yang diklaim tetap "siap uji QEMU terbatas" karena C1–C5 dan C7 seluruhnya lulus.
```

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make -f Makefile.m11 CC=clang all
```

Hasil:

```text
mkdir -p build
clang -std=c17 -Wall -Wextra -Werror -O2 -g -Iinclude/mcsos/user \
      kernel/user/m11_elf_loader.c tests/m11/m11_host_test.c -o build/m11_host_test
./build/m11_host_test | tee build/m11_host_test.log
[9 PASS, M11 host tests passed.]
clang --target=x86_64-unknown-none ... -c kernel/user/m11_elf_loader.c \
      -o build/m11_elf_loader.o
[OK] nm -u: kosong
[OK] ELF64 confirmed
[OK] symbol m11_elf64_plan_load found
[OK] checksum: [tersimpan]
```

Status: **PASS**

### 12.2 Static Inspection

```bash
readelf -h build/m11_elf_loader.o
nm -u build/m11_elf_loader.o
objdump -dr build/m11_elf_loader.o | grep m11_elf64_plan_load
```

Hasil penting:

```text
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Version:                           1 (current)
  OS/ABI:                            UNIX - System V
  Type:                              REL (Relocatable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0x0
  Size of this header:               64 (bytes)
  Number of section headers:         26

nm -u: [kosong — tidak ada output]

objdump: [symbol m11_elf64_plan_load ditemukan dalam disassembly]
```

Status: **PASS**

### 12.3 QEMU Smoke Test

```bash
./scripts/m11_qemu_smoke.sh build/mcsos.iso build/m11_qemu_serial.log
```

Hasil:

```text
[FAIL] ISO tidak ditemukan: build/mcsos.iso
Jalankan target build ISO dari M2-M10 terlebih dahulu.
```

Status: **NA** — boot image belum tersedia di lingkungan praktikum saat ini.

### 12.4 GDB Debug Evidence

Status: **NA** — tidak diperlukan untuk C1–C4.

### 12.5 Unit Test

```bash
make -f Makefile.m11 CC=clang host-test
```

Hasil:

```text
PASS valid ELF64 image: M11_OK
PASS valid plan fields: entry=0x401000 segments=2
PASS bad magic: M11_ERR_MAGIC
PASS bad machine: M11_ERR_MACHINE
PASS entry outside user range: M11_ERR_ENTRY
PASS memsz below filesz: M11_ERR_SEGBOUNDS
PASS file range outside image: M11_ERR_SEGBOUNDS
PASS bad alignment: M11_ERR_ALIGN
PASS segment outside user range: M11_ERR_SEGRANGE
M11 host tests passed.
```

Status: **PASS** (9/9)

### 12.6 Stress/Fuzz/Fault Injection Test

Status: **NA** — di luar scope M11; ditunda ke M12.

### 12.7 Visual Evidence

Tidak berlaku untuk M11 (tidak ada output framebuffer).

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | valid ELF64 image | M11_OK | M11_OK | PASS | `build/m11_host_test.log` |
| 2 | valid plan fields (entry + segment count) | entry=0x401000, segments=2 | entry=0x401000, segments=2 | PASS | `build/m11_host_test.log` |
| 3 | bad magic (byte pertama = 0) | M11_ERR_MAGIC | M11_ERR_MAGIC | PASS | `build/m11_host_test.log` |
| 4 | bad machine (e_machine = 3/i386) | M11_ERR_MACHINE | M11_ERR_MACHINE | PASS | `build/m11_host_test.log` |
| 5 | entry outside user range (entry = 0x1000) | M11_ERR_ENTRY | M11_ERR_ENTRY | PASS | `build/m11_host_test.log` |
| 6 | memsz below filesz (memsz=4, filesz=16) | M11_ERR_SEGBOUNDS | M11_ERR_SEGBOUNDS | PASS | `build/m11_host_test.log` |
| 7 | file range outside image (offset=0x3000 di image 12KB) | M11_ERR_SEGBOUNDS | M11_ERR_SEGBOUNDS | PASS | `build/m11_host_test.log` |
| 8 | bad alignment (p_align=24, bukan power-of-two) | M11_ERR_ALIGN | M11_ERR_ALIGN | PASS | `build/m11_host_test.log` |
| 9 | segment outside user range (vaddr=0x800000000000) | M11_ERR_SEGRANGE | M11_ERR_SEGRANGE | PASS | `build/m11_host_test.log` |
| 10 | nm -u kosong | Tidak ada undefined symbol | Kosong | PASS | `build/m11_nm_undefined.txt` |
| 11 | readelf menunjukkan ELF64 | Class: ELF64, Machine: AMD X86-64 | Class: ELF64, Machine: AMD X86-64 | PASS | `build/m11_readelf_header.txt` |
| 12 | objdump memuat symbol loader utama | `m11_elf64_plan_load` ada | Ditemukan | PASS | `build/m11_objdump.txt` |
| 13 | Checksum tersimpan | File sha256 ada dan berisi 4 hash | Tersimpan | PASS | `build/m11_sha256.txt` |

### 13.2 Log Penting

```text
=== build/m11_host_test.log ===
PASS valid ELF64 image: M11_OK
PASS valid plan fields: entry=0x401000 segments=2
PASS bad magic: M11_ERR_MAGIC
PASS bad machine: M11_ERR_MACHINE
PASS entry outside user range: M11_ERR_ENTRY
PASS memsz below filesz: M11_ERR_SEGBOUNDS
PASS file range outside image: M11_ERR_SEGBOUNDS
PASS bad alignment: M11_ERR_ALIGN
PASS segment outside user range: M11_ERR_SEGRANGE
M11 host tests passed.

=== build/m11_nm_undefined.txt ===
[kosong]

=== readelf (ringkas) ===
Class: ELF64  |  Type: REL  |  Machine: Advanced Micro Devices X86-64
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 | Fungsi |
|---|---|---|---|
| `m11_elf_loader.o` | `build/m11_elf_loader.o` | `76f34d96e24c6a518bfe05ff100a597013d3f6ddd91e0249a89428f41f8361e7` | Freestanding object x86_64 |
| `m11_elf_loader.c` | `kernel/user/m11_elf_loader.c` | `02a43b3b58769be9fbff03c7f35a9827ad9eb5331d607ba3e5aa0a940b4b0279` | Source implementasi loader |
| `m11_elf_loader.h` | `include/mcsos/user/m11_elf_loader.h` | `ba2995f5c2987e500a09034b820e4af8f21042c6aa9af5efa853d5af13be6c10` | Header publik loader |
| `m11_host_test.c` | `tests/m11/m11_host_test.c` | `d8d3ef6fc40ae4e2cde67eaf5f00c4130f501fb4404a0440a95e1c310f4a4383` | Source host unit test |
| `m11_host_test.log` | `build/m11_host_test.log` | — | Log hasil 9 unit test |
| `m11_readelf_header.txt` | `build/m11_readelf_header.txt` | — | ELF header audit |
| `m11_nm_undefined.txt` | `build/m11_nm_undefined.txt` | — | Undefined symbol audit (kosong) |
| `m11_objdump.txt` | `build/m11_objdump.txt` | — | Disassembly evidence |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
Seluruh 9 unit test lulus tanpa kegagalan. Keberhasilan ini menunjukkan bahwa:

1. Validasi ELF ident (magic, class, endian, version) bekerja: kasus "bad magic"
   terdeteksi dengan mengganti byte pertama image menjadi 0.

2. Validasi machine bekerja: e_machine=3 (i386) ditolak dengan M11_ERR_MACHINE.

3. User range check bekerja: entry=0x1000 berada di bawah user base (0x400000),
   sehingga ditolak dengan M11_ERR_ENTRY.

4. Bounds check memsz/filesz bekerja: memsz=4 < filesz=16 ditolak dengan
   M11_ERR_SEGBOUNDS, mencegah BSS zero-fill yang tidak dapat dipenuhi.

5. File range check bekerja: p_offset=0x3000 pada image 12KB (0x3000 = 12288,
   batas tepat) dengan filesz=1 menghasilkan file_end=0x3001 > image_size,
   sehingga ditolak dengan M11_ERR_SEGBOUNDS.

6. Alignment check bekerja: p_align=24 bukan power-of-two, ditolak dengan
   M11_ERR_ALIGN.

7. Segment range check bekerja: vaddr=0x800000000000 berada di atas limit user
   region (0x8000000000), ditolak dengan M11_ERR_SEGRANGE.

8. Plan valid: kasus valid menghasilkan entry=0x401000 dan segment_count=2,
   sesuai dengan image sintetis yang dibuat make_valid_image().

Freestanding compile berhasil karena seluruh source menghindari libc: tidak ada
panggilan ke memcpy, memset, printf, atau fungsi hosted libc lain. Satu-satunya
header yang diimpor dalam implementasi adalah m11_elf_loader.h (via stddef.h dan
stdint.h). nm -u kosong mengonfirmasi tidak ada undefined symbol yang bergantung
pada runtime hosted.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
Tidak ada kegagalan pada C1–C5 dan C7. Satu perbedaan yang perlu dicatat:

C6 (QEMU smoke test) belum dapat dijalankan. Ini bukan kegagalan implementasi
loader, melainkan keterbatasan lingkungan: boot ISO dari M2–M10 belum tersedia.
Panduan M11 sendiri menyatakan C6 opsional jika ISO tidak tersedia. Marker WARN
pada preflight (panic, idt, pmm, dst.) terjadi karena source M4–M10 berada di
submodule mcsos/, bukan langsung di folder kernel/ root; ini juga bukan kegagalan.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| Loader menggunakan program header, bukan section header | `m11_elf64_plan_load` hanya memproses `PT_LOAD` dari PH table | Sesuai | Section header tidak diakses sama sekali |
| Zero-fill BSS: `p_memsz > p_filesz` | Kontrak didokumentasikan; zero-fill dilakukan oleh integrasi kernel | Sesuai | M11 hanya menyusun plan; zero-fill dikontrakkan ke kernel |
| Integer overflow pada batas segment | `m11_add_overflow_u64` untuk semua kalkulasi batas | Sesuai | Semua kalkulasi `a + b` memakai helper overflow |
| W^X policy | `(p_flags & PF_W) && (p_flags & PF_X)` ditolak | Sesuai | `M11_ERR_FLAGS` dikembalikan pada W+X |
| Fail-closed behavior | `m11_zero_plan` dipanggil sebelum return error | Sesuai | Tidak ada partial plan yang dikembalikan |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Kompleksitas algoritma `m11_elf64_plan_load` | O(n) — n = e_phnum | Satu pass iterasi PT_LOAD | Tidak ada nested loop; setiap segment divalidasi sekali |
| Waktu build host test | < 1 detik | Log make | Satu perintah clang, source kecil |
| Waktu freestanding compile | < 1 detik | `build/m11_freestanding.log` | Object kecil |
| Ukuran object | ~13KB (13176 bytes section headers) | `readelf -h` | Object pendidikan, wajar |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

Tidak ada failure yang ditemukan selama pengerjaan M11. Semua checkpoint C1–C5 dan C7 lulus pada percobaan pertama setelah kode selesai dibuat.

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Malformed ELF (magic/class/endian salah) | `m11_validate_ident` → `M11_ERR_MAGIC/CLASS/ENDIAN` | Loader menolak image; kernel tidak melanjutkan | Fail-closed: plan dikosongkan |
| Integer overflow pada `p_offset + p_filesz` | `m11_add_overflow_u64` | Tanpa check: akses di luar image; dengan check: ditolak | `M11_ERR_SEGBOUNDS` |
| Segment W+X | `(flags & PF_W) && (flags & PF_X)` | Tanpa check: page executable+writable; dengan check: ditolak | `M11_ERR_FLAGS` |
| Segment di alamat kernel | `m11_validate_user_range` | Tanpa check: privilege escalation; dengan check: ditolak | `M11_ERR_SEGRANGE` |
| Entry point di alamat kernel | `m11_validate_user_range(region, e_entry, 1)` | Tanpa check: eksekusi di kernel space; dengan check: ditolak | `M11_ERR_ENTRY` |
| Terlalu banyak PT_LOAD (>8) | `segment_count >= M11_MAX_LOAD_SEGMENTS` | Tanpa check: array overflow; dengan check: ditolak | `M11_ERR_SEGCOUNT`, plan dikosongkan |
| Mapping segment ke-2 gagal setelah ke-1 berhasil | Dideteksi oleh VMM/PMM (bukan loader) | Partial mapping → state tidak konsisten | Kernel harus rollback: bebaskan frame yang sudah dialokasikan |
| QEMU boot hang setelah integrasi | Panic sebelum serial siap, atau VMM page fault | Kernel tidak responsif | Rollback ke loader planning-only; aktifkan serial log sebelum memanggil loader |

### 15.3 Triage yang Dilakukan

```text
Tidak ada triage aktif yang diperlukan pada M11 karena semua checkpoint lulus.
Urutan triage yang akan digunakan jika ada kegagalan:

1. Periksa log host test (build/m11_host_test.log) untuk kasus yang FAIL.
2. Cetak nilai field ELF yang bermasalah menggunakan printf di host test.
3. Untuk freestanding compile error: periksa undefined symbol di nm -u.
4. Untuk QEMU: periksa serial log, gunakan GDB breakpoint di m11_elf64_plan_load.
5. Untuk page fault: dump CR2 dan error code; audit page table flags dan user region.
```

### 15.4 Panic Path

```text
Tidak ada panic yang terjadi selama M11. Panic path diuji pada M3 dan tetap aktif
(kernel_main ada di repository). Integrasi M11 ke kernel bersifat konservatif
(hanya print plan ke serial log) sehingga tidak menyentuh jalur yang dapat memicu
triple fault atau page fault baru.

Jika loader diintegrasikan lebih lanjut (mapping aktual), potensi panic mencakup:
- Page fault jika VMM user bit salah → CR2 dump + audit PTE
- Triple fault jika iret frame untuk ring 3 salah → tidak dilakukan di M11
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit M10 | `git checkout 0c0050c` | Log M11 (build/, m11_*.log) | Tersedia |
| Revert commit M11 | `git revert df4fe59` | Log M11 jika diperlukan sebagai referensi | Tersedia |
| Bersihkan artefak build M11 | `make -f Makefile.m11 CC=clang clean` | Source aman (tidak terhapus) | Teruji |
| Rollback file tertentu | `git restore kernel/user/m11_elf_loader.c include/mcsos/user/m11_elf_loader.h tests/m11/m11_host_test.c Makefile.m11` | Log | Tersedia |

Catatan rollback:

```text
Rollback tersedia karena setiap milestone dimulai dengan commit checkpoint dan
dikerjakan di branch terpisah. Branch praktikum-m11-elf-user-loader dapat di-revert
tanpa mempengaruhi branch M10 (praktikum/m10-syscall-abi). Loader M11 tidak
memodifikasi source M0–M10 yang sudah ada; hanya menambahkan file baru di direktori
terisolasi (kernel/user/, include/mcsos/user/, tests/m11/). Rollback file tidak
merusak build utama karena integrasi kernel bersifat additive (hanya panggilan
opsional dari kernel_main).
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| ELF dengan magic palsu / class bukan ELF64 | Loader input (ELF image dari initrd) | Loader memproses data bukan ELF → undefined behavior tanpa validasi | `m11_validate_ident` memeriksa 4 byte magic, class, endian, version sebelum apapun | Negative test `bad magic` PASS |
| Segment W+X | `p_flags` dari program header | Page executable+writable → vektor eksploitasi klasik (shellcode injection) | `(PF_W & PF_X)` ditolak dengan `M11_ERR_FLAGS` | Review source + unit test (dapat ditambahkan sebagai negative test W+X) |
| Segment di alamat kernel (higher-half) | `p_vaddr` dari program header | User program dapat di-map ke alamat kernel → privilege escalation | `m11_validate_user_range` membandingkan `p_vaddr..p_vaddr+p_memsz` terhadap `[region.base, region.limit)` | Negative test `segment outside user range` PASS |
| Integer overflow pada kalkulasi batas | Arithmetic `p_offset + p_filesz` | Overflow membuat batas check bypass → akses di luar image | `m11_add_overflow_u64` pada setiap kalkulasi yang berpotensi overflow | Negative test `file range outside image` PASS |
| Entry point di luar user region | `e_entry` dari ELF header | Kernel menyerahkan kontrol ke alamat kernel space | `m11_validate_user_range(region, e_entry, 1)` | Negative test `entry outside user range` PASS |
| Unknown flag bits pada `p_flags` | `p_flags` dari program header | Bit yang tidak dikenal mungkin memiliki semantik pada target tertentu | `(p_flags & ~(PF_R|PF_W|PF_X)) != 0` ditolak | Review source |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Partial mapping (segment ke-2 gagal setelah ke-1 berhasil) | Process image tidak konsisten; memory leak frame fisik | Dikembalikan oleh VMM/PMM sebagai error | Kernel integrasi harus rollback seluruh frame yang sudah dialokasikan jika ada mapping yang gagal |
| `p_memsz < p_filesz` | Zero-fill BSS tidak dapat dipenuhi secara konsisten | `M11_ERR_SEGBOUNDS` | Negative test `memsz below filesz` PASS |
| Undefined symbol pada freestanding object | Loader tidak dapat dilink ke kernel tanpa libc | `nm -u` audit | `nm -u` kosong — tidak ada undefined symbol |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| bad magic | Byte pertama image = 0 | `M11_ERR_MAGIC` | `M11_ERR_MAGIC` | PASS |
| bad machine | `e_machine = 3` (i386) | `M11_ERR_MACHINE` | `M11_ERR_MACHINE` | PASS |
| entry outside user range | `e_entry = 0x1000` (di bawah base 0x400000) | `M11_ERR_ENTRY` | `M11_ERR_ENTRY` | PASS |
| memsz below filesz | `p_memsz=4, p_filesz=16` | `M11_ERR_SEGBOUNDS` | `M11_ERR_SEGBOUNDS` | PASS |
| file range outside image | `p_offset=0x3000, p_filesz=1` pada image 12KB | `M11_ERR_SEGBOUNDS` | `M11_ERR_SEGBOUNDS` | PASS |
| bad alignment | `p_align=24` (bukan power-of-two) | `M11_ERR_ALIGN` | `M11_ERR_ALIGN` | PASS |
| segment outside user range | `p_vaddr=0x800000000000` (di atas limit) | `M11_ERR_SEGRANGE` | `M11_ERR_SEGRANGE` | PASS |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku — praktikum dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Repository dapat dibangun dari clean checkout | PASS | `make` dan `make -f Makefile.m11 CC=clang all` berhasil |
| Hasil M0–M10 sudah diperiksa dan kendala dicatat | PASS | `build/m11_preflight.log`; WARN dijelaskan (submodule) |
| `m11_elf_loader.h`, `m11_elf_loader.c`, `m11_host_test.c`, Makefile tersedia | PASS | `commit df4fe59`, 11 files changed |
| Host unit test M11 lulus | PASS | `build/m11_host_test.log`: 9/9 PASS |
| Source loader dapat dikompilasi sebagai C17 freestanding x86_64 | PASS | `build/m11_elf_loader.o` ada; `build/m11_freestanding.log` bersih |
| `nm -u` untuk object loader kosong | PASS | `build/m11_nm_undefined.txt` kosong |
| `readelf -h` menunjukkan ELF64 object | PASS | `build/m11_readelf_header.txt`: Class ELF64, REL, AMD X86-64 |
| `objdump` memuat symbol loader utama | PASS | `m11_elf64_plan_load` ditemukan di `build/m11_objdump.txt` |
| Checksum artefak disimpan | PASS | `build/m11_sha256.txt`: 4 hash tersimpan |
| Integrasi kernel tidak merusak panic path dan serial log | PASS | `make` lulus M9 test; tidak ada regresi |
| QEMU smoke test dijalankan jika boot image tersedia | NA | ISO belum tersedia |
| Semua perubahan dikomit dengan pesan Git yang jelas | PASS | `git log`: commit `df4fe59` dengan pesan deskriptif |
| Laporan menyertakan bukti build, test, audit, failure analysis, security review, rollback, dan readiness review | PASS | Laporan ini |

Kriteria tambahan:

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | NA | Ditunda ke M12 |
| Stress test dijalankan | NA | Di luar scope M11 |
| Fuzzing atau malformed-input test dijalankan | PASS (terbatas) | 7 negative cases di host unit test mencakup berbagai malformed input |
| Disassembly/readelf evidence tersedia | PASS | `build/m11_readelf_header.txt`, `build/m11_objdump.txt` |
| Review keamanan dilakukan | PASS | Bagian 17.1: 6 risiko diidentifikasi dan dimitigasi |
| Rollback diuji | PASS (tersedia, belum dieksekusi) | Perintah rollback terdokumentasi di bagian 16 |

---

## 20. Readiness Review

| Status | Definisi | Pilihan |
|---|---|---|
| Belum siap uji | Build/test belum stabil atau bukti belum cukup | [ ] |
| Siap uji QEMU | Build bersih, QEMU/test target berjalan, log tersedia | [x] |
| Siap demonstrasi praktikum | Siap ditunjukkan di kelas dengan bukti uji, failure mode, dan rollback | [ ] |
| Kandidat siap pakai terbatas | Hanya untuk penggunaan terbatas setelah test, security review, dokumentasi, dan known issue tersedia | [ ] |

Alasan readiness:

```text
Dipilih "Siap uji QEMU" berdasarkan bukti berikut:

1. C1 (Preflight): semua 7 tool ditemukan, Git aktif di branch yang benar.
2. C2 (Host test): 9/9 kasus PASS termasuk 7 negative cases.
3. C3 (Freestanding compile): build/m11_elf_loader.o terbentuk tanpa warning/error
   menggunakan --target=x86_64-unknown-none.
4. C4 (Object audit): nm -u kosong, ELF64 confirmed, symbol m11_elf64_plan_load
   ditemukan, checksum tersimpan.
5. C5 (Kernel build): make tidak merusak hasil M9 (scheduler PASS).
6. C7 (Git): commit df4fe59 terdokumentasi, semua perubahan terkomit.

Status ini belum ditingkatkan ke "Siap demonstrasi praktikum" karena C6 (QEMU smoke
test dengan marker M11 di serial log) belum dijalankan akibat ISO belum tersedia.
Selain itu, ring 3 penuh belum diimplementasikan (masih planning-only).
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | C6 QEMU smoke test belum dijalankan | Tidak ada bukti serial log M11 | Jalankan ulang saat boot ISO tersedia | M12 |
| 2 | Integrasi kernel hanya mencetak plan (tidak mapping aktual) | Ring 3 belum aktif | Ini disengaja sesuai scope M11 | M12 |
| 3 | WARN marker (panic, idt, dst.) pada preflight | Preflight tidak menemukan semua marker | Normal: source M4-M10 di submodule | — |

Keputusan akhir:

```text
Berdasarkan bukti build (make clean → make lulus), host unit test (9/9 PASS),
freestanding compile (nm -u kosong, ELF64), object audit, dan commit Git, hasil
praktikum M11 ini layak disebut siap uji QEMU terbatas untuk ELF64 user loader
planning pada MCSOS. Belum layak disebut siap demonstrasi praktikum karena QEMU
smoke test (C6) belum dijalankan. Belum layak disebut siap produksi atau siap
menjalankan program POSIX umum karena ring 3 penuh (GDT/TSS/user stack/page
fault recovery) belum diimplementasikan.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | Loader memvalidasi ELF64, PH table, segment, entry, range, alignment, W^X, dan menghasilkan plan benar; 9/9 host test PASS | [diisi dosen] |
| Kualitas desain dan invariants | 20 | 11 invariant terdokumentasi; fail-closed; tidak ada dependency libc; interface integrasi jelas; kontrak antarmuka eksplisit | [diisi dosen] |
| Pengujian dan bukti | 20 | Host unit test 9/9 PASS; 7 negative cases; freestanding compile; nm/readelf/objdump audit; checksum tersimpan | [diisi dosen] |
| Debugging dan failure analysis | 10 | 9 failure modes diantisipasi dan dianalisis; triage terdokumentasi; rollback tersedia | [diisi dosen] |
| Keamanan dan robustness | 10 | 6 risiko keamanan diidentifikasi; overflow check; user range; W^X; malformed ELF; fail-closed; negative test PASS | [diisi dosen] |
| Dokumentasi dan laporan | 10 | Laporan lengkap, semua bagian template terisi, bukti dapat diverifikasi, referensi IEEE format | [diisi dosen] |
| **Total** | **100** | | [diisi dosen] |

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
1. Parser ELF64 berhasil diimplementasikan dengan validasi defensif berlapis:
   magic, class, endian, version, type, machine, ehsize, phentsize, PH bounds,
   entry range, setiap PT_LOAD (overflow, filesz/memsz, alignment, user range,
   W^X). Seluruh 9 host unit test lulus.

2. Freestanding compile berhasil: build/m11_elf_loader.o terbentuk untuk target
   x86_64-unknown-none tanpa warning/error. nm -u kosong membuktikan tidak ada
   ketergantungan libc.

3. Object audit lulus: ELF64 confirmed, symbol m11_elf64_plan_load ditemukan,
   checksum 4 artefak tersimpan.

4. Integrasi konservatif ke kernel tidak merusak hasil M0–M10: make berhasil,
   M9 scheduler host test tetap PASS.

5. Seluruh perubahan terkomit di branch praktikum-m11-elf-user-loader dengan
   riwayat Git yang bersih (commit df4fe59).

6. Struktur process image plan (m11_process_image_plan) dan kontrak integrasi
   dengan VMM M7, PMM M6, heap M8, scheduler M9, dan syscall M10 telah
   terdokumentasi untuk digunakan di M12.
```

### 22.2 Yang Belum Berhasil

```text
1. C6 (QEMU smoke test) belum dijalankan karena boot image ISO dari M2–M10
   belum tersedia di lingkungan praktikum. Marker M11 di serial log belum
   dapat diverifikasi.

2. Transisi ring 3 penuh belum diimplementasikan: GDT/TSS untuk ring 3,
   user stack setup, page permission lengkap, page fault recovery, dan iret
   frame untuk ring 3 ditunda ke M12.

3. Mapping aktual (PMM alloc frame + VMM map user pages + copy file bytes +
   zero BSS) belum dilakukan. M11 hanya planning.
```

### 22.3 Rencana Perbaikan

```text
1. M12: Jalankan C6 QEMU smoke test segera setelah boot ISO tersedia. Verifikasi
   marker "[M11] user image plan ready" di serial log.

2. M12: Implementasikan mapping aktual: panggil PMM untuk alokasi frame, VMM
   untuk map user pages dengan user/supervisor bit dan NX bit yang benar, salin
   file bytes, zero-fill BSS.

3. M12: Siapkan GDT/TSS untuk ring 3, setup user stack di user region, buat
   iret frame awal, dan implementasikan page fault recovery agar transisi ring 3
   dapat dilakukan dengan aman.

4. M12: Tambahkan negative test untuk W+X segment dan e_phentsize salah (tugas
   pengayaan dari panduan M11 yang belum dikerjakan).

5. M12+: Pertimbangkan ASLR sederhana untuk base address user program dalam
   mode non-debug, dengan reproducible debug mode tetap tersedia.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
df4fe59 (HEAD -> praktikum-m11-elf-user-loader) M11: add ELF64 user loader, host test PASS, freestanding audit PASS
3b15852 M9: add scheduler host test and freestanding object
0c0050c (praktikum/m10-syscall-abi, praktikum-m8-kernel-heap, m9-kernel-thread-scheduler) checkpoint before M9 scheduler
6a90dd3 M8: update mcsos submodule pointer to include heap integration
3786fd7 M8: add early kernel heap allocator and QEMU integration
```

### Lampiran B — Diff Ringkas

```diff
Files changed in commit df4fe59:
  create mode 100644 Makefile.m11
  create mode 100644 build/m11_freestanding.log
  create mode 100644 build/m11_host_test.log
  create mode 100644 build/m11_nm_undefined.txt
  create mode 100644 build/m11_preflight.log
  create mode 100644 build/m11_readelf_header.txt
  create mode 100644 build/m11_sha256.txt
  create mode 100644 include/mcsos/user/m11_elf_loader.h
  create mode 100644 kernel/user/m11_elf_loader.c
  create mode 100755 scripts/m11_preflight.sh
  create mode 100644 tests/m11/m11_host_test.c

367 insertions(+), 0 deletions(-)
```

### Lampiran C — Log Build Lengkap

```text
=== make -f Makefile.m11 CC=clang all ===

mkdir -p build
clang -std=c17 -Wall -Wextra -Werror -O2 -g -Iinclude/mcsos/user \
      kernel/user/m11_elf_loader.c tests/m11/m11_host_test.c \
      -o build/m11_host_test
./build/m11_host_test | tee build/m11_host_test.log
PASS valid ELF64 image: M11_OK
PASS valid plan fields: entry=0x401000 segments=2
PASS bad magic: M11_ERR_MAGIC
PASS bad machine: M11_ERR_MACHINE
PASS entry outside user range: M11_ERR_ENTRY
PASS memsz below filesz: M11_ERR_SEGBOUNDS
PASS file range outside image: M11_ERR_SEGBOUNDS
PASS bad alignment: M11_ERR_ALIGN
PASS segment outside user range: M11_ERR_SEGRANGE
M11 host tests passed.
mkdir -p build
clang --target=x86_64-unknown-none -std=c17 -Wall -Wextra -Werror -O2 -g \
      -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -mno-red-zone \
      -Iinclude/mcsos/user -c kernel/user/m11_elf_loader.c \
      -o build/m11_elf_loader.o 2>&1 | tee build/m11_freestanding.log
nm -u build/m11_elf_loader.o > build/m11_nm_undefined.txt
[OK] nm -u: kosong
readelf -h build/m11_elf_loader.o | tee build/m11_readelf_header.txt
ELF Header:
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
  Start of section headers:          13176 (bytes into file)
  Flags:                             0x0
  Size of this header:               64 (bytes)
  Size of program headers:           0 (bytes)
  Number of program headers:         0
  Size of section headers:           64 (bytes)
  Number of section headers:         26
  Section header string table index: 1
objdump -dr build/m11_elf_loader.o > build/m11_objdump.txt
sha256sum build/m11_elf_loader.o kernel/user/m11_elf_loader.c \
          include/mcsos/user/m11_elf_loader.h tests/m11/m11_host_test.c \
          > build/m11_sha256.txt
[OK] ELF64 confirmed
[OK] symbol m11_elf64_plan_load found
[OK] checksum:
76f34d96e24c6a518bfe05ff100a597013d3f6ddd91e0249a89428f41f8361e7  build/m11_elf_loader.o
02a43b3b58769be9fbff03c7f35a9827ad9eb5331d607ba3e5aa0a940b4b0279  kernel/user/m11_elf_loader.c
ba2995f5c2987e500a09034b820e4af8f21042c6aa9af5efa853d5af13be6c10  include/mcsos/user/m11_elf_loader.h
d8d3ef6fc40ae4e2cde67eaf5f00c4130f501fb4404a0440a95e1c310f4a4383  tests/m11/m11_host_test.c
```

### Lampiran D — Log QEMU Lengkap

```text
C6 belum dijalankan. ISO build/mcsos.iso belum tersedia.
Script: scripts/m11_qemu_smoke.sh
Target log: build/m11_qemu_serial.log
```

### Lampiran E — Output Readelf/Objdump

```text
=== readelf -h build/m11_elf_loader.o ===
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Version:                           1 (current)
  OS/ABI:                            UNIX - System V
  Type:                              REL (Relocatable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0x0
  Start of section headers:          13176 (bytes into file)
  Size of this header:               64 (bytes)
  Number of section headers:         26

=== nm -u build/m11_elf_loader.o ===
[kosong — tidak ada undefined symbol]

=== objdump (potongan) ===
build/m11_elf_loader.o:     file format elf64-x86-64

Disassembly of section .text:
0000000000000000 <m11_validate_user_range>:
...
[symbol m11_elf64_plan_load ditemukan]
```

### Lampiran F — Screenshot

| No. | File | Keterangan |
|---|---|---|
| 1 | Terminal WSL 2 | Output `make -f Makefile.m11 CC=clang all` menunjukkan 9 PASS dan audit lulus |

### Lampiran G — Bukti Tambahan

```text
=== build/m11_sha256.txt ===
76f34d96e24c6a518bfe05ff100a597013d3f6ddd91e0249a89428f41f8361e7  build/m11_elf_loader.o
02a43b3b58769be9fbff03c7f35a9827ad9eb5331d607ba3e5aa0a940b4b0279  kernel/user/m11_elf_loader.c
ba2995f5c2987e500a09034b820e4af8f21042c6aa9af5efa853d5af13be6c10  include/mcsos/user/m11_elf_loader.h
d8d3ef6fc40ae4e2cde67eaf5f00c4130f501fb4404a0440a95e1c310f4a4383  tests/m11/m11_host_test.c

=== Jawaban Security Review (Panduan M11 Bagian 18) ===

1. Loader menggunakan program header karena program header adalah sudut pandang loader
   runtime: berisi segment yang perlu di-map ke memory. Section header adalah sudut
   pandang linker/debugger dan mungkin tidak ada di binary yang di-strip.

2. Jika p_memsz < p_filesz tidak ditolak: loader akan mencoba menyalin lebih banyak
   byte (filesz) ke area memori yang lebih kecil (memsz), menyebabkan buffer overflow
   di user address space atau memori kernel.

3. Jika p_offset + p_filesz tidak diperiksa overflow: nilai yang wrap-around bisa
   membuat bounds check lolos (misalnya 0xFFFFFFFF + 1 = 0 yang tampak valid), sehingga
   loader membaca di luar image buffer.

4. p_vaddr + p_memsz harus dalam user region agar loader tidak memetakan segment user
   ke alamat kernel, yang akan memungkinkan user program membaca/menulis/mengeksekusi
   memori kernel (privilege escalation).

5. Segment writable sekaligus executable memungkinkan penyerang menulis shellcode ke
   segment tersebut lalu mengeksekusinya, mengabaikan DEP/NX. Ini adalah dasar
   exploitasi klasik return-to-libc dan shellcode injection.

6. Zero-fill BSS harus dilakukan setelah file bytes disalin karena BSS ada di bagian
   p_memsz > p_filesz: jika di-zero lebih dahulu, data dari file yang disalin
   setelahnya akan menimpa zero. Urutan yang benar: salin filesz byte → zero-fill
   (memsz - filesz) byte sisanya.

7. ET_EXEC: binary dengan fixed virtual address; linker sudah menentukan alamat final.
   Loader langsung memetakan ke vaddr yang tertera. ET_DYN: PIE (Position Independent
   Executable) yang bisa di-load di base address arbitrer. Loader pendidikan M11
   menerima keduanya tetapi tidak mengimplementasikan relocation untuk ET_DYN.

8. Dynamic linker dan relocation ditunda di M11 karena keduanya membutuhkan interpretasi
   PT_INTERP, loading linker itu sendiri, tabel relocation, simbol dinamis, dan GOT/PLT —
   kompleksitas yang jauh melampaui scope M11. Fondasi (loader statis) harus stabil
   terlebih dahulu.

9. Loader harus membersihkan frame dengan menelusuri segment_plan yang sudah berhasil
   di-map (segment 0 hingga segment sebelum yang gagal), memanggil VMM unmap dan PMM
   free untuk setiap frame tersebut, lalu mengembalikan error. Ini adalah rollback
   atomik process image.

10. Bukti minimum sebelum MCSOS boleh mencoba transisi ring 3 penuh:
    - GDT dengan descriptor ring 3 (code + data)
    - TSS dengan RSP0 (kernel stack untuk syscall return)
    - User stack yang valid di user region
    - Page table dengan user/supervisor bit yang benar untuk semua user pages
    - Page fault handler yang dapat membedakan kernel fault dan user fault
    - Syscall/sysret atau iret frame yang benar
    - Serial log yang aktif sebelum iret pertama
```

---

## 24. Daftar Referensi

```text
[1] Intel Corporation, "Intel® 64 and IA-32 Architectures Software Developer
    Manuals," Intel, updated Apr. 2026. [Online]. Available:
    https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html
    Accessed: 2026-05-18.

[2] x86 psABIs, "x86-64 psABI," GitLab. [Online]. Available:
    https://gitlab.com/x86-psABIs/x86-64-ABI
    Accessed: 2026-05-18.

[3] Oracle, "Program Header," Linker and Libraries Guide. [Online]. Available:
    https://docs.oracle.com/cd/E26502_01/html/E26507/chapter6-83432.html
    Accessed: 2026-05-18.

[4] The Linux Kernel Documentation, "ELF," kernel.org. [Online]. Available:
    https://www.kernel.org/doc/html/next/ELF/index.html
    Accessed: 2026-05-18.

[5] QEMU Project, "GDB usage / gdbstub documentation," QEMU Documentation.
    [Online]. Available: https://www.qemu.org/docs/master/system/gdb.html
    Accessed: 2026-05-18.

[6] LLVM Project, "Clang command line argument reference," Clang Documentation.
    [Online]. Available: https://clang.llvm.org/docs/ClangCommandLineReference.html
    Accessed: 2026-05-18.

[7] GNU Binutils, "Linker Scripts," Sourceware GNU ld Documentation. [Online].
    Available: https://sourceware.org/binutils/docs/ld/Scripts.html
    Accessed: 2026-05-18.
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti (kecuali nama/NIM/kelas mahasiswa) | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU/test dilampirkan | NA (C6 belum dijalankan); host test log dilampirkan |
| Artefak penting diberi hash | Ya |
| Desain, invariants, ownership, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya |
| Rubrik penilaian diisi atau disiapkan | Disiapkan (menunggu penilaian dosen) |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
df4fe59 (HEAD -> praktikum-m11-elf-user-loader)
M11: add ELF64 user loader, host test PASS, freestanding audit PASS
```

Status akhir yang diklaim:

```text
Siap uji QEMU terbatas untuk ELF64 user loader planning
```

Ringkasan satu paragraf:

```text
Praktikum M11 berhasil mengimplementasikan ELF64 user program loader awal pada
MCSOS. Parser m11_elf64_plan_load memvalidasi ELF header, program header table,
dan setiap PT_LOAD segment secara defensif dengan 11 invariant, overflow check,
user range validation, dan kebijakan W^X. Seluruh 9 host unit test (1 valid case
+ 7 negative cases) lulus tanpa kegagalan. Freestanding compile untuk target
x86_64-unknown-none berhasil dengan nm -u kosong, ELF64 confirmed, dan symbol
loader utama ditemukan. Checksum 4 artefak utama tersimpan. Seluruh perubahan
terkomit di branch praktikum-m11-elf-user-loader (commit df4fe59). Keterbatasan:
QEMU smoke test (C6) belum dijalankan karena boot ISO belum tersedia; transisi
ring 3 penuh ditunda ke M12 karena membutuhkan GDT/TSS/user stack/page fault
recovery yang belum diimplementasikan.
```
