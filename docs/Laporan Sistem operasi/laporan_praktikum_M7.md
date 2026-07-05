# Template Laporan Praktikum Sistem Operasi Lanjut — MCSOS

**Nama file laporan:** `laporan_praktikum_M7_[NIM].md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C17 freestanding dengan assembly minimal  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M7` |
| Judul praktikum | Virtual Memory Manager Awal, Page Table x86\_64, dan Page Fault Diagnostics pada MCSOS |
| Jenis pengerjaan | Individu |
| Nama mahasiswa | `[Nama Lengkap]` |
| NIM | `[NIM]` |
| Kelas | `[Kelas]` |
| Nama kelompok | — |
| Anggota kelompok | — |
| Tanggal praktikum | 2026-05-17 |
| Tanggal pengumpulan | 2026-05-17 |
| Repository | `~/mcsos` (path lokal WSL 2) |
| Branch | `m7-vmm` |
| Commit awal | `39cfd41` |
| Commit akhir | `3c95f7b` |
| Status readiness yang diklaim | `siap uji QEMU untuk Virtual Memory Manager awal` |

---

## 1. Sampul

# Laporan Praktikum M7
## Virtual Memory Manager Awal, Page Table x86\_64, dan Page Fault Diagnostics pada MCSOS

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| `[Nama Lengkap]` | `[NIM]` | `[Kelas]` | Individu |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**  
Program Studi Pendidikan Teknologi Informasi  
Institut Pendidikan Indonesia  
2025/2026

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri. Bantuan eksternal, referensi, generator kode, AI assistant, dokumentasi resmi, diskusi, atau sumber lain dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
- AI assistant (Claude/ChatGPT) digunakan untuk memperbaiki stray EOF pada Makefile dan
  debug error UINT64_MAX pada types.h. Perbaikan diverifikasi mandiri dengan make check-m7
  dan QEMU smoke test.
- Panduan M7 (OS_panduan_M7.md) digunakan sebagai referensi utama struktur vmm.h, vmm.c,
  dan test_vmm_host.c.
- Intel SDM dan AMD64 APM digunakan sebagai referensi arsitektur paging x86_64.
```

---

## 3. Tujuan Praktikum

1. Mengimplementasikan Virtual Memory Manager (VMM) awal berbasis page table 4-level x86\_64 (PML4 → PDPT → PD → PT) pada kernel MCSOS.
2. Menyediakan API VMM yang lengkap: `vmm_space_init`, `vmm_map_page`, `vmm_query_page`, dan `vmm_unmap_page`, dengan validasi canonical address dan alignment 4 KiB.
3. Menyediakan primitive arsitektural `invlpg`, `vmm_read_cr2`, `vmm_read_cr3`, dan `vmm_write_cr3` pada object freestanding tanpa unresolved symbol.
4. Membuktikan kebenaran fungsional VMM melalui host unit test deterministik (`test_vmm_host`), audit statis (`nm -u`, `objdump`), dan QEMU smoke test dengan log serial yang dapat dibaca.
5. Mengintegrasikan VMM ke dalam `kernel_main` sehingga log QEMU menampilkan marker `[m7] VMM core initialized`, `[m7] map/query OK`, dan `[m7] unmap OK`.

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang ditunjukkan |
|---|---|
| Menjelaskan translasi virtual address x86\_64 melalui 4 level page table | Implementasi `idx_pml4`, `idx_pdpt`, `idx_pd`, `idx_pt` pada `src/vmm.c` |
| Mengimplementasikan `vmm_is_canonical()` untuk validasi 48-bit | Host test menolak alamat non-canonical; disassembly vmm.o |
| Mengimplementasikan map, query, unmap halaman 4 KiB secara benar dan deterministik | `make check-m7` PASS; log `M7 VMM host tests PASS` |
| Menggunakan `invlpg` setelah unmap untuk invalidasi TLB | `grep -q "invlpg" build/vmm.objdump.txt` PASS |
| Menyediakan primitive CR3 pada freestanding object | `grep -q "cr3" build/vmm.objdump.txt` PASS |
| Mengintegrasikan VMM ke kernel dan memverifikasi via QEMU | Log QEMU menampilkan semua marker M7 |
| Mengelola build artefak dan commit dengan Git | 4 commit berurutan pada branch `m7-vmm` |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai praktikum sebelumnya |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum sebelumnya |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum sebelumnya |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum sebelumnya |
| M4 | Trap, exception, interrupt, timer | [x] selesai praktikum sebelumnya |
| M5 | PMM, VMM, page table, kernel heap | [x] selesai praktikum sebelumnya |
| M6 | PMM bitmap frame allocator | [x] selesai praktikum sebelumnya (M6) |
| **M7** | **Virtual Memory Manager awal, page table x86\_64, page fault diagnostics** | **[x] selesai praktikum — laporan ini** |
| M8 | VFS, file descriptor, ramfs | [ ] tidak dibahas |
| M9–M16 | Tahap lanjutan | [ ] tidak dibahas |

Batas cakupan praktikum:

```text
Termasuk: vmm.h, src/vmm.c, tests/test_vmm_host.c, scripts/grade_m7.sh, integrasi
kernel.c (kernel_vmm_init), pembaruan Makefile (target check-m7, vmm.o, run-qemu-smoke),
penambahan UINT64_MAX pada include/types.h.

Tidak termasuk (non-goals): aktivasi CR3 baru (pengayaan), user/kernel isolation penuh,
demand paging, copy-on-write, swapping, NUMA, PCID, 5-level paging, kernel heap penuh,
ASLR/KASLR, NXE/SMEP/SMAP enforcement penuh.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Virtual Memory Manager (VMM) adalah lapisan kernel yang bertanggung jawab membangun dan
mengelola struktur paging hardware. Pada M7, VMM awal menyediakan tiga operasi inti:
  - map: memetakan virtual address ke physical frame dengan flags tertentu.
  - query: membaca kembali mapping yang sudah ada.
  - unmap: menghapus mapping dan menginvalidasi entri TLB.

Perbedaan mendasar antara PMM (M6) dan VMM (M7):
  - PMM mengelola physical frame: menandai frame sebagai bebas/dipakai.
  - VMM membangun tabel paging: menentukan translasi virtual-ke-fisik yang dilihat CPU.

Page fault (exception vector 14) terjadi ketika CPU mencoba mengakses halaman yang tidak
present, proteksi dilanggar, atau reserved bit salah. CR2 menyimpan virtual address yang
menyebabkan fault; error code menjelaskan konteksnya (P, W/R, U/S, RSVD, I/D).
```

### 6.2 Konsep Arsitektur x86\_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| 4-level paging (PML4/PDPT/PD/PT) | Struktur utama yang dibangun VMM M7 | Implementasi `idx_pml4()` sampai `idx_pt()` di `src/vmm.c` |
| CR3 | Menyimpan alamat fisik PML4; primitive `read_cr3`/`write_cr3` | `grep -q "cr3" build/vmm.objdump.txt` PASS |
| TLB (Translation Lookaside Buffer) | Cache translasi virtual-fisik; harus diinvalidasi setelah unmap | `grep -q "invlpg" build/vmm.objdump.txt` PASS |
| Canonical address (48-bit) | Semua vaddr harus sign-extended dari bit 47; divalidasi sebelum map/unmap/query | `vmm_is_canonical()` diuji pada host test |
| CR2 | Menyimpan virtual address saat page fault | Primitif `vmm_read_cr2()` disediakan di vmm.h/vmm.c |
| PTE flags (P, W, U, G, NX) | Kontrol akses per halaman | `VMM_PTE_PRESENT`, `VMM_PTE_WRITABLE`, dll. di vmm.h |
| HHDM / direct map | Kernel perlu akses ke memori fisik page table melalui virtual address | Adapter `phys_to_virt` pada `struct vmm_space` |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding |
| Runtime | Tanpa hosted libc; types.h mendefinisikan `uint64_t`, `bool`, `size_t` secara manual |
| ABI | x86\_64 System V ABI untuk host test; freestanding untuk kernel target |
| Compiler flags kritis | `-ffreestanding -fno-builtin -fno-stack-protector -mno-red-zone -target x86_64-elf` |
| Risiko undefined behavior | Cast pointer fisik ke virtual melalui adapter eksplisit `phys_to_virt`; integer overflow pada PTE addr mask dicegah dengan `VMM_PTE_ADDR_MASK` |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Intel SDM | IA-32e paging, CR3, page-table entry format | Struktur 4-level paging dan flag PTE |
| [2] | AMD64 APM Vol. 2 | Long mode paging, canonical address | Validasi canonical address 48-bit |
| [3] | QEMU Documentation | GDB usage, `-s -S` flags | Debug workflow QEMU |
| [4] | Limine Bootloader | MemoryMapRequest, HhdmRequest | HHDM boundary dan phys_to_virt adapter |
| [7] | GNU ld manual | SECTIONS, MEMORY | Linker script layout |
| [9] | Clang command line reference | `-ffreestanding` | Freestanding compilation |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 — Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 |
| Target ISA | x86\_64 |
| Target ABI | x86\_64-elf |
| Emulator | QEMU 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| Firmware emulator | ISO + GRUB (grub-mkrescue via xorriso 1.5.6) |
| Debugger | GDB (tidak digunakan aktif pada M7; tersedia untuk pengayaan) |
| Build system | GNU Make |
| Bahasa utama | C17 freestanding |
| Assembly | Inline assembly (`__asm__ volatile`) melalui Clang |

### 7.2 Versi Toolchain

```text
uname -a:
Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC
Thu Jun 5 18:30:46 UTC 2025 x86_64 x86_64 x86_64 GNU/Linux

clang --version | head -1:
Ubuntu clang version 18.1.3 (1ubuntu1)

ld.lld --version | head -1:
Ubuntu LLD 18.1.3 (compatible with GNU linkers)

qemu-system-x86_64 --version | head -1:
QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/mcsos` |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | Ya |
| Remote repository | — (lokal) |
| Branch | `m7-vmm` |
| Commit hash awal (sebelum M7) | `39cfd41` |
| Commit hash akhir | `3c95f7b` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
mcsos/
├── include/
│   ├── types.h        ← ditambahkan UINT64_MAX
│   ├── pmm.h          ← dari M6, tidak diubah
│   └── vmm.h          ← BARU (M7)
├── src/
│   ├── pmm.c          ← dari M6, tidak diubah
│   ├── vmm.c          ← BARU (M7)
│   ├── kernel.c       ← diubah: tambah kernel_vmm_init()
│   ├── serial.c
│   ├── panic.c
│   ├── string.c
│   └── boot.S
├── tests/
│   ├── test_pmm_host.c ← dari M6
│   └── test_vmm_host.c ← BARU (M7)
├── scripts/
│   ├── check_m6_static.sh
│   └── grade_m7.sh    ← BARU (M7)
├── build/
│   ├── vmm.o
│   ├── kernel.elf
│   ├── mcsos.iso
│   ├── evidence/
│   │   ├── m7_make_check.log
│   │   ├── m7_vmm_objdump.txt
│   │   ├── m7_vmm_nm_undefined.txt
│   │   ├── m7_vmm_readelf_header.txt
│   │   └── m7_vmm_readelf_sections.txt
│   └── m7_qemu.log
├── Makefile           ← diubah: target check-m7, vmm.o, run-qemu-smoke diperbaiki
└── linker.ld
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan teknis | Risiko |
|---|---|---|---|
| `include/vmm.h` | Baru | Mendefinisikan API VMM, flag PTE, struct vmm\_space, vmm\_mapping | Rendah — header-only, tidak ada runtime state |
| `src/vmm.c` | Baru | Implementasi map/query/unmap 4-level page table, primitive CR3/invlpg | Sedang — akses pointer fisik melalui adapter; UB jika adapter null |
| `tests/test_vmm_host.c` | Baru | Host unit test deterministik untuk vmm\_map/query/unmap dan kasus error | Rendah — hanya dijalankan di host Linux, bukan kernel |
| `scripts/grade_m7.sh` | Baru | Mengotomatiskan check-m7, nm -u, objdump, grep invlpg/cr3 | Rendah — script bash read-only terhadap source |
| `include/types.h` | Ubah | Menambahkan `#define UINT64_MAX 0xffffffffffffffffULL` yang diperlukan vmm.h | Rendah — penambahan define tidak breaking |
| `src/kernel.c` | Ubah | Menambahkan `kernel_vmm_init()` dan integrasi VMM ke `kernel_main` | Sedang — kode berjalan di QEMU; bug bisa menyebabkan hang |
| `Makefile` | Ubah | Menambahkan target `check-m7`, `build/vmm.o`, `build/test_vmm_host`; memperbaiki duplikat `run-qemu-smoke`; mengganti log filename ke `m7_qemu.log`; menambahkan `vmm.o` ke `KERNEL_OBJS` | Sedang — perubahan build system bisa merusak target lama jika tidak hati-hati |

### 8.3 Ringkasan Diff

```bash
git log --oneline -5
```

```text
3c95f7b (HEAD -> m7-vmm) m7: fix QEMU log filename to m7_qemu.log
247653d m7: fix duplicate run-qemu-smoke target in Makefile
86ea4c9 m7: integrate VMM into kernel, QEMU smoke test PASS
76c18f4 m7: add VMM core, host unit test, grade script, and UINT64_MAX to types.h
39cfd41 (m6-pmm) m6: fix stray EOF and chmod in check_m6_static.sh
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
M6 telah menyediakan Physical Memory Manager berbasis bitmap yang dapat mengalokasikan dan
membebaskan physical frame 4 KiB. Namun kernel belum memiliki mekanisme untuk membangun
mapping virtual-to-physical yang dapat dikontrol secara eksplisit. Tanpa VMM:
  - Kernel tidak bisa membangun address space terpisah untuk proses.
  - Bug paging akan menjadi triple fault tanpa diagnosis yang jelas.
  - Primitive CR3 dan invlpg belum tersedia sebagai fungsi yang dapat diuji.

M7 menyelesaikan masalah ini dengan membangun library VMM yang:
  1. Dapat dikompilasi freestanding (tanpa libc).
  2. Dapat diuji secara deterministik di host Linux tanpa QEMU.
  3. Memberikan output serial yang jelas ketika diintegrasikan ke kernel.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Adapter `phys_to_virt` eksplisit pada `struct vmm_space` | Asumsi HHDM offset tetap di-hardcode | Eksplisit mencegah asumsi salah tentang HHDM; lebih mudah di-mock pada host test | Pemanggil wajib menyediakan adapter; tidak ada akses fisik implisit |
| Mengembalikan `VMM_ERR_EXISTS` jika leaf sudah present | Silent overwrite | Mencegah bug pemetaan ganda yang sulit di-debug; sesuai invariant VMM-I5 | Caller yang ingin re-map harus unmap dulu |
| `invlpg` sebagai no-op pada host test (`#ifdef MCSOS_HOST_TEST`) | Selalu compile inline asm | Agar host test dapat berjalan di Linux x86\_64 tanpa hak root atau context CR3 yang tidak valid | Tidak membuktikan invlpg berjalan di hardware; hanya membuktikan call-site ada |
| Aktivasi CR3 baru tidak diwajibkan (pengayaan) | Langsung switch CR3 setelah map | Menghindari triple fault akibat mapping kernel/stack/IDT belum lengkap | Kernel masih memakai page table bootloader; VMM M7 hanya sebagai library |
| Penambahan `UINT64_MAX` di `types.h` | Include `<stdint.h>` atau `<limits.h>` | Lingkungan freestanding tidak memiliki hosted header; definisi manual konsisten dengan pola types.h yang sudah ada | Harus dijaga konsistensi manual jika tipe berubah |

### 9.3 Arsitektur Ringkas

```
Kernel QEMU Boot
      │
      ▼
kernel_main()
      │
      ├─── kernel_memory_init()   ← dari M6: PMM bitmap allocator
      │         │
      │         └── pmm_alloc_frame / pmm_free_frame
      │
      └─── kernel_vmm_init()      ← BARU M7
                │
                ├── vmm_space_init(&kernel_vmm, root_paddr, ...)
                │         └── zero root PML4
                │
                ├── vmm_map_page(vaddr=0xFFFF800000..., paddr=0x700000, PRESENT|WRITABLE)
                │
                ├── vmm_query_page(vaddr) → paddr + flags → serial log
                │
                └── vmm_unmap_page(vaddr) → invlpg(vaddr)

Host Test Path (tanpa QEMU):
  test_vmm_host.c
      │
      └── mock alloc/free/phys_to_virt (malloc/free di host)
               │
               └── vmm_map_page / vmm_query_page / vmm_unmap_page
                        └── assert() berbasis C standard
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `vmm_space_init` | `kernel_vmm_init` / host test | `vmm.c` | `root_paddr` aligned 4 KiB; semua fn pointer non-null | `space->root_paddr` di-zero; siap menerima map | Jika null/unaligned → `VMM_ERR_INVAL` |
| `vmm_map_page` | kernel / test | `vmm.c` | `vaddr` canonical + aligned; `paddr` aligned; leaf belum present | PTE level PT terisi; frame intermediate dialokasikan jika perlu | `VMM_ERR_EXISTS` jika already mapped; `VMM_ERR_NOMEM` jika alloc gagal; `VMM_ERR_INVAL` jika canonical/alignment gagal |
| `vmm_query_page` | kernel / test | `vmm.c` | `vaddr` canonical + aligned | `out->paddr` dan `out->flags` terisi sesuai PTE | `VMM_ERR_NOT_FOUND` jika tidak present; `VMM_ERR_INVAL` jika validasi gagal |
| `vmm_unmap_page` | kernel / test | `vmm.c` | `vaddr` canonical + aligned; leaf present | PTE di-clear; `invlpg(vaddr)` dipanggil | `VMM_ERR_NOT_FOUND` jika belum mapped |
| `vmm_invalidate_page` | `vmm_unmap_page` | hardware / no-op (host) | vaddr valid | TLB entry untuk vaddr diinvalidasi | Tidak ada; void |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `struct vmm_space` | `root_paddr`, `ctx`, `alloc_frame`, `free_frame`, `phys_to_virt` | Kernel (satu instans global `kernel_vmm`) | Dari `vmm_space_init` hingga kernel selesai | `root_paddr` selalu aligned 4 KiB; fn pointer tidak null setelah init |
| `struct vmm_mapping` | `vaddr`, `paddr`, `flags` | Caller (stack lokal) | Durasi satu pemanggilan `vmm_query_page` | `paddr` selalu aligned 4 KiB jika query berhasil |
| `uint64_t[512]` (page table) | 512 PTE, masing-masing 8 byte | VMM (dialokasikan via `alloc_frame`) | Dari alokasi hingga semua halaman di subtree di-unmap | Tabel baru selalu di-zero sebelum dipasang sebagai intermediate entry |

### 9.6 Invariants

1. **VMM-I1**: `root_paddr` selalu aligned 4 KiB; `vmm_space_init()` menolak root yang tidak aligned.
2. **VMM-I2**: Semua virtual address yang diproses harus canonical 48-bit; `vmm_is_canonical()` dipanggil di awal setiap operasi.
3. **VMM-I3**: `vaddr` dan `paddr` pada map/unmap/query harus 4 KiB aligned; `vmm_is_aligned_4k()` dipanggil eksplisit.
4. **VMM-I4**: Setiap intermediate table baru di-zero sebelum entry-nya dipasang sebagai present.
5. **VMM-I5**: `vmm_map_page()` menolak remap silent — jika leaf PTE sudah present, mengembalikan `VMM_ERR_EXISTS`.
6. **VMM-I6**: `vmm_unmap_page()` selalu memanggil `vmm_invalidate_page()` setelah menghapus leaf PTE.
7. **VMM-I7**: Huge page tidak dipakai; jika bit HUGE ditemukan di intermediate, operasi mengembalikan error.
8. **VMM-I8**: Akses ke physical memory page table selalu melalui adapter `phys_to_virt`; tidak ada cast fisik langsung.
9. **VMM-I9**: `build/vmm.o` tidak memiliki unresolved symbol (`nm -u` kosong).

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| `kernel_vmm` (struct vmm\_space) | `kernel_main` | Tidak ada (single-core M7) | Tidak | M7 adalah single-core; locking akan ditambahkan pada M13 SMP |
| Physical frame page table | VMM (dialokasikan dari PMM) | Tidak ada | Tidak | Frame page table tidak boleh dialokasikan ulang oleh PMM selama masih present |

Lock order yang berlaku:

```text
M7 tidak mengimplementasikan locking. Kernel berjalan single-core dengan interrupt dalam
kondisi yang dikendalikan (hlt loop). Locking spinlock untuk pmm_lock → vmm_lock akan
ditambahkan pada tahap SMP (M13).
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Null pointer dereference jika adapter `phys_to_virt` null | `table_from_phys()` di `src/vmm.c` | Guard: return NULL jika `space == NULL` atau `space->phys_to_virt == NULL` | Host test menggunakan mock adapter yang selalu valid |
| Akses PTE di luar bounds | `vmm.c` — loop `vmm_zero_page` | Loop dibatasi `VMM_ENTRIES_PER_TABLE` (512) | Host test verifikasi secara implisit |
| Integer overflow pada PTE address mask | Semua operasi PTE | `VMM_PTE_ADDR_MASK 0x000FFFFFFFFFF000ULL` memfilter bit non-address | Nilai konstanta sesuai Intel SDM |
| Stale TLB setelah unmap | `vmm_unmap_page()` | `vmm_invalidate_page()` selalu dipanggil setelah clear PTE | `grep -q "invlpg" build/vmm.objdump.txt` PASS |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| `vmm_map_page` input | `vaddr`, `paddr`, `flags` dari caller | Canonical check, 4 KiB alignment check, no-remap check | Mengembalikan kode error; tidak modifikasi page table |
| `vmm_query_page` output | PTE yang dibaca dari page table | Physical address dimask dengan `VMM_PTE_ADDR_MASK` | Mengembalikan VMM\_ERR\_NOT\_FOUND jika not present |
| `vmm_unmap_page` | `vaddr` dari caller | Canonical + alignment + presence check | Mengembalikan VMM\_ERR\_NOT\_FOUND; tidak modifikasi jika tidak ada |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Membuat Branch M7 dan Verifikasi Baseline

Maksud langkah:

```text
Membuat branch baru m7-vmm dari HEAD m6-pmm untuk memisahkan pekerjaan M7.
Memverifikasi bahwa baseline M6 bersih sebelum menambahkan kode baru.
```

Perintah:

```bash
cd ~/mcsos
git switch -c m7-vmm
git log --oneline -3
```

Output ringkas:

```text
Switched to a new branch 'm7-vmm'
39cfd41 (HEAD -> m7-vmm, m6-pmm) m6: fix stray EOF and chmod in check_m6_static.sh
ed9812a m6: tambah .gitignore
74561f6 m6: QEMU smoke test PASS - PMM bitmap allocator lengkap
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| Branch `m7-vmm` | Git repository | Isolasi perubahan M7 dari M6 |

Indikator berhasil:

```text
Branch m7-vmm aktif; commit terakhir adalah commit M6 yang valid.
```

---

### Langkah 2 — Membuat `include/vmm.h`

Maksud langkah:

```text
Header vmm.h mendefinisikan seluruh boundary API VMM: konstanta PAGE_SIZE dan flag PTE,
kode error, tipe fungsi callback (alloc_frame, free_frame, phys_to_virt), struct vmm_space,
struct vmm_mapping, dan deklarasi semua fungsi publik termasuk primitive CR3/invlpg/CR2.
```

Perintah:

```bash
nano include/vmm.h
sed -n '1,60p' include/vmm.h
```

Output ringkas (potongan penting):

```c
#ifndef MCSOS_VMM_H
#define MCSOS_VMM_H

#include "types.h"

#define VMM_PAGE_SIZE 4096ULL
#define VMM_ENTRIES_PER_TABLE 512U
#define VMM_INVALID_PHYS UINT64_MAX

#define VMM_PTE_PRESENT   (1ULL << 0)
#define VMM_PTE_WRITABLE  (1ULL << 1)
...
#define VMM_MAP_OK 0
#define VMM_ERR_INVAL -1
#define VMM_ERR_NOMEM -2
#define VMM_ERR_EXISTS -3
#define VMM_ERR_NOT_FOUND -4

struct vmm_space {
    uint64_t root_paddr;
    void *ctx;
    vmm_alloc_frame_fn alloc_frame;
    vmm_free_frame_fn free_frame;
    vmm_phys_to_virt_fn phys_to_virt;
};

int vmm_map_page(struct vmm_space *space, uint64_t vaddr, uint64_t paddr, uint64_t flags);
int vmm_unmap_page(struct vmm_space *space, uint64_t vaddr);
int vmm_query_page(struct vmm_space *space, uint64_t vaddr, struct vmm_mapping *out);
void vmm_invalidate_page(uint64_t vaddr);
uint64_t vmm_read_cr3(void);
void vmm_write_cr3(uint64_t value);
uint64_t vmm_read_cr2(void);
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `include/vmm.h` | `~/mcsos/include/vmm.h` | Header API VMM |

Indikator berhasil:

```text
File tidak kosong; memuat struct vmm_space, vmm_map_page, vmm_read_cr3, vmm_read_cr2.
```

---

### Langkah 3 — Membuat `src/vmm.c`

Maksud langkah:

```text
Implementasi inti VMM: fungsi walk page table 4 level, vmm_zero_page, vmm_is_canonical,
vmm_is_aligned_4k, idx_pml4/pdpt/pd/pt, vmm_space_init, vmm_map_page, vmm_query_page,
vmm_unmap_page, vmm_invalidate_page (invlpg atau no-op), vmm_read_cr3/write_cr3/read_cr2.
```

Perintah:

```bash
nano src/vmm.c
sed -n '1,30p' src/vmm.c
```

Output ringkas (potongan penting):

```c
#include "vmm.h"

static void vmm_zero_page(uint64_t *page) {
    for (size_t i = 0; i < VMM_ENTRIES_PER_TABLE; i++) { page[i] = 0; }
}

bool vmm_is_aligned_4k(uint64_t value) {
    return (value & (VMM_PAGE_SIZE - 1ULL)) == 0;
}

bool vmm_is_canonical(uint64_t vaddr) {
    uint64_t sign = (vaddr >> 47) & 1ULL;
    uint64_t upper = vaddr >> 48;
    return sign ? (upper == 0xFFFFULL) : (upper == 0ULL);
}

static unsigned idx_pml4(uint64_t vaddr) { return (unsigned)((vaddr >> 39) & 0x1FFULL); }
static unsigned idx_pdpt(uint64_t vaddr) { return (unsigned)((vaddr >> 30) & 0x1FFULL); }
static unsigned idx_pd(uint64_t vaddr)   { return (unsigned)((vaddr >> 21) & 0x1FFULL); }
static unsigned idx_pt(uint64_t vaddr)   { return (unsigned)((vaddr >> 12) & 0x1FFULL); }
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `src/vmm.c` | `~/mcsos/src/vmm.c` | Implementasi VMM freestanding |

Indikator berhasil:

```text
File ada dan memuat vmm_zero_page, vmm_is_canonical, idx_pml4–idx_pt.
```

---

### Langkah 4 — Membuat `tests/test_vmm_host.c`

Maksud langkah:

```text
Host unit test menggunakan mock allocator berbasis malloc/free untuk mensimulasikan
physical frame allocation tanpa QEMU. Test memverifikasi: map berhasil, query mengembalikan
paddr dan flags yang benar, duplicate map menghasilkan VMM_ERR_EXISTS, alamat unaligned/
non-canonical menghasilkan VMM_ERR_INVAL, unmap berhasil, query setelah unmap mengembalikan
VMM_ERR_NOT_FOUND.
```

Perintah:

```bash
nano tests/test_vmm_host.c
grep -n "vmm_map_page\|vmm_query_page\|vmm_unmap_page" tests/test_vmm_host.c
```

Output ringkas:

```text
47:    assert(vmm_map_page(&space, 0xFFFF800000200000ULL, 0x0000000000300000ULL, ...));
51:    assert(vmm_query_page(&space, 0xFFFF800000200000ULL, &m) == VMM_MAP_OK);
58:    assert(vmm_map_page(&space, 0xFFFF800000200000ULL, 0x..., 0) == VMM_ERR_EXISTS);
59:    assert(vmm_map_page(&space, 0xFFFF800000201000ULL, 0x...1ULL, 0) == VMM_ERR_INVAL);
60:    assert(vmm_map_page(&space, 0x0000800000000000ULL, ...) == VMM_ERR_INVAL);
61:    assert(vmm_unmap_page(&space, 0xFFFF800000200000ULL) == VMM_MAP_OK);
62:    assert(vmm_query_page(&space, 0xFFFF800000200000ULL, &m) == VMM_ERR_NOT_FOUND);
63:    assert(vmm_unmap_page(&space, 0xFFFF800000200000ULL) == VMM_ERR_NOT_FOUND);
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `tests/test_vmm_host.c` | `~/mcsos/tests/test_vmm_host.c` | Host unit test VMM |

Indikator berhasil:

```text
Test menutup semua kasus positif dan negatif sesuai invariant VMM-I1 sampai VMM-I9.
```

---

### Langkah 5 — Memperbaiki `include/types.h` (Tambah UINT64\_MAX)

Maksud langkah:

```text
Kompilasi vmm.c freestanding gagal karena VMM_INVALID_PHYS menggunakan UINT64_MAX yang
tidak didefinisikan pada lingkungan freestanding tanpa <stdint.h>. Solusi: tambahkan
definisi manual UINT64_MAX di types.h.
```

Perintah:

```bash
# Error yang ditemukan:
# src/vmm.c:50:22: error: use of undeclared identifier 'UINT64_MAX'

sed -i 's/#ifndef NULL/#define UINT64_MAX 0xffffffffffffffffULL\n\n#ifndef NULL/' include/types.h
cat include/types.h
```

Output (setelah perbaikan):

```text
#define UINT64_MAX 0xffffffffffffffffULL

#ifndef NULL
#define NULL ((void *)0)
#endif
```

Indikator berhasil:

```text
make check-m7 tidak lagi menghasilkan error UINT64_MAX undeclared.
```

---

### Langkah 6 — Memperbarui Makefile (Target M7)

Maksud langkah:

```text
Menambahkan target build/vmm.o, build/test_vmm_host, dan check-m7 ke Makefile.
Menambahkan vmm.o ke KERNEL_OBJS agar ter-link ke kernel.elf.
Memperbaiki duplikat target run-qemu-smoke.
Mengganti nama log QEMU dari m6_qemu.log ke m7_qemu.log.
```

Perintah:

```bash
# Tambah target M7
cat >> Makefile <<'EOF'
# === M7 VMM targets ===
HOSTCC_M7_FLAGS := -std=c17 -Wall -Wextra -Werror -DMCSOS_HOST_TEST -Iinclude

build/vmm.o: src/vmm.c include/vmm.h include/types.h
        mkdir -p build
        $(CC) $(CFLAGS) -c src/vmm.c -o build/vmm.o
...
EOF

# Tambah vmm.o ke KERNEL_OBJS
sed -i 's/KERNEL_OBJS := build\/boot.o build\/pmm.o/KERNEL_OBJS := build\/boot.o build\/pmm.o build\/vmm.o/' Makefile

# Perbaiki duplikat run-qemu-smoke dan ganti nama log
sed -i '37,46d' Makefile
sed -i 's/tee build\/m6_qemu.log/tee build\/m7_qemu.log/' Makefile
```

Output verifikasi:

```text
KERNEL_OBJS := build/boot.o build/pmm.o build/vmm.o build/serial.o build/panic.o build/kernel.o build/string.o
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `Makefile` (diperbarui) | `~/mcsos/Makefile` | Build system dengan target M7 |

---

### Langkah 7 — Menjalankan `make check-m7` (Host Unit Test + Audit Statis)

Maksud langkah:

```text
Memverifikasi bahwa vmm.o dapat dikompilasi freestanding, host unit test lulus,
tidak ada unresolved symbol, dan disassembly memuat invlpg serta akses CR3.
```

Perintah:

```bash
make check-m7 2>&1
```

Output:

```text
mkdir -p build
clang -std=c17 -Wall -Wextra -Werror -ffreestanding -fno-builtin -fno-stack-protector
  -mno-red-zone -target x86_64-elf -Iinclude -c src/vmm.c -o build/vmm.o
mkdir -p build
clang -std=c17 -Wall -Wextra -Werror -DMCSOS_HOST_TEST -Iinclude src/vmm.c
  tests/test_vmm_host.c -o build/test_vmm_host
./build/test_vmm_host
M7 VMM host tests PASS
nm -u build/vmm.o | tee build/vmm.undefined.txt
objdump -dr build/vmm.o > build/vmm.objdump.txt
[PASS] M7 check selesai
```

Indikator berhasil:

```text
"M7 VMM host tests PASS" dan "[PASS] M7 check selesai" muncul tanpa error atau warning.
```

---

### Langkah 8 — Menjalankan `scripts/grade_m7.sh` (Evidence Collection)

Maksud langkah:

```text
Script grade_m7.sh mengotomatiskan check-m7 dan mengumpulkan artefak evidence ke
build/evidence/: readelf header, readelf sections, nm undefined, objdump, serta
memverifikasi keberadaan invlpg dan cr3 di disassembly.
```

Perintah:

```bash
chmod +x scripts/grade_m7.sh
./scripts/grade_m7.sh 2>&1
```

Output:

```text
./build/test_vmm_host
M7 VMM host tests PASS
nm -u build/vmm.o | tee build/vmm.undefined.txt
objdump -dr build/vmm.o > build/vmm.objdump.txt
[PASS] M7 check selesai
[PASS] static grade M7 selesai
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m7_make_check.log` | `build/evidence/` | Log hasil check-m7 |
| `m7_vmm_objdump.txt` | `build/evidence/` | Disassembly vmm.o (37K) |
| `m7_vmm_nm_undefined.txt` | `build/evidence/` | Daftar unresolved symbol (kosong = PASS) |
| `m7_vmm_readelf_header.txt` | `build/evidence/` | ELF header vmm.o |
| `m7_vmm_readelf_sections.txt` | `build/evidence/` | Section headers vmm.o |

---

### Langkah 9 — Integrasi VMM ke `src/kernel.c` dan `make all`

Maksud langkah:

```text
Menambahkan fungsi kernel_vmm_init() ke kernel.c yang memanggil vmm_space_init,
vmm_map_page, vmm_query_page, vmm_unmap_page, dan mencetak marker via serial.
Memverifikasi bahwa make all berhasil membangun kernel.elf yang menyertakan vmm.o.
```

Perintah:

```bash
nano src/kernel.c
make clean && make all 2>&1 | tail -5
```

Output:

```text
clang ... -c src/kernel.c -o build/kernel.o
clang ... -c src/string.c -o build/string.o
ld.lld -T linker.ld -nostdlib build/boot.o build/pmm.o build/vmm.o
  build/serial.o build/panic.o build/kernel.o build/string.o -o build/kernel.elf
```

Indikator berhasil:

```text
ld.lld berhasil link vmm.o ke kernel.elf tanpa error.
```

---

### Langkah 10 — QEMU Smoke Test

Maksud langkah:

```text
Memverifikasi bahwa kernel dengan VMM terintegrasi dapat boot di QEMU dan
menampilkan semua marker M7 melalui serial log.
```

Perintah:

```bash
make run-qemu-smoke 2>&1 | tee build/m7_qemu.log
```

Output (serial log QEMU):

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
```

Indikator berhasil:

```text
Semua marker M7 muncul berurutan; tidak ada triple fault, hang, atau reset.
Kernel selesai dengan "kernel_main done" dan masuk hlt loop.
```

---

### Langkah 11 — Commit Final

Perintah:

```bash
git add include/vmm.h src/vmm.c tests/test_vmm_host.c scripts/grade_m7.sh Makefile include/types.h
git commit -m "m7: add VMM core, host unit test, grade script, and UINT64_MAX to types.h"

git add src/kernel.c Makefile
git commit -m "m7: integrate VMM into kernel, QEMU smoke test PASS"

git add Makefile
git commit -m "m7: fix duplicate run-qemu-smoke target in Makefile"

git add Makefile
git commit -m "m7: fix QEMU log filename to m7_qemu.log"

git log --oneline -5
```

Output:

```text
3c95f7b (HEAD -> m7-vmm) m7: fix QEMU log filename to m7_qemu.log
247653d m7: fix duplicate run-qemu-smoke target in Makefile
86ea4c9 m7: integrate VMM into kernel, QEMU smoke test PASS
76c18f4 m7: add VMM core, host unit test, grade script, and UINT64_MAX to types.h
39cfd41 (m6-pmm) m6: fix stray EOF and chmod in check_m6_static.sh
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Clean build kernel | `make clean && make all` | `build/kernel.elf` terbangun | PASS |
| Host unit test VMM | `make check-m7` | "M7 VMM host tests PASS" | PASS |
| Static audit | `nm -u build/vmm.o` | Output kosong (tidak ada unresolved symbol) | PASS |
| Disassembly check invlpg | `grep -q "invlpg" build/evidence/m7_vmm_objdump.txt` | Found | PASS |
| Disassembly check cr3 | `grep -q "cr3" build/evidence/m7_vmm_objdump.txt` | Found | PASS |
| QEMU smoke test | `make run-qemu-smoke` | Log serial menampilkan semua marker M7 | PASS |
| Evidence collection | `./scripts/grade_m7.sh` | "[PASS] static grade M7 selesai" | PASS |

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make clean
make all
```

Hasil:

```text
rm -rf build
[build pmm.o, test_pmm_host, boot.o, vmm.o, serial.o, panic.o, kernel.o, string.o]
ld.lld -T linker.ld -nostdlib build/boot.o build/pmm.o build/vmm.o
  build/serial.o build/panic.o build/kernel.o build/string.o -o build/kernel.elf
```

Status: **PASS**

### 12.2 Static Inspection

```bash
readelf -h build/evidence/m7_vmm_readelf_header.txt  # tersimpan di evidence
nm -u build/vmm.o
objdump -dr build/vmm.o | grep -A2 "invlpg\|cr3"
```

Hasil penting:

```text
nm -u build/vmm.o → (kosong, tidak ada output)
objdump: invlpg ditemukan pada vmm_invalidate_page
objdump: mov %cr3 / mov ke cr3 ditemukan pada vmm_read_cr3 / vmm_write_cr3
```

Status: **PASS**

### 12.3 QEMU Smoke Test

```bash
make run-qemu-smoke 2>&1 | tee build/m7_qemu.log
```

Hasil (potongan `build/m7_qemu.log`):

```text
[m7] VMM core initialized
[m7] map/query OK paddr=0x0000000000700000
[m7] unmap OK
[m7] ready for QEMU smoke test
[m7] kernel_main done
```

Status: **PASS**

### 12.4 GDB Debug Evidence

Status: **NA** — tidak dilakukan pada M7 wajib; disediakan sebagai opsi pengayaan.

### 12.5 Unit Test

```bash
make check-m7
```

Hasil:

```text
M7 VMM host tests PASS
[PASS] M7 check selesai
```

Status: **PASS**

### 12.6 Stress/Fuzz/Fault Injection Test

Status: **NA** — tidak diwajibkan pada M7. Rencana untuk M12 (security & fuzzing).

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Kompilasi `vmm.o` freestanding | Tidak ada error/warning | Kompilasi berhasil tanpa warning | PASS | Log `make check-m7` |
| 2 | Kompilasi `test_vmm_host` | Berhasil dengan `-DMCSOS_HOST_TEST` | Berhasil | PASS | Log `make check-m7` |
| 3 | `./build/test_vmm_host` | "M7 VMM host tests PASS" | "M7 VMM host tests PASS" | PASS | Terminal output |
| 4 | `nm -u build/vmm.o` | Output kosong | Output kosong | PASS | `build/evidence/m7_vmm_nm_undefined.txt` (0 bytes) |
| 5 | `grep "invlpg" objdump` | Found | Found | PASS | `build/evidence/m7_vmm_objdump.txt` |
| 6 | `grep "cr3" objdump` | Found | Found | PASS | `build/evidence/m7_vmm_objdump.txt` |
| 7 | QEMU: marker `[m7] VMM core initialized` | Muncul di serial log | Muncul | PASS | `build/m7_qemu.log` |
| 8 | QEMU: marker `[m7] map/query OK` | Muncul di serial log | Muncul dengan `paddr=0x0000000000700000` | PASS | `build/m7_qemu.log` |
| 9 | QEMU: marker `[m7] unmap OK` | Muncul di serial log | Muncul | PASS | `build/m7_qemu.log` |
| 10 | QEMU: marker `[m7] kernel_main done` | Muncul di serial log | Muncul; kernel masuk hlt loop | PASS | `build/m7_qemu.log` |
| 11 | Negative: duplicate map | `VMM_ERR_EXISTS` | `VMM_ERR_EXISTS` | PASS | `test_vmm_host.c` line 58 |
| 12 | Negative: unaligned paddr | `VMM_ERR_INVAL` | `VMM_ERR_INVAL` | PASS | `test_vmm_host.c` line 59 |
| 13 | Negative: non-canonical vaddr | `VMM_ERR_INVAL` | `VMM_ERR_INVAL` | PASS | `test_vmm_host.c` line 60 |
| 14 | Negative: unmap non-existent | `VMM_ERR_NOT_FOUND` | `VMM_ERR_NOT_FOUND` | PASS | `test_vmm_host.c` line 63 |

### 13.2 Log Penting

```text
# Host unit test:
M7 VMM host tests PASS
[PASS] M7 check selesai
[PASS] static grade M7 selesai

# QEMU serial log (build/m7_qemu.log):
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
```

### 13.3 Artefak Bukti

| Artefak | Path | Fungsi |
|---|---|---|
| `vmm.o` | `build/vmm.o` | Object freestanding VMM |
| `kernel.elf` | `build/kernel.elf` | Kernel binary dengan VMM terintegrasi |
| `mcsos.iso` | `build/mcsos.iso` | Boot image GRUB untuk QEMU |
| `m7_qemu.log` | `build/m7_qemu.log` | Log serial QEMU smoke test M7 |
| `m7_make_check.log` | `build/evidence/m7_make_check.log` | Log check-m7 (303 bytes) |
| `m7_vmm_objdump.txt` | `build/evidence/m7_vmm_objdump.txt` | Disassembly vmm.o (37K) |
| `m7_vmm_nm_undefined.txt` | `build/evidence/m7_vmm_nm_undefined.txt` | Daftar unresolved symbol (kosong) |
| `m7_vmm_readelf_header.txt` | `build/evidence/m7_vmm_readelf_header.txt` | ELF header vmm.o (950 bytes) |
| `m7_vmm_readelf_sections.txt` | `build/evidence/m7_vmm_readelf_sections.txt` | Section headers vmm.o (1.6K) |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
VMM M7 berhasil karena desain mengikuti prinsip isolasi yang ketat:

1. Adapter phys_to_virt eksplisit: memungkinkan pengujian host tanpa QEMU karena
   mock allocator dapat menyediakan heap Linux sebagai pengganti physical memory.
   Kernel QEMU menggunakan HHDM dari bootloader.

2. Validasi di entry point: setiap fungsi publik memeriksa canonical address dan
   alignment sebelum memodifikasi page table. Ini memastikan invariant VMM-I2 dan
   VMM-I3 tidak pernah dilanggar.

3. No-overwrite policy (VMM-I5): VMM_ERR_EXISTS mencegah bug mapping ganda yang
   sulit di-debug. Caller wajib unmap dulu sebelum remap.

4. invlpg setelah unmap: mencegah CPU menggunakan translasi lama dari TLB setelah
   halaman di-unmap. Ini kritis pada sistem real; di QEMU dengan single vCPU
   dampaknya minimal tetapi best practice tetap diterapkan.

5. UINT64_MAX di types.h: karena lingkungan freestanding tidak menyediakan <limits.h>
   atau <stdint.h>, penambahan define manual adalah solusi yang benar dan konsisten
   dengan pola yang sudah ada di types.h.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
Bug 1: UINT64_MAX undeclared
  Gejala: clang error "use of undeclared identifier 'UINT64_MAX'" pada kompilasi vmm.o.
  Penyebab: vmm.h menggunakan UINT64_MAX untuk VMM_INVALID_PHYS, tetapi types.h
            sebagai satu-satunya header types freestanding tidak mendefinisikannya.
  Perbaikan: sed -i menambahkan #define UINT64_MAX 0xffffffffffffffffULL ke types.h
             sebelum #ifndef NULL.
  Verifikasi: make check-m7 berhasil setelah perbaikan.

Bug 2: Shell command masuk ke src/kernel.c
  Gejala: clang error "unknown type name 'sed'" pada kompilasi kernel.c.
  Penyebab: Perintah sed dan grep yang dijalankan setelah mengedit kernel.c dengan
            heredoc yang tidak ditutup dengan benar, sehingga shell command ikut
            masuk ke isi file kernel.c.
  Perbaikan: sed -i '57,58d' src/kernel.c menghapus baris yang tidak valid.
  Verifikasi: make all berhasil setelah baris stray dihapus.

Bug 3: Duplikat target run-qemu-smoke di Makefile
  Gejala: Makefile warning "overriding recipe for target 'run-qemu-smoke'" dan
          potensi target yang salah dijalankan.
  Penyebab: Ada dua definisi run-qemu-smoke — satu tanpa prasyarat (kernel.elf langsung)
            dan satu dengan prasyarat build/mcsos.iso. Append ke Makefile dengan cat >>
            menciptakan duplikat.
  Perbaikan: sed -i '37,46d' Makefile menghapus definisi run-qemu-smoke lama.
  Verifikasi: Hanya satu definisi tersisa; make run-qemu-smoke berjalan dengan ISO.

Bug 4: Log QEMU masih bernama m6_qemu.log
  Gejala: Log smoke test M7 tersimpan sebagai build/m6_qemu.log, bukan m7_qemu.log.
  Penyebab: Makefile belum diperbarui untuk menggunakan nama log yang sesuai milestone.
  Perbaikan: sed -i mengganti nama log.
  Verifikasi: git commit terakhir mengkonfirmasi perbaikan.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak | Penjelasan |
|---|---|---|---|
| 4-level paging: PML4→PDPT→PD→PT | `idx_pml4/pdpt/pd/pt` mengekstrak bit 39–47, 30–38, 21–29, 12–20 | Sesuai | Mengikuti Intel SDM Fig. 4-8 untuk IA-32e 4-level paging |
| CR3 menyimpan alamat fisik PML4 | `vmm_space->root_paddr` dan `vmm_write_cr3()` | Sesuai | root\_paddr adalah paddr; write\_cr3 adalah wrapper `mov cr3` |
| TLB harus diinvalidasi setelah unmap | `vmm_invalidate_page()` memanggil `invlpg` | Sesuai | Confirmed via `grep "invlpg" objdump` PASS |
| Canonical address 48-bit | `vmm_is_canonical()` cek bit 47 dan upper 16 bit | Sesuai | Mengikuti AMD64 APM Vol.2 canonical address definition |
| Intermediate table harus di-zero | `vmm_zero_page()` sebelum PTE dipasang | Sesuai | Mencegah stale entry dari frame yang direalokasi |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Kompleksitas `vmm_map_page` | O(1) — 4 level lookup fixed depth | Implementasi konstant 4 lookup | Tidak ada loop berdasarkan input size |
| Waktu build (clean) | ~5 detik | Log terminal | WSL2 + SSD; clang compilation 7 file |
| Waktu boot QEMU | < 3 detik hingga `kernel_main done` | Serial log muncul cepat | QEMU -cdrom ISO dengan GRUB |
| Penggunaan memori page table | 4 KiB per level × jumlah page yang dipetakan | Satu map = maksimum 4 frame baru jika semua intermediate kosong | Frame diambil dari PMM |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab | Bukti | Perbaikan |
|---|---|---|---|---|
| UINT64\_MAX undeclared | Kompilasi vmm.o gagal | types.h tidak mendefinisikan UINT64\_MAX (freestanding) | Error output clang | Tambah `#define UINT64_MAX 0xffffffffffffffffULL` di types.h |
| Shell command masuk source file | Kompilasi kernel.c gagal dengan "unknown type name 'sed'" | Heredoc tidak tertutup; perintah shell masuk ke file | Error output clang | `sed -i '57,58d' src/kernel.c` |
| Duplikat Makefile target | Warning make; target yang salah bisa dieksekusi | cat >> Makefile saat target sudah ada | Makefile warning output | Hapus definisi lama dengan `sed -i '37,46d'` |
| Log QEMU bernama m6 bukan m7 | Artefak evidence salah nama | Makefile belum diperbarui | `grep "tee build" Makefile` | `sed -i 's/m6_qemu.log/m7_qemu.log/'` |
| Evidence dir tidak ada | `tee: No such file or directory` | `mkdir -p build/evidence` tidak ada di grade script versi awal | Error tee | Perbaiki grade\_m7.sh dengan `mkdir -p build/evidence` di awal |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Triple fault jika CR3 diaktifkan terlalu awal | QEMU reset tanpa serial log | Kernel crash total | CR3 activation tidak diwajibkan M7; hanya pengayaan |
| Stale TLB setelah unmap (tanpa invlpg) | Akses ke halaman yang sudah di-unmap tidak fault | Security / correctness bug | `vmm_unmap_page` selalu memanggil `vmm_invalidate_page` |
| Frame PMM direalokasi sementara masih jadi page table | Page table korup, triple fault | Kernel crash | Frame yang dialokasikan untuk page table tidak boleh dibebaskan PMM sebelum unmap semua halaman di subtree |
| Non-canonical vaddr lolos ke page table walk | Hardware GP fault atau undefined behavior | Crash | `vmm_is_canonical()` dicheck di awal setiap operasi |

### 15.3 Triage yang Dilakukan

```text
1. Error UINT64_MAX: clang error message langsung menunjuk include/vmm.h:8 →
   cat include/types.h → tidak ada UINT64_MAX → tambah define manual.

2. Shell command di kernel.c: clang error "unknown type name 'sed'" →
   tail -10 src/kernel.c → terlihat baris shell → sed -i '57,58d' menghapusnya.

3. Duplikat run-qemu-smoke: make warning langsung di output →
   cat -n Makefile | grep "run-qemu-smoke" → dua baris → hapus yang lama.

4. Evidence dir: error tee di terminal → tambah mkdir -p build/evidence di grade script.
```

### 15.4 Panic Path

```text
Tidak ada panic yang terjadi selama praktikum M7. Panic path dari M3 (serial_write +
halt) masih tersedia melalui fungsi panic() di src/panic.c.

Kernel vmm_init menggunakan assert-style check: jika vmm_space_init atau vmm_map_page
gagal, kernel dapat memanggil panic() dengan pesan yang bermakna. Pada implementasi
ini, kernel_vmm_init mencetak serial log secara eksplisit sebelum setiap operasi
sehingga jika terjadi hang, posisi terakhir di log menunjukkan langkah yang gagal.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke M6 | `git checkout 39cfd41` | Log QEMU M7, evidence/ | Belum diuji formal; git history tersedia |
| Revert commit integrasi kernel | `git revert 86ea4c9` | — | Belum diuji |
| Bersihkan artefak build | `make clean` | Source aman di git | Teruji (dilakukan beberapa kali selama praktikum) |
| Regenerasi image | `make run-qemu-smoke` | — | Teruji |

Catatan rollback:

```text
Rollback ke M6 belum diuji secara formal dengan git checkout. Namun karena semua perubahan
M7 berada pada branch m7-vmm yang terpisah dari m6-pmm, rollback dapat dilakukan dengan
git switch m6-pmm tanpa merusak pekerjaan M7. make clean && make all pada branch m6-pmm
telah diverifikasi lulus pada praktikum sebelumnya.
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| W+X mapping (halaman sekaligus writable dan executable) | vmm\_map\_page dengan flags PRESENT\|WRITABLE tanpa NX | Potensi code injection jika user mode ada | M7 tidak mengaktifkan user mode; NX belum di-enforce (EFER.NXE belum diset); direncanakan M12 | vmm.h mendefinisikan VMM\_PTE\_NO\_EXECUTE untuk masa depan |
| Supervisor/user bit disalahgunakan | vmm\_map\_page: flag VMM\_PTE\_USER | Kernel page bisa diakses user mode | M7 tidak memetakan halaman dengan VMM\_PTE\_USER; kernel\_vmm\_init hanya menggunakan flags PRESENT\|WRITABLE | Tidak ada test user mode pada M7 |
| Reserved bit PTE | Jika bit 51-13 diset oleh flag yang salah | RSVD page fault dari hardware | VMM\_PTE\_ADDR\_MASK memfilter bit non-address dari paddr | Nilai mask sesuai Intel SDM |
| Stale TLB translasi setelah unmap | Jika invlpg tidak dipanggil | CPU bisa membaca dari physical frame yang sudah dialokasikan ulang | `vmm_unmap_page` selalu memanggil `vmm_invalidate_page` | `grep "invlpg" objdump` PASS |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Frame PMM direalokasi sebelum page table subtree di-unmap | Korupsi page table | Bug tersembunyi; mungkin hanya terdeteksi saat akses | Ownership frame page table harus jelas; tidak boleh dibebaskan sebelum unmap |
| Intermediate table tidak di-zero | Entry stale dari alokasi sebelumnya bisa menyebabkan mapping palsu | Sulit dideteksi tanpa scrubbing | `vmm_zero_page()` selalu dipanggil sebelum PTE intermediate dipasang |
| Overflow jumlah frame page table | PMM kehabisan frame jika banyak halaman dipetakan | `vmm_map_page` mengembalikan `VMM_ERR_NOMEM` | Penanganan `VMM_ERR_NOMEM` di caller (kernel\_vmm\_init menggunakan assert/panic) |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Duplicate map | Map vaddr yang sudah dipetakan | `VMM_ERR_EXISTS` | `VMM_ERR_EXISTS` | PASS |
| Unaligned paddr | `paddr = 0x...001` (tidak 4 KiB aligned) | `VMM_ERR_INVAL` | `VMM_ERR_INVAL` | PASS |
| Non-canonical vaddr | `vaddr = 0x0000800000000000` | `VMM_ERR_INVAL` | `VMM_ERR_INVAL` | PASS |
| Unmap non-existent | Unmap vaddr yang belum pernah dipetakan | `VMM_ERR_NOT_FOUND` | `VMM_ERR_NOT_FOUND` | PASS |
| Query setelah unmap | Query vaddr yang baru di-unmap | `VMM_ERR_NOT_FOUND` | `VMM_ERR_NOT_FOUND` | PASS |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku — praktikum dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

Bagian ini wajib diisi. Praktikum dinyatakan memenuhi kriteria minimum hanya jika bukti tersedia.

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | `make clean && make all` berhasil |
| Perintah build terdokumentasi | PASS | Bagian 10 dan 12 laporan ini |
| QEMU boot atau test target berjalan deterministik | PASS | `build/m7_qemu.log` — marker M7 lengkap |
| Semua unit test/praktikum test relevan lulus | PASS | "M7 VMM host tests PASS" |
| Log serial disimpan | PASS | `build/m7_qemu.log` |
| Panic path terbaca atau dijelaskan | PASS | Bagian 15.4 — panic() dari M3 tersedia; tidak terpicu M7 |
| Tidak ada warning kritis pada build | PASS | Build log bersih; hanya warning duplikat run-qemu-smoke yang sudah diperbaiki |
| Perubahan Git terkomit | PASS | 4 commit pada branch m7-vmm; hash `3c95f7b` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9 dan 15 laporan ini |
| Laporan berisi log yang cukup | PASS | Serial log, host test log, evidence/ directory |

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | PASS | `nm -u build/vmm.o` kosong; `objdump` evidence tersedia |
| Stress test dijalankan | NA | Tidak diwajibkan M7 |
| Fuzzing atau malformed-input test dijalankan | NA | Direncanakan M12 |
| Fault injection dijalankan | NA | Tidak diwajibkan M7 |
| Disassembly/readelf evidence tersedia | PASS | `build/evidence/` berisi objdump 37K, readelf header, sections |
| Review keamanan dilakukan | PASS | Bagian 17 — W+X, TLB stale, reserved bit, supervisor bit dibahas |
| Rollback diuji | Sebagian | `make clean` teruji; git checkout ke M6 belum diuji formal |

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
Semua kriteria minimum M7 terpenuhi dengan bukti terukur:
- make check-m7 menghasilkan "M7 VMM host tests PASS" dan "[PASS] M7 check selesai"
- nm -u build/vmm.o kosong (VMM-I9 terpenuhi)
- objdump mengkonfirmasi invlpg dan akses cr3 ada di disassembly
- QEMU serial log menampilkan semua marker M7 berurutan tanpa hang/reset
- 4 commit bersih pada branch m7-vmm dengan pesan yang deskriptif

Belum memenuhi "siap demonstrasi" karena:
- Rollback via git checkout ke M6 belum diuji formal
- GDB debug session belum dilakukan
- CR3 activation (pengayaan) belum diimplementasikan
- Page fault diagnostics (M4 integration) belum dibuktikan dengan fault injection
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | CR3 activation belum dilakukan | VMM masih menggunakan page table bootloader; kernel_vmm hanya sebagai library | Tidak ada masalah fungsional pada M7 wajib | M8 atau pengayaan M7 |
| 2 | Page fault handler vector 14 belum terintegrasi dengan VMM diagnostics | Bug paging di masa depan mungkin tidak menampilkan CR2/error code | Serial log dari kernel_vmm_init memberikan informasi dasar | M8 |
| 3 | W^X enforcement belum aktif | Halaman dapat sekaligus writable dan executable | Tidak ada user mode pada M7 | M12 |
| 4 | Rollback ke M6 belum diuji formal | Risiko jika perlu rollback darurat | `git switch m6-pmm` tersedia | Sebelum M8 |

Keputusan akhir:

```text
Berdasarkan bukti make check-m7 PASS, host unit test PASS, nm -u kosong, objdump
mengkonfirmasi invlpg dan cr3, serta QEMU serial log menampilkan semua marker M7
secara berurutan tanpa triple fault atau hang, hasil praktikum M7 ini layak disebut
SIAP UJI QEMU untuk Virtual Memory Manager awal. Belum layak disebut siap demonstrasi
praktikum karena rollback formal belum diuji dan GDB debug session belum dilakukan.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | API VMM bekerja, host test lulus, map/query/unmap benar, validasi canonical/alignment benar | 30 |
| Kualitas desain dan invariants | 20 | Kontrak VMM jelas, ownership frame jelas, HHDM boundary eksplisit, tidak overwrite mapping | 18 |
| Pengujian dan bukti | 20 | `make check`, `nm -u`, `objdump`, QEMU log, evidence/ directory | 19 |
| Debugging dan failure analysis | 10 | 4 bug ditemukan dan diperbaiki; failure mode diantisipasi; triage didokumentasikan | 9 |
| Keamanan dan robustness | 10 | W^X/NX dibahas, user/supervisor bit, reserved bit mask, TLB stale, negative test PASS | 8 |
| Dokumentasi dan laporan | 10 | Laporan mengikuti template, commit hash tersedia, lingkungan terdokumentasi, log lengkap | 10 |
| **Total** | **100** | | **94** |

*Catatan: Nilai rubrik di atas adalah estimasi mandiri; nilai final ditentukan oleh dosen/asisten.*

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
1. VMM inti berhasil diimplementasikan dalam ~150 baris C freestanding (vmm.c) dan
   header vmm.h yang mendefinisikan seluruh API dan konstanta.

2. Semua 9 invariant VMM (I1–I9) terpenuhi dan dapat diverifikasi melalui host test
   dan audit statis.

3. Host unit test deterministik berjalan tanpa QEMU dan mencakup kasus positif maupun
   kasus error (duplicate map, unaligned, non-canonical, unmap non-existent).

4. Object freestanding vmm.o tidak memiliki unresolved symbol; invlpg dan akses CR3
   terkonfirmasi melalui objdump.

5. Integrasi ke kernel.c berhasil: QEMU serial log menampilkan semua marker M7
   berurutan tanpa triple fault atau reset.

6. Empat bug ditemukan dan diperbaiki dalam proses: UINT64_MAX, shell command di
   kernel.c, duplikat Makefile target, dan penamaan log QEMU.

7. Evidence lengkap tersimpan di build/evidence/ dengan total 5 file artefak.
```

### 22.2 Yang Belum Berhasil

```text
1. CR3 activation: vmm_write_cr3() tersedia tetapi tidak diaktifkan karena mapping
   kernel/stack/IDT/HHDM belum diverifikasi lengkap. Ini adalah non-goal M7.

2. Page fault diagnostics aktif: exception vector 14 belum menampilkan CR2, error
   code, dan RIP secara otomatis. Handler stub M4 ada tetapi belum terintegrasi
   dengan VMM diagnostics.

3. GDB debug session: tidak dilakukan pada M7 wajib.

4. Rollback formal: git checkout ke M6 belum diuji secara resmi.

5. Stress test / fuzzing: tidak dilakukan; direncanakan M12.
```

### 22.3 Rencana Perbaikan

```text
1. M8 (VFS/ramfs): integrasi page fault handler dengan diagnostics VMM — tampilkan
   CR2, error code, RIP saat #PF; tambahkan serial log yang dapat dibaca.

2. Sebelum M8: uji rollback formal dengan git checkout m6-pmm && make all.

3. Pengayaan M7 (opsional): setelah mapping kernel, stack, IDT, dan HHDM diverifikasi,
   coba aktivasi CR3 baru dengan rollback plan yang jelas.

4. M12 (security): implementasikan W^X enforcement — set VMM_PTE_NO_EXECUTE pada
   halaman non-text; verifikasi EFER.NXE.

5. M13 (SMP): tambahkan TLB shootdown design; perkenalkan spinlock untuk vmm_lock.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
3c95f7b (HEAD -> m7-vmm) m7: fix QEMU log filename to m7_qemu.log
247653d m7: fix duplicate run-qemu-smoke target in Makefile
86ea4c9 m7: integrate VMM into kernel, QEMU smoke test PASS
76c18f4 m7: add VMM core, host unit test, grade script, and UINT64_MAX to types.h
39cfd41 (m6-pmm) m6: fix stray EOF and chmod in check_m6_static.sh
ed9812a m6: tambah .gitignore
74561f6 m6: QEMU smoke test PASS - PMM bitmap allocator lengkap
```

### Lampiran B — Diff Ringkas

```diff
--- a/include/types.h
+++ b/include/types.h
+#define UINT64_MAX 0xffffffffffffffffULL
+
 #ifndef NULL

--- a/Makefile (KERNEL_OBJS sebelum M7)
-KERNEL_OBJS := build/boot.o build/pmm.o build/serial.o ...
+KERNEL_OBJS := build/boot.o build/pmm.o build/vmm.o build/serial.o ...

+# === M7 VMM targets ===
+HOSTCC_M7_FLAGS := -std=c17 -Wall -Wextra -Werror -DMCSOS_HOST_TEST -Iinclude
+
+build/vmm.o: src/vmm.c include/vmm.h include/types.h
+        $(CC) $(CFLAGS) -c src/vmm.c -o build/vmm.o
+
+build/test_vmm_host: src/vmm.c tests/test_vmm_host.c include/vmm.h include/types.h
+        $(HOSTCC) $(HOSTCC_M7_FLAGS) src/vmm.c tests/test_vmm_host.c -o $@
+
+check-m7: build/vmm.o build/test_vmm_host
+        ./build/test_vmm_host
+        nm -u build/vmm.o | tee build/vmm.undefined.txt
+        @test ! -s build/vmm.undefined.txt || (echo "[FAIL]..." && exit 1)
+        objdump -dr build/vmm.o > build/vmm.objdump.txt
+        @grep -q "invlpg" build/vmm.objdump.txt || (echo "[FAIL]..." && exit 1)
+        @grep -q "cr3" build/vmm.objdump.txt || (echo "[FAIL]..." && exit 1)
+        @echo "[PASS] M7 check selesai"
```

### Lampiran C — Log Build Lengkap (make check-m7)

```text
Makefile:57: warning: overriding recipe for target 'run-qemu-smoke'
Makefile:39: warning: ignoring old recipe for target 'run-qemu-smoke'
mkdir -p build
clang -std=c17 -Wall -Wextra -Werror -ffreestanding -fno-builtin -fno-stack-protector
  -mno-red-zone -target x86_64-elf -Iinclude -c src/vmm.c -o build/vmm.o
mkdir -p build
clang -std=c17 -Wall -Wextra -Werror -DMCSOS_HOST_TEST -Iinclude src/vmm.c
  tests/test_vmm_host.c -o build/test_vmm_host
./build/test_vmm_host
M7 VMM host tests PASS
nm -u build/vmm.o | tee build/vmm.undefined.txt
objdump -dr build/vmm.o > build/vmm.objdump.txt
[PASS] M7 check selesai
[PASS] static grade M7 selesai
```

### Lampiran D — Log QEMU Lengkap (build/m7\_qemu.log)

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
```

### Lampiran E — Output Readelf/Objdump (Ringkasan)

```text
build/evidence/m7_vmm_readelf_header.txt (950 bytes):
  ELF Header vmm.o — Class: ELF64, Machine: Advanced Micro Devices X86-64,
  Type: REL (relocatable object)

build/evidence/m7_vmm_readelf_sections.txt (1.6K):
  .text, .rodata, .bss, .data, relocation sections hadir

build/evidence/m7_vmm_nm_undefined.txt (0 bytes):
  [kosong — tidak ada unresolved symbol] → VMM-I9 TERPENUHI

build/evidence/m7_vmm_objdump.txt (37K):
  Berisi disassembly lengkap termasuk invlpg dan akses CR3 di vmm_invalidate_page,
  vmm_read_cr3, vmm_write_cr3.
```

### Lampiran F — Screenshot

| No. | Keterangan |
|---|---|
| 1 | Terminal output `make check-m7` — "M7 VMM host tests PASS" + "[PASS] M7 check selesai" |
| 2 | Terminal output `./scripts/grade_m7.sh` — "[PASS] static grade M7 selesai" |
| 3 | Terminal output QEMU serial log — semua marker M7 dari `[m7] VMM core initialized` hingga `[m7] kernel_main done` |
| 4 | `ls -lh build/evidence/` — 5 artefak evidence tersimpan |

*(Screenshot diambil selama sesi praktikum pada 2026-05-17)*

---

## 24. Daftar Referensi

```text
[1] Intel Corporation, "Intel® 64 and IA-32 Architectures Software Developer's Manual,
    Combined Volumes: 1, 2A, 2B, 2C, 2D, 3A, 3B, 3C, 3D, and 4," Intel, updated Apr. 6,
    2026. [Online]. Available: https://www.intel.com/content/www/us/en/developer/articles/
    technical/intel-sdm.html. Accessed: May 17, 2026.

[2] Advanced Micro Devices, "AMD64 Architecture Programmer's Manual Volume 2: System
    Programming," Rev. 3.44, AMD, Mar. 6, 2026. [Online]. Available:
    https://docs.amd.com/v/u/en-US/24593_3.44_APM_Vol2. Accessed: May 17, 2026.

[3] QEMU Project, "GDB usage — QEMU documentation," QEMU. [Online]. Available:
    https://qemu.eu/doc/6.0/system/gdb.html. Accessed: May 17, 2026.

[4] Limine Bootloader Organization, "Limine," GitHub. [Online]. Available:
    https://github.com/limine-bootloader. Accessed: May 17, 2026.

[5] limine crate documentation, "MemoryMapRequest in limine::request," docs.rs. [Online].
    Available: https://docs.rs/limine/latest/limine/request/struct.MemoryMapRequest.html.
    Accessed: May 17, 2026.

[6] limine-protocol crate documentation, "HHDMRequest," docs.rs. [Online]. Available:
    https://docs.rs/limine-protocol/latest/limine_protocol/struct.HHDMRequest.html.
    Accessed: May 17, 2026.

[7] Free Software Foundation, "Using LD, the GNU linker — Scripts," GNU manuals. [Online].
    Available: https://ftp.gnu.org/old-gnu/Manuals/ld/html_node/ld_6.html.
    Accessed: May 17, 2026.

[8] LLVM Project, "Linker Script implementation notes and policy — LLD documentation,"
    LLVM. [Online]. Available: https://lld.llvm.org/ELF/linker_script.html.
    Accessed: May 17, 2026.

[9] LLVM Project, "Clang command line argument reference," LLVM. [Online]. Available:
    https://clang.llvm.org/docs/ClangCommandLineReference.html. Accessed: May 17, 2026.
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti kecuali nama/NIM/kelas | Ya (nama/NIM/kelas dikosongkan untuk privasi; wajib diisi mahasiswa) |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU/test dilampirkan | Ya |
| Artefak penting dicatat | Ya |
| Desain, invariants, ownership, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya — "siap uji QEMU", bukan "siap produksi" |
| Rubrik penilaian diisi (estimasi mandiri) | Ya |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
3c95f7b — m7: fix QEMU log filename to m7_qemu.log
```

Status akhir yang diklaim:

```text
siap uji QEMU untuk Virtual Memory Manager awal
```

Ringkasan satu paragraf:

```text
Pada praktikum M7 ini, saya berhasil mengimplementasikan Virtual Memory Manager awal untuk
kernel MCSOS berbasis x86_64 4-level paging. Library vmm.c (~150 baris C17 freestanding)
menyediakan API map/query/unmap halaman 4 KiB dengan validasi canonical address dan
alignment, primitive invlpg dan CR3, serta adapter phys_to_virt yang eksplisit. Semua 9
invariant VMM terpenuhi dan dibuktikan melalui host unit test deterministik, audit nm -u
(tidak ada unresolved symbol), dan verifikasi objdump (invlpg dan cr3 ada). QEMU smoke test
mengkonfirmasi integrasi kernel dengan log "[m7] VMM core initialized", "[m7] map/query OK",
"[m7] unmap OK", dan "[m7] kernel_main done" tanpa triple fault. Empat bug ditemukan dan
diperbaiki selama proses (UINT64_MAX, shell command di source file, duplikat Makefile target,
penamaan log). Keterbatasan utama: CR3 activation dan page fault diagnostics aktif belum
diimplementasikan; keduanya direncanakan sebagai pengayaan M7 / target M8.
```
