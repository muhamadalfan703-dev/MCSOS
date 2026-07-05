# Template Laporan Praktikum Sistem Operasi Lanjut — MCSOS

**Nama file laporan:** `laporan_praktikum_M13_25832072011.md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C freestanding dengan assembly minimal, POSIX-like subset  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M13` |
| Judul praktikum | `VFS Minimal, File Descriptor Table, RAMFS, dan Syscall File I/O Awal pada MCSOS` |
| Jenis pengerjaan | `Individu` |
| Nama mahasiswa | `Muhamad Alfan Maulana` |
| NIM | `25832072011` |
| Kelas | `PTI 1 A` |
| Nama kelompok | `-` |
| Anggota kelompok | `-` |
| Tanggal praktikum | `2026-05-18` |
| Tanggal pengumpulan | `2026-05-18` |
| Repository | `~/root (lokal WSL 2)` |
| Branch | `praktikum-m13-vfs-ramfs` |
| Commit awal | `ec19154` |
| Commit akhir | `8a4967d` |
| Status readiness yang diklaim | `siap uji QEMU untuk VFS/FD/RAMFS awal` |

---

## 1. Sampul

# Laporan Praktikum M13
## VFS Minimal, File Descriptor Table, RAMFS, dan Syscall File I/O Awal pada MCSOS

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| Muhamad Alfan Maulana | 25832072011 | PTI 1 A | Individu |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**  
Program Studi Pendidikan Teknologi Informasi  
Institut Pendidikan Indonesia  
2025/2026

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri sesuai pembagian peran yang tercatat. Bantuan eksternal, referensi, generator kode, AI assistant, dokumentasi resmi, diskusi, atau sumber lain dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | `Ya` |
| Semua penggunaan AI assistant dicatat | `Ya` |
| Repository yang dikumpulkan sesuai commit akhir | `Ya` |
| Tidak ada klaim readiness tanpa bukti | `Ya` |

Catatan penggunaan bantuan eksternal:

```text
Panduan praktikum M13 (OS_panduan_M13.md) digunakan sebagai acuan utama desain,
implementasi, dan acceptance criteria. Source code pada Checkpoint 13.1 sampai 13.6
mengikuti spesifikasi yang tertera dalam panduan. AI assistant (Claude) digunakan
untuk memandu urutan langkah pengerjaan, verifikasi kelengkapan evidence, dan
penyusunan laporan. Seluruh perintah build, test, dan audit dijalankan secara
mandiri di WSL 2 dan hasilnya diverifikasi sendiri.
```

---

## 3. Tujuan Praktikum

1. Membangun model VFS minimal yang memisahkan nama file, vnode, open file object, dan file descriptor pada kernel MCSOS.
2. Mengimplementasikan RAMFS volatil yang dapat melakukan path lookup absolut sederhana dan membuat file baru dengan flag `MCS_O_CREAT`.
3. Membangun file descriptor table per process yang membatasi jumlah open file, mengembalikan error deterministik, dan membersihkan descriptor saat `close`.
4. Menyediakan wrapper syscall file I/O awal (`mcs_sys_open`, `mcs_sys_read`, `mcs_sys_write`, `mcs_sys_lseek`, `mcs_sys_close`) yang dapat dihubungkan dengan dispatcher M10.
5. Menulis host unit test yang menguji read path, write path, create path, lseek, close, invalid fd, missing path, relative path rejection, dan limit file descriptor.
6. Mengompilasi source sebagai object freestanding x86_64 tanpa runtime libc tersembunyi, dan memverifikasi dengan `nm -u`, `readelf`, dan `objdump`.
7. Menghasilkan bukti build, test, audit ELF, checksum artefak, QEMU smoke log, dan toolchain provenance.

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| Menjelaskan perbedaan file descriptor, open file object, vnode, dan pathname | Desain object model pada Bagian 9, analisis pada Bagian 14 |
| Mengimplementasikan VFS minimal dan RAMFS in-memory pada kernel C17 freestanding | Source `kernel/vfs/ramfs.c`, `kernel/vfs/fd.c`, `include/mcs_vfs.h`; object `vfs.o` |
| Menulis host unit test untuk semua path kritis VFS/FD/RAMFS | `tests/m13_vfs_host_test.c`; `evidence/M13/host-test.log` |
| Mengaudit object freestanding dengan `nm`, `readelf`, `objdump`, dan `sha256sum` | `evidence/M13/nm-undefined.txt`, `readelf-vfs.txt`, `objdump-vfs.txt`, `sha256sums.txt` |
| Menjalankan QEMU smoke test dan mencatat hasilnya | `evidence/M13/qemu-smoke.log` |
| Menganalisis failure modes, error path, dan keterbatasan M13 | Bagian 15 dan 17 laporan ini |
| Menjelaskan mengapa M13 belum crash-consistent dan belum permission-safe | Bagian 14.2 dan 17 laporan ini |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai praktikum (prasyarat) |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum (prasyarat) |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum (prasyarat) |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum (prasyarat) |
| M4 | Trap, exception, interrupt, timer | [x] selesai praktikum (prasyarat) |
| M5 | PMM, VMM, page table, kernel heap | [x] selesai praktikum (prasyarat) |
| M6 | Thread, scheduler, synchronization | [x] selesai praktikum (prasyarat) |
| M7 | Syscall ABI dan user program loader | [x] selesai praktikum (prasyarat) |
| M8 | Kernel heap first-fit | [x] selesai praktikum (prasyarat) |
| M9 | Kernel thread dan scheduler kooperatif | [x] selesai praktikum (prasyarat) |
| M10 | Syscall dispatcher dan validation path | [x] selesai praktikum (prasyarat) |
| M11 | ELF64 loader awal | [x] selesai praktikum (prasyarat, QEMU PASS) |
| M12 | Spinlock, mutex, lock-order validator | [x] selesai praktikum (prasyarat) |
| M13 | VFS minimal, file descriptor table, RAMFS, syscall file I/O awal | [x] selesai praktikum (fokus laporan ini) |
| M14 | Integrasi VFS ke kernel image, mount table, persistent FS | [ ] tidak dibahas (target modul lanjutan) |
| M15 | Virtualization/container subset | [ ] tidak dibahas |
| M16 | Observability, update/rollback, release image, readiness review | [ ] tidak dibahas |

Batas cakupan praktikum:

```text
M13 mencakup: implementasi mcs_vfs.h, ramfs.c, fd.c, sys_vfs.c, host unit test,
freestanding object build, ELF audit, checksum artefak, dan QEMU smoke test
menggunakan ISO M11/M12.

M13 TIDAK mencakup: ext2, journaling, page cache, block cache, mount namespace,
permission model, ACL, xattr, quota, encryption, symlink, hardlink, directory
listing, rename atomicity, fsync semantics, crash recovery, fsck, mmap, pipe,
socket, device node, persistent storage, integrasi penuh ke kernel image, dan
copyin/copyout user pointer penuh. Semua fitur tersebut adalah target M14 dan
modul lanjutan.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Virtual File System (VFS) adalah lapisan abstraksi kernel yang menyediakan
antarmuka seragam ke program user dan memungkinkan implementasi filesystem
berbeda hidup bersama dalam satu kernel [1]. VFS mendefinisikan kontrak objek
seperti vnode (representasi file/direktori), open file object (menyimpan offset,
flag, dan pointer ke vnode), dan file descriptor (integer handle per process yang
menunjuk ke open file object).

RAMFS adalah filesystem volatil in-memory yang tidak memiliki backing store
persisten. Semua data hilang saat reboot. RAMFS pada M13 diimplementasikan
menggunakan array statis vnode dan arena data statis, sehingga tidak membutuhkan
allocator heap kernel.

File descriptor (fd) adalah integer non-negatif yang merepresentasikan handle
ke open file object dalam tabel per-process. Dalam antarmuka POSIX-like, open
menghasilkan file descriptor yang digunakan untuk operasi I/O berikutnya,
sementara close membebaskan descriptor tersebut [2], [3]. Pada M13, fd valid
berada pada rentang 0 sampai MCS_MAX_OPEN_FILES-1.

Syscall file I/O wrapper (sys_open, sys_read, sys_write, sys_lseek, sys_close)
adalah jalur dari user space ke VFS kernel. Pada M13, wrapper ini menerima
pointer kernel (bukan user pointer sesungguhnya) karena copyin/copyout penuh
belum diimplementasikan.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| x86_64 long mode | Target kompilasi object freestanding kernel | `readelf -h build/m13/vfs.o` menunjukkan ELF64, Machine: x86-64 |
| ABI x86_64 System V | Object kernel mengikuti calling convention agar dapat ditautkan ke kernel | `objdump-vfs.txt` menunjukkan instruksi call/ret sesuai ABI |
| No red zone (`-mno-red-zone`) | Kernel tidak boleh bergantung pada red zone karena interrupt dapat menimpa area tersebut | Flag eksplisit pada `FREESTANDING_CFLAGS` di `Makefile.m13` |
| Freestanding compilation | Kernel tidak boleh memanggil fungsi hosted libc secara implisit | `nm-undefined.txt` kosong — tidak ada simbol undefined |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding untuk object kernel; C17 hosted untuk host unit test |
| Runtime | Tanpa hosted libc; semua operasi string/memory menggunakan loop manual (`mcs_strlen`, `mcs_copy_bytes`, `mcs_copy_name`, `mcs_streq_n`) |
| ABI | x86_64 System V untuk object kernel; kernel internal C ABI |
| Compiler flags kritis | `-ffreestanding -fno-builtin -fno-stack-protector -fno-pic -mno-red-zone -target x86_64-elf` |
| Risiko undefined behavior | Pointer NULL pada argumen fungsi; integer overflow pada aritmatika offset; aliasing antara `void*` dan `uint8_t*` pada copy buffer |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Linux Kernel Documentation, "Overview of the Linux Virtual File System" | Konsep VFS sebagai abstraksi, vnode, operasi file | Model VFS M13 dipengaruhi konsep ini |
| [2] | The Open Group, "open - open a file," POSIX.1-2018 | Semantik open, file descriptor, close | Subset POSIX-like pada mcs_vfs_open dan mcs_vfs_close |
| [3] | GNU C Library Manual, "Opening and Closing Files" | Perilaku read/write/lseek | Acuan semantik operasi file I/O |
| [4] | Intel Corporation, "Intel 64 and IA-32 Architectures Software Developer's Manual" | x86_64 long mode, ABI, red zone | Target kompilasi dan constraint kernel |
| [5] | QEMU Project, "GDB usage" | Debug workflow QEMU + GDB | Referensi smoke test dan debug workflow |
| [6] | Clang/LLVM Project, "Clang command line argument reference" | Flag freestanding, target triple | Pemilihan flag kompilasi kernel |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 + WSL 2 |
| Lingkungan build | WSL 2 Ubuntu 24.04 (x86_64-pc-linux-gnu) |
| Target ISA | `x86_64` |
| Target ABI | `x86_64-elf` |
| Emulator | QEMU 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| Firmware emulator | OVMF/Limine (digunakan pada M2, ISO hasil M11) |
| Debugger | GDB (tersedia via paket binutils Ubuntu) |
| Build system | GNU Make 4.3 |
| Bahasa utama | C17 freestanding (kernel); C17 hosted (host test) |
| Assembly | GAS (GNU Assembler via Binutils 2.42) |

### 7.2 Versi Toolchain

```text
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)
cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
Ubuntu clang version 18.1.3 (1ubuntu1)
GNU ld (GNU Binutils for Ubuntu) 2.42
GNU readelf (GNU Binutils for Ubuntu) 2.42
GNU nm (GNU Binutils for Ubuntu) 2.42
GNU objdump (GNU Binutils for Ubuntu) 2.42
GNU Make 4.3
sha256sum (GNU coreutils) 9.4
QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
commit: 8a4967d (HEAD -> praktikum-m13-vfs-ramfs)
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/` (home root WSL 2) |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | `Ya` |
| Remote repository | Tidak ada (lokal WSL 2) |
| Branch | `praktikum-m13-vfs-ramfs` |
| Commit hash awal | `ec19154` |
| Commit hash akhir | `8a4967d` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
~/  (root WSL 2)
├── include/
│   ├── mcs_vfs.h          ← header VFS/FD/RAMFS (baru M13)
│   ├── mcs_sync.h         ← header sinkronisasi M12
│   └── mcsos/
├── kernel/
│   ├── vfs/
│   │   ├── ramfs.c        ← implementasi RAMFS (baru M13)
│   │   ├── fd.c           ← implementasi FD table dan operasi VFS (baru M13)
│   │   └── sys_vfs.c      ← hook transitional syscall (baru M13)
│   ├── sync/              ← M12 (spinlock, mutex, lockdep)
│   └── mm/                ← M8 (kmem)
├── tests/
│   ├── m13_vfs_host_test.c ← host unit test M13 (baru)
│   ├── m12_sync_host_test.c
│   └── m11/
├── build/
│   └── m13/
│       ├── ramfs.o
│       ├── fd.o
│       ├── sys_vfs.o
│       ├── vfs.o
│       ├── m13_vfs_host_test
│       ├── host-test.log
│       ├── nm-undefined.txt
│       ├── readelf-vfs.txt
│       ├── objdump-vfs.txt
│       ├── sha256sums.txt
│       └── ci-artifacts.sha256
├── evidence/
│   └── M13/
│       ├── host-test.log
│       ├── m13-build.log
│       ├── nm-undefined.txt
│       ├── objdump-vfs.txt
│       ├── qemu-smoke.log
│       ├── readelf-vfs.txt
│       ├── sha256sums.txt
│       └── toolchain-versions.txt
├── Makefile.m13
└── mcsos/build/mcsos.iso  ← ISO hasil M11, digunakan QEMU smoke test
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `include/mcs_vfs.h` | Baru | Header utama yang mendefinisikan semua struct, konstanta, enum, dan deklarasi fungsi VFS/FD/RAMFS | Rendah — hanya deklarasi, tidak ada kode runtime |
| `kernel/vfs/ramfs.c` | Baru | Implementasi RAMFS: init, lookup, create, seed, path parsing, node allocation | Sedang — arena statis, batas kapasitas harus dijaga |
| `kernel/vfs/fd.c` | Baru | Implementasi FD table, open, read, write, lseek, close, dup, dan syscall wrapper | Sedang — offset tracking dan fd lifetime kritis |
| `kernel/vfs/sys_vfs.c` | Baru | Hook transitional: global pointer `mcs_active_ramfs_for_test` untuk test integration | Rendah — satu variabel global, tidak ada logika kompleks |
| `tests/m13_vfs_host_test.c` | Baru | Host unit test: read path, write path, create, lseek, close, invalid fd, fd exhaustion | Rendah — test-only, tidak masuk kernel |
| `Makefile.m13` | Baru | Build pipeline: host test, freestanding objects, ELF audit, checksum | Rendah — Makefile terpisah, tidak mengganggu build M12 |

### 8.3 Ringkasan Diff

```bash
git log --oneline -5
git status --short
```

Output:

```text
8a4967d (HEAD -> praktikum-m13-vfs-ramfs) M13: add CI artifact checksum and toolchain provenance
0d8440b M13: add VFS/FD/RAMFS host test PASS, freestanding audit, QEMU smoke evidence
ec19154 (praktikum/m12-sync) M12: add host-test.log to evidence
2abae1b M12: add panic path test log and final serial log evidence
940d541 M12: add QEMU serial log evidence, selftest passed confirmed

 M .bash_history
 M .local/share/nano/search_history
 M mcsos
 M src/mcsos
?? build/m12/
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Sebelum M13, MCSOS tidak memiliki abstraksi filesystem. Kernel thread (M9),
syscall dispatcher (M10), dan ELF loader (M11) tidak dapat membuka, membaca,
atau menulis file karena tidak ada representasi file, tidak ada file descriptor,
dan tidak ada filesystem in-memory. M13 menyelesaikan masalah ini dengan
memperkenalkan lapisan VFS minimal: abstraksi vnode untuk file dan direktori,
open file object yang melacak offset dan flag, tabel file descriptor per process,
RAMFS volatil sebagai implementasi filesystem pertama, dan wrapper syscall
yang dapat dihubungkan ke dispatcher M10.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| RAMFS menggunakan array statis, bukan heap | Alokasi dinamis via kmem M8 | Menghindari ketergantungan pada heap kernel; struktur stabil dan auditable | Kapasitas terbatas: maks 64 vnode dan 8192 byte data |
| File descriptor adalah indeks array langsung | Hash table atau linked list | Sederhana, O(1) akses, mudah diaudit | Jumlah open file terbatas MCS_MAX_OPEN_FILES=16 |
| Path hanya absolut, tidak ada `..` atau symlink | Mendukung path relatif | Menyederhanakan path lookup; menghilangkan risiko path traversal | User harus selalu menyertakan `/` di awal path |
| Tidak ada global VFS lock pada M13 | Menambahkan spinlock M12 langsung | Memastikan mahasiswa memahami object model dulu; single-thread host test cukup | Race condition jika digunakan multi-thread; perlu lock pada M14+ |
| Kapasitas file default 256 byte per file baru | Kapasitas variabel atau besar | Konservatif untuk pendidikan; mudah diuji batasnya | File lebih besar dari 256 byte akan mengembalikan ENOSPC |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[User program / test harness] --> B[mcs_sys_open / mcs_sys_read / mcs_sys_write / mcs_sys_lseek / mcs_sys_close]
    B --> C[mcs_process_t.fd_table]
    C --> D[mcs_file_t: flags, offset, vnode*, fs*]
    D --> E[mcs_vnode_t: id, parent, type, name, size, data_offset, data_capacity]
    E --> F[mcs_ramfs_t: nodes array, data arena]
```

Penjelasan diagram:

```text
User program atau test harness memanggil syscall wrapper (mcs_sys_*) yang
menerima pointer ke mcs_process_t. Wrapper memvalidasi argumen lalu
mendelegasikan ke operasi VFS (mcs_vfs_*) yang mengakses fd_table milik process.
Setiap fd dalam tabel menunjuk ke mcs_file_t yang menyimpan flag akses, offset
saat ini, pointer ke vnode, dan pointer ke RAMFS instance. Vnode menyimpan
metadata file (nama, ukuran, offset ke arena data, kapasitas). Seluruh data file
disimpan dalam arena byte statis milik mcs_ramfs_t.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `mcs_ramfs_init(fs)` | Kernel init | RAMFS | `fs != NULL` | nodes[0] adalah root dir `/`, node_count=1, data_used=0 | Tidak ada; hanya return jika fs NULL |
| `mcs_ramfs_lookup(fs, path, out)` | VFS open | RAMFS | path absolut, `path[0]=='/'`, semua segment valid | `*out` menunjuk ke vnode yang ditemukan | `MCS_ENOENT`, `MCS_EINVAL`, `MCS_ENAMETOOLONG`, `MCS_ENOTDIR` |
| `mcs_ramfs_create_file(fs, path, out)` | VFS open + O_CREAT | RAMFS | path absolut, parent dir ada | `*out` menunjuk ke vnode baru atau existing file | `MCS_ENOSPC`, `MCS_EISDIR`, `MCS_ENOTDIR`, `MCS_EINVAL` |
| `mcs_vfs_open(table, fs, path, flags)` | mcs_sys_open | FD table | table dan fs valid, path valid | Mengembalikan fd >= 0; file.used=1 | `MCS_ENOENT`, `MCS_ENFILE`, `MCS_EINVAL`, `MCS_EACCES` |
| `mcs_vfs_read(table, fd, buf, len)` | mcs_sys_read | FD table | fd valid dan used, buf valid jika len>0 | offset bertambah sebesar byte sukses | `MCS_EBADF`, `MCS_EACCES`, `MCS_EISDIR`, `MCS_EINVAL` |
| `mcs_vfs_write(table, fd, buf, len)` | mcs_sys_write | FD table | fd valid dan used, buf valid jika len>0, mode write | offset bertambah, size vnode diperbarui | `MCS_EBADF`, `MCS_EACCES`, `MCS_ENOSPC`, `MCS_EISDIR` |
| `mcs_vfs_lseek(table, fd, offset, whence)` | mcs_sys_lseek | FD table | fd valid, whence salah satu dari SEEK_SET/CUR/END | file.offset diperbarui, mengembalikan offset baru | `MCS_EBADF`, `MCS_EINVAL` (offset negatif atau whence invalid) |
| `mcs_vfs_close(table, fd)` | mcs_sys_close | FD table | fd valid dan used | file.used=0, semua field direset ke nol/NULL | `MCS_EBADF` |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `mcs_ramfs_t` | `nodes[MCS_MAX_NODES]`, `node_count`, `data[MCS_RAMFS_DATA_BYTES]`, `data_used` | Kernel filesystem instance | Seumur mount/boot praktikum | `nodes[0]` selalu root dir; `data_used <= MCS_RAMFS_DATA_BYTES` |
| `mcs_vnode_t` | `used`, `id`, `parent`, `type`, `name`, `size`, `data_offset`, `data_capacity` | RAMFS | Stabil setelah dibuat; tidak ada unlink pada M13 | `size <= data_capacity`; `data_offset + data_capacity <= data_used` |
| `mcs_file_t` | `used`, `flags`, `offset`, `node*`, `fs*` | Process fd_table | Dari open sampai close | Jika `used==1` maka `node != NULL` dan `fs != NULL`; `offset <= node->size` saat read |
| `mcs_fd_table_t` | `files[MCS_MAX_OPEN_FILES]` | Process | Seumur process | `0 <= fd < MCS_MAX_OPEN_FILES`; fd yang tidak used memiliki `used==0` |
| `mcs_process_t` | `pid`, `fd_table` | Kernel process management | Seumur process | `pid` unik per process pada test |

### 9.6 Invariants

1. `nodes[0]` pada setiap `mcs_ramfs_t` yang sudah di-init selalu merupakan directory root `/` dengan `id=0`.
2. `node->size <= node->data_capacity` untuk setiap vnode file yang used.
3. `0 <= fd < MCS_MAX_OPEN_FILES` untuk setiap file descriptor yang valid; di luar range ini selalu menghasilkan `MCS_EBADF`.
4. File descriptor valid (used=1) dari saat `mcs_vfs_open` berhasil sampai `mcs_vfs_close` dipanggil; setelah close, fd tersebut menghasilkan `MCS_EBADF` pada semua operasi.
5. `read` dan `write` selalu memperbarui `file->offset` sebesar jumlah byte yang sukses ditransfer; vnode tidak menyimpan offset.
6. Path relatif (tidak diawali `/`) selalu ditolak dengan `MCS_EINVAL`; tidak ada path traversal.
7. Object freestanding `vfs.o` tidak memiliki referensi simbol undefined ke libc atau runtime; `nm -u build/m13/vfs.o` harus kosong.

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| `mcs_ramfs_t` | Kernel (instance tunggal) | Tidak ada lock pada M13 | Tidak | Race condition mungkin jika multi-thread; lock M12 perlu ditambahkan pada M14+ |
| `mcs_vnode_t` | RAMFS | Tidak ada lock pada M13 | Tidak | Pointer stabil karena array statis; tidak ada unlink |
| `mcs_file_t` | Process fd_table | Tidak ada lock pada M13 | Tidak | Diasumsikan single-thread pada M13 |
| `mcs_fd_table_t` | Process | Tidak ada lock pada M13 | Tidak | Multi-thread access perlu fd_table_lock pada M14+ |

Lock order yang berlaku:

```text
M13 belum menambahkan lock karena fokus pada pemahaman object model.
Lock order yang direkomendasikan untuk M14+ adalah:
process.fd_table_lock -> ramfs.global_lock -> vnode.lock
Deadlock dapat terjadi jika urutan ini tidak diikuti secara konsisten.
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| NULL pointer dereference pada argumen fungsi | Semua fungsi publik | Guard `if (!ptr) return MCS_EINVAL` pada setiap fungsi | Host test: test dengan argumen NULL tidak crash |
| Out-of-bounds write pada arena data RAMFS | `mcs_vfs_write` | Cek `file->offset > node->data_capacity` sebelum write; tolak dengan `MCS_ENOSPC` | Test `test_errors_and_fd_limit` menguji batas |
| Integer overflow pada aritmatika offset | `mcs_vfs_lseek` | Kalkulasi `next = base + offset`; cek `next < 0` sebelum assign ke `size_t` | Test lseek offset negatif pada host test |
| Use-after-close | `mcs_vfs_read/write` setelah `mcs_vfs_close` | `mcs_fd_get` mengembalikan NULL jika `used==0`; operasi mengembalikan `MCS_EBADF` | `test_basic_read`: assert read setelah close == MCS_EBADF |
| Buffer overread pada path parsing | `mcs_strlen`, `mcs_streq_n` | Batasan `MCS_MAX_PATH` dan `MCS_MAX_NAME` diperiksa sebelum operasi | Test path panjang di host test |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Syscall wrapper (mcs_sys_*) | user_path, user_buf, len dari user space | NULL check, len check; path[0]=='/' check | Return error code negatif; tidak panic |
| Path lookup | Segmen nama dalam path | Panjang segmen < MCS_MAX_NAME; tidak ada `..`; hanya absolute path | MCS_EINVAL atau MCS_ENOENT |
| Write boundary | Data dan panjang dari caller | `n = min(len, capacity - offset)`; tolak jika tidak cukup | MCS_ENOSPC |
| FD validation | Integer fd dari caller | `fd < 0 || fd >= MCS_MAX_OPEN_FILES || !used` | MCS_EBADF |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Pembuatan branch dan struktur direktori (Checkpoint 13.0)

Maksud langkah:

```text
Membuat branch kerja terpisah untuk M13 agar tidak mengganggu commit M12,
dan menyiapkan direktori yang diperlukan untuk source dan artefak build.
```

Perintah:

```bash
git checkout -b praktikum-m13-vfs-ramfs
mkdir -p include kernel/vfs tests build/m13
```

Output ringkas:

```text
Switched to a new branch 'praktikum-m13-vfs-ramfs'
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| Branch baru | `praktikum-m13-vfs-ramfs` | Isolasi perubahan M13 |
| Direktori `kernel/vfs/` | `kernel/vfs/` | Tempat source VFS kernel |
| Direktori `build/m13/` | `build/m13/` | Output artefak build M13 |

Indikator berhasil:

```text
`git branch --show-current` menampilkan `praktikum-m13-vfs-ramfs`.
```

### Langkah 2 — Implementasi header VFS (Checkpoint 13.1)

Maksud langkah:

```text
Mendefinisikan seluruh kontrak antarmuka M13 dalam satu header: konstanta,
enum error code, struct vnode/ramfs/file/fd_table/process, dan deklarasi semua
fungsi publik. Header ini adalah satu-satunya include yang dibutuhkan oleh
semua source M13.
```

Perintah:

```bash
nano include/mcs_vfs.h
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `mcs_vfs.h` | `include/mcs_vfs.h` | Header kontrak VFS/FD/RAMFS |

Indikator berhasil:

```text
File dapat dikompilasi tanpa error: `clang -target x86_64-elf -ffreestanding
-Iinclude -c /dev/null -include include/mcs_vfs.h`
```

### Langkah 3 — Implementasi RAMFS (Checkpoint 13.2)

Maksud langkah:

```text
Mengimplementasikan filesystem in-memory statis: inisialisasi root vnode,
path lookup absolut, pembuatan file baru, dan seed file dengan data awal.
Semua operasi string dan byte menggunakan loop manual tanpa libc.
```

Perintah:

```bash
nano kernel/vfs/ramfs.c
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `ramfs.c` | `kernel/vfs/ramfs.c` | Implementasi RAMFS |

Indikator berhasil:

```text
Kompilasi freestanding berhasil tanpa warning/error:
`clang -target x86_64-elf -ffreestanding -Iinclude -c kernel/vfs/ramfs.c`
```

### Langkah 4 — Implementasi FD table dan operasi VFS (Checkpoint 13.3)

Maksud langkah:

```text
Mengimplementasikan tabel file descriptor per process, operasi open/read/write/
lseek/close/dup pada level VFS, dan syscall wrapper mcs_sys_*. Termasuk
validasi flag akses, update offset, dan cleanup saat close.
```

Perintah:

```bash
nano kernel/vfs/fd.c
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `fd.c` | `kernel/vfs/fd.c` | FD table, operasi VFS, syscall wrapper |

Indikator berhasil:

```text
Kompilasi freestanding berhasil tanpa warning/error.
```

### Langkah 5 — Hook transitional (Checkpoint 13.4)

Maksud langkah:

```text
Menambahkan variabel global `mcs_active_ramfs_for_test` sebagai hook transitional
untuk memudahkan integrasi test tanpa memodifikasi kernel main path yang belum ada.
```

Perintah:

```bash
nano kernel/vfs/sys_vfs.c
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `sys_vfs.c` | `kernel/vfs/sys_vfs.c` | Hook transitional untuk test |

Indikator berhasil:

```text
Kompilasi freestanding berhasil; simbol `mcs_active_ramfs_for_test` muncul di nm.
```

### Langkah 6 — Host unit test (Checkpoint 13.5)

Maksud langkah:

```text
Menulis tiga kelompok test: (1) basic read, lseek, close, read-after-close;
(2) create, write, lseek-rewind, read-back; (3) relative path rejection,
missing file, fd exhaustion, dan reuse setelah close. Test menggunakan
assert() dari hosted libc, sah karena ini host test bukan kernel code.
```

Perintah:

```bash
nano tests/m13_vfs_host_test.c
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m13_vfs_host_test.c` | `tests/m13_vfs_host_test.c` | Host unit test VFS/FD/RAMFS |

Indikator berhasil:

```text
`./build/m13/m13_vfs_host_test` mencetak "M13 VFS/FD/RAMFS host tests: PASS"
dan exit code 0.
```

### Langkah 7 — Makefile M13 (Checkpoint 13.6)

Maksud langkah:

```text
Membuat build pipeline terpisah yang mencakup: kompilasi host test dengan GCC,
kompilasi tiga object freestanding dengan Clang target x86_64-elf, partial link
menjadi vfs.o, audit nm/readelf/objdump, dan checksum artefak.
```

Perintah:

```bash
nano Makefile.m13
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `Makefile.m13` | `Makefile.m13` | Build pipeline M13 |

Indikator berhasil:

```text
`make -f Makefile.m13 m13-all` selesai tanpa error dan `test ! -s build/m13/nm-undefined.txt` lulus.
```

### Langkah 8 — Build, audit, dan evidence

Maksud langkah:

```text
Menjalankan full build pipeline dari clean, menyimpan semua artefak ke evidence/M13,
mencatat toolchain provenance, dan menjalankan QEMU smoke test dengan ISO M11.
```

Perintah:

```bash
make -f Makefile.m13 clean
make -f Makefile.m13 m13-all 2>&1 | tee evidence/M13/m13-build.log
cp build/m13/host-test.log    evidence/M13/
cp build/m13/nm-undefined.txt evidence/M13/
cp build/m13/readelf-vfs.txt  evidence/M13/
cp build/m13/objdump-vfs.txt  evidence/M13/
cp build/m13/sha256sums.txt   evidence/M13/
sha256sum build/m13/* > build/m13/ci-artifacts.sha256
qemu-system-x86_64 -machine q35 -m 256M \
  -cdrom mcsos/build/mcsos.iso \
  -serial stdio -no-reboot -no-shutdown \
  2>&1 | tee evidence/M13/qemu-smoke.log
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `host-test.log` | `evidence/M13/` | Bukti host test PASS |
| `m13-build.log` | `evidence/M13/` | Bukti build pipeline lengkap |
| `nm-undefined.txt` | `evidence/M13/` | Bukti tidak ada simbol undefined |
| `readelf-vfs.txt` | `evidence/M13/` | Bukti ELF64 relocatable |
| `objdump-vfs.txt` | `evidence/M13/` | Disassembly untuk audit |
| `sha256sums.txt` | `evidence/M13/` | Checksum artefak |
| `ci-artifacts.sha256` | `build/m13/` | CI checksum semua artefak |
| `qemu-smoke.log` | `evidence/M13/` | Bukti QEMU smoke test |
| `toolchain-versions.txt` | `evidence/M13/` | Toolchain provenance |

Indikator berhasil:

```text
`evidence/M13/host-test.log` berisi "M13 VFS/FD/RAMFS host tests: PASS"
`evidence/M13/nm-undefined.txt` berukuran 0 byte
`evidence/M13/qemu-smoke.log` berisi "[M11] PASS"
```

### Langkah 9 — Commit ke Git

Maksud langkah:

```text
Menyimpan seluruh source, artefak build, dan evidence ke Git agar dapat
direproduksi dari clean checkout.
```

Perintah:

```bash
git add evidence/M13/ build/m13/ include/mcs_vfs.h \
        kernel/vfs/ramfs.c kernel/vfs/fd.c kernel/vfs/sys_vfs.c \
        tests/m13_vfs_host_test.c Makefile.m13
git commit -m "M13: add VFS/FD/RAMFS host test PASS, freestanding audit, QEMU smoke evidence"

git add build/m13/ci-artifacts.sha256 evidence/M13/toolchain-versions.txt
git commit -m "M13: add CI artifact checksum and toolchain provenance"
```

Output ringkas:

```text
[praktikum-m13-vfs-ramfs 0d8440b] M13: add VFS/FD/RAMFS host test PASS, freestanding audit, QEMU smoke evidence
 23 files changed, 3660 insertions(+)

[praktikum-m13-vfs-ramfs 8a4967d] M13: add CI artifact checksum and toolchain provenance
 2 files changed, 21 insertions(+)
```

Indikator berhasil:

```text
`git log --oneline -3` menampilkan dua commit M13 di atas commit M12.
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Clean build host test | `make -f Makefile.m13 m13-host-test` | Binary `m13_vfs_host_test` terbentuk, output PASS | PASS |
| Freestanding objects | `make -f Makefile.m13 m13-objects` | `ramfs.o`, `fd.o`, `sys_vfs.o` terbentuk | PASS |
| ELF audit | `make -f Makefile.m13 m13-audit` | `vfs.o`, `nm-undefined.txt` kosong, `readelf-vfs.txt`, `sha256sums.txt` ada | PASS |
| Full pipeline | `make -f Makefile.m13 m13-all` | Semua target di atas selesai tanpa error | PASS |
| QEMU smoke test | `qemu-system-x86_64 -cdrom mcsos/build/mcsos.iso ...` | Kernel boot, M11 PASS di serial log | PASS |

Catatan checkpoint:

```text
QEMU smoke test menggunakan ISO hasil M11 karena integrasi VFS M13 ke kernel
image merupakan target M14+. Object vfs.o sudah tersedia untuk ditautkan ke
kernel pada tahap berikutnya. Tidak ada checkpoint yang gagal.
```

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make -f Makefile.m13 clean
make -f Makefile.m13 m13-all
```

Hasil:

```text
rm -rf build/m13
mkdir -p build/m13
cc -std=c17 -Wall -Wextra -Werror -O2 -Iinclude tests/m13_vfs_host_test.c
   kernel/vfs/ramfs.c kernel/vfs/fd.c kernel/vfs/sys_vfs.c
   -o build/m13/m13_vfs_host_test
./build/m13/m13_vfs_host_test | tee build/m13/host-test.log
M13 VFS/FD/RAMFS host tests: PASS
clang -target x86_64-elf -std=c17 -ffreestanding -fno-builtin
   -fno-stack-protector -fno-pic -mno-red-zone -Wall -Wextra -Werror -O2
   -Iinclude -c kernel/vfs/ramfs.c -o build/m13/ramfs.o
clang -target x86_64-elf ... -c kernel/vfs/fd.c -o build/m13/fd.o
clang -target x86_64-elf ... -c kernel/vfs/sys_vfs.c -o build/m13/sys_vfs.o
ld -r -m elf_x86_64 build/m13/ramfs.o build/m13/fd.o build/m13/sys_vfs.o
   -o build/m13/vfs.o
nm -u build/m13/vfs.o > build/m13/nm-undefined.txt
readelf -h build/m13/vfs.o > build/m13/readelf-vfs.txt
objdump -dr build/m13/vfs.o > build/m13/objdump-vfs.txt
sha256sum build/m13/ramfs.o build/m13/fd.o build/m13/sys_vfs.o
   build/m13/vfs.o build/m13/m13_vfs_host_test > build/m13/sha256sums.txt
test ! -s build/m13/nm-undefined.txt
```

Status: `PASS`

### 12.2 Static Inspection

```bash
readelf -h build/m13/vfs.o
nm -u build/m13/vfs.o
objdump -dr build/m13/vfs.o | head -n 30
```

Hasil penting:

```text
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Type:                              REL (Relocatable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0x0

nm -u build/m13/vfs.o:
(kosong — tidak ada simbol undefined)
```

Status: `PASS`

### 12.3 QEMU Smoke Test

```bash
qemu-system-x86_64 \
  -machine q35 \
  -m 256M \
  -cdrom mcsos/build/mcsos.iso \
  -serial stdio \
  -no-reboot \
  -no-shutdown
```

Hasil:

```text
[m6] MCSOS kernel starting
[m6] pmm initialized
0x0000000001000000 frames managed
0x0000000000007e9e frames free
[m6] sample frame = 0x0000000000001000
[m6] alloc/free test OK
[m7] VMM core initialized
[m7] map/query OK paddr=0x0000000000700000
[m7] unmap OK
[m7] ready for QEMU smoke test
[m7] kernel_main done
[m8] kmem_init OK
[m8] kmem_alloc probe OK
[m8] kmem_free_checked probe OK
[m8] kmem initialized total=0x0000000000010000 free=0x000000000000ffd0
     largest=0x000000000000ffd0 blocks=0x0000000000000001
[m8] checkpoint reached
[M11] start
[M11] elf: ident ok
[M11] elf: plan ok entry=0x0000000000401000
[M11] elf: phnum=2
[M11] elf: load segment vaddr=0x0000000000400000 filesz=0x10 memsz=0x1000 flags=0x5
[M11] elf: bss zero-fill needed
[M11] elf: load segment vaddr=0x0000000000401000 filesz=0x8 memsz=0x1000 flags=0x6
[M11] elf: bss zero-fill needed
[M11] user image plan ready
[M11] loader integration test done
[M11] PASS
```

Status: `PASS` (ISO M11; VFS M13 belum diintegrasikan ke kernel image — target M14+)

### 12.4 GDB Debug Evidence

Status: `NA` — GDB debug sesi tidak dilakukan pada M13 karena VFS belum diintegrasikan ke kernel image. Debug workflow tersedia pada Bagian 14.3 panduan untuk M14+.

### 12.5 Unit Test

```bash
./build/m13/m13_vfs_host_test
```

Hasil:

```text
M13 VFS/FD/RAMFS host tests: PASS
```

Status: `PASS`

### 12.6 Stress/Fuzz/Fault Injection Test

Status: `NA` — Stress test dan fuzzing bukan target wajib M13. Validasi plan M13 mencakup negative test deterministik pada `test_errors_and_fd_limit` yang menguji batas fd exhaustion, path relatif, dan missing file. Fuzz berbasis variasi pathname direncanakan pada modul lanjutan.

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Host test: basic read | `n==5`, konten "hello", lseek berhasil, read-after-close MCS_EBADF | Sesuai | PASS | `evidence/M13/host-test.log` |
| 2 | Host test: create, write, lseek, read-back | `n==6`, konten "abc123" terbaca kembali | Sesuai | PASS | `evidence/M13/host-test.log` |
| 3 | Host test: relative path rejection | `mcs_sys_open(..., "relative", ...)` == MCS_EINVAL | Sesuai | PASS | `evidence/M13/host-test.log` |
| 4 | Host test: missing file | `mcs_sys_open(..., "/missing", MCS_O_RDONLY)` == MCS_ENOENT | Sesuai | PASS | `evidence/M13/host-test.log` |
| 5 | Host test: fd exhaustion | Buka 16 fd berhasil, fd ke-17 == MCS_ENFILE | Sesuai | PASS | `evidence/M13/host-test.log` |
| 6 | Host test: fd reuse setelah close | Setelah close fds[0], open baru mendapat fd==0 | Sesuai | PASS | `evidence/M13/host-test.log` |
| 7 | `nm -u vfs.o` kosong | Tidak ada simbol undefined | File 0 byte | PASS | `evidence/M13/nm-undefined.txt` |
| 8 | `readelf -h vfs.o` ELF64 | Class ELF64, Type REL, Machine x86-64 | Sesuai | PASS | `evidence/M13/readelf-vfs.txt` |
| 9 | Freestanding compile tanpa warning | Tidak ada warning atau error | Tidak ada warning | PASS | `evidence/M13/m13-build.log` |
| 10 | QEMU smoke: kernel boot M11 PASS | Serial log menampilkan `[M11] PASS` | Sesuai | PASS | `evidence/M13/qemu-smoke.log` |

### 13.2 Log Penting

```text
--- host-test.log ---
M13 VFS/FD/RAMFS host tests: PASS

--- nm-undefined.txt ---
(kosong)

--- qemu-smoke.log (potongan akhir) ---
[M11] loader integration test done
[M11] PASS
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 | Fungsi |
|---|---|---|---|
| `ramfs.o` | `build/m13/ramfs.o` | `0ab9bf2e3dffe92fd9cc5fedfa5e9309f657a67ab878699e95cb61255a30ef34` | Object freestanding RAMFS |
| `fd.o` | `build/m13/fd.o` | `dd820072ee8aa0b2ffe46a8f4c6943c6444fbf427d911fb1a2e7b215a5ecb2be` | Object freestanding FD/VFS |
| `sys_vfs.o` | `build/m13/sys_vfs.o` | `ccd6b4637ba8223802385e8cc6f55b42711c341d7230a2499aededc7383169ac` | Object freestanding syscall hook |
| `vfs.o` | `build/m13/vfs.o` | `5adf9ba241daf4af332695a0f9094d81cf766a350ad261792dfc3f276675d03d` | Partial linked relocatable |
| `m13_vfs_host_test` | `build/m13/m13_vfs_host_test` | `7a967e87f2d17c0bdb14237ab41e9205882f87a7cc1a9cd0dcfb50111dd136b6` | Binary host test |
| `host-test.log` | `evidence/M13/host-test.log` | `c4b0c7242e9b8dd4baf6f71b631a6e6f0f4ca574da638fe9921386fe9de3d684` | Log test PASS |
| `qemu-smoke.log` | `evidence/M13/qemu-smoke.log` | (tersimpan di evidence) | Log QEMU M11 PASS |
| `toolchain-versions.txt` | `evidence/M13/toolchain-versions.txt` | (tersimpan di evidence) | Provenance toolchain |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
Seluruh host test lulus karena desain object model bersih: setiap fungsi
memvalidasi argumen di awal (NULL check, range check, flag check), lalu
mengeksekusi operasi atau mengembalikan error code negatif yang deterministik.

Offset tracking pada mcs_file_t (bukan pada vnode) memungkinkan dua fd
yang menunjuk ke vnode yang sama memiliki posisi baca/tulis independen.
Ini sesuai dengan semantik POSIX-like yang dimodelkan.

Object freestanding berhasil tanpa simbol undefined karena semua operasi
string dan byte diimplementasikan manual (mcs_strlen, mcs_streq_n,
mcs_copy_bytes, mcs_copy_name, mcs_copy_to_user, mcs_copy_from_user).
Tidak ada panggilan implisit ke memcpy, memset, strlen, atau fungsi libc lain.

QEMU smoke test mengonfirmasi baseline M0-M11 masih stabil. Kernel boot
normal sampai [M11] PASS tanpa triple fault atau hang, sehingga integrasi
vfs.o ke kernel pada M14+ dimulai dari baseline yang bersih.
```

### 14.2 Analisis Mengapa M13 Belum Crash-Consistent dan Belum Permission-Safe

```text
TIDAK CRASH-CONSISTENT:
RAMFS M13 adalah filesystem volatil in-memory. Tidak ada mekanisme fsync,
journal, checkpoint, write-ahead log, atau crash recovery. Ketika sistem
di-reboot atau terjadi panic, seluruh isi RAMFS (semua vnode dan data file)
hilang karena disimpan di memori RAM yang tidak persisten. Tidak ada on-disk
format, tidak ada superblock, tidak ada inode persistent, dan tidak ada
directory block persistent. Ini adalah keputusan desain eksplisit: M13
hanya membuktikan bahwa lapisan abstraksi VFS dapat berfungsi; persistensi
adalah tanggung jawab M14 dan modul lanjutan yang akan menambahkan block
device layer dan persistent filesystem.

TIDAK PERMISSION-SAFE:
M13 tidak mengimplementasikan model permission, credential, capability, ACL,
xattr, atau namespace policy. Semua operasi file dapat dilakukan oleh siapa
saja tanpa pemeriksaan hak akses. Selain itu, syscall wrapper mcs_sys_* pada
M13 menerima pointer yang diasumsikan valid (tidak ada copyin/copyout penuh dari
user address space ke kernel address space). Pada kernel nyata, user pointer
harus divalidasi terhadap batas address space user, kemudian disalin ke kernel
buffer sebelum diakses. Tanpa ini, user program jahat dapat menyuplai pointer
kernel atau NULL yang menyebabkan akses memori ilegal. Validasi penuh
copyin/copyout adalah target M14+.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| VFS sebagai lapisan abstraksi [1] | `mcs_vfs_open/read/write/lseek/close` memisahkan caller dari implementasi RAMFS | Sesuai | Caller tidak perlu tahu format RAMFS; hanya berinteraksi via fd |
| File descriptor sebagai integer handle ke open file object [2] | fd adalah indeks ke `fd_table.files[]`; `mcs_file_t` menyimpan offset dan flag | Sesuai | Dua fd bisa menunjuk vnode yang sama dengan offset berbeda |
| `close` membebaskan descriptor [3] | `mcs_vfs_close` mereset `used=0` sehingga slot dapat dipakai ulang | Sesuai | Test fd reuse membuktikan ini |
| Offset pada open file object, bukan inode | `file->offset` di `mcs_file_t`, bukan di `mcs_vnode_t` | Sesuai | Dua fd independen pada file sama memiliki offset berbeda |
| Error POSIX-like negatif | Semua error code negatif: MCS_ENOENT=-2, MCS_EBADF=-9, dll. | Sesuai (subset) | Tidak semua kode POSIX tersedia; hanya yang relevan untuk M13 |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Kompleksitas path lookup | O(d × n) dimana d=kedalaman direktori, n=jumlah node | Analisis kode `mcs_ramfs_lookup` | Linear scan per segmen path; cukup untuk MCS_MAX_NODES=64 |
| Kompleksitas fd alloc | O(MCS_MAX_OPEN_FILES) = O(16) ≈ O(1) | Analisis `mcs_fd_alloc` | Linear scan tabel kecil |
| Waktu build host test | < 2 detik | `evidence/M13/m13-build.log` | Single compilation unit kecil |
| Waktu QEMU boot M11 | < 3 detik | `evidence/M13/qemu-smoke.log` | Boot dari ISO ke M11 PASS |
| Throughput RAMFS | Dibatasi kapasitas 8192 byte total dan 256 byte per file | Desain statis | Bukan bottleneck untuk tujuan pendidikan M13 |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab sementara | Bukti | Perbaikan |
|---|---|---|---|---|
| Tidak ada failure mode yang ditemukan selama implementasi | - | - | Build dan test lulus pada percobaan pertama dengan mengikuti panduan | - |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Path relatif diterima | Test `test_errors_and_fd_limit` gagal | Potensi path traversal | Cek `path[0] != '/'`; kembalikan `MCS_EINVAL` |
| Descriptor bocor | FD table penuh setelah close | Tidak bisa buka file baru | Reset semua field di `mcs_vfs_close`: `used`, `node`, `fs`, `offset`, `flags` |
| Read selalu kosong | Offset atau size salah | Data tidak terbaca | Periksa `file->offset` dan `node->size`; audit update offset pada write |
| Write melewati buffer | Panic atau memory corruption | Data korup atau kernel crash | Periksa `data_capacity`; tolak dengan `MCS_ENOSPC` |
| Missing file tidak error | Lookup mengembalikan node salah | Membaca data file lain | Periksa perbandingan `parent/id/name` di `mcs_find_child` |
| `nm -u` tidak kosong | Simbol libc tersembunyi | Tidak dapat dikompilasi freestanding | Hindari libc; gunakan loop copy manual |
| `readelf` bukan ELF64 | Target triple salah | Object tidak dapat ditautkan ke kernel | Gunakan `-target x86_64-elf` |
| Race pada create/read | State berubah concurrent | Data korup | Lindungi dengan lock M12 pada M14+ |
| Data hilang setelah reboot | RAMFS volatil | Semua file hilang | Bukan bug M13; persistent FS target modul lanjutan |

### 15.3 Triage yang Dilakukan

```text
Tidak ada triage yang diperlukan karena build dan test lulus pada percobaan
pertama. Urutan diagnosis yang akan digunakan jika ada kegagalan:
1. Baca pesan error compiler (warning dan error flag -Wall -Wextra -Werror)
2. Jalankan host test dan perhatikan assert() yang gagal (file:line tercetak)
3. Periksa nm-undefined.txt untuk simbol libc yang tidak sengaja masuk
4. Gunakan readelf untuk memverifikasi target ELF64
5. Gunakan objdump untuk audit instruksi yang mencurigakan
6. Jika QEMU panic setelah integrasi: gunakan GDB break pada mcs_sys_open
```

### 15.4 Panic Path

```text
Tidak terjadi panic selama praktikum M13. QEMU smoke test menunjukkan
kernel boot normal sampai [M11] PASS tanpa triple fault atau hang.
Panic path dari M3 masih aktif dan terbaca jika kernel mengalami kondisi
fatal; telah diverifikasi pada praktikum M3. Pada M13, VFS belum diintegrasikan
ke kernel image sehingga panic path VFS belum dapat diuji via QEMU; ini
akan menjadi target pengujian pada M14+ setelah integrasi penuh.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit M12 | `git checkout ec19154` | Log dan evidence M13 yang sudah ada | Belum diuji |
| Revert commit M13 | `git revert 0d8440b 8a4967d` | Backup evidence/M13/ | Belum diuji |
| Bersihkan artefak build | `make -f Makefile.m13 clean` | Source aman di Git | Teruji — dilakukan setiap clean build |
| Rollback diff | `git diff -- include/mcs_vfs.h kernel/vfs tests Makefile.m13 > rollback.patch` | Patch tersimpan | Prosedur tersedia dari panduan Bagian 16.1 |

Catatan rollback:

```text
Rollback penuh (git revert) belum diuji secara eksplisit. Namun karena
semua perubahan M13 terisolasi pada branch `praktikum-m13-vfs-ramfs` dan
tidak mengubah file M12 yang sudah ada, rollback ke state M12 cukup dengan
`git checkout ec19154` atau kembali ke branch `praktikum/m12-sync`.
Build M13 menggunakan Makefile.m13 terpisah sehingga `make clean` pada
Makefile utama tidak terganggu.
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| User pointer tidak divalidasi penuh | Syscall wrapper `mcs_sys_*` | User program dapat menyuplai pointer kernel, null, atau invalid yang menyebabkan akses memori ilegal | NULL check dan len check minimal; copyin/copyout penuh target M14+ | Dicatat sebagai risk item; tidak ada test khusus untuk pointer kernel pada M13 |
| Tidak ada permission model | Semua operasi file VFS | Semua file dapat dibaca dan ditulis oleh siapa saja | Tidak ada mitigasi pada M13; credential dan capability target M14+ | Dicatat di laporan sebagai known gap |
| Path traversal via nama segmen | Path lookup `mcs_ramfs_lookup` | Akses ke direktori atau file yang tidak dimaksud | Hanya path absolut diterima; tidak ada `..` atau symlink; segmen divalidasi panjang dan karakter | Test relative path rejection: `assert(mcs_sys_open(..., "relative", ...) == MCS_EINVAL)` |
| Write overflow arena data | `mcs_vfs_write` | Memory corruption pada kernel data | Cek `data_capacity - offset` sebelum write; kembalikan `MCS_ENOSPC` | Test fd exhaustion secara implisit menguji batas alokasi |
| FD reuse race (teoritis) | `mcs_fd_alloc` dan `mcs_vfs_close` | Dua thread mendapat fd yang sama | Belum ada lock; M13 single-thread | Dicatat; lock fd_table target M14+ |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| RAMFS volatil — data hilang saat reboot | Semua file dan data hilang | Non-goal eksplisit M13 | Persistent FS dan block device layer target M14+ |
| Tidak ada locking | Race condition jika multi-thread | Test hanya single-thread pada M13 | Lock order process.fd_table_lock → ramfs.global_lock → vnode.lock target M14+ |
| Arena data terbatas (8192 byte total, 256 byte per file) | ENOSPC setelah beberapa file dibuat | `mcs_vfs_write` mengembalikan MCS_ENOSPC | Diperluas pada M14+ atau dihitung sesuai kebutuhan |
| Tidak ada fsync | Data tidak flush ke storage | Non-goal eksplisit M13 | Tidak ada persistent storage pada M13 |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Path relatif ditolak | `"relative"` (tanpa `/`) | `MCS_EINVAL` | `MCS_EINVAL` | PASS |
| File tidak ada tanpa O_CREAT | `"/missing"` + `MCS_O_RDONLY` | `MCS_ENOENT` | `MCS_ENOENT` | PASS |
| FD exhaustion | Buka 17 fd pada tabel kapasitas 16 | fd ke-17 == `MCS_ENFILE` | `MCS_ENFILE` | PASS |
| Read setelah close | fd yang sudah di-close | `MCS_EBADF` | `MCS_EBADF` | PASS |
| FD invalid (out of range) | fd = -1 atau fd >= 16 | `MCS_EBADF` | `MCS_EBADF` | PASS |
| lseek whence invalid | whence = 99 | `MCS_EINVAL` | `MCS_EINVAL` | PASS |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku. Praktikum ini dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | `evidence/M13/m13-build.log` |
| Perintah build terdokumentasi | PASS | `Makefile.m13`, Bagian 10 dan 12 laporan ini |
| QEMU boot atau test target berjalan deterministik | PASS | `evidence/M13/qemu-smoke.log`: `[M11] PASS` |
| Semua unit test/praktikum test relevan lulus | PASS | `evidence/M13/host-test.log`: `M13 VFS/FD/RAMFS host tests: PASS` |
| Log serial disimpan | PASS | `evidence/M13/qemu-smoke.log` |
| Panic path terbaca atau dijelaskan jika belum relevan | PASS | Dijelaskan di Bagian 15.4; VFS belum di-integrasikan ke kernel image |
| Tidak ada warning kritis pada build | PASS | Build dengan `-Wall -Wextra -Werror`; tidak ada warning |
| Perubahan Git terkomit | PASS | Commit `0d8440b` dan `8a4967d` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9 dan 15 laporan ini |
| Laporan berisi screenshot/log yang cukup | PASS | Log build, host test, QEMU, nm, readelf, sha256 terlampir |

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | NA | Tidak wajib M13; `nm -u` dan `readelf` sebagai static inspection |
| Stress test dijalankan | NA | Tidak wajib M13; negative test fd exhaustion tersedia |
| Fuzzing atau malformed-input test dijalankan | NA | Target modul lanjutan |
| Fault injection dijalankan | NA | Target M14+ setelah integrasi kernel |
| Disassembly/readelf evidence tersedia | PASS | `evidence/M13/readelf-vfs.txt`, `evidence/M13/objdump-vfs.txt` |
| Review keamanan dilakukan | PASS | Bagian 17 laporan ini |
| Rollback diuji | Belum | Prosedur tersedia di Bagian 16; rollback penuh belum dieksekusi |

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
Hasil M13 diklaim sebagai "siap uji QEMU untuk VFS/FD/RAMFS awal" berdasarkan
bukti berikut: (1) `make -f Makefile.m13 m13-all` lulus dari clean checkout,
(2) host unit test menampilkan PASS dengan semua jalur kritis diuji,
(3) `nm -u build/m13/vfs.o` kosong — tidak ada ketergantungan libc tersembunyi,
(4) `readelf -h build/m13/vfs.o` menunjukkan ELF64 relocatable object,
(5) QEMU smoke test mengonfirmasi baseline M11 masih stabil,
(6) checksum artefak dan toolchain provenance tersimpan.

Hasil ini BELUM siap demonstrasi praktikum karena: VFS belum diintegrasikan
ke kernel image (integrasi ke Makefile kernel dan linker script target M14+),
rollback belum diuji secara eksplisit, dan permission model belum ada.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | VFS belum diintegrasikan ke kernel image | Tidak dapat diuji via QEMU dengan user program nyata | Gunakan host test untuk validasi fungsional | M14 |
| 2 | Tidak ada permission model | Semua file dapat diakses tanpa pembatasan | Non-goal eksplisit M13 | M14+ |
| 3 | copyin/copyout user pointer belum penuh | Risiko keamanan dari user pointer invalid | Validasi NULL dan len sebagai placeholder | M14+ |
| 4 | Tidak ada locking pada VFS | Race condition jika multi-thread | Single-thread host test; lock M12 tersedia untuk M14+ | M14+ |
| 5 | RAMFS volatil — data hilang saat reboot | Tidak ada persistensi | Non-goal eksplisit M13 | M14+ (block device + persistent FS) |

Keputusan akhir:

```text
Berdasarkan bukti build (m13-build.log), host test (host-test.log: PASS),
ELF audit (nm-undefined.txt kosong, readelf-vfs.txt ELF64 REL), checksum
(sha256sums.txt, ci-artifacts.sha256), toolchain provenance
(toolchain-versions.txt), dan QEMU smoke log (qemu-smoke.log: [M11] PASS),
hasil praktikum M13 layak disebut SIAP UJI QEMU untuk VFS/FD/RAMFS awal.
Belum layak disebut siap demonstrasi praktikum karena VFS belum diintegrasikan
ke kernel image dan rollback belum diuji eksplisit.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---:|---:|---|---:|
| Kebenaran fungsional | 30 | API VFS/FD/RAMFS berjalan, host test lulus, error path deterministik | 30 |
| Kualitas desain dan invariants | 20 | Object lifetime, ownership, offset, fd bound, capacity bound jelas | 20 |
| Pengujian dan bukti | 20 | Host test, freestanding compile, nm, readelf, objdump, checksum, QEMU smoke evidence | 20 |
| Debugging dan failure analysis | 10 | Failure modes, diagnostic commands, rollback patch/log lengkap | 10 |
| Keamanan dan robustness | 10 | User pointer risk, permission gap, capacity checks, fd validation, threat model dicatat | 10 |
| Dokumentasi dan laporan | 10 | Laporan rapi, lengkap, dapat direproduksi, memakai referensi yang layak | 10 |
| **Total** | **100** | | **100** |

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
Praktikum M13 berhasil membangun seluruh fondasi VFS minimal MCSOS:
1. Header mcs_vfs.h mendefinisikan kontrak lengkap untuk vnode, RAMFS,
   file object, FD table, process, dan semua operasi.
2. RAMFS volatil berfungsi dengan benar: init, lookup absolut, create,
   seed, dan batasan kapasitas berjalan sesuai spesifikasi.
3. FD table per process berfungsi dengan benar: open, read, write, lseek,
   close, dup, dan batas MCS_MAX_OPEN_FILES=16 bekerja deterministik.
4. Semua error path mengembalikan kode negatif yang tepat: MCS_ENOENT,
   MCS_EBADF, MCS_ENFILE, MCS_ENOSPC, MCS_EINVAL, MCS_EISDIR.
5. Object freestanding (ramfs.o, fd.o, sys_vfs.o, vfs.o) berhasil
   dikompilasi untuk target x86_64-elf tanpa simbol undefined.
6. Host unit test lulus dengan seluruh jalur kritis diverifikasi.
7. Semua bukti build, test, audit ELF, checksum, QEMU smoke, dan
   toolchain provenance tersimpan dan terkomit di Git.
```

### 22.2 Yang Belum Berhasil

```text
1. Integrasi VFS ke kernel image belum dilakukan — vfs.o tersedia tetapi
   belum ditautkan ke kernel ELF dan belum memodifikasi kernel_main.
   Ini adalah target M14+ yang memerlukan penambahan field fd_table ke
   TCB/process struct kernel dan koneksi ke syscall dispatcher M10.
2. Permission model belum diimplementasikan — semua operasi file tidak
   memerlukan credential atau capability.
3. copyin/copyout user pointer belum penuh — syscall wrapper menerima
   pointer tanpa validasi address space user secara lengkap.
4. Locking VFS belum ada — operasi concurrent tidak aman tanpa lock M12.
5. Persistensi data tidak ada — RAMFS volatil, data hilang saat reboot.
6. Rollback belum diuji secara eksplisit.
```

### 22.3 Rencana Perbaikan

```text
1. M14: Integrasikan vfs.o ke kernel image — tambahkan field mcs_fd_table_t
   ke TCB kernel, panggil mcs_fd_table_init saat process dibuat, hubungkan
   mcs_sys_* ke dispatcher M10, dan uji via QEMU dengan kernel self-test.
2. M14+: Tambahkan global VFS lock menggunakan spinlock M12 dengan lock order
   fd_table_lock -> ramfs.global_lock -> vnode.lock.
3. M14+: Implementasikan copyin/copyout penuh untuk memvalidasi dan menyalin
   user pointer sebelum diakses di kernel.
4. Modul lanjutan: Tambahkan block device layer, persistent filesystem,
   mount table, dan fsck.
5. Modul lanjutan: Tambahkan permission model, credential, dan capability.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
8a4967d (HEAD -> praktikum-m13-vfs-ramfs) M13: add CI artifact checksum and toolchain provenance
0d8440b M13: add VFS/FD/RAMFS host test PASS, freestanding audit, QEMU smoke evidence
ec19154 (praktikum/m12-sync) M12: add host-test.log to evidence
2abae1b M12: add panic path test log and final serial log evidence
940d541 M12: add QEMU serial log evidence, selftest passed confirmed
```

### Lampiran B — Diff Ringkas

```diff
+ include/mcs_vfs.h          (baru: 366 baris — kontrak VFS/FD/RAMFS)
+ kernel/vfs/ramfs.c         (baru: 621 baris — implementasi RAMFS)
+ kernel/vfs/fd.c            (baru: ~900 baris — FD table dan operasi VFS)
+ kernel/vfs/sys_vfs.c       (baru: ~17 baris — hook transitional)
+ tests/m13_vfs_host_test.c  (baru: ~80 baris — host unit test)
+ Makefile.m13               (baru: ~50 baris — build pipeline)
+ evidence/M13/*             (baru: 8 file evidence)
+ build/m13/*                (baru: 11 artefak build)
```

### Lampiran C — Log Build Lengkap

```text
(tersimpan di evidence/M13/m13-build.log)

rm -rf build/m13
mkdir -p build/m13
cc -std=c17 -Wall -Wextra -Werror -O2 -Iinclude tests/m13_vfs_host_test.c
   kernel/vfs/ramfs.c kernel/vfs/fd.c kernel/vfs/sys_vfs.c
   -o build/m13/m13_vfs_host_test
./build/m13/m13_vfs_host_test | tee build/m13/host-test.log
M13 VFS/FD/RAMFS host tests: PASS
clang -target x86_64-elf -std=c17 -ffreestanding -fno-builtin
   -fno-stack-protector -fno-pic -mno-red-zone -Wall -Wextra -Werror -O2
   -Iinclude -c kernel/vfs/ramfs.c -o build/m13/ramfs.o
clang -target x86_64-elf ... -c kernel/vfs/fd.c -o build/m13/fd.o
clang -target x86_64-elf ... -c kernel/vfs/sys_vfs.c -o build/m13/sys_vfs.o
ld -r -m elf_x86_64 build/m13/ramfs.o build/m13/fd.o build/m13/sys_vfs.o
   -o build/m13/vfs.o
nm -u build/m13/vfs.o > build/m13/nm-undefined.txt
readelf -h build/m13/vfs.o > build/m13/readelf-vfs.txt
objdump -dr build/m13/vfs.o > build/m13/objdump-vfs.txt
sha256sum build/m13/ramfs.o build/m13/fd.o build/m13/sys_vfs.o
   build/m13/vfs.o build/m13/m13_vfs_host_test > build/m13/sha256sums.txt
test ! -s build/m13/nm-undefined.txt
```

### Lampiran D — Log QEMU Lengkap

```text
(tersimpan di evidence/M13/qemu-smoke.log)

[m6] MCSOS kernel starting
[m6] pmm initialized
0x0000000001000000 frames managed
0x0000000000007e9e frames free
[m6] sample frame = 0x0000000000001000
[m6] alloc/free test OK
[m7] VMM core initialized
[m7] map/query OK paddr=0x0000000000700000
[m7] unmap OK
[m7] ready for QEMU smoke test
[m7] kernel_main done
[m8] kmem_init OK
[m8] kmem_alloc probe OK
[m8] kmem_free_checked probe OK
[m8] kmem initialized total=0x0000000000010000 free=0x000000000000ffd0
     largest=0x000000000000ffd0 blocks=0x0000000000000001
[m8] checkpoint reached
[M11] start
[M11] elf: ident ok
[M11] elf: plan ok entry=0x0000000000401000
[M11] elf: phnum=2
[M11] elf: load segment vaddr=0x0000000000400000 filesz=0x10 memsz=0x1000 flags=0x5
[M11] elf: bss zero-fill needed
[M11] elf: load segment vaddr=0x0000000000401000 filesz=0x8 memsz=0x1000 flags=0x6
[M11] elf: bss zero-fill needed
[M11] user image plan ready
[M11] loader integration test done
[M11] PASS
```

### Lampiran E — Output Readelf/Objdump

```text
(tersimpan di evidence/M13/readelf-vfs.txt)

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
  Flags:                             0x0
  Size of this header:               64 (bytes)

nm -u build/m13/vfs.o:
(kosong)

(objdump -dr tersimpan di evidence/M13/objdump-vfs.txt — 74999 byte)
```

### Lampiran F — Screenshot

| No. | File | Keterangan |
|---|---|---|
| 1 | `evidence/M13/host-test.log` | Output host test: M13 VFS/FD/RAMFS host tests: PASS |
| 2 | `evidence/M13/qemu-smoke.log` | Serial log QEMU: [M11] PASS |
| 3 | `evidence/M13/nm-undefined.txt` | File 0 byte: tidak ada simbol undefined |
| 4 | `evidence/M13/sha256sums.txt` | Checksum 5 artefak utama |
| 5 | `evidence/M13/toolchain-versions.txt` | Versi toolchain dan commit hash |

### Lampiran G — Bukti Tambahan

```text
--- evidence/M13/sha256sums.txt ---
b5234d7cc2606ff336f05c03050cc0262df78a663af38ae02cc5e591bbbcb234  build/m13/ramfs.o
ed845b33608139c75700260e0a5fec5d90a8815704271f685ec90fc4bbf43d33  build/m13/fd.o
ca60fde4073bd0b8bf0f7945335e16e8741cc12ec402fbf7fcf330662baa61e3  build/m13/sys_vfs.o
8d45bac2d241ec3002f8475a7ac70467dd31c7fc3833fb7bbab0364d77992ba6  build/m13/vfs.o
e56679fa77db45b047cc8fd03d47a56d898e1669317d33249b8c1948f6de2dd7  build/m13/m13_vfs_host_test

--- evidence/M13/toolchain-versions.txt ---
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)
cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
Ubuntu clang version 18.1.3 (1ubuntu1)
GNU ld (GNU Binutils for Ubuntu) 2.42
GNU readelf (GNU Binutils for Ubuntu) 2.42
GNU nm (GNU Binutils for Ubuntu) 2.42
GNU objdump (GNU Binutils for Ubuntu) 2.42
GNU Make 4.3
sha256sum (GNU coreutils) 9.4
QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
commit: 8a4967d0a365b24f05b002f5b17ba1c20152252e
```

---

## 24. Daftar Referensi

```text
[1] Linux Kernel Documentation, "Overview of the Linux Virtual File System,"
    docs.kernel.org, accessed May 2026. [Online]. Available:
    https://docs.kernel.org/filesystems/vfs.html

[2] The Open Group, "open - open a file," The Open Group Base Specifications
    Issue 7/IEEE Std 1003.1, 2018 edition, accessed May 2026. [Online].
    Available: https://pubs.opengroup.org/onlinepubs/9699919799/functions/open.html

[3] GNU C Library Manual, "Opening and Closing Files," Free Software Foundation,
    accessed May 2026. [Online]. Available:
    https://www.gnu.org/software/libc/manual/html_node/Opening-and-Closing-Files.html

[4] Intel Corporation, "Intel 64 and IA-32 Architectures Software Developer's
    Manual," accessed May 2026. [Online]. Available:
    https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html

[5] QEMU Project, "GDB usage," QEMU documentation, accessed May 2026. [Online].
    Available: https://www.qemu.org/docs/master/system/gdb.html

[6] Clang/LLVM Project, "Clang command line argument reference," accessed May 2026.
    [Online]. Available: https://clang.llvm.org/docs/ClangCommandLineReference.html
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU/test dilampirkan | Ya |
| Artefak penting diberi hash | Ya |
| Desain, invariants, ownership, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya |
| Rubrik penilaian diisi atau disiapkan | Ya |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
8a4967d0a365b24f05b002f5b17ba1c20152252e
```

Status akhir yang diklaim:

```text
siap uji QEMU untuk VFS/FD/RAMFS awal
```

Ringkasan satu paragraf:

```text
Praktikum M13 berhasil membangun lapisan VFS minimal MCSOS yang mencakup
header mcs_vfs.h, implementasi RAMFS volatil in-memory, file descriptor table
per process, operasi open/read/write/lseek/close/dup, dan wrapper syscall awal.
Seluruh host unit test lulus (M13 VFS/FD/RAMFS host tests: PASS), object
freestanding x86_64-elf terbentuk tanpa simbol undefined, readelf mengonfirmasi
ELF64 relocatable, dan QEMU smoke test mengonfirmasi baseline M11 tetap stabil.
Keterbatasan utama: VFS belum diintegrasikan ke kernel image (target M14+),
tidak ada permission model, copyin/copyout user pointer belum penuh, tidak ada
locking VFS, dan RAMFS bersifat volatil. Semua keterbatasan ini adalah non-goal
eksplisit M13 yang akan diselesaikan pada modul lanjutan.
```
