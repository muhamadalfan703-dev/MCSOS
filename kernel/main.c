#include "mcsos/kmem.h"
#include "mcsos_thread.h"
#include "mcsos/block.h"

static void klog(const char *msg) {
    (void)msg;
}

static unsigned char early_heap[4096u * 64u]
    __attribute__((aligned(16)));

static void heap_init_early(void) {
    int ret = kmem_init(early_heap, sizeof(early_heap));
    if (ret != 0) {
        klog("[PANIC] kmem_init failed\n");
        while (1) {}
    }
    klog("[M8] heap initialized\n");
}

extern void m14_block_demo_init(void);

static mcsos_scheduler_t g_sched;
static mcsos_thread_t    g_boot_thread;
static mcsos_thread_t    g_thread_a;
static mcsos_thread_t    g_thread_b;
static unsigned char g_stack_a[8192] __attribute__((aligned(16)));
static unsigned char g_stack_b[8192] __attribute__((aligned(16)));

static void demo_thread_a(void *arg) {
    (void)arg;
    for (;;) {
        klog("[M9] thread A tick\n");
        mcsos_sched_yield(&g_sched);
    }
}

static void demo_thread_b(void *arg) {
    (void)arg;
    for (;;) {
        klog("[M9] thread B tick\n");
        mcsos_sched_yield(&g_sched);
    }
}

void kernel_main(void) {
    heap_init_early();
    void *p = kmem_alloc(64);
    if (p != (void *)0) {
        klog("[M8] kmem_alloc smoke test PASS\n");
        kmem_free_checked(p);
    } else {
        klog("[M8] kmem_alloc smoke test FAIL\n");
    }
    m14_block_demo_init();
    klog("[M14] block layer initialized\n");
    mcsos_scheduler_init(&g_sched, &g_boot_thread);
    mcsos_thread_prepare(&g_thread_a, "demo-a", demo_thread_a,
                         (void *)0, g_stack_a, sizeof(g_stack_a),
                         g_sched.next_id++);
    mcsos_thread_prepare(&g_thread_b, "demo-b", demo_thread_b,
                         (void *)0, g_stack_b, sizeof(g_stack_b),
                         g_sched.next_id++);
    mcsos_sched_enqueue(&g_sched, &g_thread_a);
    mcsos_sched_enqueue(&g_sched, &g_thread_b);
    klog("[M9] scheduler initialized\n");
    mcsos_sched_yield(&g_sched);
    for (;;) {
#if defined(__x86_64__)
        __asm__ volatile("hlt");
#endif
    }
}
