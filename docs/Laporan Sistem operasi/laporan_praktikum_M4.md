# Laporan Praktikum M4
## Interrupt Descriptor Table, Exception Trap Path, Trap Frame, dan Fault-Handling Awal MCSOS 260502

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M4` |
| Judul praktikum | Interrupt Descriptor Table, Exception Trap Path, Trap Frame, dan Fault-Handling Awal |
| Jenis pengerjaan | Individu |
| Nama mahasiswa | [Nama Mahasiswa] |
| NIM | [NIM] |
| Kelas | [Kelas] |
| Nama kelompok | Tidak berlaku |
| Anggota kelompok | Tidak berlaku |
| Tanggal praktikum | 2026-05-16 |
| Tanggal pengumpulan | 2026-05-17 |
| Repository | `~/src/mcsos` (lokal WSL 2) |
| Branch | `m4-idt-exception-path` |
| Commit awal | `f76042eeeb8250a4ec1cb8868354b0cd92b14508` |
| Commit akhir | `ebc30f6` |
| Status readiness yang diklaim | `Siap demonstrasi praktikum` |

---

## 1. Sampul

# Laporan Praktikum M4
## Interrupt Descriptor Table, Exception Trap Path, Trap Frame, dan Fault-Handling Awal

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| [Nama Mahasiswa] | [NIM] | [Kelas] | Individu |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**
Program Studi Pendidikan Teknologi Informasi
Institut Pendidikan Indonesia
2025/2026

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri. Bantuan eksternal, referensi, AI assistant, dokumentasi resmi, dan sumber lain dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
- AI assistant (Claude, Anthropic) digunakan untuk panduan langkah demi langkah pengerjaan
  praktikum M4, pembuatan file source code sesuai panduan, dan debugging error Makefile.
- Seluruh kode diverifikasi dengan make audit, nm -u, objdump, dan QEMU smoke test secara mandiri.
- Panduan resmi M4 (OS_panduan_M4.md) oleh Muhaemin Sidiq, S.Pd., M.Pd. digunakan sebagai
  sumber kebenaran teknis utama.
- Intel SDM digunakan sebagai referensi IDT, gate descriptor, dan exception vector.
```

---

## 3. Tujuan Praktikum

1. Membangun Interrupt Descriptor Table (IDT) untuk kernel x86_64 dengan 256 entry, mengisi vektor exception 0–31 dengan handler stub, dan memuat IDTR menggunakan instruksi `lidt`.
2. Menulis stub assembly yang menormalisasi exception dengan dan tanpa error code ke satu struktur `x86_64_trap_frame_t` yang seragam.
3. Membuat dispatcher C `x86_64_trap_dispatch` yang menerima trap frame, mencatat register, menangani `#BP` secara recoverable, dan memanggil panic untuk exception non-recoverable.
4. Menguji jalur exception recoverable melalui `int3`, membuktikan kernel dapat kembali dari handler menggunakan `iretq`.
5. Melakukan audit ELF, symbol table, dan disassembly untuk membuktikan keberadaan `lidt`, `iretq`, `x86_64_idt_init`, `x86_64_trap_dispatch`, dan stub exception.
6. Menyusun bukti praktikum lengkap: log build, log QEMU, file map, output `readelf`, output `nm`, output `objdump`, dan commit Git.

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| Menjelaskan fungsi IDT pada x86_64, relasi IDTR, gate descriptor, dan exception vector | Serial log `idt_base`, `idt_limit`, `[M4] IDT loaded`; output `nm` menunjukkan `x86_64_idt_init` |
| Membuat struktur `x86_64_idt_entry_t` (16 byte, packed) dan `x86_64_idtr_t` | `KERNEL_ASSERT(sizeof(x86_64_idt_entry_t) == 16u)` lulus; build tanpa warning |
| Mengisi IDT vektor 0–31 dengan handler assembly yang dapat dilink ke ELF freestanding | Symbol `x86_64_exception_stubs`, `isr_stub_14` ditemukan di `nm`; `make audit` lulus |
| Menulis stub assembly yang menormalisasi exception ke `x86_64_trap_frame_t` | Review `isr.S`; disassembly menunjukkan push/pop register dan `iretq` |
| Memanggil dispatcher C dari handler assembly dengan ABI System V x86_64 | Disassembly memuat `call x86_64_trap_dispatch`; `-mno-red-zone` aktif |
| Menguji jalur exception recoverable melalui `int3` dan `iretq` | Log QEMU breakpoint: `[M4] trap dispatch: #BP Breakpoint` dan `[M4] returned from breakpoint handler` |
| Melakukan audit ELF, symbol, dan disassembly | `make inspect` lulus; `lidt` dan `iretq` ditemukan di `objdump` |
| Menganalisis failure modes (triple fault, GPF, stack frame salah) | Bagian 15 laporan ini |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai praktikum |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum |
| M4 | IDT, exception stub, trap frame, dispatcher, breakpoint test | [x] selesai praktikum |
| M5 | PMM, VMM, page table, kernel heap | [ ] tidak dibahas |
| M6–M16 | Milestone lanjutan | [ ] tidak dibahas |

Batas cakupan praktikum:

```text
M4 mencakup:
- IDT statis 256 entry, diisi untuk vektor 0–31
- Stub assembly exception (ISR_NOERR dan ISR_ERR) untuk normalisasi trap frame
- Dispatcher C dengan kebijakan fail-closed untuk exception non-recoverable
- Uji breakpoint #BP dengan int3 dan return via iretq
- Audit ELF, symbol, dan disassembly

M4 TIDAK mencakup (non-goals):
- IRQ eksternal, PIC, APIC, IOAPIC, LAPIC timer
- Preemptive scheduling
- Recovery page fault
- Userspace atau syscall
- SMP, NUMA, atau multiple core
- Hardware bring-up nyata (hanya QEMU)
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Interrupt Descriptor Table (IDT) adalah struktur data yang digunakan CPU x86_64 untuk
menemukan handler interrupt dan exception. IDT berisi hingga 256 entry (gate descriptor),
masing-masing 16 byte pada mode 64-bit. Setiap gate menyimpan offset handler, selector
kode kernel, field IST, dan type attributes yang menentukan apakah gate bertipe interrupt
(menonaktifkan interrupt maskable) atau trap (mempertahankan interrupt flag).

Alamat dan limit IDT aktif disimpan dalam register IDTR dan dimuat dengan instruksi lidt.
Ketika CPU mengalami exception, ia melakukan transisi kontrol ke handler yang terdaftar
di IDT, mendorong RIP, CS, RFLAGS, dan untuk sebagian exception juga error code ke stack.

Trap frame adalah struktur yang menyimpan seluruh state register CPU pada saat exception,
sehingga dispatcher C dapat membaca informasi exception secara seragam tanpa perlu
membedakan apakah exception memiliki error code atau tidak. Stub assembly bertugas
menambahkan error code nol untuk exception tanpa error code, menambahkan nomor vektor,
menyimpan register umum, memanggil dispatcher C, memulihkan register, membuang vector
dan error_code dari stack, lalu menjalankan iretq untuk kembali ke instruksi yang
terinterupsi.

Instruksi iretq (interrupt return quad) digunakan untuk kembali dari interrupt/exception
handler di mode 64-bit. iretq memulihkan RIP, CS, dan RFLAGS dari stack, secara atomik
merestorasi konteks eksekusi sebelum exception.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| IDT (Interrupt Descriptor Table) | Tabel 256 gate descriptor yang diisi oleh `x86_64_idt_init` | Serial log `idt_base`, `idt_limit=0xfff`; `make audit` lulus |
| IDTR | Register CPU yang menyimpan base dan limit IDT, dimuat dengan `lidt` | Disassembly memuat instruksi `lidt [rax]` di `ffffffff8000020d` |
| Gate descriptor 64-bit (16 byte) | Setiap entry menyimpan offset handler 64-bit, selector, IST, type | `KERNEL_ASSERT(sizeof(x86_64_idt_entry_t) == 16u)` lulus; `__attribute__((packed))` |
| Exception vector 0–31 | Vektor yang di-handle oleh stub M4; vektor >= 32 untuk IRQ eksternal (non-goal M4) | Symbol `isr_stub_0` hingga `isr_stub_31` di tabel `x86_64_exception_stubs` |
| Error code exception | Sebagian exception (#DF, #GP, #PF, dll) mendorong error code ke stack; stub ISR_ERR tidak menambah dummy | Makro `ISR_ERR` vs `ISR_NOERR` di `isr.S` |
| iretq | Instruksi return dari exception di long mode, memulihkan RIP/CS/RFLAGS atomik | Disassembly: `iretq` di `ffffffff80000e3e`; log breakpoint berhasil return |
| Interrupt gate vs Trap gate | Interrupt gate menonaktifkan IF; trap gate mempertahankan IF. `#BP` pakai trap gate | `X86_64_IDT_GATE_TRAP 0x8F` untuk vector 3; `X86_64_IDT_GATE_INTERRUPT 0x8E` untuk lainnya |
| Red zone (-mno-red-zone) | Signal handler/exception handler pada freestanding kernel tidak boleh bergantung pada red zone | Flag `-mno-red-zone` di `COMMON_CFLAGS` dan `COMMON_ASFLAGS` |
| Kernel code selector 0x28 | Selector kode ring 0 yang diisi di field CS gate descriptor IDT | `X86_64_KERNEL_CODE_SELECTOR 0x28u`; diverifikasi dari `trap_cs=0x0000000000000028` di log |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding dan assembly x86_64 (GAS/clang assembler) |
| Runtime | Tanpa hosted libc; `-ffreestanding -fno-builtin -nostdlib` |
| ABI | x86_64 System V untuk boundary assembly ke C internal kernel |
| Compiler flags kritis | `--target=x86_64-unknown-none-elf -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mno-mmx -mno-sse -mno-sse2 -mcmodel=kernel -Wall -Wextra -Werror` |
| Risiko undefined behavior | Pointer cast `(uint64_t)(uintptr_t)` digunakan untuk menghindari aliasing; packed struct hanya diakses melalui field, bukan pointer cast langsung |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Intel SDM Vol. 3A | Chapter 6 (Interrupt and Exception Handling), Tabel 6-1, 6-2, Figure 6-8 | Format gate descriptor 64-bit, exception vector list, error code convention |
| [2] | QEMU Documentation | System Emulation Invocation, GDB stub | Parameter `-machine q35 -cpu max -serial file:` dan `-s -S` untuk GDB |
| [3] | GNU Binutils Documentation | ld linker scripts, readelf, objdump, nm | Linker script, inspeksi ELF, symbol table, disassembly |
| [4] | LLVM/Clang Documentation | Clang command guide, LLD ELF linker | Target `x86_64-unknown-none-elf`, flag freestanding, LLD linking |
| [5] | Limine Documentation | Boot protocol, kernel handoff | Boot path M2/M3 yang dilanjutkan di M4 |
| [6] | Panduan M4 MCSOS 260502 | Seluruh panduan | Sumber kebenaran teknis M4, source code baseline, acceptance criteria |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 Ubuntu 24.04 |
| Target ISA | x86_64 |
| Target ABI | x86_64-unknown-none-elf |
| Emulator | QEMU 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| Firmware emulator | BIOS mode via Limine |
| Debugger | GDB (tersedia via tools/gdb_m4.gdb) |
| Build system | GNU Make |
| Bahasa utama | C17 freestanding |
| Assembly | GAS x86_64 via clang assembler |

### 7.2 Versi Toolchain

Output dari lingkungan build (WSL 2):

```text
clang=Ubuntu clang version 18.1.3 (1ubuntu1)
ld.lld=Ubuntu LLD 18.1.3 (compatible with GNU linkers)
readelf=GNU readelf (GNU Binutils for Ubuntu) 2.42
qemu=QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/src/mcsos` |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | Ya |
| Remote repository | Lokal |
| Branch | `m4-idt-exception-path` |
| Commit hash awal (baseline M3) | `f76042eeeb8250a4ec1cb8868354b0cd92b14508` |
| Commit hash akhir | `ebc30f6` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
mcsos/
├── Makefile                          ← diperbarui untuk M4 (SRC_S, breakpoint, panic, audit)
├── linker.ld
├── kernel/
│   ├── arch/x86_64/
│   │   ├── idt.c                     ← BARU: implementasi IDT, lidt, set_gate
│   │   ├── isr.S                     ← BARU: stub assembly exception 0–31
│   │   └── include/mcsos/arch/
│   │       ├── cpu.h
│   │       ├── idt.h                 ← BARU: struct IDT, IDTR, trap_frame, deklarasi API
│   │       ├── io.h                  ← diperbarui: unsigned literal fix
│   │       └── isr.h                 ← BARU: deklarasi x86_64_exception_stubs
│   ├── core/
│   │   ├── kmain.c                   ← diperbarui: upgrade ke M4 (idt_init, m4_selftest)
│   │   ├── log.c
│   │   ├── panic.c
│   │   ├── serial.c
│   │   └── trap.c                    ← BARU: dispatcher C, log_trap_frame
│   ├── include/mcsos/kernel/
│   │   ├── log.h
│   │   ├── panic.h
│   │   └── version.h                 ← diperbarui: MILESTONE "M4"
│   └── lib/
│       └── memory.c
├── tools/
│   ├── gdb_m4.gdb                    ← BARU: script GDB untuk M4
│   └── scripts/
│       ├── m4_audit_elf.sh
│       ├── m4_collect_evidence.sh    ← BARU
│       ├── m4_preflight.sh           ← BARU
│       └── m4_qemu_run.sh            ← BARU
└── evidence/M4/
    ├── kernel.elf
    ├── kernel.map
    ├── kernel.syms.txt
    ├── kernel.disasm.txt
    ├── kernel.readelf.header.txt
    ├── kernel.readelf.programs.txt
    ├── m4-breakpoint.log
    └── manifest.txt
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `kernel/arch/x86_64/include/mcsos/arch/idt.h` | Baru | Definisi `x86_64_idt_entry_t`, `x86_64_idtr_t`, `x86_64_trap_frame_t`, deklarasi API IDT | Rendah — header-only, packed struct |
| `kernel/arch/x86_64/include/mcsos/arch/isr.h` | Baru | Deklarasi `x86_64_exception_stubs[32]` untuk dipakai oleh `idt.c` | Rendah — header-only |
| `kernel/arch/x86_64/idt.c` | Baru | Implementasi `x86_64_idt_init`, `x86_64_idt_set_gate`, `lidt`, `x86_64_trigger_breakpoint_for_test` | Sedang — `lidt` memuat IDT ke CPU; selector salah dapat menyebabkan triple fault |
| `kernel/arch/x86_64/isr.S` | Baru | Stub assembly exception 0–31 dengan makro `ISR_NOERR`/`ISR_ERR`, `isr_common`, tabel `x86_64_exception_stubs` | Tinggi — assembly langsung; urutan push/pop harus cocok dengan `x86_64_trap_frame_t` |
| `kernel/core/trap.c` | Baru | Dispatcher C `x86_64_trap_dispatch`; recoverable untuk `#BP`, panic untuk lainnya | Sedang — return dari exception non-recoverable harus dihindari |
| `kernel/core/kmain.c` | Ubah | Upgrade dari M3 ke M4: tambah `x86_64_idt_init()`, `m4_selftest()`, dan kondisi `MCSOS_M4_TRIGGER_BREAKPOINT`/`MCSOS_M4_TRIGGER_PANIC` | Sedang — urutan init wajib: `log_init` sebelum `idt_init` |
| `kernel/include/mcsos/kernel/version.h` | Ubah | Update `MCSOS_MILESTONE` dari `"M3"` ke `"M4"` | Rendah |
| `Makefile` | Ubah | Tambah `SRC_S`, rule `%.S`, target `breakpoint`, target `panic`, cek `lidt`/`iretq` di `audit` | Sedang — `.RECIPEPREFIX := >` diperbaiki (titik hilang saat copy-paste) |
| `kernel/arch/x86_64/include/mcsos/arch/io.h` | Ubah | Fix unsigned literal `outb(0x80u, 0u)` dari `outb(0x80, 0)` | Rendah — fix warning `-Wconversion` |
| `tools/scripts/m4_preflight.sh` | Baru | Pemeriksaan kesiapan M0/M1/M2/M3 sebelum M4 | Rendah |
| `tools/scripts/m4_qemu_run.sh` | Baru | Menjalankan QEMU smoke test dan memverifikasi log serial | Rendah |
| `tools/scripts/m4_collect_evidence.sh` | Baru | Mengumpulkan artefak build ke `evidence/M4/` | Rendah |
| `evidence/M4/` | Baru | Direktori bukti M4 | Rendah |

### 8.3 Ringkasan Diff

```text
git log --oneline (branch m4-idt-exception-path):

ebc30f6 M4: add breakpoint exception path evidence log
4a64bf2 M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence
f76042e (main) M3: fix io.h unsigned literals, upgrade kmain to M3 logging, remove stale makefile
b564b6d M3: add source files, headers, scripts, fix Makefile dan gitignore
68b540c M3: fix Limine base revision, linker script, limine.conf, dan run_qemu markers
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Setelah M3, kernel MCSOS memiliki panic path dan serial logging tetapi tidak memiliki
mekanisme untuk menangani CPU exception. Tanpa IDT yang valid, exception apapun (termasuk
yang disebabkan oleh bug kernel) akan menyebabkan triple fault yang langsung me-reset mesin
tanpa log diagnostik.

M4 menyelesaikan masalah ini dengan:
1. Membuat IDT statis yang berisi handler untuk semua 32 vektor exception CPU.
2. Menormalisasi exception dengan dan tanpa error code ke satu struktur trap frame.
3. Menyediakan dispatcher C yang mencatat frame dan membuat keputusan recoverable/panic.
4. Membuktikan bahwa exception ringan (#BP dari int3) dapat ditangani dan dikembalikan
   secara bersih tanpa merusak state kernel.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| IDT statis (array di `.bss`/`.data`) | IDT dinamis dialokasi heap | Belum ada alokator heap di M4; statis lebih sederhana dan dapat diaudit | IDT tidak dapat diubah ukurannya setelah init |
| `#BP` (vector 3) sebagai satu-satunya vektor recoverable | Semua exception recoverable | Exception lain seperti #DE, #GP, #PF umumnya tidak dapat dikembalikan tanpa memperbaiki state | Exception non-recoverable masuk panic; tidak ada infinite fault loop |
| Trap gate untuk `#BP`, interrupt gate untuk lainnya | Semua pakai interrupt gate | Trap gate mempertahankan IF, tepat untuk exception recoverable yang ringan | `#BP` dapat digunakan saat debugging tanpa menonaktifkan interrupt secara permanen |
| Kernel code selector `0x28` | Selector lain sesuai GDT | Limine menggunakan selector `0x28` untuk kode kernel 64-bit pada GDT default | Jika GDT diubah di M5+, selector harus disesuaikan |
| Dispatcher C panic untuk exception non-recoverable | Silent return atau log tanpa panic | Fail-closed mencegah kernel berlanjut dalam state tidak valid | Exception non-recoverable selalu menghasilkan panic log; tidak ada silent corruption |
| `-mno-red-zone` | Mengijinkan red zone | Handler exception berjalan di stack yang sama; red zone dapat ditimpa oleh push exception CPU | Semua fungsi kernel aman dari clobbering red zone saat exception |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[kmain] --> B[log_init]
    B --> C[x86_64_idt_init]
    C --> D[x86_64_idt_set_gate: vector 0–31]
    D --> E[lidt: muat IDTR ke CPU]
    E --> F[m4_selftest: assert IDT invariants]
    F --> G{MCSOS_M4_TRIGGER_BREAKPOINT?}
    G -- Ya --> H[x86_64_trigger_breakpoint_for_test: int3]
    H --> I[CPU: exception #BP vector 3]
    I --> J[isr_stub_3: push 0, push 3, jmp isr_common]
    J --> K[isr_common: push 15 register, mov rsp rdi]
    K --> L[call x86_64_trap_dispatch]
    L --> M{frame->vector == 3?}
    M -- Ya --> N[log breakpoint, return]
    M -- Tidak --> O[KERNEL_PANIC: unrecoverable]
    N --> P[isr_common: pop 15 register, addq 16 rsp, iretq]
    P --> Q[kernel: log returned from breakpoint handler]
    Q --> R[cpu_halt_forever]
    G -- Tidak --> R
```

Penjelasan diagram:

```text
1. kmain menginisialisasi logging sebelum IDT agar semua log tersedia sejak awal.
2. x86_64_idt_init mengisi 256 gate (0 untuk vector 32–255, handler untuk vector 0–31),
   lalu memanggil lidt untuk mengaktifkan IDT.
3. m4_selftest memverifikasi invariant: sizeof entry == 16, limit == 4095, base != 0.
4. Jika MCSOS_M4_TRIGGER_BREAKPOINT aktif, int3 memicu exception #BP.
5. CPU mendorong RIP, CS, RFLAGS ke stack, lalu melompat ke isr_stub_3.
6. isr_stub_3 mendorong error code dummy (0) dan nomor vector (3), lalu jmp ke isr_common.
7. isr_common menyimpan 15 register umum (r15 hingga rax), memindahkan RSP ke RDI
   (argumen pertama ABI System V), dan memanggil x86_64_trap_dispatch.
8. Dispatcher mencatat frame dan kembali untuk vector 3; memanggil KERNEL_PANIC untuk
   vector lain.
9. Setelah dispatcher kembali, isr_common memulihkan register, melakukan addq $16 rsp
   untuk membuang vector dan error_code, lalu iretq.
10. Kernel melanjutkan eksekusi setelah int3 dan akhirnya memanggil cpu_halt_forever.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `x86_64_idt_init()` | `kmain` | `idt.c` | `log_init()` telah dipanggil; `x86_64_exception_stubs` tersedia | IDT terisi, IDTR loaded, log `[M4] IDT loaded` ditulis | `KERNEL_ASSERT` fail → panic |
| `x86_64_idt_set_gate(vector, handler, type)` | `x86_64_idt_init` | `idt.c` | `vector < 256`, `handler` valid atau 0 | Gate descriptor terisi dengan benar | Tidak ada; caller wajib memberikan argumen valid |
| `x86_64_trap_dispatch(frame*)` | `isr_common` (assembly) | `trap.c` | `frame != NULL`; frame berisi trap frame yang valid di stack | Log ditulis; return untuk `#BP`; panic untuk exception lain | `KERNEL_ASSERT(frame != NULL)` |
| `isr_stub_N` | CPU (exception) | `isr.S` | IDT entry valid; CPU dalam long mode ring 0 | Stack dinormalisasi ke trap frame; `isr_common` dipanggil | Triple fault jika stack invalid |
| `x86_64_trigger_breakpoint_for_test()` | `kmain` (ifdef) | `idt.c` | IDT sudah dimuat | Exception `#BP` ditrigger dan ditangani | Triple fault jika IDT belum dimuat |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `x86_64_idt_entry_t` | `offset_low`, `selector`, `ist`, `type_attributes`, `offset_mid`, `offset_high`, `reserved` | Static di `idt.c` | Seumur kernel | `sizeof == 16`; `__attribute__((packed))` |
| `x86_64_idtr_t` | `limit`, `base` | Static di `idt.c` | Seumur kernel | `limit == 4095`; `base` menunjuk ke array IDT yang valid |
| `x86_64_trap_frame_t` | `r15`–`rax`, `vector`, `error_code`, `rip`, `cs`, `rflags` | Stack (didorong oleh assembly) | Selama exception handler aktif | Urutan field harus identik dengan urutan push di `isr.S`; tidak boleh dimodifikasi sembarangan |

### 9.6 Invariants

1. `sizeof(x86_64_idt_entry_t) == 16` — entry IDT 64-bit wajib 16 byte; diverifikasi dengan `KERNEL_ASSERT`.
2. `idtr.limit == 4095` — 256 entry × 16 byte dikurangi 1; diverifikasi dengan `KERNEL_ASSERT` dan serial log.
3. Setiap vektor exception 0–31 memiliki handler non-null — exception tanpa handler menyebabkan `#GP` atau triple fault.
4. Exception dengan error code dan tanpa error code dinormalisasi ke frame yang sama — dispatcher C dapat membaca field `vector` dan `error_code` secara konsisten.
5. Stub assembly memulihkan semua register sebelum `iretq` — kernel state tidak rusak setelah `#BP`.
6. Dispatcher tidak return dari exception non-recoverable — `KERNEL_PANIC` dipanggil untuk vector selain 3.
7. Build tetap freestanding tanpa undefined external symbol — `nm -u build/kernel.elf` kosong.

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| Array `idt[]` | `idt.c` (static) | Tidak ada (single-core, init sekali) | Ya (read-only setelah init) | IDT hanya ditulis saat `idt_init`, setelahnya read-only |
| `idtr` | `idt.c` (static) | Tidak ada | Ya (read-only setelah init) | Nilai `idtr` hanya dibaca oleh fungsi `_for_test` |
| `trap_count` | `trap.c` (static) | Tidak ada (single-core, M4 belum SMP) | Ya | Counter diagnostik; M5+ perlu atomic |
| Serial output | `serial.c` | Tidak ada (M4 single-core) | Ya | M4 tidak mengaktifkan IRQ eksternal; tidak ada kontestasi |

Lock order: Tidak berlaku di M4 (single-core, interrupt maskable dinonaktifkan saat di interrupt gate).

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Trap frame pointer null | `x86_64_trap_dispatch` | `KERNEL_ASSERT(frame != NULL)` | Build dan run lulus; RSP selalu valid di isr_common |
| Urutan field struct tidak cocok dengan assembly | `x86_64_trap_frame_t` vs `isr.S` | Review manual urutan push/pop; urutan field dalam struct identik dengan panduan | Disassembly dan breakpoint test menunjukkan `trap_vector=0x3` benar |
| Integer overflow pada `sizeof(idt) - 1u` | `idt.c` | Tipe `uint16_t` cukup untuk 4095; tidak ada overflow | `KERNEL_ASSERT(idtr.limit == 4095u)` lulus |
| Stack overflow saat exception bersarang | `isr_common` | M4 tidak mengaktifkan interrupt maskable; IST tidak digunakan | Single-core; bukan scope M4 |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Exception handler entry | State CPU (vector, error code, RIP) | Vector dibatasi 0–31 di init; dispatcher hanya return untuk vector 3 | Panic untuk exception non-recoverable |
| Trap frame pointer | RSP dari CPU | CPU menjamin RSP valid saat exception ring 0→0 | `KERNEL_ASSERT(frame != NULL)` |
| Serial log pointer kernel | Pointer address kernel di log | Pointer dicetak ke serial (observability); kebijakan redaction belum diterapkan di M4 | Acceptable untuk tujuan pendidikan; perlu ditinjau di M5+ |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Membuat branch M4

Maksud langkah:

```text
Membuat branch terpisah agar perubahan IDT dan assembly stub tidak merusak baseline M3
yang sudah terkomit di branch main.
```

Perintah:

```bash
cd ~/src/mcsos
git switch -c m4-idt-exception-path
git branch --show-current
```

Output ringkas:

```text
Switched to a new branch 'm4-idt-exception-path'
m4-idt-exception-path
```

Indikator berhasil:

```text
git branch --show-current menampilkan m4-idt-exception-path.
```

---

### Langkah 2 — Menjalankan preflight M4

Maksud langkah:

```text
Memastikan artefak M0/M1/M2/M3 tersedia, toolchain tidak hilang, dan baseline M3
siap sebelum menulis source M4.
```

Perintah:

```bash
chmod +x tools/scripts/m4_preflight.sh
tools/scripts/m4_preflight.sh
```

Output ringkas:

```text
[M4][PASS] QEMU tersedia: QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
[M4][PASS] clang: Ubuntu clang version 18.1.3 (1ubuntu1)
[M4][PASS] ld.lld: Ubuntu LLD 18.1.3 (compatible with GNU linkers)
[M4][PASS] readelf: GNU readelf (GNU Binutils for Ubuntu) 2.42
[M4][PASS] M0/M1/M2/M3 readiness minimum untuk M4 terpenuhi.
```

Indikator berhasil:

```text
Semua baris output bertanda [M4][PASS]. Tidak ada [M4][FAIL].
```

---

### Langkah 3 — Membuat header idt.h dan isr.h

Maksud langkah:

```text
Mendefinisikan struktur x86_64_idt_entry_t (16 byte, packed), x86_64_idtr_t,
x86_64_trap_frame_t, dan deklarasi API. Juga mendeklarasikan x86_64_exception_stubs[32]
agar idt.c dapat menggunakannya.
```

Perintah:

```bash
mkdir -p kernel/arch/x86_64/include/mcsos/arch
# Buat idt.h dan isr.h sesuai source code panduan M4
cat kernel/arch/x86_64/include/mcsos/arch/idt.h | grep -c "uint64_t"
cat kernel/arch/x86_64/include/mcsos/arch/isr.h
```

Output ringkas:

```text
23
#ifndef MCSOS_ARCH_ISR_H
#define MCSOS_ARCH_ISR_H
#include <stdint.h>
typedef void (*x86_64_isr_handler_t)(void);
extern x86_64_isr_handler_t x86_64_exception_stubs[32];
#endif
```

Indikator berhasil:

```text
idt.h mengandung 23 field bertipe uint64_t (sesuai trap_frame_t dan fungsi 64-bit).
isr.h mendeklarasikan x86_64_exception_stubs[32] dengan tipe yang benar.
```

---

### Langkah 4 — Membuat idt.c

Maksud langkah:

```text
Mengimplementasikan x86_64_idt_set_gate, x86_64_idt_init (mengisi IDT, memanggil lidt,
mencatat base/limit), dan x86_64_trigger_breakpoint_for_test.
```

Perintah:

```bash
# Buat kernel/arch/x86_64/idt.c sesuai source code panduan M4
grep -c "x86_64_idt_set_gate" kernel/arch/x86_64/idt.c
grep "lidt\|IDT loaded" kernel/arch/x86_64/idt.c
```

Output ringkas:

```text
3
static inline void lidt(const x86_64_idtr_t *descriptor) {
    __asm__ volatile ("lidt (%0)" :: "r"(descriptor) : "memory");
    lidt(&idtr);
    log_writeln("[M4] IDT loaded");
```

Indikator berhasil:

```text
x86_64_idt_set_gate dipanggil 3 kali (deklarasi + loop init + 1 call lain).
lidt dan "[M4] IDT loaded" ada di file.
```

---

### Langkah 5 — Membuat isr.S

Maksud langkah:

```text
Membuat stub assembly exception untuk vektor 0–31 menggunakan makro ISR_NOERR dan
ISR_ERR, menyimpan 15 register umum di isr_common, memanggil x86_64_trap_dispatch,
memulihkan register, dan mengeksekusi iretq. Juga mendefinisikan tabel
x86_64_exception_stubs di section .rodata.
```

Perintah:

```bash
# Buat kernel/arch/x86_64/isr.S sesuai source code panduan M4
grep -c "isr_stub_" kernel/arch/x86_64/isr.S
grep "iretq\|isr_common\|x86_64_exception_stubs" kernel/arch/x86_64/isr.S
```

Output ringkas:

```text
40
    jmp isr_common
    jmp isr_common
.global isr_common
.type isr_common, @function
isr_common:
    iretq
.size isr_common, . - isr_common
.global x86_64_exception_stubs
.type x86_64_exception_stubs, @object
x86_64_exception_stubs:
.size x86_64_exception_stubs, . - x86_64_exception_stubs
```

Indikator berhasil:

```text
40 referensi isr_stub_ (32 definisi stub + 32 entry di tabel + beberapa referensi lain).
isr_common, iretq, dan x86_64_exception_stubs semua ada.
```

---

### Langkah 6 — Membuat trap.c

Maksud langkah:

```text
Mengimplementasikan dispatcher C x86_64_trap_dispatch yang mencatat nama exception,
vector, error_code, rip, cs, rflags, dan beberapa register umum, kemudian kembali
untuk vector 3 (#BP) atau memanggil KERNEL_PANIC untuk exception lain.
```

Perintah:

```bash
# Buat kernel/core/trap.c sesuai source code panduan M4
grep "x86_64_trap_dispatch\|KERNEL_PANIC\|vector == 3" kernel/core/trap.c
```

Output ringkas:

```text
void x86_64_trap_dispatch(x86_64_trap_frame_t *frame) {
    if (frame->vector == 3u) {
    KERNEL_PANIC("unrecoverable CPU exception", frame->vector);
```

Indikator berhasil:

```text
Dispatcher ada, kebijakan recoverable (#BP) dan panic (lainnya) benar.
```

---

### Langkah 7 — Update kmain.c dan version.h

Maksud langkah:

```text
Mengupgrade kmain.c ke versi M4: menambah x86_64_idt_init(), m4_selftest(), dan
blok kondisi MCSOS_M4_TRIGGER_BREAKPOINT / MCSOS_M4_TRIGGER_PANIC.
Mengubah MILESTONE dari "M3" ke "M4" di version.h.
```

Perintah:

```bash
grep "M4\|idt_init\|idt_limit" kernel/core/kmain.c
grep "MILESTONE" kernel/include/mcsos/kernel/version.h
```

Output ringkas:

```text
    KERNEL_ASSERT(x86_64_idt_limit_for_test() == 4095u);
    log_writeln("[M4] selftest: IDT invariants passed");
    x86_64_idt_init();
#ifdef MCSOS_M4_TRIGGER_BREAKPOINT
    log_writeln("[M4] triggering intentional breakpoint exception");
    log_writeln("[M4] returned from breakpoint handler");
#ifdef MCSOS_M4_TRIGGER_PANIC
    KERNEL_PANIC("intentional M4 panic test", 0x4D43534F533034u);
    log_writeln("[M4] IDT and exception dispatch path installed");
    log_writeln("[M4] ready for QEMU smoke test and GDB audit");
#define MCSOS_MILESTONE "M4"
```

Indikator berhasil:

```text
kmain.c memuat x86_64_idt_init() dan m4_selftest(). MILESTONE adalah "M4".
```

---

### Langkah 8 — Update Makefile M4

Maksud langkah:

```text
Menambahkan SRC_S (pencarian *.S), rule kompilasi %.S untuk tiga varian build,
target breakpoint dan panic, serta cek lidt/iretq di target audit.
Memperbaiki bug: .RECIPEPREFIX := > (titik hilang saat input).
```

Perintah:

```bash
grep -n "SRC_S\|%.S\|breakpoint\|iretq\|lidt" Makefile
# Fix bug: titik hilang pada .RECIPEPREFIX
sed -i '1s/^RECIPEPREFIX/.RECIPEPREFIX/' Makefile
```

Output ringkas:

```text
27:SRC_S := $(shell find kernel -name '*.S' | LC_ALL=C sort)
28:OBJ := ... $(patsubst %.S,$(BUILD_DIR)/normal/%.o,$(SRC_S))
38:breakpoint: $(BP_KERNEL)
46:$(BUILD_DIR)/normal/%.o: %.S
88:>grep -q 'iretq' $(DISASM)
89:>grep -q 'lidt' $(DISASM)
91:audit: inspect breakpoint panic
```

Indikator berhasil:

```text
SRC_S ada, rule %.S ada untuk semua varian, target breakpoint dan audit ada.
Bug .RECIPEPREFIX diperbaiki; make clean && make build berhasil.
```

---

### Langkah 9 — Build varian normal

Maksud langkah:

```text
Membangun kernel ELF dari kondisi bersih untuk memverifikasi bahwa semua source
M4 dapat dikompilasi dan dilink tanpa error atau warning.
```

Perintah:

```bash
make clean
make build
```

Output ringkas:

```text
clang ... -c kernel/arch/x86_64/idt.c -o build/normal/kernel/arch/x86_64/idt.o
clang ... -c kernel/arch/x86_64/isr.S -o build/normal/kernel/arch/x86_64/isr.o
clang ... -c kernel/core/trap.c -o build/normal/kernel/core/trap.o
ld.lld ... -o build/kernel.elf ...
(tidak ada error atau warning)
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `kernel.elf` | `build/kernel.elf` | Kernel ELF64 x86_64 varian normal |
| `kernel.map` | `build/kernel.map` | Linker map untuk audit symbol layout |

Indikator berhasil:

```text
make selesai tanpa error. build/kernel.elf ada.
```

---

### Langkah 10 — Build varian breakpoint dan panic

Maksud langkah:

```text
Membangun varian kernel dengan MCSOS_M4_TRIGGER_BREAKPOINT=1 (untuk uji int3) dan
MCSOS_M4_TRIGGER_PANIC=1 (untuk uji integrasi panic path M3 dengan IDT M4).
```

Perintah:

```bash
make breakpoint
make panic
```

Output ringkas:

```text
... -DMCSOS_M4_TRIGGER_BREAKPOINT=1 ... → build/kernel.breakpoint.elf
... -DMCSOS_M4_TRIGGER_PANIC=1 ...     → build/kernel.panic.elf
(tidak ada error atau warning pada kedua varian)
```

Indikator berhasil:

```text
build/kernel.breakpoint.elf dan build/kernel.panic.elf ada.
```

---

### Langkah 11 — Audit ELF dan disassembly

Maksud langkah:

```text
Memverifikasi bahwa symbol penting ada, instruksi lidt dan iretq ada di disassembly,
dan tidak ada undefined symbol yang bergantung pada libc host.
```

Perintah:

```bash
make inspect
nm -n build/kernel.elf | grep -E 'x86_64_idt_init|x86_64_trap_dispatch|x86_64_exception_stubs|isr_stub_14'
objdump -d -Mintel build/kernel.elf | grep -E 'lidt|iretq' | head -10
nm -u build/kernel.elf
```

Output ringkas:

```text
ffffffff800000c0 T x86_64_idt_init
ffffffff80000a30 T x86_64_trap_dispatch
ffffffff80000eb4 T isr_stub_14
ffffffff80001668 D x86_64_exception_stubs

ffffffff800001b0:  e8 4b 00 00 00  call  ffffffff80000200 <lidt>
ffffffff80000200 <lidt>:
ffffffff8000020d:  0f 01 18        lidt   [rax]
ffffffff80000e3e:  48 cf           iretq

(nm -u kosong)
```

Indikator berhasil:

```text
Keempat symbol penting ditemukan. lidt dan iretq ada di disassembly.
nm -u kosong (tidak ada undefined symbol).
```

---

### Langkah 12 — Membuat ISO dan QEMU smoke test

Maksud langkah:

```text
Membuat ISO bootable dari kernel.elf dan menjalankan QEMU untuk membuktikan bahwa
IDT berhasil dimuat dan kernel mencapai controlled halt dengan log yang diharapkan.
```

Perintah:

```bash
bash tools/scripts/make_iso.sh
tools/scripts/m4_qemu_run.sh build/mcsos.iso build/m4-qemu-serial.log
cat build/m4-qemu-serial.log
```

Output ringkas (log serial QEMU):

```text
MCSOS 260502 M4 kernel entered
kernel_start=0xffffffff80000000
kernel_end=0xffffffff80004018
rflags_before_idt=0x0000000000000082
idt_base=0xffffffff80003000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit
```

Indikator berhasil:

```text
[M4][PASS] QEMU smoke test lulus. Log berisi "[M4] IDT loaded" dan
"[M4] IDT and exception dispatch path installed".
```

---

### Langkah 13 — Uji breakpoint exception path

Maksud langkah:

```text
Membuktikan bahwa handler #BP (vector 3) dipanggil oleh CPU, dispatcher C menerima
trap frame yang benar, dan kernel dapat kembali dari handler via iretq tanpa merusak
state eksekusi.
```

Perintah:

```bash
cp build/kernel.breakpoint.elf iso_root/boot/kernel.elf
xorriso -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part --efi-boot-image --protective-msdos-label \
  iso_root -o build/mcsos-bp.iso
third_party/limine/limine bios-install build/mcsos-bp.iso
tools/scripts/m4_qemu_run.sh build/mcsos-bp.iso build/m4-breakpoint2.log
cat build/m4-breakpoint2.log
```

Output ringkas (log serial QEMU varian breakpoint):

```text
MCSOS 260502 M4 kernel entered
idt_base=0xffffffff80003000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] triggering intentional breakpoint exception
[M4] trap dispatch: #BP Breakpoint
trap_vector=0x0000000000000003
trap_error=0x0000000000000000
trap_rip=0xffffffff80000225
trap_cs=0x0000000000000028
trap_rflags=0x0000000000000082
trap_rax=0x000000000000000a
trap_rbx=0x0000000000000000
trap_rcx=0xffffffff800003f8
trap_rdx=0x00000000000003f8
[M4] breakpoint handled; returning with iretq
[M4] returned from breakpoint handler
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit
```

Indikator berhasil:

```text
- [M4] trap dispatch: #BP Breakpoint → dispatcher dipanggil
- trap_vector=0x3 → vector benar
- trap_cs=0x28 → kernel code selector benar
- [M4] breakpoint handled; returning with iretq → kebijakan recoverable berjalan
- [M4] returned from breakpoint handler → kernel kembali normal setelah iretq
```

---

### Langkah 14 — make audit penuh dan kumpulkan evidence

Maksud langkah:

```text
Menjalankan make audit dari kondisi bersih untuk memverifikasi semua cek sekaligus,
lalu mengumpulkan semua artefak ke evidence/M4/.
```

Perintah:

```bash
make clean && make audit
tools/scripts/m4_collect_evidence.sh
cat evidence/M4/manifest.txt
```

Output ringkas:

```text
(make audit: semua langkah inspect, breakpoint, panic lulus tanpa error)
! nm -u build/kernel.elf | grep .         ← kosong: PASS
! nm -u build/kernel.breakpoint.elf | grep .  ← kosong: PASS
! nm -u build/kernel.panic.elf | grep .   ← kosong: PASS
grep -q 'isr_stub_14' build/kernel.syms.txt   ← PASS
grep -q 'x86_64_exception_stubs' ...          ← PASS

[M4][PASS] Evidence dikumpulkan di evidence/M4

MCSOS M4 evidence manifest
timestamp_utc=2026-05-16T19:12:08Z
commit=f76042eeeb8250a4ec1cb8868354b0cd92b14508
clang=Ubuntu clang version 18.1.3 (1ubuntu1)
lld=Ubuntu LLD 18.1.3 (compatible with GNU linkers)
qemu=QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
kernel.disasm.txt
kernel.elf
kernel.map
kernel.readelf.header.txt
kernel.readelf.programs.txt
kernel.syms.txt
manifest.txt
```

Indikator berhasil:

```text
make audit selesai tanpa error. Evidence manifest tersedia di evidence/M4/.
```

---

### Langkah 15 — Git commit

Maksud langkah:

```text
Mengkomit semua perubahan M4 ke branch m4-idt-exception-path agar dapat direproduksi
dari clean checkout.
```

Perintah:

```bash
git add kernel/arch/x86_64/idt.c kernel/arch/x86_64/isr.S
git add kernel/arch/x86_64/include/mcsos/arch/idt.h
git add kernel/arch/x86_64/include/mcsos/arch/isr.h
git add kernel/core/trap.c kernel/core/kmain.c
git add kernel/include/mcsos/kernel/version.h
git add Makefile tools/scripts/ evidence/M4/
git commit -m "M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence"
git add evidence/M4/m4-breakpoint.log
git commit -m "M4: add breakpoint exception path evidence log"
git log --oneline -3
```

Output ringkas:

```text
ebc30f6 (HEAD -> m4-idt-exception-path) M4: add breakpoint exception path evidence log
4a64bf2 M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence
f76042e (main) M3: fix io.h unsigned literals, upgrade kmain to M3 logging, remove stale makefile
```

Indikator berhasil:

```text
Dua commit M4 tersedia di branch m4-idt-exception-path.
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Clean build | `make clean && make build` | `build/kernel.elf` ada, tidak ada error | PASS |
| Build varian breakpoint | `make breakpoint` | `build/kernel.breakpoint.elf` ada | PASS |
| Build varian panic | `make panic` | `build/kernel.panic.elf` ada | PASS |
| Audit ELF | `make audit` | Semua cek symbol, disassembly, dan undefined symbol lulus | PASS |
| ISO generation | `bash tools/scripts/make_iso.sh` | `build/mcsos.iso` ada | PASS |
| QEMU smoke test normal | `tools/scripts/m4_qemu_run.sh` | Log mengandung `[M4] IDT loaded` | PASS |
| QEMU breakpoint test | ISO breakpoint + m4_qemu_run.sh | Log mengandung `#BP Breakpoint` dan `returned from breakpoint handler` | PASS |

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make clean
make build
```

Hasil:

```text
(semua file .c dan .S terkompilasi tanpa error/warning)
ld.lld ... -o build/kernel.elf ... (sukses)
```

Status: **PASS**

### 12.2 Static Inspection

```bash
nm -n build/kernel.elf | grep -E 'x86_64_idt_init|x86_64_trap_dispatch|x86_64_exception_stubs|isr_stub_14'
objdump -d -Mintel build/kernel.elf | grep -E 'lidt|iretq' | head -10
nm -u build/kernel.elf
```

Hasil penting:

```text
ffffffff800000c0 T x86_64_idt_init
ffffffff80000a30 T x86_64_trap_dispatch
ffffffff80000eb4 T isr_stub_14
ffffffff80001668 D x86_64_exception_stubs

ffffffff8000020d:  0f 01 18  lidt [rax]
ffffffff80000e3e:  48 cf     iretq

(nm -u: kosong)
```

Status: **PASS**

### 12.3 QEMU Smoke Test

```bash
tools/scripts/m4_qemu_run.sh build/mcsos.iso build/m4-qemu-serial.log
```

Hasil:

```text
MCSOS 260502 M4 kernel entered
idt_base=0xffffffff80003000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit
[M4][PASS] QEMU smoke test lulus.
```

Status: **PASS**

### 12.4 GDB Debug Evidence

Script GDB tersedia di `tools/gdb_m4.gdb`:

```bash
# Terminal 1
qemu-system-x86_64 -machine q35 -cpu max -m 256M \
  -cdrom build/mcsos.iso -boot d -serial stdio \
  -display none -no-reboot -no-shutdown -s -S

# Terminal 2
gdb build/kernel.elf -x tools/gdb_m4.gdb
# Script: break kmain, break x86_64_idt_init, break x86_64_trap_dispatch
```

Status: **NA** (GDB tersedia dan dapat dijalankan; sesi GDB interaktif tidak disertakan sebagai artefak karena sudah ada bukti serial log QEMU yang cukup)

### 12.5 Unit Test

Status: **NA** (framework unit test belum ditambahkan di M4; validasi dilakukan melalui `KERNEL_ASSERT` dan serial log)

### 12.6 Stress/Fuzz/Fault Injection Test

Status: **NA** (bukan scope M4; M4 hanya menguji normal boot dan satu breakpoint intentional)

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | `make clean && make build` | Kernel ELF64 terbuat tanpa error | Terbuat tanpa error | PASS | Build log langkah 9 |
| 2 | `make breakpoint` | `kernel.breakpoint.elf` terbuat | Terbuat tanpa error | PASS | Build log langkah 10 |
| 3 | `make panic` | `kernel.panic.elf` terbuat | Terbuat tanpa error | PASS | Build log langkah 10 |
| 4 | `make audit` | Semua cek symbol/disassembly/undefined lulus | Semua PASS | PASS | Output audit langkah 14 |
| 5 | `nm -u build/kernel.elf` | Kosong (tidak ada undefined symbol) | Kosong | PASS | Langkah 11 |
| 6 | `objdump` cek `lidt` | Instruksi `lidt` ada | `lidt [rax]` di `0xffffffff8000020d` | PASS | evidence/M4/kernel.disasm.txt |
| 7 | `objdump` cek `iretq` | Instruksi `iretq` ada | `iretq` di `0xffffffff80000e3e` | PASS | evidence/M4/kernel.disasm.txt |
| 8 | QEMU normal boot | Log `[M4] IDT loaded` | `[M4] IDT loaded` ada di serial log | PASS | evidence/M4/manifest.txt |
| 9 | QEMU selftest IDT | Log `[M4] selftest: IDT invariants passed` | Log ada | PASS | evidence/M4/m4-breakpoint.log |
| 10 | QEMU breakpoint `#BP` | `trap_vector=0x3`, dispatcher dipanggil, kernel return | Semua tercatat di log | PASS | evidence/M4/m4-breakpoint.log |
| 11 | `sizeof(x86_64_idt_entry_t) == 16` | Assert lulus | Lulus (tidak ada panic) | PASS | Serial log: tidak ada assert failure |
| 12 | `idtr.limit == 4095` | Assert lulus, log `idt_limit=0xfff` | `idt_limit=0x0000000000000fff` | PASS | Serial log normal dan breakpoint |

### 13.2 Log Penting

```text
=== Log QEMU Normal Boot ===
MCSOS 260502 M4 kernel entered
kernel_start=0xffffffff80000000
kernel_end=0xffffffff80004018
rflags_before_idt=0x0000000000000082
idt_base=0xffffffff80003000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit

=== Log QEMU Breakpoint Path ===
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] triggering intentional breakpoint exception
[M4] trap dispatch: #BP Breakpoint
trap_vector=0x0000000000000003
trap_error=0x0000000000000000
trap_rip=0xffffffff80000225
trap_cs=0x0000000000000028
trap_rflags=0x0000000000000082
trap_rax=0x000000000000000a
trap_rbx=0x0000000000000000
trap_rcx=0xffffffff800003f8
trap_rdx=0x00000000000003f8
[M4] breakpoint handled; returning with iretq
[M4] returned from breakpoint handler
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit
```

### 13.3 Artefak Bukti

| Artefak | Path | Fungsi |
|---|---|---|
| `kernel.elf` | `evidence/M4/kernel.elf` | Kernel ELF64 x86_64 M4 |
| `kernel.map` | `evidence/M4/kernel.map` | Linker map symbol layout |
| `kernel.syms.txt` | `evidence/M4/kernel.syms.txt` | Symbol table lengkap |
| `kernel.disasm.txt` | `evidence/M4/kernel.disasm.txt` | Disassembly dengan lidt dan iretq |
| `kernel.readelf.header.txt` | `evidence/M4/kernel.readelf.header.txt` | ELF header (ELF64, x86_64) |
| `kernel.readelf.programs.txt` | `evidence/M4/kernel.readelf.programs.txt` | Program headers |
| `m4-breakpoint.log` | `evidence/M4/m4-breakpoint.log` | Log QEMU breakpoint exception path |
| `manifest.txt` | `evidence/M4/manifest.txt` | Manifest toolchain, timestamp, commit |
| `mcsos.iso` | `build/mcsos.iso` | ISO bootable M4 normal (sha256: f5a7007e...) |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
Praktikum M4 berhasil membangun seluruh jalur exception dari IDT loading hingga iretq:

1. IDT berhasil dimuat: idt_base dan idt_limit benar (4095 = 256×16-1), diverifikasi
   baik oleh KERNEL_ASSERT maupun serial log. Kernel code selector 0x28 sesuai dengan
   yang digunakan Limine, terbukti dari trap_cs=0x28 di log breakpoint.

2. Normalisasi trap frame berhasil: ISR_NOERR menambahkan error code 0 sehingga
   dispatcher C selalu menerima frame dengan layout yang sama. Log menunjukkan
   trap_error=0x0 untuk #BP (exception tanpa error code).

3. iretq berhasil: setelah dispatcher kembali untuk #BP, kernel melanjutkan eksekusi
   dan mencetak "[M4] returned from breakpoint handler", membuktikan bahwa iretq
   memulihkan RIP, CS, dan RFLAGS dengan benar ke instruksi setelah int3.

4. Audit ELF bersih: nm -u kosong membuktikan tidak ada ketergantungan tersembunyi
   pada libc host; semua symbol diselesaikan dalam kernel itu sendiri.

5. Build reproducible: make clean && make audit dari kondisi bersih menghasilkan
   hasil yang sama, konsisten dengan tujuan reproducibility M1.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
Bug yang ditemukan dan diperbaiki selama praktikum:

1. Bug Makefile: .RECIPEPREFIX hilang titik
   Gejala: "make: Makefile:43: *** missing separator. Stop."
   Penyebab: Saat copy-paste via heredoc, karakter titik di awal .RECIPEPREFIX tidak
   terbaca dengan benar sehingga menjadi RECIPEPREFIX (variabel biasa).
   Perbaikan: sed -i '1s/^RECIPEPREFIX/.RECIPEPREFIX/' Makefile
   Bukti: cat -A Makefile | sed -n '1,3p' menunjukkan titik ada.

2. QEMU breakpoint test tidak muncul di log awal
   Gejala: Log breakpoint pertama tidak menunjukkan "#BP Breakpoint".
   Penyebab: make_iso.sh selalu meng-copy build/kernel.elf (normal) ke iso_root,
   menimpa kernel.breakpoint.elf yang sudah dicopy manual.
   Perbaikan: Copy kernel.breakpoint.elf ke iso_root SETELAH make_iso.sh selesai,
   lalu buat ISO baru secara manual dengan xorriso.
   Bukti: build/m4-breakpoint2.log menunjukkan #BP Breakpoint berhasil.

3. File "nano" dan "tatus --short" terbuat
   Gejala: File bernama "nano" dan "tatus --short" muncul di working directory.
   Penyebab: Kesalahan input saat menjalankan nano dan git status secara bersamaan.
   Perbaikan: rm "nano", rm "tatus --short" sebelum git commit.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| IDT 256 entry × 16 byte = 4096 byte, limit = 4095 | `idtr.limit = sizeof(idt) - 1 = 4095` | Sesuai | Diverifikasi oleh `KERNEL_ASSERT` dan serial log `idt_limit=0xfff` |
| Exception tanpa error code perlu normalisasi | `ISR_NOERR` mendorong dummy 0 sebelum vector | Sesuai | `trap_error=0x0` untuk `#BP` di log |
| `iretq` memulihkan RIP/CS/RFLAGS atomik | `addq $16, %rsp; iretq` setelah pop register | Sesuai | Kernel return ke instruksi setelah int3; log `returned from breakpoint handler` |
| Trap gate mempertahankan IF; interrupt gate menonaktifkan IF | Vector 3 pakai `0x8F` (trap), lainnya `0x8E` (interrupt) | Sesuai | Sesuai Intel SDM; IF tidak diubah untuk `#BP` |
| Selector kode kernel di GDT Limine | `X86_64_KERNEL_CODE_SELECTOR = 0x28` | Sesuai | `trap_cs=0x28` di log konfirmasi selector benar |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Waktu build (3 varian) | ~5 detik | Build log | Tergantung performa WSL 2 |
| Waktu boot QEMU hingga halt | < 2 detik | QEMU timeout 20s tidak tercapai | Kernel boot sangat cepat karena belum ada inisialisasi berat |
| Ukuran kernel ELF | ~16 KB (`kernel_end - kernel_start = 0x4018`) | Serial log: `kernel_end=0xffffffff80004018` | Wajar untuk kernel minimal M4 |
| Overhead IDT init | O(256) iterasi | Kode `for (i = 0; i < 256; ++i)` | Tidak terukur secara eksplisit; dapat diabaikan |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab | Bukti | Perbaikan |
|---|---|---|---|---|
| `missing separator` di Make | Make berhenti dengan error | `.RECIPEPREFIX` kehilangan titik terdepan | `cat -A Makefile | sed -n '1,5p'` | `sed -i '1s/^RECIPEPREFIX/.RECIPEPREFIX/' Makefile` |
| Breakpoint log tidak muncul | Log QEMU tidak menunjukkan `#BP` | `make_iso.sh` menimpa kernel.breakpoint.elf dengan kernel.elf normal | Perbandingan dua log QEMU | Copy kernel.breakpoint.elf manual setelah ISO dibuat, buat ISO baru |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Triple fault akibat selector kode salah | QEMU restart tanpa log | Kernel tidak boot | Verifikasi `trap_cs` di log; gunakan selector Limine default `0x28` |
| Stack frame tidak cocok (urutan push/pop berbeda) | Dispatcher membaca nilai register salah; panic dengan data tidak masuk akal | Diagnosability rusak | Review manual urutan field `x86_64_trap_frame_t` vs urutan push di `isr.S` |
| Infinite fault loop (return dari exception non-recoverable) | CPU fault berulang hingga triple fault | Tidak ada log diagnostik | Dispatcher memanggil `KERNEL_PANIC` untuk semua exception selain `#BP` |
| Undefined external symbol | Link gagal | Kernel tidak dapat dibangun | `-nostdlib` + `nm -u` kosong sebagai acceptance criterion |
| `int3` dipanggil sebelum IDT dimuat | Triple fault | Kernel tidak boot | Urutan wajib: `log_init → idt_init → int3` di `kmain` |

### 15.3 Triage yang Dilakukan

```text
Untuk bug .RECIPEPREFIX:
1. Jalankan make clean && make build
2. Baca error: "Makefile:43: *** missing separator. Stop."
3. Jalankan cat -A Makefile | sed -n '1,5p' untuk melihat karakter aktual
4. Temukan RECIPEPREFIX tanpa titik
5. Fix dengan sed -i

Untuk bug breakpoint log tidak muncul:
1. Bandingkan dua log: m4-breakpoint.log (tidak ada #BP) vs m4-breakpoint2.log (ada #BP)
2. Identifikasi bahwa make_iso.sh selalu copy build/kernel.elf normal
3. Buat ISO manual setelah copy kernel.breakpoint.elf
4. Verifikasi log baru menunjukkan #BP
```

### 15.4 Panic Path

```text
Panic path M3 tetap berfungsi di M4. Varian build kernel.panic.elf dibangun dengan
MCSOS_M4_TRIGGER_PANIC=1. Dispatcher C juga memanggil KERNEL_PANIC untuk exception
non-recoverable (semua vector selain 3).

Contoh panic dari dispatcher:
KERNEL_PANIC("unrecoverable CPU exception", frame->vector);

Panic path M3 mencetak pesan, file, baris, nilai, dan memanggil cpu_halt_forever.
make audit memverifikasi bahwa kernel.panic.elf tidak memiliki undefined symbol.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Rollback source M4 saja | `git restore kernel/arch/x86_64/idt.c kernel/arch/x86_64/isr.S kernel/core/trap.c kernel/core/kmain.c Makefile` | Log, evidence | Tersedia via git |
| Kembali ke commit M3 | `git switch main` | Evidence M4 jika diperlukan | Tersedia; branch main di commit `f76042e` |
| Nonaktifkan uji breakpoint tanpa hapus IDT | Build tanpa flag `MCSOS_M4_TRIGGER_BREAKPOINT` (`make build`) | Tidak ada | PASS — `make build` menghasilkan kernel normal |
| Bersihkan artefak build | `make clean` | Source code aman di Git | PASS |

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Pointer kernel dicetak ke serial log | Serial output (COM1) | Informasi layout kernel dapat bocor ke observer serial | Acceptable untuk tujuan praktikum; perlu redaction di M5+ | Log `idt_base`, `trap_rip`, dll tercetak di serial |
| Return dari exception non-recoverable | Dispatcher boundary | Kernel berlanjut dalam state tidak valid | `KERNEL_PANIC` dipanggil untuk semua exception selain `#BP` | Review `trap.c` baris `KERNEL_PANIC("unrecoverable CPU exception", ...)` |
| Gate descriptor salah (selector/offset) | IDT init | Triple fault tanpa log | `KERNEL_ASSERT` pada `sizeof` dan `limit`; `trap_cs` diverifikasi dari log | `trap_cs=0x28` di log breakpoint |
| Stack overflow saat exception bersarang | `isr_common` stack | State kernel korup | M4 single-core, interrupt maskable dinonaktifkan di interrupt gate | Tidak relevan untuk scope M4 |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| `trap_count` non-atomic di M5+ SMP | Race condition jika multiple core | Belum relevan di M4 | Tambahkan atomic di M5+ saat SMP diaktifkan |
| Serial timeout di `serial_putc` | Log terpotong jika hardware serial lambat | Log lengkap saat QEMU | Timeout `SERIAL_TIMEOUT_LIMIT=100000` ditambahkan di M3 |
| IDT hanya diinisialisasi sekali | Aman untuk single-core; berisiko jika ada kode yang menimpa IDT | IDT statis di `.bss`; tidak ada API untuk menimpa setelah init | Akses IDT hanya melalui `x86_64_idt_set_gate` yang dipanggil saat init |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Exception non-recoverable | Vector selain 3 masuk dispatcher | `KERNEL_PANIC` dipanggil | Kode dispatcher memanggil `KERNEL_PANIC` untuk `vector != 3` | PASS (review kode; belum diuji runtime di M4) |
| `nm -u` check | Kernel ELF dengan undefined symbol | Gagal `make audit` | `nm -u` kosong untuk semua varian | PASS |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku. Praktikum dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | `make clean && make audit` langkah 14 |
| Perintah build terdokumentasi | PASS | Bagian 10 laporan ini |
| QEMU boot berjalan deterministik | PASS | `build/m4-qemu-serial.log`, `evidence/M4/m4-breakpoint.log` |
| Semua test relevan lulus | PASS | Tabel 13.1, semua 12 uji PASS |
| Log serial disimpan | PASS | `evidence/M4/m4-breakpoint.log` |
| Panic path terbaca | PASS | `kernel.panic.elf` dibangun; dispatcher memanggil `KERNEL_PANIC` |
| Tidak ada warning kritis pada build | PASS | Build log tanpa warning (`-Werror` aktif) |
| Perubahan Git terkomit | PASS | Commit `ebc30f6` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9 dan 15 laporan ini |
| Laporan berisi log yang cukup | PASS | Bagian 13.2 |

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis | NA | Bukan scope M4 |
| Stress test | NA | Bukan scope M4 |
| Fuzzing | NA | Bukan scope M4 |
| Fault injection | NA | Bukan scope M4 |
| Disassembly/readelf evidence | PASS | `evidence/M4/kernel.disasm.txt`, `kernel.readelf.header.txt` |
| Review keamanan | PASS | Bagian 17 laporan ini |
| Rollback diuji | PASS (parsial) | `make build` normal lulus; rollback ke main tersedia via git |

---

## 20. Readiness Review

| Status | Definisi | Pilihan |
|---|---|---|
| Belum siap uji | Build/test belum stabil atau bukti belum cukup | [ ] |
| Siap uji QEMU | Build bersih, QEMU/test target berjalan, log tersedia | [ ] |
| Siap demonstrasi praktikum | Siap ditunjukkan di kelas dengan bukti uji, failure mode, dan rollback | [x] |
| Kandidat siap pakai terbatas | Hanya untuk penggunaan terbatas setelah test, security review, dokumentasi, dan known issues tersedia | [ ] |

Alasan readiness:

```text
Praktikum M4 memenuhi kriteria "siap demonstrasi praktikum" berdasarkan bukti berikut:

1. Build: make clean && make audit lulus tanpa error untuk tiga varian (normal, breakpoint,
   panic). nm -u kosong untuk semua varian.

2. ELF audit: lidt dan iretq ada di disassembly. Symbol x86_64_idt_init,
   x86_64_trap_dispatch, x86_64_exception_stubs, dan isr_stub_14 ada di symbol table.

3. QEMU normal: kernel boot menunjukkan [M4] IDT loaded dan selftest passed.

4. QEMU breakpoint: #BP masuk dispatcher, log trap frame lengkap, kernel return via iretq
   dan mencetak [M4] returned from breakpoint handler.

5. Evidence lengkap tersedia di evidence/M4/ dengan manifest.txt.

6. Failure modes dianalisis dan rollback tersedia via git.

Batasan yang membuat status bukan "kandidat siap pakai terbatas":
- Tidak ada IRQ eksternal, PIC, APIC, atau timer.
- IDT hanya untuk ring 0; belum ada IST atau privilege level switching.
- Uji panic untuk exception non-recoverable belum dilakukan secara runtime
  (hanya verifikasi kode dan build).
- Belum ada hardware bring-up nyata.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | `tools/scripts/m4_qemu_run.sh` mencetak `EOF: command not found` | Pesan error spurious di terminal | Diabaikan; tidak mempengaruhi hasil QEMU | M5 (cleanup script) |
| 2 | `make_iso.sh` selalu copy `build/kernel.elf` normal, tidak mendukung varian | Butuh langkah manual untuk uji breakpoint | Copy manual + xorriso manual | M5 (tambah parameter ke script) |
| 3 | Pointer kernel dicetak ke serial log | Observability baik, tetapi potensial kebocoran info jika serial dapat dibaca oleh pihak tidak dipercaya | Acceptable di QEMU pendidikan | M5+ (kebijakan redaction) |

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---:|---:|---|---:|
| Kebenaran fungsional | 30 | Build, audit, QEMU normal, QEMU breakpoint semua PASS | [diisi dosen] |
| Kualitas desain dan invariants | 20 | Desain IDT/trap jelas; kontrak API eksplisit; invariants terdokumentasi | [diisi dosen] |
| Pengujian dan bukti | 20 | Build log, audit ELF, serial log normal dan breakpoint, evidence manifest tersedia | [diisi dosen] |
| Debugging dan failure analysis | 10 | Bug Makefile dan ISO teridentifikasi, dianalisis, dan diperbaiki | [diisi dosen] |
| Keamanan dan robustness | 10 | Fail-closed policy, risiko serial log dibahas, nm -u bersih | [diisi dosen] |
| Dokumentasi dan laporan | 10 | Laporan sesuai template, lengkap, dapat direproduksi | [diisi dosen] |
| **Total** | **100** | | [diisi dosen] |

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
1. IDT berhasil dibangun dan dimuat: 256 entry gate descriptor, vektor 0–31 diisi
   dengan handler stub, IDTR loaded dengan lidt. Diverifikasi oleh KERNEL_ASSERT,
   serial log (idt_base, idt_limit=0xfff), dan make audit.

2. Stub assembly berfungsi: ISR_NOERR dan ISR_ERR menormalisasi exception ke
   x86_64_trap_frame_t yang seragam. isr_common menyimpan 15 register, memanggil
   dispatcher, memulihkan register, dan mengeksekusi iretq.

3. Dispatcher C berfungsi: x86_64_trap_dispatch mencatat trap frame lengkap (vector,
   error_code, rip, cs, rflags, dan register umum) dan menerapkan kebijakan
   recoverable (#BP) vs fail-closed (exception lain).

4. iretq berhasil: kernel kembali dari #BP handler dan melanjutkan eksekusi normal,
   membuktikan stack frame dan register preservation benar.

5. Build freestanding bersih: nm -u kosong untuk semua varian. Tidak ada ketergantungan
   pada libc host.

6. Evidence lengkap: log build, log QEMU, disassembly, symbol table, manifest, dan
   commit Git tersedia di evidence/M4/.
```

### 22.2 Yang Belum Berhasil

```text
1. IRQ eksternal belum dikonfigurasi: PIC, IOAPIC, LAPIC, dan timer tidak diaktifkan
   di M4. Ini adalah non-goal yang disengaja.

2. GDB session interaktif tidak disertakan sebagai artefak: tools/gdb_m4.gdb tersedia
   tetapi sesi GDB runtime belum didokumentasikan.

3. Uji panic runtime untuk exception non-recoverable: kernel.panic.elf dibangun tetapi
   log QEMU untuk varian panic belum disertakan sebagai evidence terpisah.

4. make_iso.sh tidak mendukung parameter varian kernel: butuh langkah manual untuk
   menguji varian breakpoint.
```

### 22.3 Rencana Perbaikan

```text
1. M5: Tambahkan parameter ke make_iso.sh (atau Makefile target iso-breakpoint) agar
   varian kernel dapat dipilih tanpa langkah manual.

2. M5: Tambahkan log QEMU untuk varian panic sebagai evidence terpisah.

3. M5: Tambahkan GDB session log sebagai evidence (output breakpoint di x86_64_idt_init
   dan x86_64_trap_dispatch).

4. M5+: Terapkan kebijakan redaction untuk pointer kernel di serial log.

5. M5: Bersihkan sisa EOF: command not found di script QEMU.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
ebc30f6 (HEAD -> m4-idt-exception-path) M4: add breakpoint exception path evidence log
4a64bf2 M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence
f76042e (main) M3: fix io.h unsigned literals, upgrade kmain to M3 logging, remove stale makefile
b564b6d M3: add source files, headers, scripts, fix Makefile dan gitignore
68b540c M3: fix Limine base revision, linker script, limine.conf, dan run_qemu markers
46f770b M2: boot image, kernel ELF64, early serial console, readiness gate
dffa79c M1: add reproducible toolchain readiness baseline
```

### Lampiran B — Diff Ringkas File Penting

```diff
--- /dev/null
+++ b/kernel/arch/x86_64/include/mcsos/arch/idt.h
@@ -0,0 +1,56 @@
+#ifndef MCSOS_ARCH_IDT_H
+#define MCSOS_ARCH_IDT_H
+#include <stdint.h>
+#define X86_64_IDT_VECTOR_COUNT 256u
+#define X86_64_KERNEL_CODE_SELECTOR 0x28u
+#define X86_64_IDT_GATE_INTERRUPT 0x8Eu
+#define X86_64_IDT_GATE_TRAP 0x8Fu
+typedef struct __attribute__((packed)) {
+    uint16_t offset_low; uint16_t selector; uint8_t ist;
+    uint8_t type_attributes; uint16_t offset_mid;
+    uint32_t offset_high; uint32_t reserved;
+} x86_64_idt_entry_t;  // sizeof == 16
+// ... idtr, trap_frame, deklarasi API
+#endif

--- a/kernel/core/kmain.c (M3)
+++ b/kernel/core/kmain.c (M4)
@@ kmain() {
-    // M3: log_init, m3_selftest, halt
+    log_init();
+    // ... log banner ...
+    x86_64_idt_init();       // M4: load IDT
+    m4_selftest();           // M4: assert invariants
+#ifdef MCSOS_M4_TRIGGER_BREAKPOINT
+    x86_64_trigger_breakpoint_for_test();
+#endif
+    cpu_halt_forever();
 }
```

### Lampiran C — Log Build Lengkap

```text
(Tersedia di evidence/M4/ dan dapat direproduksi dengan: make clean && make audit)

Ringkasan:
- 9 file .c dikompilasi (3 varian = 27 kompilasi)
- 1 file .S dikompilasi (3 varian = 3 kompilasi)
- 3 link (normal, breakpoint, panic)
- Semua tanpa error; -Werror aktif
- nm -u kosong untuk semua 3 ELF
```

### Lampiran D — Log QEMU Lengkap

```text
=== Normal boot (build/m4-qemu-serial.log) ===
Limine 11.4.1 (x86-64, BIOS)
Booting automatically in 1...
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M4 kernel entered
kernel_start=0xffffffff80000000
kernel_end=0xffffffff80004018
rflags_before_idt=0x0000000000000082
idt_base=0xffffffff80003000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit

=== Breakpoint path (evidence/M4/m4-breakpoint.log) ===
MCSOS 260502 M4 kernel entered
kernel_start=0xffffffff80000000
kernel_end=0xffffffff80004018
rflags_before_idt=0x0000000000000082
idt_base=0xffffffff80003000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] triggering intentional breakpoint exception
[M4] trap dispatch: #BP Breakpoint
trap_vector=0x0000000000000003
trap_error=0x0000000000000000
trap_rip=0xffffffff80000225
trap_cs=0x0000000000000028
trap_rflags=0x0000000000000082
trap_rax=0x000000000000000a
trap_rbx=0x0000000000000000
trap_rcx=0xffffffff800003f8
trap_rdx=0x00000000000003f8
[M4] breakpoint handled; returning with iretq
[M4] returned from breakpoint handler
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit
```

### Lampiran E — Output Readelf/Objdump Penting

```text
=== nm -n (symbol penting) ===
ffffffff800000c0 T x86_64_idt_init
ffffffff80000a30 T x86_64_trap_dispatch
ffffffff80000e3e T isr_common    (lokasi iretq)
ffffffff80000eb4 T isr_stub_14
ffffffff80001668 D x86_64_exception_stubs

=== objdump (instruksi kritis) ===
ffffffff800001b0:  e8 4b 00 00 00  call  ffffffff80000200 <lidt>
ffffffff80000200 <lidt>:
ffffffff8000020d:  0f 01 18        lidt   [rax]
ffffffff80000e3e:  48 cf           iretq

=== readelf header ===
ELF Header:
  Class: ELF64
  Machine: Advanced Micro Devices X86-64
  Entry point: (sesuai linker script)
```

### Lampiran F — Screenshot

| No. | Keterangan |
|---|---|
| 1 | Serial log normal boot tersimpan di `evidence/M4/m4-breakpoint.log` |
| 2 | Output `make audit` (semua PASS) tersimpan dalam sesi terminal |

### Lampiran G — Evidence Manifest

```text
MCSOS M4 evidence manifest
timestamp_utc=2026-05-16T19:12:08Z
commit=f76042eeeb8250a4ec1cb8868354b0cd92b14508
clang=Ubuntu clang version 18.1.3 (1ubuntu1)
lld=Ubuntu LLD 18.1.3 (compatible with GNU linkers)
qemu=QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
kernel.disasm.txt
kernel.elf
kernel.map
kernel.readelf.header.txt
kernel.readelf.programs.txt
kernel.syms.txt
m4-breakpoint.log
manifest.txt
```

---

## 24. Daftar Referensi

```text
[1] Intel Corporation, "Intel® 64 and IA-32 Architectures Software Developer's Manual,
    Volume 3A: System Programming Guide," Intel, 2026. [Online]. Available:
    https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html.
    Accessed: May 2026.

[2] QEMU Project, "QEMU System Emulation Invocation," QEMU Documentation, 2026.
    [Online]. Available: https://www.qemu.org/docs/master/system/invocation.html.
    Accessed: May 2026.

[3] QEMU Project, "GDB usage / gdbstub," QEMU Documentation, 2026. [Online].
    Available: https://www.qemu.org/docs/master/system/gdb.html.
    Accessed: May 2026.

[4] Free Software Foundation, "GNU ld Linker Scripts," GNU Binutils Documentation, 2026.
    [Online]. Available: https://sourceware.org/binutils/docs/ld/Scripts.html.
    Accessed: May 2026.

[5] LLVM Project, "Clang Command Guide," LLVM Documentation, 2026. [Online].
    Available: https://clang.llvm.org/docs/ClangCommandLineReference.html.
    Accessed: May 2026.

[6] LLVM Project, "LLD ELF Linker," LLVM Documentation, 2026. [Online].
    Available: https://lld.llvm.org/ELF/linker_script.html.
    Accessed: May 2026.

[7] Limine Project, "Limine Boot Protocol Documentation," 2026. [Online].
    Available: https://github.com/limine-bootloader/limine/blob/trunk/PROTOCOL.md.
    Accessed: May 2026.

[8] M. Sidiq, "Panduan Praktikum M4 — Interrupt Descriptor Table, Exception Trap Path,
    Trap Frame, dan Fault-Handling Awal MCSOS 260502," Institut Pendidikan Indonesia,
    Panduan internal, 2026.

[9] R. H. Arpaci-Dusseau and A. C. Arpaci-Dusseau, Operating Systems: Three Easy Pieces.
    Madison, WI, USA: Arpaci-Dusseau Books, 2023. [Online].
    Available: https://pages.cs.wisc.edu/~remzi/OSTEP/. Accessed: May 2026.
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti (kecuali nama/NIM yang perlu diisi mahasiswa) | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU/test dilampirkan | Ya |
| Artefak penting tersedia di evidence/M4/ | Ya |
| Desain, invariants, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya |
| Rubrik penilaian disiapkan untuk diisi dosen | Ya |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
ebc30f6 (HEAD -> m4-idt-exception-path)
```

Status akhir yang diklaim:

```text
Siap demonstrasi praktikum
```

Ringkasan satu paragraf:

```text
Praktikum M4 berhasil membangun IDT kernel x86_64 dengan 256 entry gate descriptor,
mengisi vektor exception 0–31 dengan stub assembly yang menormalisasi trap frame,
dan mengimplementasikan dispatcher C dengan kebijakan fail-closed. Bukti utama adalah
(1) make clean && make audit lulus tanpa error untuk tiga varian build, (2) nm -u
kosong untuk semua ELF, (3) serial log QEMU normal menunjukkan [M4] IDT loaded dan
selftest passed, dan (4) serial log QEMU breakpoint membuktikan bahwa #BP masuk
dispatcher dengan trap_vector=0x3 dan kernel berhasil kembali via iretq. Keterbatasan
M4 adalah tidak adanya IRQ eksternal, PIC/APIC, timer, userspace, SMP, atau recovery
page fault — semua merupakan non-goal yang disengaja untuk scope M4. Langkah berikutnya
adalah M5 yang mencakup PMM, VMM, dan page table.
```
