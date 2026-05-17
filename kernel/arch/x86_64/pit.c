#include <mcsos/arch/io.h>
#include <mcsos/arch/pit.h>
#include <mcsos/kernel/log.h>

#define PIT_BASE_FREQUENCY 1193182
#define PIT_CHANNEL0 0x40
#define PIT_COMMAND  0x43

static volatile uint64_t g_ticks = 0;
uint64_t pit_get_ticks(void) {
    return g_ticks;
}
void pit_configure_hz(uint32_t hz) {
    uint32_t divisor = PIT_BASE_FREQUENCY / hz;

    outb(PIT_COMMAND, 0x36);
    outb(PIT_CHANNEL0, divisor & 0xFF);
    outb(PIT_CHANNEL0, (divisor >> 8) & 0xFF);
}

void timer_on_irq0(void) {
    g_ticks++;

    if ((g_ticks % 100) == 0) {
        log_key_value_hex64("[MCSOS:TIMER] ticks", g_ticks);
    }
}


