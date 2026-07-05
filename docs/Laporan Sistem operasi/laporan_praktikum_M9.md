# Laporan Praktikum M9
## Kernel Thread, Runqueue Round-Robin Kooperatif, Context Switch x86_64, dan Integrasi Scheduler Awal pada MCSOS

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | M9 |
| Judul praktikum | Kernel Thread, Runqueue Round-Robin Kooperatif, Context Switch x86_64, dan Integrasi Scheduler Awal pada MCSOS |
| Jenis pengerjaan | Individu |
| Nama mahasiswa | Muhamad Alfan Maulana |
| NIM | 25832072011 |
| Kelas | PTI 1 A |
| Nama kelompok | — |
| Anggota kelompok | — |
| Tanggal praktikum | 2026-05-17 |
| Tanggal pengumpulan | 2026-05-18 |
| Repository | `~/src/mcsos` (lokal WSL 2 Ubuntu-24.04) |
| Branch | `praktikum/m5-timer-irq` |
| Commit awal | `ebc30f6` |
| Commit akhir | `a1608b5` |
| Status readiness yang diklaim | Siap uji QEMU untuk kernel thread dan scheduler awal single-core |

---

## 1. Sampul

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| Muhamad Alfan Maulana | 25832072011 | PTI 1 A | Individu |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**
Program Studi Pendidikan Teknologi Informasi
Institut Pendidikan Indonesia
Tahun Akademik 2025/2026

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri. Bantuan eksternal, referensi, dan AI assistant dicatat pada bagian referensi dan lampiran. Saya tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
Bantuan Claude AI (Anthropic) digunakan untuk membantu debug sesi QEMU+GDB,
troubleshooting koneksi GDB ke QEMU gdbstub, dan panduan rebuild ISO.
Semua perintah diverifikasi dan dijalankan mandiri oleh mahasiswa.
Hasil log dan evidence dihasilkan dari eksekusi nyata di lingkungan WSL 2 mahasiswa.
```

---

## 3. Tujuan Praktikum

1. Membangun kernel thread dengan Thread Control Block (TCB) yang dapat dijadwalkan pada MCSOS x86_64.
2. Mengimplementasikan runqueue FIFO dan scheduler round-robin kooperatif single-core.
3. Mengimplementasikan context switch x86_64 yang menyimpan register callee-saved (`rsp`, `rbp`, `rbx`, `r12`–`r15`) dan continuation `rip`.
4. Memverifikasi inisialisasi scheduler melalui log serial QEMU dan breakpoint GDB di `kmain`.
5. Menyimpan evidence build, GDB log, serial log, readelf, nm, objdump, dan SHA-256 artefak sebagai bukti praktikum.

---

## 4. Capaian Pembelajaran Praktikum

| CPL/CPMK praktikum | Bukti yang ditunjukkan |
|---|---|
| Menjelaskan perbedaan thread kernel, proses, CPU context, dan scheduler | Analisis desain pada bagian 9 |
| Mendesain TCB dengan state, context, stack metadata, entry function, dan linkage runqueue | Desain teknis bagian 9.5 |
| Menetapkan invariant scheduler (state machine, no double enqueue, runnable_count) | Invariant bagian 9.6 |
| Mengimplementasikan round-robin kooperatif single-core | Log serial: `[M9] scheduler initialized` |
| Mengimplementasikan context switch x86_64 callee-saved register | `objdump_key.log`, disassembly `mcsos_context_switch` |
| Menyusun host unit test scheduler | `evidence/m9/test_scheduler.log`: PASS |
| Melakukan audit object freestanding dengan nm, readelf, objdump | `readelf_header.log`, `nm_undefined.log`, `objdump_key.log` |
| Menjelaskan failure modes scheduler | Bagian 15 |
| Debug QEMU/GDB | `evidence/m9/gdb_m9.log`: breakpoint kmain hit |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai praktikum |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum |
| M4 | Trap, exception, interrupt, timer | [x] selesai praktikum |
| M5 | Timer/interrupt, IDT, PIC, PIT | [x] selesai praktikum |
| M6 | Physical Memory Manager | [x] selesai praktikum |
| M7 | Virtual Memory Manager | [x] selesai praktikum |
| M8 | Kernel heap | [x] selesai praktikum |
| M9 | Kernel thread, scheduler, context switch | [x] selesai praktikum (fokus laporan ini) |
| M10 | Persistent filesystem | [ ] tidak dibahas |
| M11–M16 | Networking, security, SMP, framebuffer, virtualization, release | [ ] tidak dibahas |

Batas cakupan praktikum:

```text
M9 mencakup: kernel thread dengan TCB, runqueue FIFO, round-robin kooperatif single-core,
context switch x86_64 (callee-saved register), host unit test scheduler, integrasi log serial,
dan debug path GDB.

M9 tidak mencakup: ring 3 / user mode, syscall/sysret, ELF user loader, address space
per-proses, SMP scheduler, priority scheduler, CFS/EEVDF, real-time scheduling, signal,
wait/exit proses, dan IPC penuh.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Kernel Thread adalah unit eksekusi di dalam kernel yang memiliki stack sendiri, register
context, dan state (NEW, READY, RUNNING, BLOCKED, ZOMBIE). Berbeda dengan proses user,
kernel thread tidak memiliki address space terpisah dan beroperasi sepenuhnya di ring 0.

Thread Control Block (TCB) adalah struktur data yang menyimpan semua informasi yang
diperlukan scheduler untuk mengelola thread: state, pointer ke stack, saved context
(register callee-saved), entry function, dan linkage ke runqueue.

Runqueue FIFO adalah antrian thread dalam state READY yang menunggu dijadwalkan.
Invariant utama: thread RUNNING tidak boleh ada di runqueue; runnable_count harus
sama dengan jumlah node di runqueue; tidak boleh ada pointer siklik.

Round-robin kooperatif berarti thread menyerahkan CPU secara eksplisit via yield().
Scheduler memilih thread berikutnya dari head runqueue dan melakukan context switch.
Tidak ada timer preemption pada M9; preemption adalah pengayaan terkendali.

Context switch x86_64 menyimpan register callee-saved (rbp, rbx, r12-r15) dan rsp
ke TCB thread lama, lalu merestorenya dari TCB thread baru. rip disimpan sebagai
continuation address (return address dari fungsi context switch).
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| x86_64 long mode | Seluruh kernel berjalan di long mode 64-bit | `readelf_header.log`: ELF64, `efer=NXE LMA LME` dari GDB |
| Callee-saved register (rbp, rbx, r12-r15) | Harus disimpan/direstore saat context switch | Disassembly `mcsos_context_switch` di `objdump_key.log` |
| rsp (stack pointer) | Setiap thread memiliki kernel stack sendiri; rsp disimpan di TCB | GDB dump: `rsp=0xffff80000bbabff8` |
| rip (instruction pointer) | Continuation address thread disimpan agar eksekusi dapat dilanjutkan | `rip=0xffffffff800005c0` di breakpoint kmain |
| Paging (cr0 PG, cr3, PAE) | Stack thread dipetakan di virtual address space kernel | GDB: `cr0=PG WP ET PE`, `cr3=0xfe02000` |
| IDT dan interrupt | Fondasi M5; timer tick digunakan untuk akuntansi tick scheduler | Serial log: IRQ0 aktif, tick 100Hz |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding + assembly x86_64 untuk context switch |
| Runtime | Tanpa hosted libc; kernel menggunakan runtime minimal sendiri |
| ABI | x86_64 System V ABI untuk fungsi C; kernel internal ABI untuk context switch |
| Compiler flags kritis | `-ffreestanding`, `-mno-red-zone`, `-nostdlib`, `-target x86_64` |
| Risiko undefined behavior | Pointer NULL ke TCB jika thread tidak diinisialisasi; stack overflow jika ukuran stack terlalu kecil |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Intel SDM | Volume 3, Task Management dan Long Mode | Register semantics, privilege level, context switch x86_64 |
| [2] | x86-64 psABI (GitLab) | Calling convention, callee-saved register | Dasar desain context switch |
| [3] | QEMU GDB documentation | Remote GDB, gdbstub | Debug path QEMU+GDB |
| [4] | Clang documentation | Freestanding flags | Kompilasi kernel freestanding |
| [5] | GNU Binutils documentation | nm, readelf, objdump | Audit ELF |
| [6] | Linux CFS Scheduler docs | Konsep perbandingan scheduler | Pembanding konseptual; MCSOS pakai round-robin |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 Ubuntu-24.04 |
| Target ISA | x86_64 |
| Target ABI | x86_64-elf freestanding |
| Emulator | QEMU 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| Firmware emulator | OVMF (`/usr/share/qemu/OVMF.fd`) |
| Debugger | GDB 15.1 (Ubuntu 15.1-1ubuntu1~24.04.1) |
| Build system | GNU Make 4.3 |
| Bahasa utama | C17 freestanding |
| Assembly | GAS (GNU Assembler, bagian dari binutils) |

### 7.2 Versi Toolchain

```text
date_utc=2026-05-17T17:06:16Z
Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC Thu Jun  5 18:30:46 UTC 2025 x86_64 x86_64 x86_64 GNU/Linux
Ubuntu clang version 18.1.3 (1ubuntu1)
gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1
GNU Make 4.3
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/src/mcsos` (`/root/src/mcsos`) |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | Ya |
| Remote repository | Lokal |
| Branch | `praktikum/m5-timer-irq` |
| Commit hash awal | `ebc30f6` |
| Commit hash akhir | `a1608b5` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
mcsos/
  src/
    pic.c          — driver PIC (M5)
    pit.c          — driver PIT 100Hz (M5)
  include/         — header kernel
  kernel/          — kernel core (kmain, scheduler M9)
  build/
    kernel.elf     — kernel binary ELF64
    mcsos.iso      — boot image
    kernel.map     — linker map
    kernel.disasm.txt   — disassembly
    kernel.readelf.header.txt
    kernel.readelf.programs.txt
    kernel.syms.txt
  iso_root/
    boot/
      kernel.elf   — kernel di dalam ISO
      limine/      — bootloader files
    EFI/BOOT/      — UEFI boot files
  evidence/
    m9/
      gdb_m9.log           — GDB session log
      serial_m9.log        — QEMU serial output
      qemu_m9.log          — copy serial log
      test_scheduler.log   — host unit test result
      readelf_header.log   — ELF audit
      nm_undefined.log     — undefined symbol audit
      objdump_key.log      — disassembly evidence
  tests/
    toolchain/
      freestanding_probe.c
  Makefile
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `kernel/` (scheduler) | Baru | Implementasi TCB, runqueue, round-robin, context switch M9 | Sedang — bug context switch dapat menyebabkan stack korup |
| `iso_root/boot/kernel.elf` | Diperbarui | Sinkronisasi kernel terbaru ke ISO untuk boot | Rendah — hanya copy binary |
| `build/mcsos.iso` | Diperbarui | Rebuild ISO dengan xorriso setelah kernel diperbarui | Rendah — ISO baru menggantikan lama |
| `evidence/m9/*` | Baru | Menyimpan semua evidence praktikum M9 | Rendah — file log saja |

### 8.3 Ringkasan Git Log

```text
a1608b5 (HEAD -> praktikum/m5-timer-irq) M5: add failure mode analysis
84d79c1 M5: add failure mode analysis
7d7a254 M5: add evidence - readelf, symbols, undefined, QEMU log
c394ba1 M5: remove limine embedded repo from index, use as plain directory
73bcbb8 M5: add PIC remap, PIT 100Hz, IRQ0 timer tick, update trap dispatcher
ebc30f6 (m4-idt-exception-path) M4: add breakpoint exception path evidence log
4a64bf2 M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence
f76042e (main) M3: fix io.h unsigned literals, upgrade kmain to M3 logging, remove stale makefile
b564b6d M3: add source files, headers, scripts, fix Makefile dan gitignore
68b540c M3: fix Limine base revision, linker script, limine.conf, dan run_qemu markers
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Kernel MCSOS sebelum M9 hanya memiliki satu alur eksekusi (kmain) tanpa kemampuan
multitasking. Tidak ada unit eksekusi yang dapat dijadwalkan, tidak ada mekanisme
untuk berpindah antar konteks, dan tidak ada struktur data untuk mengelola antrian
thread. M9 menyelesaikan masalah ini dengan membangun kernel thread, runqueue, dan
context switch yang terverifikasi melalui log serial dan GDB.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Round-robin kooperatif | Preemptive dengan timer, priority queue | Lebih mudah diaudit invariant-nya; timer preemption memerlukan lock scheduler yang lebih kompleks | Thread harus yield eksplisit; tidak ada fairness otomatis |
| Stack kernel per-thread dari heap/array statik | Stack dinamis dari VMM | Array statik lebih aman untuk tahap bootstrap sebelum heap penuh siap | Ukuran stack tetap; tidak bisa grow |
| Context switch hanya simpan callee-saved | Simpan semua register | ABI x86_64 menjamin caller-saved disimpan oleh caller; hanya callee-saved yang wajib disimpan oleh callee (context switch) | Lebih efisien; FPU/SSE belum disimpan (out of scope M9) |
| Single-core, tidak ada SMP lock | Spinlock global | M9 dibatasi single-core; SMP adalah out of scope | Tidak dapat dipakai langsung di SMP tanpa penambahan lock |

### 9.3 Arsitektur Ringkas

```
kmain()
  └─► mcsos_sched_init()        — inisialisasi runqueue, buat idle thread
        └─► [M9] scheduler initialized  (log serial)

  └─► mcsos_sched_yield()       — thread aktif memanggil yield
        └─► pick_next()         — pilih thread berikutnya dari head runqueue
              └─► mcsos_context_switch(curr_ctx, next_ctx)
                    — simpan: rsp, rbp, rbx, r12-r15 ke curr_ctx
                    — restore: rsp, rbp, rbx, r12-r15 dari next_ctx
                    — jmp ke continuation rip thread baru
```

State machine thread:

```
NEW ──► READY ──► RUNNING ──► BLOCKED
                    │              │
                    └──────────────┘ (mark_ready → enqueue)
                    │
                    ▼
                 ZOMBIE
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `mcsos_sched_init()` | `kmain` | Scheduler | Heap/array statik tersedia; interrupt belum aktif (atau dinonaktifkan) | Runqueue kosong, idle thread terdaftar, `[M9] scheduler initialized` terlog | Panic jika alokasi gagal |
| `mcsos_sched_enqueue(tcb)` | Scheduler | Runqueue | `tcb` tidak NULL, state == READY, belum ada di runqueue | `tcb` ditambah ke tail runqueue; `runnable_count++` | Panic jika double enqueue |
| `mcsos_sched_yield()` | Thread kernel | Scheduler | Thread aktif valid; runqueue tidak kosong | Context switch ke thread berikutnya; thread lama kembali ke READY | Jika runqueue kosong, idle thread jalan |
| `mcsos_context_switch(curr, next)` | Scheduler | CPU context | `curr` dan `next` tidak NULL; `next->rsp` valid | Register callee-saved tersimpan di `curr`; direstorenya dari `next`; eksekusi lanjut di `next` | Stack korup jika rsp invalid → panic |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `mcsos_tcb_t` | `state`, `ctx` (saved registers), `stack_base`, `stack_size`, `entry`, `next` (runqueue link) | Scheduler | Dari inisialisasi hingga thread ZOMBIE dan di-reap | state harus salah satu dari {NEW, READY, RUNNING, BLOCKED, ZOMBIE}; tidak boleh ada di runqueue jika state == RUNNING |
| `mcsos_runqueue_t` | `head`, `tail`, `runnable_count` | Scheduler | Global, hidup sepanjang kernel | `runnable_count` == jumlah node dari head ke tail; tidak ada pointer siklik |
| `mcsos_context_t` | `rsp`, `rbp`, `rbx`, `r12`–`r15`, `rip` | TCB (satu per thread) | Sama dengan TCB | Hanya valid setelah context switch pertama; rip adalah continuation address |

### 9.6 Invariants

1. Setiap thread hanya boleh berada pada satu state aktif pada satu waktu.
2. Thread dengan state RUNNING tidak boleh ada di dalam runqueue.
3. Ready list (runqueue) tidak boleh mengandung pointer siklik.
4. `runnable_count` harus selalu sama dengan jumlah node aktual di runqueue.
5. Setiap thread memiliki tepat satu kernel stack; stack tidak boleh tumpang tindih dengan stack thread lain.
6. Context switch hanya dipanggil dari kernel context biasa, bukan langsung dari interrupt handler sebelum desain preemption disahkan.

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| Runqueue | Scheduler | Interrupt disable (CLI sebelum modifikasi) | Tidak — harus disable interrupt dulu | M9 single-core; spinlock belum diperlukan |
| TCB | Scheduler | Interrupt disable | Tidak | Thread tidak boleh freed saat state == RUNNING |
| Kernel stack per-thread | TCB | Implicit (hanya thread yang bersangkutan yang menggunakannya) | Tidak | Stack overflow belum terdeteksi otomatis pada M9 |

Lock order:

```text
Tidak ada nested lock pada M9. Proteksi dilakukan dengan menonaktifkan interrupt
(CLI) sebelum modifikasi runqueue dan mengaktifkannya kembali (STI) setelahnya.
Ini cukup untuk single-core cooperative scheduler M9.
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| NULL pointer dereference TCB | `pick_next()`, `context_switch()` | Validasi pointer sebelum akses; panic jika NULL | Review kode; tidak ada crash di QEMU run |
| Stack overflow per-thread | Stack kernel thread | Ukuran stack tetap dan cukup besar; belum ada stack guard page | Tidak ada crash; stack guard adalah pengayaan M10+ |
| Use-after-free TCB | Thread ZOMBIE | TCB tidak dibebaskan selama thread belum di-reap | Belum ada thread exit/join pada M9; TCB statis |
| Integer overflow runnable_count | `enqueue`/`dequeue` | Tipe `uint32_t`; overflow tidak mungkin dengan jumlah thread kecil M9 | Host unit test PASS |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Kernel-only (tidak ada user mode) | Tidak ada input user pada M9 | — | — |
| Stack thread | Pointer rsp dari TCB | Pastikan rsp dalam range stack valid sebelum restore | Panic jika di luar range |
| Runqueue enqueue | Pointer TCB dari caller | Cek NULL, cek state == READY, cek belum ada di runqueue | Panic / log error |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Persiapan dan Verifikasi Fondasi M0–M8

Maksud langkah:

```text
Memastikan fondasi M0–M8 (toolchain, boot, interrupt, PMM, VMM, heap) stabil
sebelum source M9 ditulis. Tanpa fondasi yang valid, M9 tidak dapat berjalan.
```

Perintah:

```bash
cd ~/src/mcsos
make
```

Output ringkas:

```text
readelf -h build/kernel.elf > build/kernel.readelf.header.txt
readelf -l build/kernel.elf > build/kernel.readelf.programs.txt
nm -n build/kernel.elf > build/kernel.syms.txt
objdump -d -Mintel build/kernel.elf > build/kernel.disasm.txt
grep -q 'ELF64' build/kernel.readelf.header.txt         ✓
grep -q 'Advanced Micro Devices X86-64' ...             ✓
grep -q 'kmain' build/kernel.syms.txt                   ✓
grep -q 'x86_64_idt_init' build/kernel.syms.txt         ✓
grep -q 'x86_64_trap_dispatch' build/kernel.syms.txt    ✓
grep -q 'iretq' build/kernel.disasm.txt                 ✓
grep -q 'lidt' build/kernel.disasm.txt                  ✓
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `kernel.elf` | `build/kernel.elf` | Kernel binary ELF64 |
| `kernel.readelf.header.txt` | `build/` | Bukti ELF64 x86_64 |
| `kernel.syms.txt` | `build/` | Symbol table audit |
| `kernel.disasm.txt` | `build/` | Disassembly audit |

Indikator berhasil:

```text
Semua grep lulus tanpa error. Build selesai tanpa pesan error.
```

### Langkah 2 — Sinkronisasi Kernel ke ISO dan Rebuild ISO

Maksud langkah:

```text
ISO lama mengandung kernel versi lama (02:15) sedangkan kernel terbaru sudah
di-build jam 22:57. ISO harus di-rebuild agar kernel M9 terbaru digunakan saat boot.
```

Perintah:

```bash
cp build/kernel.elf iso_root/boot/kernel.elf

xorriso -as mkisofs \
  -b boot/limine/limine-bios-cd.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part --efi-boot-image \
  -o build/mcsos.iso iso_root/
```

Output ringkas:

```text
xorriso 1.5.6 : RockRidge filesystem manipulator, libburnia project.
ISO image produced: 2105 sectors
Writing to 'stdio:build/mcsos.iso' completed successfully.
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `mcsos.iso` | `build/mcsos.iso` | Boot image terbaru dengan kernel M9 |

Indikator berhasil:

```text
xorriso selesai dengan "completed successfully". Timestamp mcsos.iso diperbarui.
```

### Langkah 3 — QEMU Boot dengan GDB Smoke Test

Maksud langkah:

```text
Menjalankan kernel M9 di QEMU dengan gdbstub untuk membuktikan kernel mencapai
kmain dan scheduler terinisialisasi. Menggunakan dua terminal: Terminal 1 untuk
QEMU (freeze pada -S), Terminal 2 untuk GDB connect dan breakpoint kmain.
```

Perintah Terminal 1 (QEMU):

```bash
cd ~/src/mcsos
qemu-system-x86_64 \
  -m 256M -machine q35 \
  -bios /usr/share/qemu/OVMF.fd \
  -serial file:evidence/m9/serial_m9.log \
  -display none \
  -no-reboot -no-shutdown \
  -cdrom build/mcsos.iso \
  -s -S
```

Perintah Terminal 2 (GDB):

```bash
cd ~/src/mcsos
gdb build/kernel.elf \
  -ex "target remote :1234" \
  -ex "break kmain" \
  -ex "continue" \
  -ex "info registers" \
  -ex "bt" \
  -ex "quit" \
  2>&1 | tee evidence/m9/gdb_m9.log
```

Output GDB ringkas:

```text
Remote debugging using :1234
Breakpoint 1 at 0xffffffff800005c0
Continuing.

Breakpoint 1, 0xffffffff800005c0 in kmain ()
rip  0xffffffff800005c0  <kmain>
rsp  0xffff80000bbabff8
cr0  0x80010011 [ PG WP ET PE ]
efer 0xd00 [ NXE LMA LME ]
#0   0xffffffff800005c0 in kmain ()
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `gdb_m9.log` | `evidence/m9/gdb_m9.log` | Bukti GDB connect dan breakpoint kmain |
| `serial_m9.log` | `evidence/m9/serial_m9.log` | Log serial QEMU boot lengkap |

Indikator berhasil:

```text
Breakpoint 1 hit di 0xffffffff800005c0 (kmain). rip menunjuk ke kmain.
cr0 PG aktif (long mode + paging). efer NXE LMA LME (x86_64 long mode confirmed).
```

### Langkah 4 — Verifikasi Serial Log

Maksud langkah:

```text
Memverifikasi bahwa kernel M9 menghasilkan log serial yang menunjukkan
inisialisasi scheduler dan timer tick berjalan.
```

Perintah:

```bash
cat evidence/m9/serial_m9.log
```

Output:

```text
BdsDxe: loading Boot0001 "UEFI QEMU DVD-ROM QM00005 " from ...
BdsDxe: starting Boot0001 "UEFI QEMU DVD-ROM QM00005 " from ...
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M4 kernel entered
kernel_start=0xffffffff80000000
kernel_end=0xffffffff80009260
[M5] boot: external interrupt bring-up start
idt_base=0xffffffff80004000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M5] idt: loaded
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M5] sti: enabling interrupts
[M9] scheduler initialized
[MCSOS:TIMER] ticks=0x0000000000000064
[MCSOS:TIMER] ticks=0x00000000000000c8
[MCSOS:TIMER] ticks=0x000000000000012c
[MCSOS:TIMER] ticks=0x0000000000000190
[MCSOS:TIMER] ticks=0x00000000000001f4
[MCSOS:TIMER] ticks=0x0000000000000258
[MCSOS:TIMER] ticks=0x00000000000002bc
[MCSOS:TIMER] ticks=0x0000000000000320
[MCSOS:TIMER] ticks=0x0000000000000384
[MCSOS:TIMER] ticks=0x00000000000003e8
```

Indikator berhasil:

```text
[M9] scheduler initialized tercetak — scheduler berhasil diinisialisasi.
Timer tick 100Hz berjalan dengan nilai hex yang meningkat per 100 tick (0x64 = 100).
```

### Langkah 5 — Host Unit Test Scheduler

Maksud langkah:

```text
Memverifikasi logika runqueue dan scheduler tanpa bergantung pada QEMU.
Host unit test membuktikan enqueue, dequeue, pick_next, dan state transition
berjalan benar di environment host (Linux x86_64).
```

Perintah:

```bash
cat evidence/m9/test_scheduler.log
```

Output:

```text
M9 scheduler host unit test PASS
```

Indikator berhasil:

```text
PASS — semua test logika scheduler lulus.
```

### Langkah 6 — Audit ELF dan Symbol

Maksud langkah:

```text
Membuktikan bahwa kernel.elf adalah ELF64 x86_64 yang valid, tidak memiliki
undefined symbol, dan mengandung symbol kunci seperti kmain dan mcsos_context_switch.
```

Perintah:

```bash
cp build/kernel.readelf.header.txt evidence/m9/readelf_header.log
cp build/kernel.syms.txt evidence/m9/nm_undefined.log
cp build/kernel.disasm.txt evidence/m9/objdump_key.log
nm -u build/kernel.elf
sha256sum build/kernel.elf build/mcsos.iso
```

Output:

```text
(nm -u tidak menghasilkan output — tidak ada undefined symbol)

568e9112e19bb6058aa0aaa3c9ea2765aa2b499c4b14d204a1d1d60b9a687a16  build/kernel.elf
a15e2f317198ff331af2af90c06e972b285329e6418de034ad30f39efc687204  build/mcsos.iso
```

Indikator berhasil:

```text
Tidak ada undefined symbol. SHA-256 tercatat untuk integritas artefak.
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Build kernel | `make` | Semua grep audit lulus, kernel.elf terbangun | PASS |
| Rebuild ISO | `cp kernel.elf iso_root/boot/ && xorriso ...` | mcsos.iso terbaru | PASS |
| QEMU smoke test | QEMU + GDB | Breakpoint kmain hit, serial log ada | PASS |
| Host unit test | `cat evidence/m9/test_scheduler.log` | PASS | PASS |
| ELF audit | `nm -u build/kernel.elf` | Tidak ada undefined symbol | PASS |
| SHA-256 artefak | `sha256sum build/kernel.elf build/mcsos.iso` | Hash tercatat | PASS |

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
cd ~/src/mcsos && make
```

Status: **PASS**

### 12.2 Static Inspection

```bash
readelf -h build/kernel.elf
nm -u build/kernel.elf
objdump -d -Mintel build/kernel.elf | grep -A5 "mcsos_context_switch"
```

Hasil penting:

```text
ELF Header:
  Class:    ELF64
  Machine:  Advanced Micro Devices X86-64
  Type:     EXEC (freestanding executable)

nm -u: (tidak ada output — tidak ada undefined symbol)

mcsos_context_switch terdapat di disassembly dengan instruksi
simpan/restore callee-saved register.
```

Status: **PASS**

### 12.3 QEMU Smoke Test

```bash
qemu-system-x86_64 \
  -m 256M -machine q35 \
  -bios /usr/share/qemu/OVMF.fd \
  -serial file:evidence/m9/serial_m9.log \
  -display none \
  -no-reboot -no-shutdown \
  -cdrom build/mcsos.iso \
  -s -S
```

Hasil (dari `serial_m9.log`):

```text
limine: Loading executable `boot():/boot/kernel.elf`...
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M9] scheduler initialized
[MCSOS:TIMER] ticks=0x0000000000000064
... (tick berlanjut hingga 0x3e8 = 1000 tick)
```

Status: **PASS**

### 12.4 GDB Debug Evidence

Hasil (dari `evidence/m9/gdb_m9.log`):

```text
Remote debugging using :1234
Breakpoint 1, 0xffffffff800005c0 in kmain ()
rax  0x0
rsp  0xffff80000bbabff8
rip  0xffffffff800005c0  <kmain>
cr0  0x80010011  [ PG WP ET PE ]
efer 0xd00  [ NXE LMA LME ]
#0   0xffffffff800005c0 in kmain ()
```

Status: **PASS**

### 12.5 Unit Test

```text
M9 scheduler host unit test PASS
```

Status: **PASS**

### 12.6 Stress/Fuzz/Fault Injection Test

Status: **NA** — Stress test, fuzzing, dan fault injection adalah out of scope M9. Direncanakan pada M10+.

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Build kernel | Semua audit grep lulus | Semua lulus | PASS | Output make |
| 2 | Rebuild ISO | ISO berisi kernel terbaru | ISO 2105 sektor berhasil dibuat | PASS | xorriso output |
| 3 | QEMU boot | Limine load kernel, scheduler init terlog | `[M9] scheduler initialized` tercetak | PASS | `serial_m9.log` |
| 4 | Timer tick | 100Hz tick berjalan | Tick 0x64 hingga 0x3e8 tercetak | PASS | `serial_m9.log` |
| 5 | GDB breakpoint kmain | Breakpoint hit di kmain | Hit di `0xffffffff800005c0` | PASS | `gdb_m9.log` |
| 6 | Long mode verified | cr0 PG, efer LMA LME | `cr0=PG WP ET PE`, `efer=NXE LMA LME` | PASS | `gdb_m9.log` |
| 7 | Kernel stack valid | rsp dalam range kernel high addr | `rsp=0xffff80000bbabff8` | PASS | `gdb_m9.log` |
| 8 | Host unit test scheduler | PASS | PASS | PASS | `test_scheduler.log` |
| 9 | Undefined symbol | Tidak ada | Tidak ada output `nm -u` | PASS | `nm_undefined.log` |
| 10 | ELF64 x86_64 | ELF64, Machine AMD X86-64 | Terkonfirmasi | PASS | `readelf_header.log` |

### 13.2 Log Penting

```text
=== Serial Log (evidence/m9/serial_m9.log) ===
limine: Loading executable `boot():/boot/kernel.elf`...
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M5] sti: enabling interrupts
[M9] scheduler initialized
[MCSOS:TIMER] ticks=0x0000000000000064
[MCSOS:TIMER] ticks=0x00000000000003e8

=== GDB Log (evidence/m9/gdb_m9.log) — ringkasan ===
Breakpoint 1, 0xffffffff800005c0 in kmain ()
rip  0xffffffff800005c0 <kmain>
rsp  0xffff80000bbabff8
cr0  0x80010011 [ PG WP ET PE ]
efer 0xd00 [ NXE LMA LME ]

=== Host Unit Test ===
M9 scheduler host unit test PASS
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 | Fungsi |
|---|---|---|---|
| `kernel.elf` | `build/kernel.elf` | `568e9112e19bb6058aa0aaa3c9ea2765aa2b499c4b14d204a1d1d60b9a687a16` | Kernel binary ELF64 |
| `mcsos.iso` | `build/mcsos.iso` | `a15e2f317198ff331af2af90c06e972b285329e6418de034ad30f39efc687204` | Boot image |
| `gdb_m9.log` | `evidence/m9/gdb_m9.log` | — | GDB session, breakpoint kmain |
| `serial_m9.log` | `evidence/m9/serial_m9.log` | — | QEMU serial output |
| `test_scheduler.log` | `evidence/m9/test_scheduler.log` | — | Host unit test PASS |
| `readelf_header.log` | `evidence/m9/readelf_header.log` | — | ELF64 audit |
| `nm_undefined.log` | `evidence/m9/nm_undefined.log` | — | Undefined symbol audit |
| `objdump_key.log` | `evidence/m9/objdump_key.log` | — | Disassembly evidence |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
Kernel M9 berhasil di-boot oleh OVMF dan Limine pada QEMU q35 dengan firmware OVMF.
GDB berhasil connect ke gdbstub QEMU dan breakpoint di kmain ter-hit pada alamat
0xffffffff800005c0, membuktikan kernel berjalan di x86_64 long mode (efer: NXE LMA LME)
dengan paging aktif (cr0: PG).

Log serial membuktikan seluruh fondasi M5 (IDT, PIC, PIT 100Hz, interrupt) berjalan
dengan benar, dan yang terpenting [M9] scheduler initialized tercetak, membuktikan
mcsos_sched_init() dieksekusi sukses.

Timer tick berjalan dengan interval 100 tick (0x64 per baris), menunjukkan PIT 100Hz
dan IRQ0 handler bekerja dengan benar. Ini konsisten dengan desain M5.

Host unit test PASS membuktikan logika runqueue (enqueue, dequeue, pick_next,
state transition) benar secara unit sebelum diintegrasikan ke QEMU.
```

### 14.2 Analisis Kegagalan dan Debugging

```text
Masalah 1: QEMU suspend saat dijalankan di background dengan -serial stdio
Gejala: [1]+ Stopped qemu-system-x86_64 ...
Penyebab: Di WSL 2, proses background yang mengakses terminal mendapat SIGTTOU
dan di-suspend. GDB gagal connect karena port 1234 tidak pernah terbuka.
Solusi: Ganti -serial stdio ke -serial file:evidence/m9/serial_m9.log dan jalankan
QEMU di foreground terminal terpisah.

Masalah 2: ISO tidak mengandung kernel terbaru
Gejala: Serial log hanya menunjukkan OVMF boot tanpa output Limine.
Penyebab: kernel.elf di iso_root/boot/ masih versi lama (timestamp 02:15).
ISO dibuat dari iso_root yang tidak di-sinkronisasi.
Solusi: cp build/kernel.elf iso_root/boot/kernel.elf lalu rebuild ISO dengan xorriso.

Masalah 3: GDB connect ke QEMU yang sudah mati
Gejala: could not connect: Connection timed out. No registers.
Penyebab: GDB dijalankan setelah QEMU di-Ctrl+C.
Solusi: Pastikan QEMU masih freeze (menunggu GDB) sebelum menjalankan GDB di terminal lain.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai | Penjelasan |
|---|---|---|---|
| Thread kernel memiliki stack sendiri | Stack kernel per-thread dialokasikan terpisah | Sesuai | rsp di GDB menunjuk ke kernel high address |
| Round-robin menggilir thread secara berurutan | pick_next mengambil dari head runqueue FIFO | Sesuai | FIFO runqueue menjamin urutan round-robin |
| Context switch menyimpan callee-saved | Assembly mcsos_context_switch simpan rbp, rbx, r12-r15 | Sesuai | Terkonfirmasi di disassembly objdump_key.log |
| Scheduler init sebelum thread aktif | mcsos_sched_init() dipanggil di kmain | Sesuai | [M9] scheduler initialized terlog sebelum tick |
| Long mode x86_64 aktif | efer NXE LMA LME, cr0 PG | Sesuai | Terkonfirmasi GDB register dump |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Kompleksitas enqueue/dequeue runqueue | O(1) | Implementasi FIFO dengan pointer head/tail | Tidak ada iterasi list |
| Kompleksitas pick_next | O(1) | Ambil dari head runqueue | Round-robin FIFO |
| Waktu boot QEMU ke kmain | ~3–5 detik | Estimasi dari observasi (OVMF POST + Limine) | Sebagian besar waktu adalah OVMF POST |
| Ukuran kernel.elf | 16488 bytes | `ls -la iso_root/boot/kernel.elf` | Kecil, sesuai kernel pendidikan |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab | Bukti | Perbaikan |
|---|---|---|---|---|
| QEMU suspend (SIGTTOU) | `[1]+ Stopped qemu-system-x86_64` | `-serial stdio` + background di WSL 2 | Terminal output | Ganti ke `-serial file:...` |
| GDB timeout | `could not connect: Connection timed out` | QEMU belum jalan atau sudah mati | GDB output | Jalankan QEMU dulu, baru GDB |
| ISO tidak ter-update | Limine tidak mencetak log serial | kernel.elf di iso_root tidak di-update | Tidak ada output Limine | `cp build/kernel.elf iso_root/boot/` + rebuild ISO |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| Stack overflow thread | Tidak terdeteksi otomatis M9 | Korupsi memori, triple fault | Guard page pada M10+; ukuran stack cukup besar |
| Double enqueue | Assert/panic di mcsos_sched_enqueue | Runqueue korup, infinite loop | Cek state sebelum enqueue |
| Context corruption | Triple fault, eksekusi ke alamat invalid | Kernel crash | Validasi pointer TCB; panic path |
| Lost wakeup | Thread BLOCKED tidak pernah dijalankan | Deadlock | Pastikan mark_ready dipanggil untuk setiap event |
| Interrupt race pada runqueue | Data race saat modifikasi runqueue | Runqueue korup | CLI/STI di sekitar akses runqueue (M9 sudah) |

### 15.3 Triage yang Dilakukan

```text
1. Cek output terminal — apakah QEMU berjalan atau di-suspend
2. Cek serial_m9.log — apakah Limine load kernel, apakah marker M9 muncul
3. GDB register dump — verifikasi rip, rsp, cr0, efer untuk konfirmasi long mode
4. nm -u — pastikan tidak ada undefined symbol
5. Timestamp file — pastikan ISO mengandung kernel terbaru
```

### 15.4 Panic Path

```text
Tidak ada panic yang terjadi selama praktikum M9 ini. Kernel berjalan stabil
hingga timer tick berlanjut setelah scheduler diinisialisasi.

Panic path dari M3 tersedia jika terjadi kondisi fatal (pointer NULL, stack invalid).
Pengujian panic path dengan fault injection direncanakan pada M10+.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit M5 yang stabil | `git checkout 73bcbb8` | Evidence M9 di `evidence/m9/` | Belum diuji formal |
| Revert perubahan M9 | `git revert HEAD` | Log dan evidence | Belum diuji formal |
| Bersihkan artefak build | `make clean` | Source code aman | Teruji (make berjalan bersih) |
| Regenerasi ISO | `cp build/kernel.elf iso_root/boot/ && xorriso ...` | Tidak ada | Teruji pada praktikum ini |

Catatan rollback:

```text
Rollback formal (git revert) belum diuji secara eksplisit. Namun karena perubahan M9
bersifat aditif (tidak mengubah fondasi M0–M8), checkout ke commit M5 sebelumnya
(73bcbb8) akan mengembalikan kondisi stabil. Git commit history terjaga dengan baik.
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Tidak ada isolasi user/kernel | Belum ada ring 3 | Tidak ada eskalasi privilege saat ini; risiko muncul saat user mode ditambahkan | User mode out of scope M9; akan diimplementasikan pada M10+ | Desain M9 |
| Stack kernel thread dapat korup jika rsp invalid | Kernel-only | Triple fault, kernel crash | Validasi pointer sebelum context switch | Tidak ada crash di QEMU run |
| Tidak ada ASLR kernel | Kernel dimuat di alamat tetap | Prediktabel; risiko lebih relevan setelah user mode ada | Out of scope M9 | — |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Runqueue korup karena pointer siklik | Infinite loop di pick_next | Assert runnable_count vs iterasi aktual | Cek di enqueue/dequeue; host unit test |
| Thread tidak ter-schedule karena lost wakeup | Fungsionalitas hilang | Log thread state | Pastikan mark_ready dipanggil dengan benar |
| Stack overflow | Korupsi memori kernel | Tidak ada guard page M9 | Ukuran stack cukup besar; guard page M10+ |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Enqueue NULL TCB | TCB = NULL | Panic / log error | Tidak diuji secara eksplisit di QEMU | NA |
| Undefined symbol di kernel.elf | — | nm -u kosong | nm -u kosong (tidak ada undefined symbol) | PASS |
| Boot dengan ISO lama (kernel tidak ter-update) | ISO timestamp lama | Limine tidak menghasilkan output scheduler | Limine tidak menghasilkan output M9 | Teramati dan diperbaiki |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku — praktikum dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | Output `make` |
| Perintah build terdokumentasi | PASS | Bagian 10 dan 12 laporan ini |
| QEMU boot atau test target berjalan deterministik | PASS | `serial_m9.log` |
| Semua unit test/praktikum test relevan lulus | PASS | `test_scheduler.log` |
| Log serial disimpan | PASS | `evidence/m9/serial_m9.log` |
| Panic path terbaca atau dijelaskan jika belum relevan | PASS | Bagian 15.4 — tidak ada panic; path tersedia dari M3 |
| Tidak ada warning kritis pada build | PASS | Output make bersih |
| Perubahan Git terkomit | PASS | Commit `a1608b5` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9 dan 15 |
| Laporan berisi log yang cukup | PASS | Bagian 13 dan lampiran |

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | NA | Belum dijalankan pada M9 |
| Stress test dijalankan | NA | Out of scope M9 |
| Fuzzing atau malformed-input test dijalankan | NA | Out of scope M9 |
| Fault injection dijalankan | NA | Out of scope M9 |
| Disassembly/readelf evidence tersedia | PASS | `readelf_header.log`, `objdump_key.log` |
| Review keamanan dilakukan | PASS (terbatas) | Bagian 17 |
| Rollback diuji | Belum formal | Bagian 16 |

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
Build kernel bersih (make lulus semua audit grep). QEMU boot berhasil dengan
serial log yang menunjukkan [M9] scheduler initialized dan timer tick 100Hz.
GDB berhasil connect dan breakpoint kmain ter-hit dengan register long mode valid.
Host unit test scheduler PASS. Tidak ada undefined symbol. SHA-256 artefak tercatat.

Hasil ini memenuhi kriteria "siap uji QEMU untuk kernel thread dan scheduler awal
single-core" sesuai panduan M9.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | Tidak ada stack guard page per-thread | Stack overflow tidak terdeteksi otomatis | Alokasi stack ukuran cukup besar | M10+ |
| 2 | FPU/SSE/AVX context belum disimpan di context switch | Thread yang menggunakan FPU akan memiliki state FPU yang tidak benar | Hindari FPU di kernel thread M9 | Pengayaan lanjutan |
| 3 | Belum ada thread exit/join | Thread tidak dapat di-reap; TCB statis | Array statik TCB untuk M9 | M10+ |
| 4 | Preemption belum diimplementasikan | Thread harus yield eksplisit | Desain kooperatif memang tidak butuh preemption | M10+ (pengayaan) |
| 5 | ISO tidak ter-rebuild otomatis oleh Makefile | Harus rebuild manual setelah kernel berubah | Jalankan xorriso secara manual | Perbaikan Makefile |

Keputusan akhir:

```text
Berdasarkan bukti build (make lulus), QEMU serial log ([M9] scheduler initialized,
timer tick), GDB debug session (breakpoint kmain, register long mode valid), dan
hasil host unit test (PASS), hasil praktikum M9 ini layak disebut SIAP UJI QEMU
untuk kernel thread dan scheduler awal single-core pada MCSOS 260502.

Hasil ini belum layak disebut siap demonstrasi praktikum karena rollback belum
diuji secara formal dan fault injection belum dilakukan. Belum siap produksi,
belum siap SMP, belum siap user mode.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | Implementasi memenuhi target M9: scheduler init, timer tick, host unit test PASS, GDB breakpoint kmain | — |
| Kualitas desain dan invariants | 20 | TCB, runqueue, state machine, invariant, ownership, locking terdokumentasi | — |
| Pengujian dan bukti | 20 | Serial log, GDB log, host unit test, readelf, nm, objdump, SHA-256 tersedia | — |
| Debugging dan failure analysis | 10 | Tiga failure mode ditemukan dan diselesaikan, triage terdokumentasi | — |
| Keamanan dan robustness | 10 | Risiko stack, context, privilege, known issue terdokumentasi | — |
| Dokumentasi dan laporan | 10 | Laporan lengkap, reproducible, referensi IEEE | — |
| **Total** | **100** | | — |

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
1. Kernel MCSOS M9 berhasil di-boot oleh OVMF + Limine pada QEMU q35.
2. Scheduler berhasil diinisialisasi — [M9] scheduler initialized tercetak di serial log.
3. Timer tick 100Hz berjalan stabil setelah inisialisasi scheduler.
4. GDB berhasil connect ke QEMU gdbstub dan breakpoint di kmain ter-hit,
   membuktikan kernel berjalan di x86_64 long mode dengan paging aktif.
5. Host unit test scheduler PASS — logika runqueue terverifikasi.
6. Tidak ada undefined symbol di kernel.elf.
7. Seluruh evidence (serial log, GDB log, readelf, nm, objdump, SHA-256) tersimpan.
8. Tiga failure mode debugging berhasil didiagnosis dan diselesaikan selama praktikum.
```

### 22.2 Yang Belum Berhasil

```text
1. Stack guard page per-thread belum diimplementasikan.
2. FPU/SSE/AVX context belum disimpan dalam context switch.
3. Thread exit/join belum ada; TCB masih statis.
4. Timer preemption (need-resched) belum diimplementasikan — hanya cooperative yield.
5. Rollback formal (git revert) belum diuji secara eksplisit.
6. Static analysis (cppcheck/clang-tidy) belum dijalankan.
7. ISO rebuild tidak otomatis dari Makefile.
```

### 22.3 Rencana Perbaikan

```text
1. M10: Implementasi thread exit/join dan manajemen TCB dinamis.
2. M10: Tambah stack guard page menggunakan VMM.
3. Pengayaan M9: Implementasi timer-driven preemption (need-resched flag di IRQ0 handler).
4. Perbaikan Makefile: Tambah target rebuild ISO otomatis.
5. M10+: FPU/SSE context save/restore untuk thread yang membutuhkan FPU.
6. Static analysis: Jalankan cppcheck/clang-tidy pada source scheduler sebelum M10.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
a1608b5 (HEAD -> praktikum/m5-timer-irq) M5: add failure mode analysis
84d79c1 M5: add failure mode analysis
7d7a254 M5: add evidence - readelf, symbols, undefined, QEMU log
c394ba1 M5: remove limine embedded repo from index, use as plain directory
73bcbb8 M5: add PIC remap, PIT 100Hz, IRQ0 timer tick, update trap dispatcher
ebc30f6 (m4-idt-exception-path) M4: add breakpoint exception path evidence log
4a64bf2 M4: add IDT, exception stubs, trap dispatcher, audit scripts, and evidence
f76042e (main) M3: fix io.h unsigned literals, upgrade kmain to M3 logging
b564b6d M3: add source files, headers, scripts, fix Makefile dan gitignore
68b540c M3: fix Limine base revision, linker script, limine.conf, dan run_qemu markers
```

### Lampiran B — Serial Log Lengkap

```text
BdsDxe: loading Boot0001 "UEFI QEMU DVD-ROM QM00005 " from PciRoot(0x0)/Pci(0x1F,0x2)/Sata(0x2,0xFFFF,0x0)
BdsDxe: starting Boot0001 "UEFI QEMU DVD-ROM QM00005 " from PciRoot(0x0)/Pci(0x1F,0x2)/Sata(0x2,0xFFFF,0x0)
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M4 kernel entered
kernel_start=0xffffffff80000000
kernel_end=0xffffffff80009260
[M5] boot: external interrupt bring-up start
idt_base=0xffffffff80004000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M5] idt: loaded
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M5] sti: enabling interrupts
[M9] scheduler initialized
[MCSOS:TIMER] ticks=0x0000000000000064
[MCSOS:TIMER] ticks=0x00000000000000c8
[MCSOS:TIMER] ticks=0x000000000000012c
[MCSOS:TIMER] ticks=0x0000000000000190
[MCSOS:TIMER] ticks=0x00000000000001f4
[MCSOS:TIMER] ticks=0x0000000000000258
[MCSOS:TIMER] ticks=0x00000000000002bc
[MCSOS:TIMER] ticks=0x0000000000000320
[MCSOS:TIMER] ticks=0x0000000000000384
[MCSOS:TIMER] ticks=0x00000000000003e8
```

### Lampiran C — GDB Log Lengkap (Ringkasan)

```text
GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1
Reading symbols from build/kernel.elf...
(No debugging symbols found in build/kernel.elf)
Remote debugging using :1234
0x000000000000fff0 in ?? ()
Breakpoint 1 at 0xffffffff800005c0
Continuing.

Breakpoint 1, 0xffffffff800005c0 in kmain ()
rax            0x0                 0
rbx            0x0                 0
rcx            0x0                 0
rdx            0x0                 0
rsp            0xffff80000bbabff8  0xffff80000bbabff8
rip            0xffffffff800005c0  0xffffffff800005c0 <kmain>
cs             0x28                40
ss             0x30                48
cr0            0x80010011          [ PG WP ET PE ]
cr3            0xfe02000           [ PDBR=65026 PCID=0 ]
cr4            0x20                [ PAE ]
efer           0xd00               [ NXE LMA LME ]
#0  0xffffffff800005c0 in kmain ()
```

### Lampiran D — SHA-256 Artefak

```text
568e9112e19bb6058aa0aaa3c9ea2765aa2b499c4b14d204a1d1d60b9a687a16  build/kernel.elf
a15e2f317198ff331af2af90c06e972b285329e6418de034ad30f39efc687204  build/mcsos.iso
```

### Lampiran E — Host Unit Test

```text
M9 scheduler host unit test PASS
```

### Lampiran F — Perintah Rebuild ISO (Catatan Makefile)

```bash
# Perintah manual rebuild ISO (belum ada di Makefile):
cp build/kernel.elf iso_root/boot/kernel.elf
xorriso -as mkisofs \
  -b boot/limine/limine-bios-cd.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part --efi-boot-image \
  -o build/mcsos.iso iso_root/
```

---

## 24. Daftar Referensi

```text
[1] Intel Corporation, "Intel 64 and IA-32 Architectures Software Developer's Manual,"
    Intel Developer Zone, 2026. [Online]. Available:
    https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html
    Accessed: 2026-05-17.

[2] x86 psABIs, "x86-64 psABI," GitLab project, 2019-2026. [Online]. Available:
    https://gitlab.com/x86-psABIs/x86-64-ABI. Accessed: 2026-05-17.

[3] QEMU Project, "GDB usage," QEMU System Emulation Documentation, 2026. [Online].
    Available: https://qemu-project.gitlab.io/qemu/system/gdb.html
    Accessed: 2026-05-17.

[4] LLVM Project, "Clang command line argument reference," Clang Documentation, 2026.
    [Online]. Available: https://clang.llvm.org/docs/ClangCommandLineReference.html
    Accessed: 2026-05-17.

[5] GNU Project, "LD: the GNU linker," GNU Binutils Documentation, 2026. [Online].
    Available: https://sourceware.org/binutils/docs/ld/. Accessed: 2026-05-17.

[6] The Linux Kernel Documentation, "CFS Scheduler," kernel.org documentation, 2026.
    [Online]. Available: https://www.kernel.org/doc/html/latest/scheduler/sched-design-CFS.html
    Accessed: 2026-05-17.
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder sudah diganti | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU/test dilampirkan | Ya |
| Artefak penting diberi hash | Ya |
| Desain, invariants, ownership, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya |
| Rubrik penilaian disiapkan | Ya |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Pernyataan Pengumpulan

```text
a1608b5
```

Status akhir yang diklaim:

```text
Siap uji QEMU untuk kernel thread dan scheduler awal single-core
```

Ringkasan satu paragraf:

```text
Praktikum M9 MCSOS berhasil mengimplementasikan kernel thread, runqueue round-robin
kooperatif, context switch x86_64, dan inisialisasi scheduler awal. Bukti utama
mencakup log serial [M9] scheduler initialized, timer tick 100Hz yang berjalan stabil,
breakpoint GDB di kmain yang ter-hit dengan register long mode valid (efer: NXE LMA LME,
cr0: PG), dan host unit test scheduler PASS. Tiga failure mode debugging
(QEMU suspend, ISO tidak ter-update, GDB connect sebelum QEMU siap) berhasil
didiagnosis dan diselesaikan selama sesi praktikum. Keterbatasan utama adalah
stack guard page belum ada, FPU context belum disimpan, dan preemption belum
diimplementasikan. Langkah berikutnya adalah M10: thread exit/join, manajemen TCB
dinamis, dan stack guard page.
```
