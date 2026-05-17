# Analisis Failure Mode Praktikum M5

## Failure Mode 1 — Triple Fault Sebelum IDT Valid

Deskripsi: Jika cpu_sti() dipanggil sebelum x86_64_idt_init() selesai, IRQ0 masuk saat IDT belum siap, menyebabkan double fault lalu triple fault, QEMU reset tanpa log.

Gejala: QEMU reboot tanpa output serial. Tidak ada log [M5] idt: loaded sebelum reboot.

Mitigasi: Urutan boot wajib: cpu_cli -> idt_init -> pic_remap -> pic_mask_all -> pic_unmask_irq(0) -> pit_configure_hz -> cpu_sti. Sudah diimplementasikan di kmain.c MCSOS M5.

---

## Failure Mode 2 — EOI Tidak Dikirim (Tick Hanya Sekali)

Deskripsi: Jika pic_send_eoi() tidak dipanggil setelah handler IRQ0, PIC memblokir semua IRQ berikutnya sehingga tick hanya muncul satu kali.

Gejala: Serial log hanya menampilkan ticks=0x64 satu kali lalu berhenti, kernel tidak panic tapi timer mati.

Mitigasi: pic_send_eoi(irq) wajib dipanggil di akhir setiap handler IRQ di trap.c. Sudah diimplementasikan, terbukti tick terus bertambah di QEMU log.

---

## Failure Mode 3 — PIC Belum Diremap atau IRQ0 Masked

Deskripsi: Jika PIC belum diremap, IRQ0 masuk vector 8 (double fault) dan kernel panic. Jika pic_unmask_irq(0) tidak dipanggil, IRQ0 diblokir PIC dan tidak ada tick sama sekali.

Gejala: Kondisi A: kernel panic dengan panic_code=0x08 setelah cpu_sti(). Kondisi B: log berhenti di [M5] sti: enabling interrupts tanpa tick.

Mitigasi: Urutan lengkap: pic_remap -> pic_mask_all -> pic_unmask_irq(0) -> pit_configure_hz -> cpu_sti. Sudah benar di MCSOS M5, dibuktikan tick periodik muncul di QEMU log.

---

## Ringkasan

Failure Mode 1: Triple fault sebelum IDT valid - STATUS: Dimitigasi
Failure Mode 2: EOI tidak dikirim, tick hanya sekali - STATUS: Dimitigasi  
Failure Mode 3: PIC belum remap atau IRQ0 masked - STATUS: Dimitigasi
