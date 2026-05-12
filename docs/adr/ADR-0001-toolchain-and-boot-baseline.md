# ADR-0001 — Toolchain dan Boot Baseline MCSOS 260502

## Status

Accepted for M0 baseline.

## Context

MCSOS dikembangkan pada host Windows 11 x64, tetapi targetnya adalah bare-metal x86_64. Program kernel tidak boleh bergantung pada ABI Windows atau Linux host. Lingkungan build harus dapat direproduksi oleh mahasiswa, asisten, dan dosen.

## Decision

1. Build environment utama adalah WSL 2 Linux environment.
2. Repository utama ditempatkan di filesystem Linux WSL, bukan `/mnt/c`.
3. Toolchain awal M0 memakai paket distro: Clang/LLVM, LLD, binutils, NASM, Make, CMake, Ninja, Python 3.
4. Smoke test M0 memakai `clang --target=x86_64-unknown-none` untuk menghasilkan object freestanding.
5. Emulator utama untuk milestone berikutnya adalah QEMU system x86_64.
6. Firmware emulator adalah OVMF untuk jalur UEFI.
7. Bootloader awal yang direkomendasikan untuk milestone boot adalah Limine karena mendukung x86-64 dan protokol boot modern; keputusan final tetap harus divalidasi pada M1/M2.
8. GCC `x86_64-elf` dari source bersifat opsional pada M0 kecuali ditetapkan wajib oleh dosen.

## Consequences

Keuntungan:

- Setup lebih seragam di Windows 11.
- Toolchain Linux tersedia melalui package manager.
- QEMU/GDB workflow selaras dengan praktik OS development.
- Struktur evidence dapat direproduksi.

Trade-off:

- WSL 2 memiliki boundary VM yang harus dikonfigurasi.
- Akselerasi KVM di WSL dapat bergantung pada konfigurasi host; TCG harus diterima sebagai baseline lambat tetapi deterministik.
- Versi paket distro dapat berbeda antar mesin; karena itu metadata versi wajib dicatat.

## Review Trigger

ADR ini harus ditinjau ulang jika:

1. Target arsitektur berubah dari x86_64.
2. Distro WSL distandarkan ulang.
3. Bootloader diganti dari Limine ke GRUB/custom UEFI loader.
4. Toolchain utama diganti dari LLVM ke GCC-only atau sebaliknya.
5. CI resmi proyek diperkenalkan.
EOF
20. Menyusun Invariants Awal
Invariants adalah aturan yang tidak boleh dilanggar. Pada M0, invariants lebih banyak terkait proses, environment, dan evidence.

cat > docs/architecture/invariants.md <<'EOF'
# Invariants MCSOS 260502 — Baseline M0

## Repository invariants

1. Repository utama berada di filesystem Linux WSL.
2. Semua generated artifact berada di `build/` atau lokasi generated yang terdokumentasi.
3. Source, dokumen, dan script validasi dikomit ke Git.
4. File generated besar seperti image, object, ISO, dan log penuh tidak dikomit kecuali diminta sebagai fixture.

## Toolchain invariants

1. Setiap praktikum mencatat versi tool pada `build/meta/toolchain-versions.txt` atau file metadata setara.
2. Compiler target harus dinyatakan eksplisit; kernel tidak boleh diam-diam memakai ABI host.
3. Object smoke test harus diperiksa dengan `readelf`, `objdump`, atau tool setara.
4. Flag freestanding dan red-zone policy harus terdokumentasi sebelum kode kernel nyata dibuat.

## Documentation invariants

1. Requirement harus memiliki metode verifikasi.
2. Risiko harus memiliki mitigasi atau trigger review.
3. Threat model harus ada sejak M0 dan diperbarui ketika subsistem baru ditambahkan.
4. Readiness label harus berbasis bukti.

## Evidence invariants

1. Klaim “berhasil” harus memiliki command output, log, checksum, screenshot, commit, atau artefak yang dapat diperiksa.
2. Error tidak boleh dihapus dari laporan; error harus diklasifikasi dan dianalisis.
3. Setiap rollback harus didokumentasikan.
