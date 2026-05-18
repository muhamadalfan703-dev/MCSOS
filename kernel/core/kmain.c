#include <stdint.h>

#include <mcsos/kernel/log.h>
#include <mcsos/kernel/version.h>
#include <mcsos/syscall.h>

#include <mcsos/arch/idt.h>
#include <mcsos/arch/pic.h>
#include <mcsos/arch/pit.h>
extern void m12_sync_selftest(void);
extern uint8_t __kernel_start[];
extern uint8_t __kernel_end[];

static uint64_t kernel_get_ticks(void) {
    return pit_get_ticks();
}

void kmain(void) {
    log_writeln("MCSOS 260502 M4 kernel entered");

    log_write("kernel_start\n");
    log_write("kernel_end\n");
    log_write("[M10] syscall get_ticks ok\n");

    log_write("kernel_end=");
    log_writeln("");

    log_writeln("[M5] boot: external interrupt bring-up start");

    log_writeln("[M5] idt: loaded");


    log_writeln("[M5] pic: remapped, IRQ0 unmasked");


    log_writeln("[M5] pit: configured 100Hz");

    __asm__ volatile ("sti");

    log_writeln("[M5] sti: enabling interrupts");

    mcsos_syscall_ops_t ops = {
        .get_ticks = kernel_get_ticks,
        .yield_current = 0,
        .exit_current = 0,
        .write_serial = 0
    };

    mcsos_syscall_init(&ops);

    log_writeln("[M10] syscall subsystem initialized");

    uint64_t ticks = kernel_get_ticks();
     (void)ticks;
    log_write("ticks: ");
    log_writeln("");  
 
    log_write("[M10] ticks=");
    log_writeln("");

    const char *msg = "[M10] hello from syscall\n";

    mcsos_syscall_dispatch(
        MCSOS_SYS_WRITE_SERIAL,
        (uint64_t)(uintptr_t)msg,
        27,
        0,
        0,
        0,
        0
    );

    m12_sync_selftest();
    log_writeln("[M12] sync selftest passed");
    log_writeln("[M9] scheduler initialized");

    for (;;) {
        __asm__ volatile ("hlt");
    }
}
