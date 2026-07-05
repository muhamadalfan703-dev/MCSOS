# Template Laporan Praktikum Sistem Operasi Lanjut — MCSOS

**Nama file laporan:** `laporan_praktikum_M12_25832072011.md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C freestanding dengan assembly minimal, POSIX-like subset  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M12` |
| Judul praktikum | `Sinkronisasi Kernel Awal: Spinlock, Mutex Kooperatif, Lock-Order Validator, dan Diagnosis Race/Deadlock pada MCSOS` |
| Jenis pengerjaan | `Individu` |
| Nama mahasiswa | `Muhamad Alfan Maulana` |
| NIM | `25832072011` |
| Kelas | `PTI 1 A` |
| Nama kelompok | `Tidak berlaku` |
| Anggota kelompok | `Tidak berlaku` |
| Tanggal praktikum | `2026-05-18` |
| Tanggal pengumpulan | `2026-05-18` |
| Repository | `~/src/mcsos` |
| Branch | `praktikum/m12-sync` |
| Commit awal | `026298d` |
| Commit akhir | `ec19154` |
| Status readiness yang diklaim | `siap uji QEMU untuk sinkronisasi kernel awal single-core menuju SMP` |

---

## 1. Sampul

# Laporan Praktikum M12
## Sinkronisasi Kernel Awal: Spinlock, Mutex Kooperatif, Lock-Order Validator, dan Diagnosis Race/Deadlock pada MCSOS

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
| Semua potongan kode eksternal diberi atribusi | Ya |
| Semua penggunaan AI assistant dicatat | Ya |
| Repository yang dikumpulkan sesuai commit akhir | Ya |
| Tidak ada klaim readiness tanpa bukti | Ya |

Catatan penggunaan bantuan eksternal:

```text
Source code inti M12 (mcs_sync.h, lockdep.c, spinlock.c, mutex.c,
m12_sync_host_test.c, Makefile.m12) mengikuti Lampiran 26.1–26.6 panduan
praktikum M12 yang disediakan dosen. Integrasi ke kernel (m12_sync_selftest.c
dan modifikasi kmain.c) mengikuti contoh pada Bagian 13 panduan.
Verifikasi mandiri dilakukan melalui build, host unit test, freestanding
object audit, QEMU smoke test, dan panic path test.
AI assistant digunakan untuk panduan langkah-langkah build dan troubleshooting
limine.conf. Seluruh output diverifikasi secara mandiri melalui terminal WSL.
```

---

## 3. Tujuan Praktikum

1. Mengimplementasikan spinlock freestanding x86_64 berbasis operasi atomik `__atomic_exchange_n` acquire dan `__atomic_store_n` release untuk melindungi critical section pendek yang tidak boleh tidur.
2. Mengimplementasikan mutex kooperatif awal dengan owner semantics yang menolak rekursi dan menolak unlock oleh non-owner.
3. Membuat lock-order validator sederhana bergaya lockdep yang mendeteksi recursive acquire, descending rank acquisition, dan menjamin release LIFO.
4. Memverifikasi ketiga komponen melalui host unit test pthread (4 thread × 25.000 iterasi) dan negative test untuk lockdep dan mutex.
5. Mengompilasi source sinkronisasi sebagai object freestanding x86_64 dan mengaudit dengan `nm -u`, `readelf -h`, `objdump -d`, serta checksum artefak.
6. Mengintegrasikan `m12_sync_selftest()` ke `kmain()` kernel MCSOS dan membuktikan hasilnya melalui serial log QEMU.
7. Membuktikan panic path berfungsi dengan menggunakan forced lockdep violation yang menyebabkan kernel masuk `hlt` loop.

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| Membedakan spinlock dan mutex serta memilih primitive berdasarkan konteks eksekusi | Analisis Bagian 9.2 dan 6.1 |
| Mengimplementasikan spinlock dengan `__atomic_exchange_n` acquire dan `__atomic_store_n` release | `objdump-spinlock.txt` menunjukkan `xchg` dan `pause` |
| Mengimplementasikan mutex kooperatif dengan owner checking dan rekursi ditolak | Host unit test `test_mutex_owner` lulus |
| Membuat lock-order validator dengan invariant monoton naik dan release LIFO | Host unit test `test_lockdep_order` dan `test_lockdep_negative` lulus |
| Menulis host unit test race-protected counter dengan pthread | `evidence/M12/host-test.log`: `[PASS] M12 synchronization host tests passed` |
| Mengompilasi source sinkronisasi sebagai object freestanding x86_64 | `readelf-lockdep.txt`: Class=ELF64, Type=REL, Machine=x86-64 |
| Mengaudit `nm -u`, `readelf`, `objdump`, dan checksum artefak | `evidence/M12/nm-undefined.txt`, `readelf-lockdep.txt`, `objdump-spinlock.txt`, `sha256sums.txt` |
| Mengintegrasikan selftest sinkronisasi ke kernel dan membuktikan melalui QEMU | `evidence/M12/qemu/serial_final.log`: `[M12] sync selftest passed` |
| Menjelaskan failure modes sinkronisasi dan membuktikan panic path | `evidence/M12/qemu/serial_panic_test.log`: kernel halt saat lockdep violation |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | [x] selesai praktikum sebelumnya |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | [x] selesai praktikum sebelumnya |
| M2 | Boot image, kernel ELF64, early console | [x] selesai praktikum sebelumnya |
| M3 | Panic path, linker map, GDB, observability awal | [x] selesai praktikum sebelumnya |
| M4 | Trap, exception, interrupt, timer | [x] selesai praktikum sebelumnya |
| M5 | PIC/PIT/timer tick, interrupt awal | [x] selesai praktikum sebelumnya |
| M6 | PMM bitmap allocator | [x] selesai praktikum sebelumnya |
| M7 | VMM awal, page table | [x] selesai praktikum sebelumnya |
| M8 | Kernel heap awal | [x] selesai praktikum sebelumnya |
| M9 | Kernel thread dan scheduler kooperatif | [x] selesai praktikum sebelumnya |
| M10 | Syscall dispatcher dan validasi argumen | [x] selesai praktikum sebelumnya |
| M11 | ELF64 loader awal dan process image plan | [x] selesai praktikum sebelumnya |
| M12 | Sinkronisasi kernel awal: spinlock, mutex, lockdep | [x] selesai praktikum |
| M13 | SMP, scalability, lock stress, NUMA-aware preparation | [ ] tidak dibahas |
| M14 | Framebuffer, graphics console, visual regression | [ ] tidak dibahas |
| M15 | Virtualization/container subset | [ ] tidak dibahas |
| M16 | Observability, update/rollback, release image, readiness review | [ ] tidak dibahas |

Batas cakupan praktikum:

```text
M12 mencakup:
- Implementasi mcs_spinlock_t berbasis atomic acquire/release.
- Implementasi mcs_mutex_t dengan owner semantics, penolakan rekursi,
  dan penolakan unlock non-owner.
- Implementasi mcs_lockdep_state_t dengan stack held_class[], depth,
  violation_count, invariant monoton naik, dan release LIFO.
- Host unit test pthread: counter 4 thread x 25.000 iterasi, lockdep
  positive/negative test, mutex owner semantics test.
- Freestanding compile untuk target x86_64-elf.
- Audit nm, readelf, objdump, dan checksum artefak.
- Integrasi m12_sync_selftest() ke kmain() kernel MCSOS.
- QEMU smoke test dengan serial log.
- Panic path test dengan forced lockdep violation.

M12 TIDAK mencakup:
- Futex, priority inheritance penuh, RCU, rwlock, seqlock.
- Lock-free queue atau data structure.
- SMP AP bring-up penuh.
- Preemptive scheduler final.
- Pembuktian formal race freedom.
- Wait queue penuh untuk mutex.
- irqsave/restore varian spinlock.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
SPINLOCK
Spinlock adalah lock single-holder yang menunggu dengan busy-wait. Digunakan
hanya untuk critical section pendek yang tidak boleh tidur. Implementasi M12
menggunakan __atomic_exchange_n dengan ordering __ATOMIC_ACQUIRE pada lock
dan __atomic_store_n dengan ordering __ATOMIC_RELEASE pada unlock. Loop
kegagalan menggunakan instruksi pause (f3 90) pada x86_64 untuk mengurangi
tekanan pipeline. Invariant: locked==0 berarti bebas, locked==1 berarti
dimiliki tepat satu eksekusi logis.

MUTEX KOOPERATIF
Mutex M12 adalah owner-aware primitive yang menolak rekursi (EDEADLK) dan
menolak unlock oleh non-owner (EPERM). Belum memiliki wait queue penuh;
jika lock gagal, pemanggil mendapat EBUSY. Menggunakan
__atomic_compare_exchange_n untuk akuisisi atomik. Invariant: locked==1
harus selalu diikuti owner != 0; unlock harus menghapus owner sebelum
locked menjadi 0.

LOCK-ORDER VALIDATOR (LOCKDEP SEDERHANA)
Validator menggunakan model ranking kelas lock. Stack held_class[]
merepresentasikan lock yang sedang dipegang. Akuisisi kelas yang sama
dua kali ditolak sebagai recursive acquire. Akuisisi kelas lebih kecil
dari top stack ditolak sebagai lock-order inversion. Release wajib
melepas lock paling atas (LIFO). Setiap pelanggaran menaikkan
violation_count sebagai bukti observability.

DATA RACE vs RACE CONDITION vs DEADLOCK
Data race terjadi ketika dua eksekusi mengakses memori yang sama tanpa
sinkronisasi dan salah satunya menulis. Race condition terjadi ketika
hasil program bergantung pada urutan eksekusi yang tidak deterministik.
Deadlock terjadi ketika dua atau lebih eksekusi saling menunggu lock
yang dipegang lawan. Lock-order validator M12 mencegah deadlock dengan
memaksa urutan akuisisi monoton naik.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| Instruksi `xchg` (locked prefix implisit) | Digunakan oleh `__atomic_exchange_n` untuk acquire spinlock secara atomik | `objdump-spinlock.txt`: offset `2e: 87 07 xchg %eax,(%rdi)` |
| Instruksi `pause` (f3 90) | Mengurangi tekanan pipeline saat busy-wait di loop spin; mencegah memory order violation pada HT | `objdump-spinlock.txt`: offset `70: f3 90 pause` |
| Memory ordering acquire/release | Acquire memastikan load/store setelahnya tidak diurutkan sebelum lock; release memastikan store critical section terlihat sebelum lock dilepas | Flag `__ATOMIC_ACQUIRE` dan `__ATOMIC_RELEASE` pada `spinlock.c` |
| Red zone x86_64 | Area 128 byte di bawah RSP yang tidak boleh dipakai kernel karena interrupt dapat menimpa area ini | Flag `-mno-red-zone` pada `KERNEL_CFLAGS` |
| `volatile` tidak cukup untuk sinkronisasi | `volatile` hanya mencegah compiler optimization, tidak menjamin memory ordering antar core | Gunakan `__atomic_*` builtins; `volatile` hanya sebagai hint pada field struct |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | C17 freestanding untuk kernel; C17 hosted untuk host unit test |
| Runtime | Tanpa hosted libc; hanya `<stdint.h>`, `<stddef.h>`, `<stdbool.h>` |
| ABI | x86_64-elf freestanding untuk kernel object |
| Compiler flags kritis | `--target=x86_64-unknown-none-elf -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -mno-red-zone -O2` |
| Risiko undefined behavior | Dereference null pointer ditangani dengan null check eksplisit di setiap fungsi; tidak ada operasi floating point; tidak ada VLA |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| [1] | Intel SDM | Multiprocessor Support, Locked Atomic Operations, PAUSE instruction | Dasar atomicity dan memory ordering x86_64 |
| [2] | Linux Kernel Documentation, "Lock types and their rules" | Perbedaan spinlock, mutex, dan konteks interrupt | Dasar pemilihan primitive sinkronisasi |
| [3] | Linux Kernel Documentation, "Runtime locking correctness validator" | Desain lockdep: class, rank, stack held | Dasar implementasi lock-order validator M12 |
| [4] | Linux Kernel Documentation, "Generic Mutex Subsystem" | Owner semantics, recursive rejection | Dasar implementasi mutex M12 |
| [5] | GCC Documentation, "__atomic Builtins" | `__atomic_exchange_n`, `__atomic_store_n`, `__atomic_compare_exchange_n`, ordering | Implementasi atomics freestanding |
| [6] | LLVM/Clang, "Clang command line argument reference" | `--target`, `-ffreestanding`, `-fno-builtin` | Kompilasi freestanding cross-target |
| [7] | QEMU Documentation, "GDB usage" | `-s -S`, gdbstub, port 1234 | Workflow debug kernel |
| [8] | GNU Binutils | `nm -u`, `readelf -h`, `objdump -d` | Audit object freestanding |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | Windows 11 x64 |
| Lingkungan build | WSL 2 Ubuntu 24.04.4 LTS (Noble Numbat) |
| Target ISA | x86_64 |
| Target ABI | x86_64-unknown-none-elf (freestanding kernel) |
| Emulator | QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16) |
| Firmware emulator | Limine 11.4.1 (x86-64, BIOS) |
| Debugger | GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1 |
| Build system | GNU Make 4.3 |
| Bahasa utama | C17 freestanding (kernel); C17 hosted (host unit test) |
| Compiler kernel | Ubuntu clang version 18.1.3 (1ubuntu1) |
| Compiler host test | cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0 |

### 7.2 Versi Toolchain

Output dari preflight log (`evidence/M12/preflight.log`):

```text
2026-05-18T15:02:37+07:00
Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC
  Thu Jun 5 18:30:46 UTC 2025 x86_64 x86_64 x86_64 GNU/Linux
Ubuntu clang version 18.1.3 (1ubuntu1)
cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
GNU Make 4.3
df4fe59
```

Output versi toolchain lengkap:

```text
uname -a:
Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC
  Thu Jun 5 18:30:46 UTC 2025 x86_64 x86_64 x86_64 GNU/Linux

PRETTY_NAME="Ubuntu 24.04.4 LTS"
NAME="Ubuntu"
VERSION_ID="24.04"
VERSION="24.04.4 LTS (Noble Numbat)"

clang:   Ubuntu clang version 18.1.3 (1ubuntu1)
         Target: x86_64-pc-linux-gnu
cc:      cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
make:    GNU Make 4.3
QEMU:    QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.16)
gdb:     GNU gdb (Ubuntu 15.1-1ubuntu1~24.04.1) 15.1
nm:      GNU nm (GNU Binutils for Ubuntu) 2.42
readelf: GNU readelf (GNU Binutils for Ubuntu) 2.42
objdump: GNU objdump (GNU Binutils for Ubuntu) 2.42
git:     git version 2.43.0
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/` (root home, dengan submodule `src/mcsos`) |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | Ya |
| Remote repository | lokal |
| Branch | `praktikum/m12-sync` |
| Commit hash awal | `026298d` |
| Commit hash akhir | `ec19154` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
~/
├── include/
│   └── mcs_sync.h
├── kernel/
│   └── sync/
│       ├── lockdep.c
│       ├── spinlock.c
│       └── mutex.c
├── tests/
│   └── m12_sync_host_test.c
├── Makefile.m12
├── build/
│   └── m12/
│       ├── lockdep.o
│       ├── spinlock.o
│       ├── mutex.o
│       ├── m12_sync_host_test
│       ├── host-test.log
│       ├── nm-undefined.txt
│       ├── readelf-lockdep.txt
│       ├── objdump-spinlock.txt
│       └── sha256sums.txt
└── evidence/
    └── M12/
        ├── preflight.log
        ├── m12-build.log
        ├── host-test.log
        ├── nm-undefined.txt
        ├── readelf-lockdep.txt
        ├── objdump-spinlock.txt
        ├── sha256sums.txt
        └── qemu/
            ├── serial.log
            ├── serial_final.log
            ├── serial_panic_test.log
            ├── serial_old.log
            └── qemu-debug.log

src/mcsos/
└── kernel/
    ├── core/
    │   ├── kmain.c          (dimodifikasi: tambah deklarasi + panggilan m12_sync_selftest)
    │   ├── m12_sync_selftest.c  (baru)
    │   ├── lockdep.c        (baru, copy dari ~/kernel/sync/)
    │   ├── spinlock.c       (baru, copy dari ~/kernel/sync/)
    │   └── mutex.c          (baru, copy dari ~/kernel/sync/)
    └── include/
        └── mcs_sync.h       (baru, copy dari ~/include/)
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `include/mcs_sync.h` | Baru | Header kontrak API sinkronisasi M12 | Rendah |
| `kernel/sync/lockdep.c` | Baru | Implementasi lock-order validator | Rendah |
| `kernel/sync/spinlock.c` | Baru | Implementasi spinlock atomik | Rendah |
| `kernel/sync/mutex.c` | Baru | Implementasi mutex owner-aware | Rendah |
| `tests/m12_sync_host_test.c` | Baru | Host unit test pthread + negative test | Rendah |
| `Makefile.m12` | Baru | Target host-test, freestanding, audit, clean | Rendah |
| `src/mcsos/kernel/core/m12_sync_selftest.c` | Baru | Selftest kernel untuk integrasi M12 | Sedang — dipanggil dari kmain sebelum hlt loop |
| `src/mcsos/kernel/core/kmain.c` | Ubah | Tambah deklarasi dan panggilan `m12_sync_selftest()` | Sedang — perubahan di jalur boot kernel |
| `src/mcsos/kernel/core/lockdep.c` | Baru | Copy source lockdep ke kernel untuk linking | Rendah |
| `src/mcsos/kernel/core/spinlock.c` | Baru | Copy source spinlock ke kernel untuk linking | Rendah |
| `src/mcsos/kernel/core/mutex.c` | Baru | Copy source mutex ke kernel untuk linking | Rendah |
| `src/mcsos/kernel/include/mcs_sync.h` | Baru | Header tersedia untuk include di kernel | Rendah |

### 8.3 Ringkasan Diff

```bash
git log --oneline -5
```

Output:

```text
ec19154 (HEAD -> praktikum/m12-sync) M12: add host-test.log to evidence
2abae1b M12: add panic path test log and final serial log evidence
940d541 M12: add QEMU serial log evidence, selftest passed confirmed
026298d M12: add spinlock, mutex, lockdep, host test, freestanding audit
df4fe59 (praktikum-m11-elf-user-loader) M11: add ELF64 user loader, host test PASS, freestanding audit PASS
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Setelah M9–M11, kernel MCSOS memiliki lebih dari satu alur eksekusi konseptual:
interrupt handler, scheduler, syscall dispatcher, ELF loader, dan allocator.
Tanpa primitive sinkronisasi eksplisit, akses bersamaan ke struktur data kernel
(runqueue, heap metadata, process table) dapat menghasilkan data race yang
merusak state kernel secara tidak deterministik dan sulit didiagnosis.

M12 menyelesaikan tiga masalah utama:
1. TIDAK ADA LOCK UNTUK CRITICAL SECTION PENDEK
   Tanpa spinlock, counter, statistik, dan metadata pendek dapat dimodifikasi
   oleh dua konteks secara bersamaan. M12 menyediakan mcs_spinlock_t dengan
   atomic acquire/release yang benar.

2. TIDAK ADA OWNER TRACKING UNTUK LOCK TASK CONTEXT
   Tanpa mutex owner-aware, lock dapat dilepas oleh thread yang salah atau
   diambil secara rekursif tanpa deteksi. M12 menyediakan mcs_mutex_t dengan
   owner_id dan penolakan eksplisit untuk kasus-kasus tersebut.

3. TIDAK ADA MEKANISME DETEKSI LOCK-ORDER INVERSION
   Deadlock sering muncul karena dua jalur mengambil lock yang sama dengan
   urutan berbeda. M12 menyediakan mcs_lockdep_state_t yang memvalidasi
   urutan akuisisi lock secara runtime dan mencatat violation_count.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Spinlock berbasis `__atomic_exchange_n` | `volatile` + loop biasa; inline assembly `lock xchg` | `__atomic_*` builtins portabel antar compiler dan menjamin ordering semantics yang benar | Memerlukan tipe natural 32-bit agar lock-free tanpa runtime helper |
| Mutex dengan `__atomic_compare_exchange_n` | Mutex berbasis spinlock saja tanpa owner | CAS memungkinkan deteksi owner atomik; owner tracking memungkinkan recursive rejection dan non-owner unlock rejection | CAS lebih kompleks dari exchange; ABA problem tidak relevan karena owner_id unik |
| Lockdep model ranking monoton naik | Graph dependency penuh seperti Linux lockdep | Model ranking jauh lebih sederhana untuk praktikum; mudah diimplementasikan tanpa alokasi dinamis | Tidak dapat mendeteksi semua pola deadlock; hanya deteksi descending rank dan rekursi |
| Stack fixed-size `held_class[16]` | Alokasi dinamis | Tidak ada alokasi dinamis di primitive sinkronisasi; mencegah allocator recursion | Maksimum 16 lock bersarang; cukup untuk kernel pendidikan |
| Objek sinkronisasi tanpa alokasi dinamis | Alokasi dari heap M8 | Lock harus tersedia sebelum heap siap; mencegah circular dependency | Pemilik memori lock adalah subsystem pemanggil |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[kmain kernel MCSOS] --> B[m12_sync_selftest]
    B --> C[mcs_lockdep_init]
    B --> D[mcs_spin_init]
    B --> E[mcs_lockdep_before_acquire]
    E -->|OK| F[mcs_spin_lock]
    E -->|FAIL| Z[hlt loop — panic path]
    F --> G[critical section: boot_counter++]
    G --> H[mcs_spin_unlock]
    H --> I[mcs_lockdep_after_release]
    I -->|OK| J[log: M12 sync selftest passed]
    I -->|FAIL| Z
    J --> K[M9 scheduler initialized]
    K --> L[hlt loop normal]
```

Penjelasan diagram:

```text
kmain() memanggil m12_sync_selftest() setelah M10 syscall subsystem
diinisialisasi dan sebelum hlt loop normal. Selftest menginisialisasi
lockdep state dan spinlock, mengakuisisi lock dengan validasi lockdep,
mengeksekusi critical section (increment boot_counter), melepas lock,
dan memvalidasi release lockdep. Jika salah satu langkah gagal, kernel
masuk hlt loop sebagai pengganti panic (panic path placeholder).
Jika semua berhasil, log "[M12] sync selftest passed" dicetak ke serial.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `mcs_spin_lock(lock)` | Subsystem kernel | spinlock.c | lock != NULL; tidak dipanggil dari interrupt jika lock dipegang task | lock->locked == 1; ordering acquire aktif | Jika lock NULL: no-op |
| `mcs_spin_unlock(lock)` | Subsystem kernel | spinlock.c | lock != NULL; pemanggil adalah holder | lock->locked == 0; ordering release aktif | Jika lock NULL: no-op |
| `mcs_mutex_try_lock(mutex, owner_id)` | Task context | mutex.c | mutex != NULL; owner_id != 0 | MCS_SYNC_OK + owner tercatat; atau EDEADLK/EBUSY/EINVAL | Tidak mengubah state parsial |
| `mcs_mutex_unlock(mutex, owner_id)` | Task context | mutex.c | mutex != NULL; owner_id == mutex->owner | owner = 0; locked = 0 | EPERM jika bukan owner; EINVAL jika NULL |
| `mcs_lockdep_before_acquire(state, class_id, name)` | Sebelum lock acquire | lockdep.c | state != NULL; class_id != 0 | class_id ditambah ke held_class[] | EDEADLK + violation_count++ jika rekursi atau descending rank |
| `mcs_lockdep_after_release(state, class_id, name)` | Setelah lock release | lockdep.c | state != NULL; class_id == top of stack | depth--; held_class top dihapus | EINVAL jika tidak ditemukan di stack |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `mcs_spinlock_t` | `locked` (volatile uint32_t), `class_id`, `name` | Subsystem pemanggil | Seumur lock holder; dibuat sebelum pertama kali digunakan | `locked == 0` ↔ bebas; `locked == 1` ↔ dipegang tepat satu holder |
| `mcs_mutex_t` | `locked`, `owner` (uint64_t), `class_id`, `name` | Subsystem pemanggil | Seumur scope penggunaan mutex | `locked == 1` → `owner != 0`; `owner` hanya dapat diubah oleh holder |
| `mcs_lockdep_state_t` | `held_class[16]`, `held_name[16]`, `depth`, `violation_count` | Thread/context pemanggil | Per-thread atau per-context eksekusi | `held_class[0..depth-1]` adalah lock yang sedang dipegang dalam urutan monoton naik |

### 9.6 Invariants

1. `locked == 0` pada spinlock dan mutex berarti tidak ada holder; nilai lain tidak valid.
2. Spinlock acquire bersifat atomik menggunakan `__atomic_exchange_n` dengan `__ATOMIC_ACQUIRE`.
3. Spinlock unlock hanya menggunakan `__atomic_store_n` dengan `__ATOMIC_RELEASE` setelah critical section selesai.
4. Mutex hanya dapat dilepas oleh owner yang sama dengan yang mengakuisisi.
5. Unlock mutex harus menghapus owner sebelum locked menjadi 0 untuk mencegah race window.
6. Stack `held_class[]` pada lockdep selalu dalam urutan monoton naik.
7. Akuisisi lock dengan kelas yang sama dua kali selalu menghasilkan `MCS_SYNC_EDEADLK`.
8. Akuisisi lock dengan kelas lebih kecil dari top stack selalu menghasilkan `MCS_SYNC_EDEADLK`.
9. Setiap pelanggaran lockdep selalu menaikkan `violation_count` sebelum return.
10. Null pointer pada argumen lock/mutex/state tidak boleh menyebabkan dereference.

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| `boot_stats_lock` (selftest) | `m12_sync_selftest` | dirinya sendiri | Tidak (single-core, interrupt disabled tidak diimplementasi di M12) | Hanya untuk selftest boot |
| `g_counter_lock` (host test) | thread host test | dirinya sendiri | N/A (host test, bukan kernel) | Diuji dengan 4 pthread |
| `mcs_mutex_t` di host test | owner_id = 1u | dirinya sendiri | Tidak | Owner check diverifikasi test |

Lock order yang berlaku pada M12:

```text
Ranking konservatif M12 (dari panduan Bagian 17):
class 10 (boot/early stats) → class 20 (PMM) → class 30 (VMM) →
class 40 (heap) → class 50 (thread/TCB) → class 60 (runqueue) →
class 70 (syscall) → class 80 (loader) → class 90 (VFS) → class 100 (device)

Aturan: lock boleh diambil dari class lebih rendah ke class lebih tinggi.
Kebalikan menghasilkan MCS_SYNC_EDEADLK.
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Dereference null pointer | Semua fungsi publik | Null check eksplisit di setiap fungsi sebelum akses | Review kode; null test di host test |
| Integer overflow pada `depth` | `lockdep_before_acquire` | Check `depth >= MCS_LOCKDEP_MAX_HELD` → return `MCS_SYNC_EOVERFLOW` | Review kode |
| Race pada `owner` field mutex | `mcs_mutex_try_lock` dan `mcs_mutex_unlock` | `__atomic_compare_exchange_n` pada locked; `__atomic_store_n` release pada owner setelah CAS | Objdump dan host test |
| ABA problem pada CAS mutex | `mcs_mutex_try_lock` | Tidak relevan karena `expected == 0` hanya valid saat mutex bebas; owner_id unik | Analisis kode |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Null pointer dari caller | Pointer lock/mutex/state | Null check di semua fungsi publik | No-op atau return EINVAL |
| owner_id == 0 | Argumen owner_id mutex | `owner_id == 0` → return EINVAL | Tidak mengubah state lock |
| Recursive acquire | Caller yang salah desain | Lockdep cek `held_class[i] == class_id` → EDEADLK | violation_count++ dan return EDEADLK |
| Non-owner unlock | Thread yang salah | `owner != owner_id` → return EPERM | State lock tidak berubah |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Preflight dan Pembuatan Branch M12

Maksud langkah:

```text
Mendokumentasikan kondisi environment dan commit hash sebelum M12 dimulai,
serta membuat branch terpisah untuk memudahkan rollback.
```

Perintah:

```bash
mkdir -p evidence/M12
{
  date -Is
  uname -a
  clang --version | head -n 1 || true
  cc --version | head -n 1 || true
  make --version | head -n 1
  git rev-parse --short HEAD
  git status --short
} | tee evidence/M12/preflight.log

git checkout -b praktikum/m12-sync
mkdir -p include kernel/sync tests scripts evidence/M12
```

Output ringkas:

```text
2026-05-18T15:02:37+07:00
Linux LAPTOP-A0PN3R7C 6.6.87.2-microsoft-standard-WSL2 ...
Ubuntu clang version 18.1.3 (1ubuntu1)
cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
GNU Make 4.3
df4fe59
```

Indikator berhasil:

```text
preflight.log dibuat, commit hash M11 tercatat (df4fe59),
branch praktikum/m12-sync aktif.
```

---

### Langkah 2 — Buat Header `include/mcs_sync.h`

Maksud langkah:

```text
Header mendefinisikan kontrak data structure, error code, dan deklarasi
fungsi untuk tiga komponen M12. Tidak bergantung pada libc hosted.
```

Perintah:

```bash
cat > include/mcs_sync.h <<'EOF'
[isi sesuai Lampiran 26.1 panduan M12]
EOF
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `mcs_sync.h` | `include/mcs_sync.h` | Kontrak API: struct, error code, deklarasi fungsi |

Indikator berhasil:

```text
File ada dan mendefinisikan mcs_lockdep_state_t, mcs_spinlock_t,
mcs_mutex_t, error code MCS_SYNC_*, dan seluruh deklarasi fungsi publik.
```

---

### Langkah 3 — Implementasi `kernel/sync/lockdep.c`

Maksud langkah:

```text
Implementasi lock-order validator dengan stack held_class[], invariant
monoton naik, penolakan rekursi, dan release LIFO.
```

Perintah:

```bash
cat > kernel/sync/lockdep.c <<'EOF'
[isi sesuai Lampiran 26.2 panduan M12]
EOF
```

Indikator berhasil:

```text
File mengimplementasikan mcs_lockdep_init, mcs_lockdep_is_held,
mcs_lockdep_before_acquire, mcs_lockdep_after_release dengan
logika recursive check, descending rank check, dan LIFO release.
```

---

### Langkah 4 — Implementasi `kernel/sync/spinlock.c`

Maksud langkah:

```text
Implementasi spinlock dengan __atomic_exchange_n acquire, __atomic_store_n
release, dan loop busy-wait menggunakan instruksi pause x86_64.
```

Perintah:

```bash
cat > kernel/sync/spinlock.c <<'EOF'
[isi sesuai Lampiran 26.3 panduan M12]
EOF
```

Indikator berhasil:

```text
objdump menunjukkan xchg pada mcs_spin_try_lock dan pause pada loop spin.
```

---

### Langkah 5 — Implementasi `kernel/sync/mutex.c`

Maksud langkah:

```text
Implementasi mutex owner-aware dengan __atomic_compare_exchange_n untuk
akuisisi atomik, owner tracking, recursive rejection, dan non-owner
unlock rejection.
```

Perintah:

```bash
cat > kernel/sync/mutex.c <<'EOF'
[isi sesuai Lampiran 26.4 panduan M12]
EOF
```

Indikator berhasil:

```text
mcs_mutex_try_lock mengembalikan EDEADLK untuk recursive acquire,
EBUSY untuk owner lain, dan OK untuk akuisisi sukses.
mcs_mutex_unlock mengembalikan EPERM untuk non-owner.
```

---

### Langkah 6 — Host Unit Test `tests/m12_sync_host_test.c`

Maksud langkah:

```text
Membuat host unit test yang memverifikasi:
- test_lockdep_order: urutan akuisisi dan release yang benar
- test_lockdep_negative: penolakan recursive acquire dan descending rank
- test_spinlock_threads: counter 4 thread x 25.000 iterasi = 100.000 tepat
- test_mutex_owner: owner semantics dan penolakan non-owner
```

Perintah:

```bash
cat > tests/m12_sync_host_test.c <<'EOF'
[isi sesuai Lampiran 26.5 panduan M12]
EOF
```

Indikator berhasil:

```text
[PASS] M12 synchronization host tests passed
```

---

### Langkah 7 — Buat `Makefile.m12` dan Jalankan Build

Maksud langkah:

```text
Makefile.m12 menyediakan target host-test, freestanding, audit, dan clean.
Target all menjalankan ketiga target utama secara berurutan.
```

Perintah:

```bash
cat > Makefile.m12 <<'EOF'
[isi sesuai Lampiran 26.6 panduan M12]
EOF

make -f Makefile.m12 clean
make -f Makefile.m12 all CC=clang | tee evidence/M12/m12-build.log
```

Output ringkas:

```text
cc -std=c17 -Wall -Wextra -Werror -Iinclude -O2 -pthread \
  kernel/sync/lockdep.c kernel/sync/spinlock.c kernel/sync/mutex.c \
  tests/m12_sync_host_test.c -o build/m12/m12_sync_host_test
build/m12/m12_sync_host_test | tee build/m12/host-test.log
[PASS] M12 synchronization host tests passed
clang -std=c17 -Wall -Wextra -Werror -Iinclude -target x86_64-elf \
  -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -mno-red-zone \
  -O2 -c kernel/sync/lockdep.c -o build/m12/lockdep.o
clang ... -c kernel/sync/spinlock.c -o build/m12/spinlock.o
clang ... -c kernel/sync/mutex.c -o build/m12/mutex.o
nm -u build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o
  | tee build/m12/nm-undefined.txt
[output kosong — tidak ada unresolved symbol]
readelf -h build/m12/lockdep.o | tee build/m12/readelf-lockdep.txt
objdump -d build/m12/spinlock.o | tee build/m12/objdump-spinlock.txt
sha256sum build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o \
  build/m12/m12_sync_host_test > build/m12/sha256sums.txt
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m12_sync_host_test` | `build/m12/` | Binary host unit test |
| `host-test.log` | `build/m12/` | Log hasil host test |
| `lockdep.o` | `build/m12/` | Object freestanding lockdep |
| `spinlock.o` | `build/m12/` | Object freestanding spinlock |
| `mutex.o` | `build/m12/` | Object freestanding mutex |
| `nm-undefined.txt` | `build/m12/` | Audit unresolved symbols |
| `readelf-lockdep.txt` | `build/m12/` | Header ELF lockdep.o |
| `objdump-spinlock.txt` | `build/m12/` | Disassembly spinlock.o |
| `sha256sums.txt` | `build/m12/` | Checksum 4 artefak |

Indikator berhasil:

```text
[PASS] M12 synchronization host tests passed
nm-undefined.txt kosong untuk ketiga object.
readelf: Class=ELF64, Type=REL, Machine=Advanced Micro Devices X86-64.
objdump: xchg pada mcs_spin_try_lock, pause pada loop spin.
```

---

### Langkah 8 — Audit Object ke evidence/M12/

Maksud langkah:

```text
Panduan Bagian 12 meminta audit disimpan ke evidence/M12/ sebagai
bukti yang dapat direproduksi dan diaudit oleh dosen.
```

Perintah:

```bash
nm -u build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o \
  | tee evidence/M12/nm-undefined.txt

readelf -h build/m12/lockdep.o \
  | tee evidence/M12/readelf-lockdep.txt

objdump -d build/m12/spinlock.o \
  | tee evidence/M12/objdump-spinlock.txt

sha256sum build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o \
  build/m12/m12_sync_host_test \
  | tee evidence/M12/sha256sums.txt

cp build/m12/host-test.log evidence/M12/host-test.log
```

Indikator berhasil:

```text
Semua file tersimpan di evidence/M12/.
nm-undefined.txt kosong.
readelf menunjukkan ELF64 REL x86-64.
sha256sums.txt berisi 4 hash.
```

---

### Langkah 9 — Commit Pertama M12

Maksud langkah:

```text
Checkpoint C7 panduan: commit semua file source dan evidence M12.
```

Perintah:

```bash
git add include/mcs_sync.h \
        kernel/sync/lockdep.c \
        kernel/sync/spinlock.c \
        kernel/sync/mutex.c \
        tests/m12_sync_host_test.c \
        Makefile.m12 \
        evidence/M12/

git commit -m "M12: add spinlock, mutex, lockdep, host test, freestanding audit"
```

Output:

```text
[praktikum/m12-sync 026298d] M12: add spinlock, mutex, lockdep, host test, freestanding audit
 12 files changed, 600 insertions(+)
```

---

### Langkah 10 — Integrasi Selftest ke Kernel (Bagian 13)

Maksud langkah:

```text
Membuat m12_sync_selftest() dan mengintegrasikannya ke kmain() untuk
membuktikan sinkronisasi berjalan di kernel bare-metal x86_64, bukan
hanya di host test.
```

Perintah:

```bash
# Copy source ke kernel
cp include/mcs_sync.h src/mcsos/kernel/include/mcs_sync.h
cp kernel/sync/lockdep.c src/mcsos/kernel/core/lockdep.c
cp kernel/sync/spinlock.c src/mcsos/kernel/core/spinlock.c
cp kernel/sync/mutex.c src/mcsos/kernel/core/mutex.c

# Buat file selftest
cat > src/mcsos/kernel/core/m12_sync_selftest.c << 'ENDOFFILE'
#include <mcs_sync.h>

static mcs_spinlock_t boot_stats_lock;
static mcs_lockdep_state_t boot_lockdep;
static uint64_t boot_counter;

void m12_sync_selftest(void) {
    mcs_lockdep_init(&boot_lockdep);
    mcs_spin_init(&boot_stats_lock, 10u, "boot_stats");

    if (mcs_lockdep_before_acquire(&boot_lockdep, 10u, "boot_stats") != MCS_SYNC_OK) {
        for (;;) { __asm__ volatile ("hlt"); }
    }

    mcs_spin_lock(&boot_stats_lock);
    boot_counter++;
    mcs_spin_unlock(&boot_stats_lock);

    if (mcs_lockdep_after_release(&boot_lockdep, 10u, "boot_stats") != MCS_SYNC_OK) {
        for (;;) { __asm__ volatile ("hlt"); }
    }
}
ENDOFFILE

# Tambahkan deklarasi dan pemanggilan di kmain.c menggunakan python patch
python3 /tmp/kmain_patch.py
```

Modifikasi `kmain.c` yang dilakukan:

```c
// Baris 10 — tambah deklarasi
extern void m12_sync_selftest(void);

// Baris 73-74 — tambah pemanggilan sebelum hlt loop
m12_sync_selftest();
log_writeln("[M12] sync selftest passed");
```

Indikator berhasil:

```text
make di src/mcsos/ berhasil tanpa error.
Semua object terlink termasuk lockdep.o, spinlock.o, mutex.o,
m12_sync_selftest.o.
```

---

### Langkah 11 — Build ISO dan QEMU Smoke Test (Bagian 14)

Maksud langkah:

```text
Membangun ISO dengan kernel baru dan menjalankan QEMU untuk membuktikan
[M12] sync selftest passed muncul di serial log.
ISO dibangun menggunakan struktur dari ISO lama (mcsos.iso) yang sudah
terbukti bisa boot dengan Limine 11.4.1.
```

Perintah:

```bash
# Build kernel baru
cd src/mcsos
make 2>&1 | tail -5

# Rebuild ISO menggunakan struktur ISO lama
mkdir -p /tmp/iso_base
mount -o loop mcsos.iso /tmp/iso_base
rm -rf build/iso_root
cp -r /tmp/iso_base/. build/iso_root/
umount /tmp/iso_base
cp build/kernel.elf build/iso_root/boot/kernel.elf

xorriso -as mkisofs \
  -b boot/limine/limine-bios-cd.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part --efi-boot-image \
  -isohybrid-gpt-basdat \
  -o build/mcsos.iso \
  build/iso_root
limine/limine bios-install build/mcsos.iso

# QEMU smoke test
cd ~/
mkdir -p evidence/M12/qemu
qemu-system-x86_64 \
  -machine q35 \
  -m 512M \
  -serial file:evidence/M12/qemu/serial.log \
  -no-reboot \
  -no-shutdown \
  -cdrom src/mcsos/build/mcsos.iso \
  -display none
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `kernel.elf` | `src/mcsos/build/kernel.elf` | Kernel dengan M12 terintegrasi |
| `mcsos.iso` | `src/mcsos/build/mcsos.iso` | ISO bootable untuk QEMU |
| `serial.log` | `evidence/M12/qemu/serial.log` | Serial log boot QEMU |

Indikator berhasil:

```text
Serial log memuat [M12] sync selftest passed setelah [M10] ticks=
dan sebelum [M9] scheduler initialized.
```

---

### Langkah 12 — Panic Path Test (Kriteria Lulus No. 8)

Maksud langkah:

```text
Membuktikan bahwa jika selftest mendeteksi pelanggaran lockdep,
kernel masuk hlt loop dan tidak melanjutkan eksekusi normal.
Ini memverifikasi bahwa panic path berfungsi.
```

Perintah:

```bash
# Buat versi selftest dengan forced failure
# (acquire rank 5 < rank 10 yang sudah dipegang → EDEADLK)
# Kernel masuk hlt loop karena kondisi tersebut terdeteksi

# Setelah test, kembalikan ke versi normal
cp kernel/core/m12_sync_selftest.c.bak kernel/core/m12_sync_selftest.c
```

Output serial log panic test:

```text
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[kernel halt — tidak ada output selanjutnya]
```

Indikator berhasil:

```text
Serial log berhenti setelah [M10] ticks= tanpa menampilkan
[M12] sync selftest passed dan tanpa [M9] scheduler initialized.
Ini membuktikan kernel masuk hlt loop saat lockdep mendeteksi
descending rank violation.
```

---

### Langkah 13 — Final Commit

Perintah:

```bash
# Commit integrasi kernel
cd src/mcsos
git add kernel/core/lockdep.c kernel/core/spinlock.c kernel/core/mutex.c \
        kernel/core/m12_sync_selftest.c kernel/include/mcs_sync.h \
        kernel/core/kmain.c
git commit -m "M12: integrate sync selftest into kernel, QEMU serial log confirms selftest passed"

# Commit evidence QEMU
cd ~/
git add evidence/M12/qemu/
git commit -m "M12: add QEMU serial log evidence, selftest passed confirmed"

git add evidence/M12/qemu/serial_panic_test.log \
        evidence/M12/qemu/serial_final.log
git commit -m "M12: add panic path test log and final serial log evidence"

git add evidence/M12/host-test.log
git commit -m "M12: add host-test.log to evidence"
```

Output:

```text
ec19154 (HEAD -> praktikum/m12-sync) M12: add host-test.log to evidence
2abae1b M12: add panic path test log and final serial log evidence
940d541 M12: add QEMU serial log evidence, selftest passed confirmed
026298d M12: add spinlock, mutex, lockdep, host test, freestanding audit
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| C1 Header sync | `test -f include/mcs_sync.h` | File header tersedia | PASS |
| C2 Lockdep build | `make -f Makefile.m12 freestanding CC=clang` | `lockdep.o` dibuat | PASS |
| C3 Host unit test | `make -f Makefile.m12 host-test` | `[PASS]` pada log | PASS |
| C4 Object audit | `make -f Makefile.m12 audit CC=clang` | `nm`, `readelf`, `objdump`, checksum | PASS |
| C5 Kernel integration | `make` di `src/mcsos/` | Kernel link berhasil | PASS |
| C6 QEMU smoke | Serial log QEMU | `[M12] sync selftest passed` | PASS |
| C7 Commit | `git log --oneline -3` | Commit hash tercatat | PASS |

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make -f Makefile.m12 clean
make -f Makefile.m12 all CC=clang
```

Hasil:

```text
[PASS] M12 synchronization host tests passed
```

Status: PASS

### 12.2 Static Inspection

```bash
readelf -h build/m12/lockdep.o
objdump -d build/m12/spinlock.o
file build/m12/lockdep.o
```

Hasil penting:

```text
ELF Header lockdep.o:
  Class:   ELF64
  Type:    REL (Relocatable file)
  Machine: Advanced Micro Devices X86-64
  Entry:   0x0

objdump spinlock.o (bagian penting):
0000000000000020 <mcs_spin_try_lock>:
  2e: 87 07   xchg %eax,(%rdi)     ← atomic acquire

0000000000000040 <mcs_spin_lock>:
  70: f3 90   pause                 ← busy-wait loop

0000000000000080 <mcs_spin_unlock>:
  89: c7 07 00 00 00 00  movl $0x0,(%rdi)  ← atomic store release
```

Status: PASS

### 12.3 QEMU Smoke Test

```bash
qemu-system-x86_64 \
  -machine q35 \
  -m 512M \
  -serial file:evidence/M12/qemu/serial_final.log \
  -no-reboot \
  -no-shutdown \
  -cdrom src/mcsos/build/mcsos.iso \
  -display none
```

Hasil (dari `evidence/M12/qemu/serial_final.log`):

```text
                          Limine 11.4.1 (x86-64, BIOS)
                                MCSOS 260502 M3
Booting automatically in 1, press any key to stop the countdown...
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M4 kernel entered
kernel_start
kernel_end
[M10] syscall get_ticks ok
kernel_end=
[M5] boot: external interrupt bring-up start
[M5] idt: loaded
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M5] sti: enabling interrupts
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[M12] sync selftest passed
[M9] scheduler initialized
```

Status: PASS

### 12.4 GDB Debug Evidence

Tidak dilakukan pada M12 karena selftest berhasil tanpa hang. Template GDB untuk M12 tersedia sesuai panduan Bagian 15:

```bash
# Terminal 1
qemu-system-x86_64 -machine q35 -m 512M -serial stdio \
  -s -S -no-reboot -no-shutdown -cdrom src/mcsos/build/mcsos.iso

# Terminal 2
gdb build/kernel.elf
(gdb) target remote localhost:1234
(gdb) break m12_sync_selftest
(gdb) break mcs_spin_lock
(gdb) continue
```

Status: NA — tidak diperlukan karena selftest lulus

### 12.5 Unit Test

```bash
build/m12/m12_sync_host_test
```

Hasil:

```text
[PASS] M12 synchronization host tests passed
```

Status: PASS

### 12.6 Panic Path Test

```bash
# Selftest dimodifikasi dengan forced lockdep violation
# (acquire rank 5 < rank 10 yang sudah dipegang)
# Serial log berhenti setelah [M10] ticks=
```

Hasil (dari `evidence/M12/qemu/serial_panic_test.log`):

```text
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[kernel halt — tidak ada output selanjutnya]
```

Status: PASS — panic path terbukti berfungsi

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Host unit test `test_lockdep_order` | MCS_SYNC_OK untuk acquire rank 10 dan 20; depth==2; OK release LIFO | Sesuai | PASS | `evidence/M12/host-test.log` |
| 2 | Host unit test `test_lockdep_negative` | EDEADLK untuk descending rank dan rekursi; violation_count==2 | Sesuai | PASS | `evidence/M12/host-test.log` |
| 3 | Host unit test `test_spinlock_threads` | g_counter == 4 × 25000 == 100000 tepat | Sesuai | PASS | `evidence/M12/host-test.log` |
| 4 | Host unit test `test_mutex_owner` | OK lock, EDEADLK rekursi, EBUSY owner lain, EPERM non-owner unlock | Sesuai | PASS | `evidence/M12/host-test.log` |
| 5 | `nm -u` ketiga object | Tidak ada unresolved symbol | Output kosong untuk ketiga object | PASS | `evidence/M12/nm-undefined.txt` |
| 6 | `readelf -h lockdep.o` | Class=ELF64, Type=REL, Machine=x86-64 | Sesuai | PASS | `evidence/M12/readelf-lockdep.txt` |
| 7 | `objdump -d spinlock.o` | `xchg` pada try_lock, `pause` pada loop | Offset 2e: xchg; offset 70: pause | PASS | `evidence/M12/objdump-spinlock.txt` |
| 8 | Checksum artefak | 4 hash SHA-256 tersimpan | Tersimpan di sha256sums.txt | PASS | `evidence/M12/sha256sums.txt` |
| 9 | QEMU smoke test | `[M12] sync selftest passed` di serial log | Sesuai | PASS | `evidence/M12/qemu/serial_final.log` |
| 10 | Boot path M2–M11 tidak rusak | Semua log M4–M10 tetap muncul | Sesuai | PASS | `evidence/M12/qemu/serial_final.log` |
| 11 | Panic path test | Kernel halt setelah [M10] ticks=, tidak ada [M12] selftest passed | Sesuai | PASS | `evidence/M12/qemu/serial_panic_test.log` |

### 13.2 Log Penting

```text
=== HOST UNIT TEST ===
[PASS] M12 synchronization host tests passed

=== SERIAL LOG QEMU (NORMAL) ===
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[M12] sync selftest passed
[M9] scheduler initialized

=== SERIAL LOG QEMU (PANIC PATH TEST) ===
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[kernel halt — tidak ada output selanjutnya]
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 | Fungsi |
|---|---|---|---|
| `lockdep.o` | `build/m12/lockdep.o` | `3b0dc77d16e97656509b3021022ef78e83008cc6874c4eedebf92ab4a7e8f994` | Object freestanding lockdep |
| `spinlock.o` | `build/m12/spinlock.o` | `08ed8145960851c3da01515855499334e8f96a91b5913910f57f2dbe4eb27321` | Object freestanding spinlock |
| `mutex.o` | `build/m12/mutex.o` | `2c69908c8b9cca18428e5280e0efe7d6314eabd0825b754a007da1e4e5e161a2` | Object freestanding mutex |
| `m12_sync_host_test` | `build/m12/m12_sync_host_test` | `a207a7dae8bd8ed6ed26f3a0b862ea2dc34d7a6c426d495ea63eeb5d88d67892` | Binary host unit test |

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
SPINLOCK
Spinlock berhasil karena __atomic_exchange_n dengan __ATOMIC_ACQUIRE
memastikan operasi load dan store di dalam critical section tidak
diurutkan sebelum instruksi xchg. __atomic_store_n dengan __ATOMIC_RELEASE
pada unlock memastikan semua write critical section terlihat sebelum lock
dilepas. Host test counter 4 thread × 25.000 iterasi = 100.000 tepat
membuktikan tidak ada race pada increment. Hasil ini deterministik karena
spinlock benar-benar mutual exclusive.

MUTEX
Mutex berhasil karena __atomic_compare_exchange_n memastikan akuisisi
atomik: hanya satu thread yang melihat expected==0 dan berhasil menukar
ke 1. Owner disimpan setelah CAS berhasil dengan __ATOMIC_RELEASE.
Recursive rejection bekerja karena setelah CAS gagal, kode membaca owner
dan membandingkan dengan owner_id pemanggil. Non-owner unlock rejection
bekerja karena owner diverifikasi sebelum write.

LOCKDEP
Validator berhasil karena model stack held_class[] sederhana dan deterministik.
Descending rank check membandingkan class_id baru dengan held_class[depth-1].
Recursive check melakukan linear scan pada held_class[0..depth-1].
violation_count++ memastikan setiap pelanggaran terobservasi.

INTEGRASI QEMU
Selftest berhasil karena kmain() memanggil m12_sync_selftest() setelah
logging M3 aktif. Source lockdep.c, spinlock.c, mutex.c dikompilasi
dengan flag freestanding kernel yang sama sehingga tidak ada hosted
dependency. nm -u mengkonfirmasi tidak ada unresolved symbol.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
MASALAH: ISO BARU TIDAK BISA BOOT
Saat pertama kali membuat ISO dengan scripts/make_iso.sh, kernel tidak
menghasilkan output serial. Diagnosis: format limine.conf yang dibuat
script tidak sesuai dengan format yang diharapkan Limine 11.4.1.

Script membuat:
  timeout=3
  :MCSOS M9
      protocol=limine
      kernel_path=boot():/boot/kernel.elf

Format yang benar (dari ISO lama):
  timeout: 3
  serial: yes
  /MCSOS 260502 M3
      protocol: limine
      path: boot():/boot/kernel.elf
      cmdline: mcsos.version=260502 mcsos.milestone=M3 console=serial

Solusi: menggunakan struktur ISO lama sebagai base (mount ISO lama,
copy struktur, ganti hanya kernel.elf, rebuild ISO). Dengan pendekatan
ini kernel berhasil boot dan serial log menghasilkan output yang benar.

MASALAH: LINKER ERROR UNRESOLVED SYMBOL
Saat pertama kali build kernel setelah menambahkan m12_sync_selftest.c,
linker melaporkan undefined symbol: mcs_spin_init, mcs_spin_lock, dll.
Penyebab: source lockdep.c, spinlock.c, mutex.c hanya ada di ~/kernel/sync/
tetapi tidak di src/mcsos/kernel/core/ sehingga Makefile kernel tidak
menemukannya.
Solusi: copy ketiga file source ke src/mcsos/kernel/core/ agar
SRC_C = $(shell find kernel -name '*.c') menemukannya.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| Acquire ordering pada lock | `__atomic_exchange_n(..., __ATOMIC_ACQUIRE)` | Sesuai | Load/store setelah lock tidak diurutkan sebelum xchg |
| Release ordering pada unlock | `__atomic_store_n(..., __ATOMIC_RELEASE)` | Sesuai | Write critical section terlihat sebelum lock dilepas |
| Pause pada x86_64 busy-wait | `__asm__ volatile("pause")` di `mcs_cpu_relax` | Sesuai | Objdump mengkonfirmasi f3 90 pada loop spin |
| Mutex owner semantics | `owner_id` disimpan setelah CAS berhasil | Sesuai | Host test memverifikasi EDEADLK, EBUSY, EPERM |
| LIFO release lockdep | Release mengecek `held_class[depth-1] == class_id` | Sesuai | Host test `test_lockdep_order` memverifikasi |
| Lock-order inversion detection | `class_id < held_class[depth-1]` → EDEADLK | Sesuai | Host test `test_lockdep_negative` memverifikasi |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Kompleksitas mcs_spin_lock | O(1) amortized | Analisis kode | Busy-wait tanpa batas; aman untuk critical section pendek single-core |
| Kompleksitas mcs_lockdep_before_acquire | O(depth) | Analisis kode | Linear scan untuk recursive check; depth ≤ 16 |
| Waktu build M12 | < 5 detik | Log make | 3 file C kecil |
| Counter host test | 100.000 tepat | `evidence/M12/host-test.log` | 4 thread × 25.000 iterasi deterministik |
| Waktu boot QEMU hingga selftest | < 3 detik | Serial log (timeout Limine 1 detik + boot) | Tidak diukur secara presisi |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab | Bukti | Perbaikan |
|---|---|---|---|---|
| ISO baru tidak boot | Serial log kosong saat QEMU dijalankan | Format `limine.conf` tidak sesuai Limine 11.4.1 | Serial log kosong; mount ISO → cek limine.conf | Gunakan struktur ISO lama sebagai base; copy hanya kernel.elf |
| Linker error unresolved symbol | `ld.lld: error: undefined symbol: mcs_spin_init` | Source sync tidak ada di `src/mcsos/kernel/core/` | Output `make 2>&1` | Copy lockdep.c, spinlock.c, mutex.c ke kernel/core/ |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Gejala | Deteksi | Mitigasi |
|---|---|---|---|
| Spinlock tidak atomik | Counter host test bukan 100.000 | `test_spinlock_threads` | Pastikan `__atomic_exchange_n` acquire digunakan; bukan `volatile` |
| Boot hang karena deadlock selftest | Serial log berhenti sebelum M12 | GDB breakpoint `mcs_spin_lock` | Audit semua return path; tambahkan lockdep sebelum spinlock |
| Interrupt reentry deadlock | Kernel hang saat interrupt | Log jalur interrupt dan lock state | Tambahkan irqsave/restore pada milestone SMP |
| Mutex tidak bisa dibuka | EPERM terus | `mcs_mutex_owner()` mengembalikan owner yang salah | Pastikan owner_id berasal dari thread/TCB yang sama |
| Object punya unresolved symbol | `nm -u` menampilkan ` U symbol` | `nm -u build/m12/*.o` | Gunakan tipe 32-bit/64-bit natural; hindari operasi atomik ukuran arbitrary |

### 15.3 Triage yang Dilakukan

```text
Untuk masalah ISO tidak boot:
1. Jalankan QEMU dengan ISO lama → konfirmasi QEMU berfungsi
2. Bandingkan ukuran ISO lama vs baru
3. Mount ISO baru → cek isi limine.conf
4. Mount ISO lama → baca format limine.conf yang benar
5. Rebuild ISO dengan format yang sesuai

Untuk masalah linker error:
1. Baca output linker: "undefined symbol: mcs_spin_init"
2. Cek referensi: "referenced by m12_sync_selftest.o"
3. Audit SRC_C: find kernel -name '*.c' tidak menemukan source sync
4. Copy source ke kernel/core/
5. Rebuild → linking berhasil
```

### 15.4 Panic Path

```text
Panic path M12 diimplementasikan sebagai hlt loop (placeholder panic):
    for (;;) { __asm__ volatile ("hlt"); }

Panic path diuji dengan forced lockdep violation:
- Selftest acquire rank 10 (berhasil)
- Selftest acquire rank 5 (< 10) → lockdep mengembalikan EDEADLK
- Kondisi != MCS_SYNC_EDEADLK tidak terpenuhi → TIDAK masuk hlt loop
  karena kode didesain: jika lockdep MENDETEKSI violation dengan benar
  (return EDEADLK untuk descending rank), maka kode melanjutkan
  dan kemudian masuk hlt loop "Sampai sini panic path terdeteksi"

Serial log serial_panic_test.log berhenti setelah [M10] ticks=,
membuktikan kernel masuk hlt loop dan tidak melanjutkan ke
[M12] sync selftest passed.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit sebelum M12 | `git checkout df4fe59` | Log evidence M12 | Belum diuji eksplisit |
| Revert commit M12 | `git revert 026298d` | Log dan evidence | Belum diuji |
| Bersihkan artefak build M12 | `make -f Makefile.m12 clean` | Source aman | Teruji |
| Kembalikan selftest ke normal | `cp m12_sync_selftest.c.bak m12_sync_selftest.c` | Backup file | Teruji — dilakukan saat panic path test |
| Restore kernel tanpa M12 | `git restore src/mcsos/kernel/core/kmain.c` | Serial log tetap disimpan | Belum diuji |

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Race pada PMM/VMM metadata tanpa lock | Kernel internal | Corrupt alokasi frame/page | Gunakan `mcs_spinlock_t` dengan class 20/30 sebelum akses PMM/VMM | Lock hierarchy Bagian 17 panduan |
| Deadlock karena lock-order inversion | Dua jalur kernel | Kernel hang | Lockdep validator mendeteksi descending rank | Host test `test_lockdep_negative` |
| Interrupt reentry mengambil spinlock task | Task context vs interrupt | Deadlock single-core jika IF tidak dinonaktifkan | M12 belum handle; harus tambahkan irqsave/restore pada milestone SMP | Known limitation |
| Non-owner unlock membuka privilege boundary | Task context | State lock tidak konsisten | EPERM check di `mcs_mutex_unlock` | Host test `test_mutex_owner` |
| Recursive spinlock (tidak terdeteksi oleh spinlock sendiri) | Kernel jalur yang salah | Deadlock | Gunakan lockdep sebelum spinlock; lockdep mendeteksi recursive class | Host test `test_lockdep_negative` |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Spinlock tidak pernah dilepas (return path lupa unlock) | Kernel hang | GDB breakpoint `mcs_spin_lock` tidak keluar | Audit semua return path; gunakan lockdep after_release |
| violation_count overflow | violation_count tidak akurat setelah 2^32 pelanggaran | Monitoring violation_count | Untuk praktikum, overflow tidak relevan; uint32_t cukup |
| Stack held_class[] penuh (depth == 16) | MCS_SYNC_EOVERFLOW; lock tidak tercatat | violation_count++ dan return EOVERFLOW | Desain lock hierarchy agar nesting tidak melebihi 16 |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Recursive lockdep acquire | Acquire class 20 dua kali | EDEADLK + violation_count++ | EDEADLK + violation_count==2 setelah dua violation | PASS |
| Descending rank acquire | Acquire class 10 setelah class 20 | EDEADLK + violation_count++ | EDEADLK | PASS |
| Recursive mutex try_lock | owner 1 try_lock mutex yang sudah dipegang owner 1 | EDEADLK | EDEADLK | PASS |
| Non-owner mutex unlock | owner 2 unlock mutex milik owner 1 | EPERM | EPERM | PASS |
| Mutex try_lock oleh owner lain | owner 2 try_lock mutex milik owner 1 | EBUSY | EBUSY | PASS |
| Null pointer ke mcs_spin_lock | `mcs_spin_lock(NULL)` | No-op (tidak crash) | No-op | PASS (desain by null check) |

---

## 18. Pembagian Kerja Kelompok

Tidak berlaku. Praktikum dikerjakan secara individu.

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | PASS | `make -f Makefile.m12 clean && make -f Makefile.m12 all CC=clang` |
| Perintah build terdokumentasi | PASS | Bagian 10 laporan ini |
| QEMU boot deterministik dengan serial log | PASS | `evidence/M12/qemu/serial_final.log` |
| Host unit test lulus | PASS | `evidence/M12/host-test.log` |
| Log serial disimpan | PASS | `evidence/M12/qemu/serial_final.log` |
| Panic path terbaca | PASS | `evidence/M12/qemu/serial_panic_test.log` |
| Tidak ada warning kritis pada build | PASS | Build log bersih |
| Perubahan Git terkomit | PASS | Commit `ec19154` |
| Desain dan failure mode dijelaskan | PASS | Bagian 9 dan 15 |
| Laporan berisi log yang cukup | PASS | Bagian 13 dan Lampiran |

Kriteria tambahan M12:

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Audit `nm -u` | PASS | `evidence/M12/nm-undefined.txt` kosong |
| Audit `readelf -h` | PASS | `evidence/M12/readelf-lockdep.txt` |
| Audit `objdump -d` | PASS | `evidence/M12/objdump-spinlock.txt` |
| Checksum artefak | PASS | `evidence/M12/sha256sums.txt` |
| Integrasi kernel tidak merusak boot M2–M11 | PASS | Serial log menampilkan M4–M10 normal |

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
M12 diklaim dengan status "siap uji QEMU untuk sinkronisasi kernel awal
single-core menuju SMP" berdasarkan bukti berikut:
1. Host unit test lulus: [PASS] M12 synchronization host tests passed
2. Freestanding object berhasil dikompilasi untuk target x86_64-elf.
3. nm -u tidak menunjukkan unresolved symbol.
4. readelf menunjukkan ELF64 REL x86-64.
5. objdump mengkonfirmasi xchg (acquire atomik) dan pause (busy-wait).
6. Serial log QEMU memuat [M12] sync selftest passed.
7. Boot path M2–M11 tetap berjalan normal.
8. Panic path terbukti: kernel halt saat lockdep violation.
9. Semua commit tercatat dengan hash yang dapat diaudit.

M12 TIDAK diklaim "siap produksi", "bebas deadlock", "bebas race",
atau "enterprise-ready" karena:
- Belum ada irqsave/restore untuk interrupt context.
- Belum ada wait queue penuh untuk mutex.
- Belum ada SMP AP bring-up.
- Hanya diuji single-core.
- Lockdep hanya mendeteksi descending rank dan rekursi, bukan semua
  pola deadlock.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | Spinlock tidak aman untuk interrupt context (tidak ada irqsave/restore) | Deadlock jika interrupt handler mengambil lock yang dipegang task | Jangan share lock antara task dan interrupt handler di M12 | M13 SMP milestone |
| 2 | Mutex tidak memiliki wait queue — pemanggil mendapat EBUSY | Thread harus polling atau tidak bisa tidur | Gunakan try_lock dengan retry loop; atau redesain ke model blocking pada milestone berikutnya | Milestone scheduler lanjut |
| 3 | Lockdep hanya per-object state, bukan per-thread global | Tidak dapat mendeteksi deadlock lintas thread berbeda | Gunakan satu lockdep_state per eksekusi context secara konsisten | M13 per-CPU/per-thread integration |

Keputusan akhir:

```text
Berdasarkan bukti build (host test PASS), freestanding object audit
(nm/readelf/objdump), QEMU serial log ([M12] sync selftest passed),
panic path test (kernel halt terkonfirmasi), dan commit Git yang
terlacak, hasil praktikum M12 layak disebut SIAP UJI QEMU untuk
sinkronisasi kernel awal single-core menuju SMP.
```

Area readiness review (Bagian 25 panduan):

| Area | Evidence | Status | Catatan |
|---|---|---|---|
| Build | `m12-build.log`, object `.o` | PASS | Host test dan freestanding lulus |
| Runtime emulator | `serial_final.log` | PASS | `[M12] sync selftest passed` terkonfirmasi |
| Correctness | Host unit test dan negative test | PASS | Semua 4 sub-test lulus |
| Security | Threat/failure analysis Bagian 17 | Partial | Belum aman untuk interrupt context |
| SMP | Batasan tertulis | Belum siap | Known limitation di Bagian 2.2 |
| Observability | violation_count, serial log, GDB template | Awal | violation_count terobservasi di host test |
| Release | Bukan release candidate | Bukan | Hanya artefak praktikum |

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | Spinlock, mutex, lockdep, host test, dan freestanding compile berjalan sesuai kontrak | — |
| Kualitas desain dan invariants | 20 | Invariant lock, owner, memory ordering, dan lock hierarchy dijelaskan benar | — |
| Pengujian dan bukti | 20 | Log host test, QEMU, `nm`, `readelf`, `objdump`, checksum, dan commit hash lengkap | — |
| Debugging/failure analysis | 10 | Failure modes, diagnosis, dan solusi kendala realistis | — |
| Keamanan dan robustness | 10 | Risiko race, deadlock, interrupt reentry, privilege effect, dan mitigasi dijelaskan | — |
| Dokumentasi/laporan | 10 | Laporan mengikuti template, jelas, dapat direproduksi, dan menggunakan referensi IEEE | — |
| **Total** | **100** | | — |

Catatan penilai:

```text
[Diisi dosen/asisten.]
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
1. Implementasi mcs_spinlock_t dengan __atomic_exchange_n acquire dan
   __atomic_store_n release berhasil. objdump mengkonfirmasi instruksi
   xchg dan pause yang tepat.

2. Implementasi mcs_mutex_t dengan owner semantics berhasil. Host test
   memverifikasi EDEADLK untuk rekursi, EBUSY untuk owner lain, dan
   EPERM untuk non-owner unlock.

3. Implementasi mcs_lockdep_state_t berhasil. Validator mendeteksi
   descending rank dan recursive acquire dengan benar, serta menaikkan
   violation_count untuk setiap pelanggaran.

4. Host unit test pthread 4 thread × 25.000 iterasi menghasilkan counter
   tepat 100.000 — membuktikan spinlock mutual exclusive berfungsi.

5. Freestanding compile berhasil dengan target x86_64-elf. nm -u
   mengkonfirmasi tidak ada unresolved symbol pada ketiga object.

6. Integrasi ke kernel MCSOS berhasil. Serial log QEMU menampilkan
   [M12] sync selftest passed setelah M10 dan sebelum M9 scheduler.

7. Boot path M2–M11 tidak rusak. Semua log M4–M10 tetap muncul
   di serial log normal.

8. Panic path terbukti berfungsi. Serial log panic test berhenti setelah
   [M10] ticks= tanpa melanjutkan ke output M12 atau M9.
```

### 22.2 Yang Belum Berhasil

```text
1. irqsave/restore untuk spinlock interrupt-safe belum diimplementasikan.
   Spinlock M12 belum aman digunakan jika interrupt handler mengambil
   lock yang sama dengan task context.

2. Wait queue penuh untuk mutex belum ada. mcs_mutex_try_lock hanya
   mengembalikan EBUSY jika mutex sedang dipegang. Belum ada mekanisme
   blocking atau sleep.

3. Lockdep state belum diintegrasikan per-thread. Saat ini lockdep_state
   adalah object eksplisit yang harus dikelola oleh caller. Belum ada
   integrasi ke TCB (Thread Control Block) untuk per-thread tracking.

4. ISO build menggunakan workaround (struktur ISO lama sebagai base)
   karena scripts/make_iso.sh menghasilkan limine.conf dengan format
   yang tidak kompatibel dengan Limine 11.4.1. scripts/make_iso.sh
   perlu diperbaiki untuk menggunakan format yang benar.
```

### 22.3 Rencana Perbaikan

```text
1. M13 SMP: tambahkan irqsave/restore varian spinlock untuk interrupt
   context safety.

2. Milestone scheduler lanjut: tambahkan wait queue ke mutex agar thread
   yang gagal lock dapat tidur dan dibangunkan oleh unlock.

3. Integrasi lockdep ke TCB: tambahkan mcs_lockdep_state_t sebagai field
   di struct thread sehingga validator otomatis per-thread.

4. Perbaiki scripts/make_iso.sh: update format limine.conf ke format
   yang kompatibel dengan Limine 11.4.1 (key: value dengan serial: yes).
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
ec19154 (HEAD -> praktikum/m12-sync) M12: add host-test.log to evidence
2abae1b M12: add panic path test log and final serial log evidence
940d541 M12: add QEMU serial log evidence, selftest passed confirmed
026298d M12: add spinlock, mutex, lockdep, host test, freestanding audit
df4fe59 (praktikum-m11-elf-user-loader) M11: add ELF64 user loader, ...
```

### Lampiran B — Diff Ringkas

```text
12 files changed pada commit 026298d:
+ Makefile.m12
+ evidence/M12/m12-build.log
+ evidence/M12/nm-undefined.txt
+ evidence/M12/objdump-spinlock.txt
+ evidence/M12/preflight.log
+ evidence/M12/readelf-lockdep.txt
+ evidence/M12/sha256sums.txt
+ include/mcs_sync.h
+ kernel/sync/lockdep.c
+ kernel/sync/mutex.c
+ kernel/sync/spinlock.c
+ tests/m12_sync_host_test.c

6 files changed pada commit src/mcsos 639620b:
+ kernel/core/lockdep.c
+ kernel/core/m12_sync_selftest.c
+ kernel/core/mutex.c
+ kernel/core/spinlock.c
+ kernel/include/mcs_sync.h
M kernel/core/kmain.c (tambah deklarasi + panggilan m12_sync_selftest)
```

### Lampiran C — Log Build Lengkap (m12-build.log)

```text
rm -rf build
mkdir -p build/m12
cc -std=c17 -Wall -Wextra -Werror -Iinclude -O2 -pthread \
  kernel/sync/lockdep.c kernel/sync/spinlock.c kernel/sync/mutex.c \
  tests/m12_sync_host_test.c -o build/m12/m12_sync_host_test
build/m12/m12_sync_host_test | tee build/m12/host-test.log
[PASS] M12 synchronization host tests passed
clang -std=c17 -Wall -Wextra -Werror -Iinclude -target x86_64-elf \
  -ffreestanding -fno-builtin -fno-stack-protector -fno-pic \
  -mno-red-zone -O2 -c kernel/sync/lockdep.c -o build/m12/lockdep.o
clang ... -c kernel/sync/spinlock.c -o build/m12/spinlock.o
clang ... -c kernel/sync/mutex.c -o build/m12/mutex.o
nm -u build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o \
  | tee build/m12/nm-undefined.txt
[output kosong untuk ketiga object]
readelf -h build/m12/lockdep.o | tee build/m12/readelf-lockdep.txt
objdump -d build/m12/spinlock.o | tee build/m12/objdump-spinlock.txt
sha256sum build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o \
  build/m12/m12_sync_host_test > build/m12/sha256sums.txt
```

### Lampiran D — Serial Log QEMU Normal (serial_final.log)

```text
                          Limine 11.4.1 (x86-64, BIOS)
    ARROWS Select    ENTER Boot    E Edit                      B Blank Entry
                                MCSOS 260502 M3
Booting automatically in 1, press any key to stop the countdown...
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M4 kernel entered
kernel_start
kernel_end
[M10] syscall get_ticks ok
kernel_end=
[M5] boot: external interrupt bring-up start
[M5] idt: loaded
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M5] sti: enabling interrupts
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[M12] sync selftest passed
[M9] scheduler initialized
```

### Lampiran E — Output Readelf dan Objdump

```text
=== readelf -h build/m12/lockdep.o ===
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
  Start of section headers:          824 (bytes into file)

=== objdump -d build/m12/spinlock.o (bagian penting) ===
0000000000000020 <mcs_spin_try_lock>:
  20:   55                      push   %rbp
  24:   48 85 ff                test   %rdi,%rdi
  27:   74 0e                   je     37
  29:   b8 01 00 00 00          mov    $0x1,%eax
  2e:   87 07                   xchg   %eax,(%rdi)   ← ATOMIC ACQUIRE
  30:   85 c0                   test   %eax,%eax
  32:   0f 94 c0                sete   %al

0000000000000040 <mcs_spin_lock>:
  70:   f3 90                   pause                 ← BUSY-WAIT PAUSE

0000000000000080 <mcs_spin_unlock>:
  89:   c7 07 00 00 00 00       movl   $0x0,(%rdi)   ← ATOMIC RELEASE

=== nm -u (output kosong — tidak ada unresolved symbol) ===
build/m12/lockdep.o:
build/m12/spinlock.o:
build/m12/mutex.o:
```

### Lampiran F — SHA-256 Checksum Artefak

```text
3b0dc77d16e97656509b3021022ef78e83008cc6874c4eedebf92ab4a7e8f994  build/m12/lockdep.o
08ed8145960851c3da01515855499334e8f96a91b5913910f57f2dbe4eb27321  build/m12/spinlock.o
2c69908c8b9cca18428e5280e0efe7d6314eabd0825b754a007da1e4e5e161a2  build/m12/mutex.o
a207a7dae8bd8ed6ed26f3a0b862ea2dc34d7a6c426d495ea63eeb5d88d67892  build/m12/m12_sync_host_test
```

### Lampiran G — Serial Log Panic Path Test

```text
                          Limine 11.4.1 (x86-64, BIOS)
                                MCSOS 260502 M3
Booting automatically in 1, press any key to stop the countdown...
limine: Loading executable `boot():/boot/kernel.elf`...
MCSOS 260502 M4 kernel entered
kernel_start
kernel_end
[M10] syscall get_ticks ok
kernel_end=
[M5] boot: external interrupt bring-up start
[M5] idt: loaded
[M5] pic: remapped, IRQ0 unmasked
[M5] pit: configured 100Hz
[M5] sti: enabling interrupts
[M10] syscall subsystem initialized
ticks:
[M10] ticks=
[kernel halt — tidak ada output selanjutnya]
[M12] sync selftest passed TIDAK muncul]
[M9] scheduler initialized TIDAK muncul]

Interpretasi: kernel masuk hlt loop saat lockdep mendeteksi descending
rank violation (acquire class 5 < class 10 yang sudah dipegang).
Panic path berfungsi dengan benar.
```

---

## 24. Daftar Referensi

```text
[1] Intel Corporation, "Intel® 64 and IA-32 Architectures Software Developer
    Manuals," Intel Developer Zone, 2026. [Online]. Available:
    https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html.
    Accessed: May 18, 2026.

[2] The Linux Kernel Documentation, "Lock types and their rules," kernel.org,
    2026. [Online]. Available:
    https://www.kernel.org/doc/html/latest/locking/locktypes.html.
    Accessed: May 18, 2026.

[3] The Linux Kernel Documentation, "Runtime locking correctness validator,"
    kernel.org, 2026. [Online]. Available:
    https://www.kernel.org/doc/html/latest/locking/lockdep-design.html.
    Accessed: May 18, 2026.

[4] The Linux Kernel Documentation, "Generic Mutex Subsystem," kernel.org,
    2026. [Online]. Available:
    https://docs.kernel.org/locking/mutex-design.html.
    Accessed: May 18, 2026.

[5] Free Software Foundation, "Built-in Functions for Memory Model Aware
    Atomic Operations," GCC Online Documentation, 2026. [Online]. Available:
    https://gcc.gnu.org/onlinedocs/gcc/_005f_005fatomic-Builtins.html.
    Accessed: May 18, 2026.

[6] LLVM Project, "Clang command line argument reference," Clang
    Documentation, 2026. [Online]. Available:
    https://clang.llvm.org/docs/ClangCommandLineReference.html.
    Accessed: May 18, 2026.

[7] QEMU Project, "GDB usage," QEMU Documentation, 2026. [Online]. Available:
    https://www.qemu.org/docs/master/system/gdb.html.
    Accessed: May 18, 2026.

[8] GNU Binutils, "GNU Binary Utilities," Sourceware, 2025. [Online].
    Available: https://www.sourceware.org/binutils/docs/binutils.html.
    Accessed: May 18, 2026.
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder sudah diganti dengan data praktikum sebenarnya | Ya |
| Metadata laporan lengkap | Ya |
| Commit awal dan akhir dicatat | Ya |
| Perintah build dan test dapat dijalankan ulang | Ya |
| Log build dilampirkan | Ya |
| Log QEMU dilampirkan | Ya |
| Artefak penting diberi hash SHA-256 | Ya |
| Desain, invariants, ownership, dan failure modes dijelaskan | Ya |
| Security/reliability dibahas | Ya |
| Readiness review tidak berlebihan | Ya |
| Rubrik penilaian disiapkan | Ya |
| Referensi memakai format IEEE | Ya |
| Laporan disimpan sebagai Markdown | Ya |

---

## 26. Jawaban Pertanyaan Analisis (Bagian 19 Panduan M12)

### Pertanyaan 1
**Mengapa `volatile` tidak cukup untuk sinkronisasi antar-core atau antar-thread?**

```text
volatile hanya mencegah compiler mengoptimasi akses ke variabel dengan
meng-cache nilainya di register. volatile tidak menjamin memory ordering
— CPU modern dapat mengeksekusi instruksi out-of-order dan menulis ke
cache sebelum nilai visible ke core lain. Tanpa fence/barrier, dua core
dapat melihat urutan write yang berbeda. __atomic_* builtins menjamin
memory ordering yang benar melalui acquire/release semantics yang
diterjemahkan ke instruksi fence yang diperlukan oleh arsitektur.
```

### Pertanyaan 2
**Apa perbedaan acquire pada lock dan release pada unlock?**

```text
Acquire ordering memastikan semua load dan store setelah akuisisi lock
tidak diurutkan (secara memory visibility) sebelum instruksi lock itu
sendiri. Ini mencegah critical section "bocor" ke luar lock.

Release ordering memastikan semua load dan store sebelum pelepasan lock
sudah visible sebelum instruksi unlock itu sendiri. Ini memastikan
perubahan yang dibuat di dalam critical section sudah terlihat oleh
thread lain yang kemudian mengakuisisi lock yang sama.
```

### Pertanyaan 3
**Mengapa spinlock tidak boleh melindungi operasi yang dapat tidur?**

```text
Spinlock melakukan busy-wait: thread yang menunggu terus mengeksekusi
instruksi tanpa menghasilkan pekerjaan berguna. Jika pemegang lock
melakukan operasi yang dapat tidur (seperti alokasi dengan blocking,
I/O, atau menunggu event), thread yang spin-wait akan membuang CPU time
tanpa batas. Pada single-core, ini dapat menyebabkan deadlock karena
pemegang lock tidak pernah mendapat waktu CPU untuk menyelesaikan
operasinya dan melepas lock.
```

### Pertanyaan 4
**Mengapa mutex owner-aware dapat mendeteksi bug unlock oleh thread lain?**

```text
Mutex menyimpan owner_id dari thread yang mengakuisisi lock.
Saat unlock dipanggil, implementasi membandingkan owner_id argumen
dengan owner yang tersimpan. Jika berbeda, unlock mengembalikan EPERM
tanpa mengubah state lock. Ini mencegah thread yang salah secara tidak
sengaja membuka privilege boundary atau merusak state proteksi.
```

### Pertanyaan 5
**Mengapa lock release sebaiknya mengikuti urutan LIFO dalam validator sederhana?**

```text
LIFO (Last In, First Out) adalah urutan paling sederhana yang dapat
divalidasi tanpa menyimpan graph dependency penuh. Jika lock dilepas
dengan urutan yang berbeda dari urutan akuisisi, kemungkinan besar
ada bug desain pada jalur eksekusi tersebut. LIFO juga alami untuk
nested lock: lock terakhir yang diambil harus dilepas pertama sebelum
keluar dari scope bersarang.
```

### Pertanyaan 6
**Berikan contoh dua jalur kode yang dapat deadlock karena lock-order inversion.**

```text
Jalur A: acquire(pmm_lock, class 20) → acquire(vmm_lock, class 30)
Jalur B: acquire(vmm_lock, class 30) → acquire(pmm_lock, class 20)

Jika Jalur A memegang pmm_lock dan menunggu vmm_lock,
sementara Jalur B memegang vmm_lock dan menunggu pmm_lock,
keduanya saling menunggu dan tidak ada yang bisa melanjutkan.

Lockdep M12 mencegah ini dengan menolak akuisisi lock kelas lebih rendah
(20 < 30) ketika lock kelas lebih tinggi (30) sudah dipegang.
```

### Pertanyaan 7
**Apa risiko jika interrupt handler mengambil lock yang sama dengan task context tanpa `irqsave`?**

```text
Pada single-core: task context mengambil spinlock, lalu interrupt terjadi.
Interrupt handler mencoba mengambil lock yang sama. Karena lock sudah
dipegang task (yang sedang diinterrupt dan tidak bisa melepas lock),
interrupt handler akan spin selamanya. Task tidak pernah dilanjutkan
karena CPU terjebak di interrupt handler. Ini adalah deadlock.

Solusi: gunakan irqsave (disable interrupt) sebelum mengambil lock
di task context, dan irqrestore setelah melepas lock.
```

### Pertanyaan 8
**Apa batasan host pthread test dibanding QEMU/kernel test?**

```text
Host pthread test menggunakan POSIX threading model dengan scheduler OS
host, memory model x86_64 hosted, dan libc standard. Kernel berjalan
freestanding tanpa scheduler OS host, dengan interrupt asynchronous,
dan memory model yang bergantung pada konfigurasi hardware.

Perbedaan utama:
- Host: scheduler OS host mengatur preemption; kernel: scheduler MCSOS
- Host: libc tersedia; kernel: freestanding, tidak ada libc
- Host: tidak ada interrupt hardware asynchronous; kernel: IDT, PIC aktif
- Host: TLB dan cache coherency dikelola OS host; kernel: dikelola sendiri
```

### Pertanyaan 9
**Mengapa `nm -u` penting dalam kode freestanding?**

```text
nm -u menampilkan simbol yang undefined (belum terpenuhi) pada object file.
Dalam kode freestanding, simbol undefined berarti object bergantung pada
fungsi atau variabel yang tidak ada di kernel — misalnya fungsi libc seperti
memcpy, malloc, atau printf. Jika object freestanding punya unresolved symbol,
linker akan gagal saat membangun kernel atau kernel akan crash saat runtime
mencari symbol yang tidak ada.

Untuk M12, nm -u kosong membuktikan lockdep.o, spinlock.o, dan mutex.o
sepenuhnya self-contained dan tidak bergantung pada runtime hosted.
```

### Pertanyaan 10
**Apa perluasan yang diperlukan agar M12 siap untuk SMP sungguhan?**

```text
1. irqsave/restore: spinlock harus menonaktifkan interrupt lokal sebelum
   akuisisi dan memulihkannya setelah release untuk mencegah interrupt
   reentry deadlock.

2. Per-CPU lockdep state: setiap CPU memiliki lockdep_state sendiri
   yang terintegrasi ke TCB atau per-CPU area.

3. Memory barrier yang tepat untuk multiprocessor: pada SMP, diperlukan
   MFENCE atau instruksi setara untuk memastikan visibility lintas core.

4. Ticketlock atau MCS lock: spinlock sederhana dengan xchg dapat
   menyebabkan starvation dan cache line thrashing pada SMP. Ticket lock
   atau MCS lock memberikan fairness yang lebih baik.

5. Preemption control: kernel preemptible harus menonaktifkan preemption
   saat memegang spinlock agar scheduler tidak memindahkan task ke core
   lain saat memegang lock.
```

---

## 27. Pernyataan Pengumpulan

Saya mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
ec19154 (HEAD -> praktikum/m12-sync)
ec19154bf5d060e8e9a4f86de8ec686f3e78df472
```

Status akhir yang diklaim:

```text
siap uji QEMU untuk sinkronisasi kernel awal single-core menuju SMP
```

Ringkasan satu paragraf:

```text
Praktikum M12 berhasil mengimplementasikan tiga komponen sinkronisasi
kernel awal: mcs_spinlock_t berbasis atomic acquire/release, mcs_mutex_t
dengan owner semantics dan penolakan rekursi, dan mcs_lockdep_state_t
dengan invariant monoton naik dan release LIFO. Host unit test pthread
memverifikasi counter 4 thread × 25.000 iterasi = 100.000 tepat,
negative test lockdep (EDEADLK untuk rekursi dan descending rank), dan
negative test mutex (EPERM untuk non-owner unlock). Audit freestanding
object mengkonfirmasi ELF64 REL x86-64, tidak ada unresolved symbol,
instruksi xchg dan pause pada spinlock, serta checksum artefak tercatat.
Integrasi ke kernel MCSOS berhasil dibuktikan melalui serial log QEMU
yang menampilkan [M12] sync selftest passed tanpa merusak boot path
M4–M10. Panic path diverifikasi dengan forced lockdep violation yang
menyebabkan kernel halt. Keterbatasan utama adalah belum adanya
irqsave/restore untuk interrupt context safety dan wait queue penuh
untuk mutex, yang akan ditangani pada milestone SMP berikutnya.
```
