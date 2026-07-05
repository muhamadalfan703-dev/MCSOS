static void demo_thread_a(void *arg) {
    (void)arg;

    for (;;) {
        log_writeln("[M9] thread A tick");
        mcsos_sched_yield(&g_scheduler);
    }
}

static void demo_thread_b(void *arg) {
    (void)arg;

    for (;;) {
        log_writeln("[M9] thread B tick");
        mcsos_sched_yield(&g_scheduler);
    }
}
