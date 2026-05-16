# Threat Model Ringkas M1 - Toolchain dan Lingkungan

## Assets

1. Source code MCSOS.
2. Script build dan test.
3. Toolchain compiler, linker, assembler, emulator, debugger.
4. Artefak generated: object, ELF, log, metadata.
5. Bukti praktikum dan laporan.

## Trust assumptions

1. Paket Ubuntu/Debian berasal dari repository resmi atau mirror kampus yang disetujui.
2. Mahasiswa tidak mengubah binary compiler/linker secara manual.
3. Repository berada pada filesystem Linux WSL agar permission dan executable bit stabil.
4. Build M1 belum mengeksekusi kode guest MCSOS; risiko utama adalah salah konfigurasi dan supply-chain.

## Threats

| Threat | Dampak | Mitigasi M1 |
|---|---|---|
| Compiler host salah target | Object tidak cocok untuk kernel | Inspect `readelf` dan target triple |
| Linker memakai libc/startup host | Kernel bergantung pada runtime tidak tersedia | Gunakan `-nostdlib`, cek `nm -u` |
| Repository di `/mnt/c` | permission, symlink, case sensitivity, I/O tidak stabil | Check path pada `check_toolchain.sh` |
| Generated artifact dikomit | repository kotor dan sulit direproduksi | `.gitignore`, `make distclean` |
| OVMF tidak tersedia | M2 gagal boot UEFI | `qemu_probe.sh` |
| Versi tool tidak dicatat | build tidak dapat diaudit | `collect_meta.sh` |
MD
Langkah 16 - Buat readiness review M1
Readiness review harus diisi setelah make test berhasil. Jangan mengisi status lulus sebelum evidence ada.

cat > docs/readiness/M1-toolchain.md <<'MD'
# Readiness Review M1 - Toolchain Reproducible

## Identitas

- Nama mahasiswa/kelompok:
- NIM anggota:
- Kelas:
- Dosen: Muhaemin Sidiq, S.Pd., M.Pd.
- Program Studi: Pendidikan Teknologi Informasi, Institut Pendidikan Indonesia
- Tanggal:
- Commit hash:

## Ringkasan hasil

Tuliskan ringkasan singkat hasil M1. Gunakan istilah terukur: `siap untuk M2` hanya bila semua acceptance criteria M1 terpenuhi.

## Evidence checklist

| Evidence | Path | Status | Catatan |
|---|---|---|---|
| Toolchain versions | `build/meta/toolchain-versions.txt` | | |
| Host readiness | `build/meta/host-readiness.txt` | | |
| QEMU capabilities | `build/meta/qemu-capabilities.txt` | | |
| Freestanding object | `build/proof/freestanding_probe.o` | | |
| Freestanding ELF | `build/proof/freestanding_probe.elf` | | |
| ELF header | `build/proof/readelf-header.txt` | | |
| ELF sections | `build/proof/readelf-sections.txt` | | |
| Disassembly | `build/proof/objdump-disassembly.txt` | | |
| Undefined symbol report | `build/proof/nm-undefined.txt` | | |
| Reproducibility hash | `build/repro/sha256-run1.txt`, `build/repro/sha256-run2.txt` | | |

## Acceptance criteria M1

| Kriteria | Lulus/Gagal | Bukti |
|---|---|---|
| Repository berada di filesystem Linux WSL | | |
| Semua tool wajib tersedia | | |
| `make meta` berhasil | | |
| `make check` berhasil | | |
| `make proof` berhasil | | |
| `make qemu-probe` berhasil | | |
| `make repro` berhasil | | |
| `make test` berhasil dari clean checkout | | |
| `nm-undefined.txt` kosong | | |
| Hasil `readelf` menunjukkan ELF64 x86_64 | | |

## Known limitations

Tuliskan keterbatasan yang masih ada. Contoh: belum ada cross GCC `x86_64-elf-gcc`, belum ada CI, belum ada hardware test, belum ada boot image.

## Risiko dan mitigasi

Tuliskan minimal tiga risiko teknis M1 dan mitigasinya.

## Readiness decision

Pilih salah satu:

- [ ] Belum siap lanjut M2.
- [ ] Siap lanjut M2 dengan catatan.
- [ ] Siap lanjut M2.

Alasan keputusan:

MD
