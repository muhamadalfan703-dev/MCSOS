#include "mcsos/kmem.h"

/* Logging minimal freestanding — ganti dengan serial logger kernel jika ada */
static void klog(const char *msg) {
    (void)msg;
    /* TODO: serial_puts(msg); */
}

/* Arena heap statis untuk early kernel */
static unsigned char early_heap[4096u * 64u]
    __attribute__((aligned(16)));

static void heap_init_early(void) {
    int ret = kmem_init(early_heap, sizeof(early_heap));
    if (ret != 0) {
        klog("[PANIC] kmem_init failed\n");
        while (1) {} /* halt */
    }
    klog("[M8] heap initialized\n");

    kmem_stats_t st;
    kmem_get_stats(&st);
    (void)st;
    /* serial_printf("[M8] heap total=%zu free=%zu blocks=%zu\n",
                     st.total_bytes, st.free_bytes, st.free_count); */
}

void kernel_main(void) {
    /* TODO: pmm_init() dari M6 */
    /* TODO: vmm_init() dari M7 */
    heap_init_early();

    /* Smoke test alokasi */
    void *p = kmem_alloc(64);
    if (p != (void *)0) {
        klog("[M8] kmem_alloc smoke test PASS\n");
        kmem_free_checked(p);
    } else {
        klog("[M8] kmem_alloc smoke test FAIL\n");
    }

    while (1) {}
}
