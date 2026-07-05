# Laporan Praktikum M8 — Kernel Heap Awal dan Allocator Dinamis MCSOS

## 1. Sampul

- **Judul praktikum**: Praktikum M8 — Kernel Heap Awal dan Allocator Dinamis
- **Nama mahasiswa**: [Muhamad Alfan Maulana]
- **NIM**: [25832072011]
- **Kelas**: [PTI 1 A]
- **Dosen**: Muhaemin Sidiq, S.Pd., M.Pd.
- **Program Studi**: Pendidikan Teknologi Informasi
- **Institusi**: Institut Pendidikan Indonesia
- **Tanggal**: 17 Mei 2025

---

## 2. Tujuan

Tujuan teknis M8 adalah membangun kernel heap awal berbasis first-fit free-list allocator di atas arena statik `.bss`, mengintegrasikannya ke dalam `kernel_main` MCSOS setelah PMM dan VMM diinisialisasi, serta membuktikan kebenaran allocator melalui host unit test, audit freestanding object, dan QEMU serial log. Tujuan konseptual M8 adalah memahami pemisahan tanggung jawab antara PMM (frame fisik), VMM (pemetaan virtual), dan kernel heap (objek byte), serta memahami invariant allocator, failure mode, dan batasan penggunaan dari interrupt context maupun SMP.

---

## 3. Dasar Teori Ringkas

**PMM (Physical Memory Manager)** mengelola frame fisik 4 KiB menggunakan bitmap. PMM tidak mengetahui struktur objek di atasnya; ia hanya mengalokasikan dan membebaskan frame.

**VMM (Virtual Memory Manager)** memetakan alamat virtual ke alamat fisik melalui page table x86_64 4-level. VMM mengontrol atribut halaman seperti present, writable, dan user/supervisor, tetapi tidak mengetahui ukuran objek heap.

**Kernel heap** berada di lapisan atas VMM. Ia mengelola objek berukuran byte di dalam arena virtual yang sudah terpetakan. M8 mengimplementasikan **first-fit free-list allocator**: setiap blok memiliki header metadata (`kmem_block_t`) yang menyimpan magic, ukuran payload, status free/used, serta pointer `prev` dan `next` ke blok tetangga.

**Split** dilakukan saat blok yang ditemukan lebih besar dari yang diminta dan sisa ruang cukup untuk blok baru (≥ `KMEM_MIN_SPLIT` = 32 byte). **Coalesce** dilakukan saat `kmem_free_checked` dipanggil: blok yang baru dibebaskan digabungkan dengan blok free di kanan dan kiri jika bertetangga secara fisik.

**Alignment 16 byte** diperlukan karena prosesor x86_64 mengharuskan beberapa instruksi (SSE, ABI call) mengakses data pada batas 16 byte. Payload setiap alokasi dijamin aligned 16 byte melalui `kmem_align_up_ptr`.

**Double free** adalah kondisi ketika pointer yang sudah dibebaskan dibebaskan lagi. Tanpa deteksi, metadata blok akan rusak dan menyebabkan heap corruption. `kmem_free_checked` menolak double free dengan memeriksa flag `block->free`.

**Freestanding C** adalah lingkungan kompilasi tanpa libc. Kernel tidak boleh memanggil `malloc`, `free`, `printf`, atau `memset` dari libc. Semua helper ditulis sendiri, dan kompilasi menggunakan flag `-ffreestanding -fno-builtin`.

---

## 4. Lingkungan

| Komponen | Versi |
|---|---|
| Host OS | Windows 11 (WSL 2) |
| WSL Distro | Ubuntu 24.04.4 LTS (Noble Numbat) |
| Kernel Linux WSL | 6.6.87.2-microsoft-standard-WSL2 |
| Compiler | Ubuntu Clang 18.1.3 |
| Linker | Ubuntu LLD 18.1.3 |
| Make | GNU Make 4.3 |
| QEMU | QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| GDB | GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1 |
| Commit hash (M8) | 6a90dd3 |

---

## 5. Desain

### 5.1 Hubungan PMM, VMM, dan Kernel Heap

```
+-------------------+
|   Kernel Heap M8  |  kmem_alloc / kmem_free_checked
|  (byte allocator) |  Arena: m8_boot_heap[65536] di .bss
+-------------------+
         |
         | arena sudah present & writable
         v
+-------------------+
|      VMM M7       |  vmm_map_page / vmm_query_page / vmm_unmap_page
|  (page mapping)   |  Page table x86_64 4-level
+-------------------+
         |
         | frame fisik
         v
+-------------------+
|      PMM M6       |  pmm_alloc_frame / pmm_free_frame
| (frame allocator) |  Bitmap 4 KiB per frame
+-------------------+
```

### 5.2 Struktur `kmem_block_t`

```c
typedef struct kmem_block {
    uint64_t        magic;     /* KMEM_MAGIC = 0x4d43534f53484541 */
    size_t          size;      /* ukuran payload (bukan termasuk header) */
    int             free;      /* 1 = bebas, 0 = terpakai */
    uint32_t        reserved;
    uint64_t        reserved2;
    struct kmem_block *prev;
    struct kmem_block *next;
} kmem_block_t;
```

Header di-align 16 byte. Payload langsung mengikuti header. Pointer yang dikembalikan `kmem_alloc` adalah alamat payload, bukan alamat header.

### 5.3 Invariant Allocator

1. `g_heap_base <= block_header < g_heap_end` untuk setiap blok.
2. Setiap blok aktif memiliki `magic == KMEM_MAGIC`.
3. Payload yang dikembalikan `kmem_alloc` aligned 16 byte.
4. `block->size` menyatakan kapasitas payload, bukan ukuran header.
5. Setiap blok berstatus tepat satu: free atau used.
6. Dua blok free bertetangga harus dapat dicoalesce saat `kmem_free_checked`.
7. `kmem_free_checked(NULL)` adalah no-op sukses.
8. Double free ditolak dengan nilai balik negatif.
9. Pointer di luar arena ditolak dengan nilai balik negatif.
10. Tidak ada dependensi libc pada object kernel freestanding.
11. `kmem_validate()` harus lulus setelah setiap operasi pada jalur uji.
12. Allocator belum reentrant dan belum SMP-safe; penggunaan dari interrupt handler dilarang.

### 5.4 Error Path

- `kmem_init`: gagal jika `base == NULL`, arena terlalu kecil, atau alignment gagal → return negatif.
- `kmem_alloc`: gagal jika belum diinisialisasi, `bytes == 0`, atau tidak ada blok cukup besar → return `NULL`.
- `kmem_free_checked`: gagal jika pointer `NULL` (no-op), di luar arena, tidak aligned, magic rusak, atau double free → return negatif.
- Jika `kmem_validate()` gagal setelah operasi → `kernel_panic`.

### 5.5 Batasan IRQ dan SMP

Allocator M8 tidak memiliki lock. Pemanggilan dari interrupt handler atau core lain dapat menyebabkan race condition pada linked list blok. Untuk M8, pemanggilan dari IRQ context dilarang. SMP-safety akan ditangani pada modul lanjutan dengan mekanisme spinlock atau per-CPU allocator.

---

## 6. Langkah Kerja

### 6.1 Persiapan Branch dan Struktur

```bash
git switch -c praktikum-m8-kernel-heap
mkdir -p include/mcsos kernel/mm tests scripts build/m8
```

### 6.2 Implementasi File M8

File yang dibuat atau dimodifikasi:

| File | Keterangan |
|---|---|
| `include/mcsos/kmem.h` | Header API publik allocator |
| `kernel/mm/kmem.c` | Implementasi first-fit free-list allocator |
| `tests/test_kmem.c` | Host unit test: alloc/free, calloc, double free, coalesce |
| `scripts/check_m8_kmem.sh` | Script preflight otomatis |
| `Makefile` | Target `m8-kmem-host-test`, `m8-kmem-freestanding`, `m8-audit`, `m8-all` |

### 6.3 Integrasi ke Kernel MCSOS

File kernel yang dimodifikasi untuk integrasi QEMU:

| File | Perubahan |
|---|---|
| `mcsos/include/kmem.h` | Copy dari `include/mcsos/kmem.h`, ganti `<stdint.h>` dengan `"types.h"` |
| `mcsos/include/types.h` | Tambah `uintptr_t`, `UINTPTR_MAX`, `SIZE_MAX` |
| `mcsos/src/kmem.c` | Copy dari `kernel/mm/kmem.c`, ganti include path |
| `mcsos/src/kernel.c` | Tambah `m8_heap_bootstrap()` dan panggilannya di `kernel_main` |
| `mcsos/Makefile` | Tambah `build/kmem.o` ke `KERNEL_OBJS` |

**Alasan teknis**: `mcsos/include/types.h` mendefinisikan tipe sendiri tanpa `<stdint.h>` standar untuk menghindari konflik di lingkungan freestanding. Penambahan `uintptr_t` dan `UINTPTR_MAX` diperlukan karena `kmem.c` menggunakan keduanya untuk pointer arithmetic.

### 6.4 Urutan Pemanggilan di `kernel_main`

```c
void kernel_main(void) {
    serial_init();
    kernel_memory_init(regions, ...);  /* PMM M6 */
    kernel_vmm_init();                 /* VMM M7 */
    m8_heap_bootstrap();               /* Heap M8 — setelah PMM & VMM siap */
    while (1) { __asm__ volatile("hlt"); }
}
```

Urutan ini wajib: heap bootstrap dipanggil setelah PMM dan VMM siap karena arena `.bss` harus sudah terpetakan, dan `kernel_panic` (dipakai sebagai fallback) membutuhkan serial sudah aktif.

### 6.5 Build dan Verifikasi

```bash
# Host unit test
make m8-kmem-host-test

# Audit freestanding object
make m8-audit

# Build ISO kernel
cd mcsos && make clean && make build/mcsos.iso

# QEMU smoke test
make run-qemu-smoke 2>&1 | tee ../build/m8/qemu_m8.log
```

---

## 7. Hasil Uji

| Uji | Perintah | Hasil | Bukti |
|---|---|---|---|
| Host unit test | `make m8-kmem-host-test` | **PASS** | `build/m8/test_kmem.log` |
| Freestanding compile | `make m8-kmem-freestanding` | **PASS** | `build/m8/kmem.freestanding.o` |
| Unresolved symbol | `nm -u build/m8/kmem.freestanding.o` | **Kosong** | `build/m8/nm_u.txt` |
| ELF audit | `readelf -h build/m8/kmem.freestanding.o` | **ELF64 x86-64** | `build/m8/readelf_h.txt` |
| QEMU serial log | `make run-qemu-smoke` | **PASS** | `build/m8/qemu_m8.log` |

**Output QEMU (ringkasan)**:
```
[m6] MCSOS kernel starting
[m6] pmm initialized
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
```

Statistik heap: total = 65536 byte (64 KiB), free = 65488 byte (berkurang 48 byte karena header blok pertama), 1 blok free setelah probe alloc/free dicoalesce kembali.

**Readiness Gates Final**:

| Gate | Deskripsi | Status |
|---|---|---|
| G0 | Freestanding compile | ✅ PASS |
| G1 | Host unit test | ✅ PASS |
| G2 | `nm -u` kosong | ✅ PASS |
| G3 | ELF64 x86-64 | ✅ PASS |
| G4 | QEMU serial log | ✅ PASS |
| G5 | Laporan | ✅ Dokumen ini |
| G6 | Git commit | ✅ `6a90dd3` |

---

## 8. Analisis

### 8.1 Keberhasilan

Allocator berhasil dikompilasi sebagai freestanding object tanpa dependensi libc, dibuktikan oleh `nm -u` yang kosong. Host unit test mencakup empat skenario: alokasi dan pembebasan dasar, `kmem_calloc` dengan zero-fill dan overflow guard, penolakan double free, serta fragmentasi dan coalescing. Semua lulus.

Integrasi ke kernel MCSOS berhasil tanpa merusak M6 dan M7. Serial log QEMU menunjukkan PMM, VMM, dan heap berjalan dalam urutan yang benar.

### 8.2 Bug yang Ditemukan dan Diperbaiki

| Bug | Penyebab | Perbaikan |
|---|---|---|
| `kmem.c` gagal compile di `mcsos/` | Include path `"mcsos/kmem.h"` tidak valid di dalam `mcsos/src/` | Ganti menjadi `"kmem.h"` |
| Konflik typedef `uint64_t` | `kmem.h` menarik `<stdint.h>` standar yang bentrok dengan `types.h` mcsos | Ganti `#include <stdint.h>` dengan `#include "types.h"` |
| `uintptr_t` tidak terdefinisi | `types.h` mcsos tidak mendefinisikan `uintptr_t` dan `UINTPTR_MAX` | Tambahkan typedef dan makro ke `types.h` |
| `m8_heap_bootstrap` dipanggil sebelum definisi | `cat >>` menambahkan fungsi setelah `kernel_main`, sehingga compiler melihat pemanggilan sebelum definisi | Tambahkan forward declaration `static void m8_heap_bootstrap(void);` |
| `kernel/main.c` corrupt akibat heredoc terpotong | Sesi heredoc tidak selesai dengan benar | File tidak dipakai dalam build kernel aktif (mcsos); tidak berdampak pada hasil |

### 8.3 Observasi Statistik Heap

Total heap 65536 byte (64 KiB). Setelah init, free = 65488 byte, artinya header pertama mengonsumsi 48 byte. Ini sesuai dengan `sizeof(kmem_block_t)` yang di-align 16 byte. Setelah probe `kmem_alloc(128)` dan `kmem_free_checked`, blok kembali menjadi 1 blok free berkat coalescing — membuktikan coalesce bekerja benar.

---

## 9. Keamanan dan Reliability

**Double free**: Ditolak oleh `kmem_free_checked` melalui pemeriksaan `block->free`. Nilai balik negatif memungkinkan pemanggil mendeteksi kesalahan. Diuji oleh `test_double_free_rejected`.

**Use-after-free**: Tidak dideteksi secara aktif pada M8 karena tidak ada poison pattern. Residual risk: setelah blok dibebaskan, data lama masih ada di memori hingga ditimpa alokasi berikutnya. Poison pattern (`0xDEAD...`) dapat ditambahkan sebagai pengayaan M9.

**Heap overflow**: Tidak ada red-zone pada M8. Overflow ke header blok berikutnya akan merusak magic dan menyebabkan `kmem_validate()` gagal pada operasi berikutnya. Deteksi bersifat reaktif, bukan proaktif.

**Integer overflow pada `kmem_calloc`**: Dicegah dengan pemeriksaan `count != 0 && bytes > SIZE_MAX / count` sebelum perkalian. Diuji oleh `test_calloc_and_overflow`.

**Metadata corruption**: `kmem_validate()` memeriksa magic, urutan pointer, dan batas arena untuk setiap blok. Jika korupsi terdeteksi, nilai balik negatif memicu panic path di kernel.

**Fragmentasi**: First-fit rentan terhadap fragmentasi eksternal karena blok kecil di awal list dapat memenuhi permintaan kecil namun meninggalkan "lubang" yang tidak berguna untuk permintaan besar. Coalescing memitigasi fragmentasi internal. `largest_free` dalam `kmem_stats_t` membantu mendiagnosis fragmentasi.

**Batasan IRQ/SMP**: Allocator M8 tidak memiliki lock. Pemanggilan dari interrupt handler atau dari core kedua akan menyebabkan race condition pada linked list. Untuk M8, batasan ini diterima karena kernel berjalan single-core tanpa preemption. SMP-safety menjadi target modul lanjutan.

---

## 10. Failure Modes dan Rollback

### 10.1 Failure Mode yang Terjadi

| Failure mode | Gejala | Penanganan |
|---|---|---|
| Konflik `stdint.h` vs `types.h` | Error kompilasi `typedef redefinition` | Ganti include ke `"types.h"` lokal |
| `uintptr_t` tidak dikenal | Error `use of undeclared identifier` | Tambahkan typedef ke `types.h` |
| Include path salah di `kmem.c` | `fatal error: 'mcsos/kmem.h' file not found` | Ganti path menjadi `"kmem.h"` |
| Fungsi dipanggil sebelum definisi | Error `static declaration follows non-static` | Tambahkan forward declaration |

### 10.2 Prosedur Rollback

Jika integrasi ke `mcsos/` menyebabkan boot gagal, langkah rollback adalah:

1. Nonaktifkan panggilan `m8_heap_bootstrap()` dari `kernel_main` dengan mengomentarinya.
2. Jalankan `cd mcsos && make clean && make build/mcsos.iso && make run-qemu-smoke` untuk memverifikasi M6/M7 masih sehat.
3. Jika M6/M7 sehat tetapi M8 gagal, bug ada pada integrasi heap; host unit test yang lulus menunjukkan algoritma allocator sendiri benar.
4. Untuk rollback penuh: `git restore mcsos/src/kernel.c` kemudian rebuild.

Log failure disimpan sebagai bagian dari lampiran; tidak dihapus sesuai panduan.

---

## 11. Kesimpulan

### 11.1 Yang Berhasil

- First-fit free-list allocator dengan split, coalesce, alignment 16 byte, validasi magic, dan statistik heap berhasil diimplementasikan dalam C17 freestanding.
- Host unit test mencakup empat skenario dan lulus seluruhnya.
- Object freestanding bebas dari dependensi libc (`nm -u` kosong), berbentuk ELF64 x86-64.
- Integrasi ke kernel MCSOS menghasilkan serial log QEMU yang menampilkan statistik heap setelah PMM dan VMM siap.
- M6 dan M7 tidak rusak; urutan boot PMM → VMM → heap berjalan benar.

### 11.2 Yang Belum Dilakukan

- Page-backed heap growth melalui PMM/VMM (pengayaan, bukan syarat wajib).
- Poison pattern untuk mendeteksi use-after-free.
- Red-zone untuk mendeteksi heap overflow secara proaktif.
- Lock untuk single-CPU preemption-disabled context.
- QEMU debug dengan GDB breakpoint di `kmem_init` (tidak diperlukan karena tidak ada hang).

### 11.3 Rencana M9

M9 akan membangun di atas heap M8. Heap dapat digunakan untuk mengalokasikan struktur proses awal, descriptor file dasar, atau node antrian scheduler. Sebelum heap dipakai subsistem lebih tinggi, `kmem_validate()` harus dipastikan lulus dan panic path harus terbaca. SMP-safety dan page-backed growth dapat dipertimbangkan jika M7 terbukti stabil di hardware target.

---

## 12. Readiness Review

**Status: Siap demonstrasi praktikum terbatas.**

Alasan berbasis bukti:
- G0–G4 dan G6 semua PASS (lihat bagian 7).
- Host unit test lulus: `M8 kmem host tests: PASS` tersimpan di `build/m8/test_kmem.log`.
- Audit freestanding: `nm -u` kosong, `readelf -h` menunjukkan ELF64 x86-64 relocatable.
- QEMU serial log menampilkan `[m8] kmem initialized` dengan statistik `total=0x10000 free=0xffd0 largest=0xffd0 blocks=0x1`, membuktikan heap aktif dan coalescing bekerja setelah probe alloc/free.
- Tiga commit M8 tersimpan di branch `praktikum-m8-kernel-heap` dengan hash `6a90dd3`.
- Laporan ini memuat desain, bukti build, analisis bug, failure mode, rollback, dan readiness review.

Status "siap produksi" atau "tanpa error" tidak diklaim. Residual risk meliputi: tidak ada deteksi use-after-free, tidak ada red-zone, belum SMP-safe, dan formatter log mencetak statistik sebagai hex karena `%zu` belum tersedia.

---

## 13. Pertanyaan Analisis

**1. Mengapa kernel heap tidak boleh langsung menggantikan PMM?**
PMM mengelola frame fisik 4 KiB sebagai unit terkecil. Kernel heap mengelola objek berukuran byte di atas virtual address yang sudah terpetakan. Jika heap langsung menggantikan PMM, kernel kehilangan kemampuan mengalokasikan frame fisik yang dibutuhkan untuk membuat page table baru, memetakan perangkat, atau membangun DMA buffer — karena heap tidak mengetahui alamat fisik frame dan tidak dapat memberikan frame yang belum dipetakan.

**2. Apa perbedaan tanggung jawab PMM, VMM, dan `kmem_alloc`?**
PMM bertanggung jawab memilih frame fisik yang usable dan menghindari tumpang tindih antar alokasi frame. VMM bertanggung jawab membuat entri page table yang memetakan virtual address ke frame fisik dengan atribut yang benar. `kmem_alloc` bertanggung jawab membagi arena virtual yang sudah terpetakan menjadi potongan-potongan berukuran byte untuk dipakai subsistem kernel seperti scheduler, VFS, atau driver.

**3. Mengapa payload allocator harus aligned?**
Prosesor x86_64 mengharuskan beberapa akses data berada pada batas alignment tertentu. SSE/AVX instructions membutuhkan alignment 16 byte. ABI System V x86_64 juga mengharuskan stack aligned 16 byte sebelum `call`. Akses tidak aligned dapat menyebabkan general protection fault atau performa yang sangat buruk pada platform yang memperbolehkannya. Alignment 16 byte pada payload memastikan alokasi aman untuk semua penggunaan umum kernel.

**4. Mengapa `kmem_free_checked(NULL)` dibuat sukses?**
Pola pemrograman defensif yang umum adalah memeriksa pointer sebelum free, tetapi banyak implementasi subsistem menghasilkan NULL ketika alokasi opsional tidak dilakukan. Menjadikan `free(NULL)` sebagai no-op sukses mengurangi boilerplate pengecekan di sisi pemanggil dan konsisten dengan konvensi `free()` POSIX. Tanpa ini, setiap pemanggil harus menulis `if (ptr) kmem_free_checked(ptr)` sebelum setiap pembebasan.

**5. Mengapa double free lebih baik ditolak daripada diabaikan?**
Double free yang diabaikan akan membebaskan blok yang sudah bebas, yang berarti blok tersebut dapat dialokasikan dua kali kepada dua pemanggil berbeda. Kedua pemanggil menulis ke region yang sama, menghasilkan data corruption yang sulit didiagnosis. Penolakan eksplisit dengan nilai balik negatif memungkinkan kernel mendeteksi bug lebih awal dan memicu panic sebelum kerusakan menyebar.

**6. Mengapa `kmem_validate()` O(n) masih dapat diterima pada praktikum ini?**
M8 adalah early kernel dengan jumlah blok yang kecil dan deterministik. `kmem_validate()` dijalankan hanya pada checkpoint (setelah init, setelah setiap free pada jalur uji) bukan pada jalur produksi yang panas. Prioritas praktikum adalah correctness, bukan throughput. Pada sistem produksi, validasi penuh O(n) akan diganti dengan pemeriksaan magic saja O(1) pada jalur cepat, dengan validasi penuh hanya saat debug atau panic.

**7. Apa risiko memanggil allocator dari interrupt handler pada M8?**
Allocator M8 tidak memiliki lock. Jika interrupt terjadi saat `kernel_main` sedang memodifikasi linked list blok (misalnya di tengah `kmem_split_if_useful`), interrupt handler yang memanggil `kmem_alloc` akan membaca atau memodifikasi list yang sedang tidak konsisten. Hasilnya adalah korupsi metadata blok, alokasi yang tumpang tindih, atau infinite loop dalam `kmem_validate`. Pada M8, solusinya adalah larangan absolut: tidak ada subsistem interrupt yang boleh memanggil `kmem_alloc`.

**8. Mengapa host unit test tidak cukup untuk membuktikan integrasi kernel benar?**
Host unit test berjalan di atas libc dengan address space yang sudah valid, stack besar, dan ABI yang berbeda dari kernel freestanding. Test tidak mencakup: apakah arena heap sudah terpetakan di lingkungan virtual kernel, apakah `sizeof(kmem_block_t)` identik di target x86_64 freestanding, apakah urutan init PMM/VMM/heap benar, dan apakah `serial_write` dapat dipanggil sebelum heap diinisialisasi. Hanya QEMU serial log yang membuktikan semua ini benar dalam lingkungan kernel sesungguhnya.

**9. Bagaimana CR2 dan page fault error code membantu debugging heap?**
Jika `kmem_alloc` menyebabkan page fault, CR2 menyimpan virtual address yang menyebabkan fault. Jika CR2 berada di sekitar alamat `m8_boot_heap`, artinya arena heap belum terpetakan atau metadata blok menyeberangi batas halaman yang belum present. Error code page fault memberikan informasi tambahan: bit P = 0 berarti halaman tidak present, bit W = 1 berarti write fault, bit U = 0 berarti fault dari kernel mode. Kombinasi keduanya memungkinkan diagnosis apakah masalah ada pada mapping VMM atau pada pointer arithmetic allocator.

**10. Jika `nm -u` menampilkan `memset`, apa konsekuensinya untuk kernel freestanding?**
`memset` dari libc tidak tersedia di lingkungan kernel freestanding. Linker kernel akan gagal dengan `undefined reference to memset`, atau jika toolchain menyediakan builtin, fungsi tersebut mungkin bergantung pada konvensi yang tidak berlaku di kernel (stack alignment, exception handling libc). Solusinya adalah menulis helper lokal seperti `kmem_memset` dan mengompilasi dengan `-ffreestanding -fno-builtin` agar compiler tidak menghasilkan panggilan implisit ke fungsi libc.

**11. Bagaimana first-fit dapat menyebabkan fragmentasi?**
First-fit selalu memilih blok pertama yang cukup besar, bukan blok terkecil yang cukup (best-fit). Akibatnya, blok-blok besar di awal list terus dipecah oleh permintaan kecil, meninggalkan banyak blok kecil yang tersebar di awal list. Permintaan besar berikutnya harus mencari lebih jauh ke akhir list atau gagal meski total free bytes cukup. Ini disebut fragmentasi eksternal. Coalescing memitigasi sebagian masalah ini dengan menggabungkan blok free bertetangga, tetapi tidak sepenuhnya menghilangkan fragmentasi jika pola alokasi tidak teratur.

**12. Kapan slab allocator lebih tepat daripada free-list umum?**
Slab allocator tepat ketika kernel perlu mengalokasikan banyak objek dengan ukuran yang sama secara berulang, misalnya `task_struct` untuk proses, `inode` untuk VFS, atau `socket` untuk jaringan. Slab allocator menyimpan objek-objek ini dalam cache terstruktur sehingga alokasi dan pembebasan menjadi O(1) tanpa perlu split/coalesce, dan metadata per-objek lebih kecil karena ukuran sudah diketahui. Free-list umum seperti M8 lebih tepat untuk alokasi objek beragam ukuran pada early kernel sebelum subsistem khusus siap.

**13. Apa bukti minimum sebelum heap boleh dipakai oleh scheduler atau VFS?**
Bukti minimum adalah: `kmem_validate()` lulus setelah `kmem_init`, alokasi dan pembebasan probe berhasil, statistik menunjukkan `total_bytes` dan `free_bytes` yang masuk akal, QEMU serial log mengonfirmasi heap aktif tanpa panic, dan tidak ada page fault selama operasi heap awal. Selain itu, subsistem yang akan menggunakan heap harus memastikan bahwa mereka tidak dipanggil dari interrupt context dan bahwa ukuran alokasi terbesar yang dibutuhkan tidak melebihi `largest_free` heap.

**14. Bagaimana prosedur rollback jika page-backed heap growth gagal di tengah mapping?**
Jika loop mapping VMM gagal pada iterasi ke-k dari N halaman yang dibutuhkan, frame-frame yang sudah dialokasikan pada iterasi 0 hingga k-1 harus dibebaskan satu per satu melalui `pmm_free_frame` dan di-unmap melalui `vmm_unmap_page`. State heap tidak boleh diperbarui sebelum semua halaman berhasil dipetakan. Jika rollback partial tidak berhasil (misalnya `vmm_unmap_page` gagal), situasi ini dicatat sebagai leaked frames dalam log dan kernel melanjutkan dengan heap yang lebih kecil dari yang direncanakan, bukan crash.

**15. Apa residual risk M8 yang harus dibawa ke modul berikutnya?**
Residual risk M8 yang harus didokumentasikan untuk M9: (a) tidak ada deteksi use-after-free — subsistem yang memakai pointer setelah free tidak akan terdeteksi; (b) tidak ada red-zone — overflow ke blok berikutnya hanya terdeteksi saat `kmem_validate()` dipanggil berikutnya; (c) tidak ada lock — penggunaan dari preemption-enabled context atau SMP akan merusak heap; (d) formatter log belum mendukung `%zu` sehingga statistik dicetak sebagai hex; (e) arena heap bersifat fixed-size — jika habis, `kmem_alloc` mengembalikan NULL dan tidak ada mekanisme pertumbuhan otomatis tanpa implementasi page-backed growth.

---

## 14. Lampiran

### A. Potongan Kode Penting — `m8_heap_bootstrap()`

```c
static void m8_heap_bootstrap(void) {
    int rc = kmem_init(m8_boot_heap, sizeof(m8_boot_heap));
    if (rc != 0) { panic("M8: kmem_init failed"); }
    serial_write("[m8] kmem_init OK\n");

    void *probe = kmem_alloc(128);
    if (probe == 0) { panic("M8: kmem_alloc probe failed"); }
    serial_write("[m8] kmem_alloc probe OK\n");

    if (kmem_free_checked(probe) != 0) { panic("M8: kmem_free_checked probe failed"); }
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
```

### B. QEMU Serial Log Lengkap (`build/m8/qemu_m8.log`)

```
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
```

### C. Git Log M8

```
6a90dd3 M8: update mcsos submodule pointer to include heap integration
3786fd7 M8: add early kernel heap allocator and QEMU integration
0b126a0 M8: integrate early heap into kernel_main
53ff484 M8: add early kernel heap allocator (host test PASS, freestanding audit PASS)
1367fbd M8: initial commit
```

### D. Referensi

[1] Intel Corporation, "Intel® 64 and IA-32 Architectures Software Developer Manuals," updated Apr. 6, 2026. Accessed: May 3, 2026. [Online]. Available: https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html

[2] Advanced Micro Devices, Inc., "AMD64 Architecture Programmer's Manual Volume 2: System Programming," Publication No. 24593, Rev. 3.44, Mar. 6, 2026. Accessed: May 3, 2026. [Online]. Available: https://docs.amd.com/v/u/en-US/24593_3.44_APM_Vol2

[3] The Linux Kernel Documentation, "Memory Allocation Guide." Accessed: May 3, 2026. [Online]. Available: https://docs.kernel.org/core-api/memory-allocation.html

[4] The Linux Kernel Documentation, "Memory Management Documentation." Accessed: May 3, 2026. [Online]. Available: https://docs.kernel.org/mm/index.html

[5] GNU Binutils Documentation, "Linker Scripts." Accessed: May 3, 2026. [Online]. Available: https://sourceware.org/binutils/docs/ld/Scripts.html

[6] Free Software Foundation, "GNU Make Manual," GNU Make 4.4.1 manual edition 0.77, Feb. 26, 2023. Accessed: May 3, 2026. [Online]. Available: https://www.gnu.org/software/make/manual/make.html

[7] QEMU Project, "GDB usage," QEMU documentation. Accessed: May 3, 2026. [Online]. Available: https://qemu-project.gitlab.io/qemu/system/gdb.html

[8] LLVM Project, "Clang command line argument reference." Accessed: May 3, 2026. [Online]. Available: https://clang.llvm.org/docs/ClangCommandLineReference.html
