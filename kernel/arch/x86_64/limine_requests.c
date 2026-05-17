#include <stdint.h>

/* Limine base revision — wajib ada agar Limine v11 memuat kernel */
__attribute__((used, section(".limine_reqs")))
static volatile uint64_t limine_base_revision[3] = {
    0xf9562b2d5c95a6c8ULL,
    0x6a7b384944536bdcULL,
    3ULL   /* revision 3 */
};

/* Terminal/framebuffer request tidak dipakai M3 — hanya base revision */
