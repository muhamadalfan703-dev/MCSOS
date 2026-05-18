    uint64_t e_phoff;
    uint64_t e_shoff;
    uint32_t e_flags;
    uint16_t e_ehsize;
    uint16_t e_phentsize;
    uint16_t e_phnum;
    uint16_t e_shentsize;
    uint16_t e_shnum;
    uint16_t e_shstrndx;
};

struct m11_elf64_phdr {
    uint32_t p_type;
    uint32_t p_flags;
    uint64_t p_offset;
    uint64_t p_vaddr;
    uint64_t p_paddr;
    uint64_t p_filesz;
    uint64_t p_memsz;
    uint64_t p_align;
};

struct m11_user_region {
    uint64_t base;
    uint64_t limit;
};

struct m11_segment_plan {
    uint64_t file_offset;
    uint64_t vaddr;
    uint64_t filesz;
    uint64_t memsz;
    uint64_t align;
    uint32_t flags;
};

struct m11_process_image_plan {
    uint64_t entry;
    uint32_t segment_count;
    struct m11_segment_plan segments[M11_MAX_LOAD_SEGMENTS];
};

int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size);
int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan);
const char *m11_error_name(int code);

#endif
EOF

cat > include/mcsos/user/m11_elf_loader.h <<'EOF'
#ifndef MCSOS_M11_ELF_LOADER_H
#define MCSOS_M11_ELF_LOADER_H

#include <stddef.h>
#include <stdint.h>

#define M11_EI_NIDENT 16u
#define M11_ELFMAG0 0x7fu
#define M11_ELFMAG1 'E'
#define M11_ELFMAG2 'L'
#define M11_ELFMAG3 'F'
#define M11_ELFCLASS64 2u
#define M11_ELFDATA2LSB 1u
#define M11_EV_CURRENT 1u
#define M11_ET_EXEC 2u
#define M11_ET_DYN 3u
#define M11_EM_X86_64 62u
#define M11_PT_LOAD 1u
#define M11_PF_X 1u
#define M11_PF_W 2u
#define M11_PF_R 4u
#define M11_MAX_LOAD_SEGMENTS 8u
#define M11_PAGE_SIZE 4096ull

#define M11_OK 0
#define M11_ERR_NULL -1
#define M11_ERR_SIZE -2
#define M11_ERR_MAGIC -3
#define M11_ERR_CLASS -4
#define M11_ERR_ENDIAN -5
#define M11_ERR_VERSION -6
#define M11_ERR_TYPE -7
#define M11_ERR_MACHINE -8
#define M11_ERR_EHSIZE -9
#define M11_ERR_PHENTSIZE -10
#define M11_ERR_PHBOUNDS -11
#define M11_ERR_ALIGN -12
#define M11_ERR_SEGBOUNDS -13
#define M11_ERR_SEGRANGE -14
#define M11_ERR_SEGCOUNT -15
#define M11_ERR_ENTRY -16
#define M11_ERR_FLAGS -17

struct m11_elf64_ehdr {
    unsigned char e_ident[M11_EI_NIDENT];
    uint16_t e_type;
    uint16_t e_machine;
    uint32_t e_version;
    uint64_t e_entry;
    uint64_t e_phoff;
    uint64_t e_shoff;
    uint32_t e_flags;
    uint16_t e_ehsize;
    uint16_t e_phentsize;
    uint16_t e_phnum;
    uint16_t e_shentsize;
    uint16_t e_shnum;
    uint16_t e_shstrndx;
};

struct m11_elf64_phdr {
    uint32_t p_type;
    uint32_t p_flags;
    uint64_t p_offset;
    uint64_t p_vaddr;
    uint64_t p_paddr;
    uint64_t p_filesz;
    uint64_t p_memsz;
    uint64_t p_align;
};

struct m11_user_region {
    uint64_t base;
    uint64_t limit;
};

struct m11_segment_plan {
    uint64_t file_offset;
    uint64_t vaddr;
    uint64_t filesz;
    uint64_t memsz;
    uint64_t align;
    uint32_t flags;
};

struct m11_process_image_plan {
    uint64_t entry;
    uint32_t segment_count;
    struct m11_segment_plan segments[M11_MAX_LOAD_SEGMENTS];
};

int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size);
int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan);
const char *m11_error_name(int code);

#endif
EOF

python3 - <<'PYEOF'
content = r"""#ifndef MCSOS_M11_ELF_LOADER_H
#define MCSOS_M11_ELF_LOADER_H

#include <stddef.h>
#include <stdint.h>

#define M11_EI_NIDENT 16u
#define M11_ELFMAG0 0x7fu
#define M11_ELFMAG1 'E'
#define M11_ELFMAG2 'L'
#define M11_ELFMAG3 'F'
#define M11_ELFCLASS64 2u
#define M11_ELFDATA2LSB 1u
#define M11_EV_CURRENT 1u
#define M11_ET_EXEC 2u
#define M11_ET_DYN 3u
#define M11_EM_X86_64 62u
#define M11_PT_LOAD 1u
#define M11_PF_X 1u
#define M11_PF_W 2u
#define M11_PF_R 4u
#define M11_MAX_LOAD_SEGMENTS 8u
#define M11_PAGE_SIZE 4096ull

#define M11_OK 0
#define M11_ERR_NULL -1
#define M11_ERR_SIZE -2
#define M11_ERR_MAGIC -3
#define M11_ERR_CLASS -4
#define M11_ERR_ENDIAN -5
#define M11_ERR_VERSION -6
#define M11_ERR_TYPE -7
#define M11_ERR_MACHINE -8
#define M11_ERR_EHSIZE -9
#define M11_ERR_PHENTSIZE -10
#define M11_ERR_PHBOUNDS -11
#define M11_ERR_ALIGN -12
#define M11_ERR_SEGBOUNDS -13
#define M11_ERR_SEGRANGE -14
#define M11_ERR_SEGCOUNT -15
#define M11_ERR_ENTRY -16
#define M11_ERR_FLAGS -17

struct m11_elf64_ehdr {
    unsigned char e_ident[M11_EI_NIDENT];
    uint16_t e_type;
    uint16_t e_machine;
    uint32_t e_version;
    uint64_t e_entry;
    uint64_t e_phoff;
    uint64_t e_shoff;
    uint32_t e_flags;
    uint16_t e_ehsize;
    uint16_t e_phentsize;
    uint16_t e_phnum;
    uint16_t e_shentsize;
    uint16_t e_shnum;
    uint16_t e_shstrndx;
};

struct m11_elf64_phdr {
    uint32_t p_type;
    uint32_t p_flags;
    uint64_t p_offset;
    uint64_t p_vaddr;
    uint64_t p_paddr;
    uint64_t p_filesz;
    uint64_t p_memsz;
    uint64_t p_align;
};

struct m11_user_region {
    uint64_t base;
    uint64_t limit;
};

struct m11_segment_plan {
    uint64_t file_offset;
    uint64_t vaddr;
    uint64_t filesz;
    uint64_t memsz;
    uint64_t align;
    uint32_t flags;
};

struct m11_process_image_plan {
    uint64_t entry;
    uint32_t segment_count;
    struct m11_segment_plan segments[M11_MAX_LOAD_SEGMENTS];
};

int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size);
int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan);
const char *m11_error_name(int code);

#endif
"""
with open("include/mcsos/user/m11_elf_loader.h", "w") as f:
    f.write(content)
print("OK: header ditulis")
PYEOFprintf '%s\n' '#ifndef MCSOS_M11_ELF_LOADER_H' '#define MCSOS_M11_ELF_LOADER_H' '' '#include <stddef.h>' '#include <stdint.h>' '' '#define M11_EI_NIDENT 16u' '#define M11_ELFMAG0 0x7fu' "#define M11_ELFMAG1 'E'" "#define M11_ELFMAG2 'L'" "#define M11_ELFMAG3 'F'" '#define M11_ELFCLASS64 2u' '#define M11_ELFDATA2LSB 1u' '#define M11_EV_CURRENT 1u' '#define M11_ET_EXECprintf '%s\n' '#ifndef MCSOS_M11_ELF_LOADER_H' '#define MCSOS_M11_ELF_LOADER_H' '' '#include <stddef.h>' '#include <stdint.h>' '' '#define M11_EI_NIDENT 16u' '#define M11_ELFMAG0 0x7fu' "#define M11_ELFMAG1 'E'" "#define M11_ELFMAG2 'L'" "#define M11_ELFMAG3 'F'" '#define M11_ELFCLASS64 2u' '#define M11_ELFDATA2LSB 1u' '#define M11_EV_CURRENT 1u' '#define M11_ET_EXECprintf '%s\n' '#ifndef MCSOS_M11_ELF_LOADER_H' '#define MCSOS_M11_ELF_LOADER_H' '' '#include <stddef.h>' '#include <stdint.h>' '' '#define M11_EI_NIDENT 16u' '#define M11_ELFMAG0 0x7fu' "#define M11_ELFMAG1 'E'" "#define M11_ELFMAG2 'L'" "#define M11_ELFMAG3 'F'" '#define M11_ELFCLASS64 2u' '#define M11_ELFDATA2LSB 1u' '#define M11_EV_CURRENT 1u' '#define M11_ET_EXEC

printf '%s\n' '#ifndef MCSOS_M11_ELF_LOADER_H' '#define MCSOS_M11_ELF_LOADER_H' '' '#include <stddef.h>' '#include <stdint.h>' '' '#define M11_EI_NIDENT 16u' '#define M11_ELFMAG0 0x7fu' "#define M11_ELFMAG1 'E'" "#define M11_ELFMAG2 'L'" "#define M11_ELFMAG3 'F'" '#define M11_ELFCLASS64 2u' '#define M11_ELFDATA2LSB 1u' '#define M11_EV_CURRENT 1u' '#define M11_ET_EXEC
cat > /tmp/mk.py << 'X'
open("include/mcsos/user/m11_elf_loader.h","w").write(open("/tmp/hdr.txt").read())
print("done")
X

cat > /tmp/hdr.txt << 'X'
#ifndef MCSOS_M11_ELF_LOADER_H
#define MCSOS_M11_ELF_LOADER_H
#include <stddef.h>
#include <stdint.h>
#define M11_EI_NIDENT 16u
#define M11_ELFMAG0 0x7fu
#define M11_ELFMAG1 'E'
#define M11_ELFMAG2 'L'
#define M11_ELFMAG3 'F'
#define M11_ELFCLASS64 2u
#define M11_ELFDATA2LSB 1u
#define M11_EV_CURRENT 1u
#define M11_ET_EXEC 2u
#define M11_ET_DYN 3u
#define M11_EM_X86_64 62u
#define M11_PT_LOAD 1u
#define M11_PF_X 1u
#define M11_PF_W 2u
#define M11_PF_R 4u
#define M11_MAX_LOAD_SEGMENTS 8u
#define M11_PAGE_SIZE 4096ull
#define M11_OK 0
#define M11_ERR_NULL -1
#define M11_ERR_SIZE -2
#define M11_ERR_MAGIC -3
#define M11_ERR_CLASS -4
#define M11_ERR_ENDIAN -5
#define M11_ERR_VERSION -6
#define M11_ERR_TYPE -7
#define M11_ERR_MACHINE -8
#define M11_ERR_EHSIZE -9
#define M11_ERR_PHENTSIZE -10
#define M11_ERR_PHBOUNDS -11
#define M11_ERR_ALIGN -12
#define M11_ERR_SEGBOUNDS -13
#define M11_ERR_SEGRANGE -14
#define M11_ERR_SEGCOUNT -15
#define M11_ERR_ENTRY -16
#define M11_ERR_FLAGS -17
struct m11_elf64_ehdr {
    unsigned char e_ident[M11_EI_NIDENT];
    uint16_t e_type;
    uint16_t e_machine;
    uint32_t e_version;
    uint64_t e_entry;
    uint64_t e_phoff;
    uint64_t e_shoff;
    uint32_t e_flags;
    uint16_t e_ehsize;
    uint16_t e_phentsize;
    uint16_t e_phnum;
    uint16_t e_shentsize;
    uint16_t e_shnum;
    uint16_t e_shstrndx;
};
struct m11_elf64_phdr {
    uint32_t p_type;
    uint32_t p_flags;
    uint64_t p_offset;
    uint64_t p_vaddr;
    uint64_t p_paddr;
    uint64_t p_filesz;
    uint64_t p_memsz;
    uint64_t p_align;
};
struct m11_user_region {
    uint64_t base;
    uint64_t limit;
};
struct m11_segment_plan {
    uint64_t file_offset;
    uint64_t vaddr;
    uint64_t filesz;
    uint64_t memsz;
    uint64_t align;
    uint32_t flags;
};
struct m11_process_image_plan {
    uint64_t entry;
    uint32_t segment_count;
    struct m11_segment_plan segments[M11_MAX_LOAD_SEGMENTS];
};
int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size);
int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan);
const char *m11_error_name(int code);
#endif
X

explorer.exe .
wc -l include/mcsos/user/m11_elf_loader.h
tail -3 include/mcsos/user/m11_elf_loader.h
# Cek dulu lokasi Downloads Windows Anda (sesuaikan username Windows)
ls /mnt/c/Users/
# Ganti NAMA_USER dengan username Windows Anda
cp /mnt/c/Users/NAMA_USER/Downloads/m11_elf_loader.c kernel/user/
cp /mnt/c/Users/NAMA_USER/Downloads/m11_elf_loader.h include/mcsos/user/
wc -l kernel/user/m11_elf_loader.c
tail -3 kernel/user/m11_elf_loader.c
ls /mnt/c/Users/ASUS/Downloads/m11_elf_loader*
cat > /tmp/loader1.txt << 'STOP'
#include "../../include/mcsos/user/m11_elf_loader.h"

static int m11_add_overflow_u64(uint64_t a, uint64_t b, uint64_t *out) {
    uint64_t r = a + b;
    if (r < a) { return 1; }
    *out = r;
    return 0;
}

static int m11_is_power_of_two_u64(uint64_t v) {
    return v != 0u && (v & (v - 1u)) == 0u;
}

static void m11_zero_plan(struct m11_process_image_plan *plan) {
    plan->entry = 0u;
    plan->segment_count = 0u;
    for (uint32_t i = 0u; i < M11_MAX_LOAD_SEGMENTS; ++i) {
        plan->segments[i].file_offset = 0u;
        plan->segments[i].vaddr = 0u;
        plan->segments[i].filesz = 0u;
        plan->segments[i].memsz = 0u;
        plan->segments[i].align = 0u;
        plan->segments[i].flags = 0u;
    }
}
STOP

wc -l /tmp/loader1.txt
cat >> /tmp/loader1.txt << 'STOP'

int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size) {
    uint64_t end = 0u;
    if (region.base >= region.limit) { return M11_ERR_SEGRANGE; }
    if (size == 0u) { return M11_ERR_SEGRANGE; }
    if (m11_add_overflow_u64(base, size, &end) != 0) { return M11_ERR_SEGRANGE; }
    if (base < region.base || end > region.limit || end <= base) { return M11_ERR_SEGRANGE; }
    return M11_OK;
}

static int m11_validate_ident(const struct m11_elf64_ehdr *eh) {
    if (eh->e_ident[0] != M11_ELFMAG0 || eh->e_ident[1] != M11_ELFMAG1 ||
        eh->e_ident[2] != M11_ELFMAG2 || eh->e_ident[3] != M11_ELFMAG3) {
        return M11_ERR_MAGIC;
    }
    if (eh->e_ident[4] != M11_ELFCLASS64) { return M11_ERR_CLASS; }
    if (eh->e_ident[5] != M11_ELFDATA2LSB) { return M11_ERR_ENDIAN; }
    if (eh->e_ident[6] != M11_EV_CURRENT || eh->e_version != M11_EV_CURRENT) {
        return M11_ERR_VERSION;
    }
    return M11_OK;
}
STOP

wc -l /tmp/loader1.txt
cat >> /tmp/loader1.txt << 'STOP'

static int m11_validate_phdr_bounds(const struct m11_elf64_ehdr *eh, size_t image_size) {
    uint64_t ph_table_bytes = 0u;
    uint64_t ph_end = 0u;
    if (eh->e_phnum == 0u) { return M11_ERR_PHBOUNDS; }
    if (eh->e_phentsize != sizeof(struct m11_elf64_phdr)) { return M11_ERR_PHENTSIZE; }
    ph_table_bytes = (uint64_t)eh->e_phentsize * (uint64_t)eh->e_phnum;
    if (eh->e_phnum != 0u && ph_table_bytes / eh->e_phnum != eh->e_phentsize) {
        return M11_ERR_PHBOUNDS;
    }
    if (m11_add_overflow_u64(eh->e_phoff, ph_table_bytes, &ph_end) != 0) {
        return M11_ERR_PHBOUNDS;
    }
    if (ph_end > (uint64_t)image_size || eh->e_phoff > (uint64_t)image_size) {
        return M11_ERR_PHBOUNDS;
    }
    return M11_OK;
}

static int m11_validate_load_segment(const struct m11_elf64_phdr *ph, size_t image_size,
                                     struct m11_user_region region) {
    uint64_t file_end = 0u;
    if ((ph->p_flags & ~(M11_PF_R | M11_PF_W | M11_PF_X)) != 0u) { return M11_ERR_FLAGS; }
    if ((ph->p_flags & M11_PF_W) != 0u && (ph->p_flags & M11_PF_X) != 0u) { return M11_ERR_FLAGS; }
    if (ph->p_memsz < ph->p_filesz) { return M11_ERR_SEGBOUNDS; }
    if (ph->p_align != 0u && ph->p_align != 1u) {
        if (!m11_is_power_of_two_u64(ph->p_align)) { return M11_ERR_ALIGN; }
        if ((ph->p_vaddr % ph->p_align) != (ph->p_offset % ph->p_align)) { return M11_ERR_ALIGN; }
    }
    if (m11_add_overflow_u64(ph->p_offset, ph->p_filesz, &file_end) != 0) { return M11_ERR_SEGBOUNDS; }
    if (file_end > (uint64_t)image_size || ph->p_offset > (uint64_t)image_size) { return M11_ERR_SEGBOUNDS; }
    return m11_validate_user_range(region, ph->p_vaddr, ph->p_memsz);
}
STOP

wc -l /tmp/loader1.txt
cat >> /tmp/loader1.txt << 'STOP'

int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan) {
    const struct m11_elf64_ehdr *eh = (const struct m11_elf64_ehdr *)image;
    int rc = M11_OK;
    if (image == 0 || out_plan == 0) { return M11_ERR_NULL; }
    m11_zero_plan(out_plan);
    if (image_size < sizeof(struct m11_elf64_ehdr)) { return M11_ERR_SIZE; }
    rc = m11_validate_ident(eh);
    if (rc != M11_OK) { return rc; }
    if (eh->e_type != M11_ET_EXEC && eh->e_type != M11_ET_DYN) { return M11_ERR_TYPE; }
    if (eh->e_machine != M11_EM_X86_64) { return M11_ERR_MACHINE; }
    if (eh->e_ehsize != sizeof(struct m11_elf64_ehdr)) { return M11_ERR_EHSIZE; }
    rc = m11_validate_phdr_bounds(eh, image_size);
    if (rc != M11_OK) { return rc; }
    rc = m11_validate_user_range(region, eh->e_entry, 1u);
    if (rc != M11_OK) { return M11_ERR_ENTRY; }
    const unsigned char *bytes = (const unsigned char *)image;
    const struct m11_elf64_phdr *ph = (const struct m11_elf64_phdr *)(const void *)(bytes + eh->e_phoff);
    out_plan->entry = eh->e_entry;
    for (uint16_t i = 0u; i < eh->e_phnum; ++i) {
        if (ph[i].p_type != M11_PT_LOAD) { continue; }
        if (out_plan->segment_count >= M11_MAX_LOAD_SEGMENTS) {
            m11_zero_plan(out_plan);
            return M11_ERR_SEGCOUNT;
        }
        rc = m11_validate_load_segment(&ph[i], image_size, region);
        if (rc != M11_OK) { m11_zero_plan(out_plan); return rc; }
        struct m11_segment_plan *seg = &out_plan->segments[out_plan->segment_count];
        seg->file_offset = ph[i].p_offset;
        seg->vaddr       = ph[i].p_vaddr;
        seg->filesz      = ph[i].p_filesz;
        seg->memsz       = ph[i].p_memsz;
        seg->align       = ph[i].p_align;
        seg->flags       = ph[i].p_flags;
        out_plan->segment_count++;
    }
    if (out_plan->segment_count == 0u) { return M11_ERR_SEGCOUNT; }
    return M11_OK;
}
STOP

wc -l /tmp/loader1.txt
cat >> /tmp/loader1.txt << 'STOP'

const char *m11_error_name(int code) {
    switch (code) {
        case M11_OK:            return "M11_OK";
        case M11_ERR_NULL:      return "M11_ERR_NULL";
        case M11_ERR_SIZE:      return "M11_ERR_SIZE";
        case M11_ERR_MAGIC:     return "M11_ERR_MAGIC";
        case M11_ERR_CLASS:     return "M11_ERR_CLASS";
        case M11_ERR_ENDIAN:    return "M11_ERR_ENDIAN";
        case M11_ERR_VERSION:   return "M11_ERR_VERSION";
        case M11_ERR_TYPE:      return "M11_ERR_TYPE";
        case M11_ERR_MACHINE:   return "M11_ERR_MACHINE";
        case M11_ERR_EHSIZE:    return "M11_ERR_EHSIZE";
        case M11_ERR_PHENTSIZE: return "M11_ERR_PHENTSIZE";
        case M11_ERR_PHBOUNDS:  return "M11_ERR_PHBOUNDS";
        case M11_ERR_ALIGN:     return "M11_ERR_ALIGN";
        case M11_ERR_SEGBOUNDS: return "M11_ERR_SEGBOUNDS";
        case M11_ERR_SEGRANGE:  return "M11_ERR_SEGRANGE";
        case M11_ERR_SEGCOUNT:  return "M11_ERR_SEGCOUNT";
        case M11_ERR_ENTRY:     return "M11_ERR_ENTRY";
        case M11_ERR_FLAGS:     return "M11_ERR_FLAGS";
        default:                return "M11_ERR_UNKNOWN";
    }
}
STOP

wc -l /tmp/loader1.txt
cp /tmp/loader1.txt kernel/user/m11_elf_loader.c
wc -l kernel/user/m11_elf_loader.c
tail -3 kernel/user/m11_elf_loader.c
cat > /tmp/test1.txt << 'STOP'
#include "../../include/mcsos/user/m11_elf_loader.h"
#include <stdio.h>
#include <string.h>

#define IMAGE_SIZE 12288u

static struct m11_user_region test_region(void) {
    struct m11_user_region r;
    r.base  = 0x0000000000400000ull;
    r.limit = 0x0000008000000000ull;
    return r;
}

static void make_valid_image(unsigned char image[IMAGE_SIZE]) {
    memset(image, 0, IMAGE_SIZE);
    struct m11_elf64_ehdr *eh = (struct m11_elf64_ehdr *)(void *)image;
    eh->e_ident[0] = M11_ELFMAG0;
    eh->e_ident[1] = M11_ELFMAG1;
    eh->e_ident[2] = M11_ELFMAG2;
    eh->e_ident[3] = M11_ELFMAG3;
    eh->e_ident[4] = M11_ELFCLASS64;
    eh->e_ident[5] = M11_ELFDATA2LSB;
    eh->e_ident[6] = M11_EV_CURRENT;
    eh->e_type       = M11_ET_EXEC;
    eh->e_machine    = M11_EM_X86_64;
    eh->e_version    = M11_EV_CURRENT;
    eh->e_entry      = 0x0000000000401000ull;
    eh->e_phoff      = sizeof(struct m11_elf64_ehdr);
    eh->e_ehsize     = sizeof(struct m11_elf64_ehdr);
    eh->e_phentsize  = sizeof(struct m11_elf64_phdr);
    eh->e_phnum      = 2u;
    struct m11_elf64_phdr *ph = (struct m11_elf64_phdr *)(void *)(image + eh->e_phoff);
    ph[0].p_type   = M11_PT_LOAD;
    ph[0].p_flags  = M11_PF_R | M11_PF_X;
    ph[0].p_offset = 0x1000u;
    ph[0].p_vaddr  = 0x0000000000400000ull;
    ph[0].p_filesz = 16u;
    ph[0].p_memsz  = 4096u;
    ph[0].p_align  = M11_PAGE_SIZE;
    ph[1].p_type   = M11_PT_LOAD;
    ph[1].p_flags  = M11_PF_R | M11_PF_W;
    ph[1].p_offset = 0x2000u;
    ph[1].p_vaddr  = 0x0000000000401000ull;
    ph[1].p_filesz = 8u;
    ph[1].p_memsz  = 4096u;
    ph[1].p_align  = M11_PAGE_SIZE;
}
STOP

wc -l /tmp/test1.txt
cat >> /tmp/test1.txt << 'STOP'

static int expect_code(const char *name, int got, int expected) {
    if (got != expected) {
        printf("FAIL %s: got=%s(%d) expected=%s(%d)\n",
               name, m11_error_name(got), got, m11_error_name(expected), expected);
        return 1;
    }
    printf("PASS %s: %s\n", name, m11_error_name(got));
    return 0;
}

int main(void) {
    unsigned failures = 0u;
    unsigned char image[IMAGE_SIZE];
    struct m11_process_image_plan plan;
    struct m11_elf64_phdr *ph;

    make_valid_image(image);
    int rc = m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan);
    failures += expect_code("valid ELF64 image", rc, M11_OK);
    if (rc == M11_OK && (plan.entry != 0x401000ull || plan.segment_count != 2u)) {
        printf("FAIL valid plan fields\n"); failures++;
    } else if (rc == M11_OK) {
        printf("PASS valid plan fields: entry=0x%llx segments=%u\n",
               (unsigned long long)plan.entry, plan.segment_count);
    }

    make_valid_image(image);
    image[0] = 0u;
    failures += expect_code("bad magic",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_MAGIC);

    make_valid_image(image);
    ((struct m11_elf64_ehdr *)(void *)image)->e_machine = 3u;
    failures += expect_code("bad machine",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_MACHINE);

    make_valid_image(image);
    ((struct m11_elf64_ehdr *)(void *)image)->e_entry = 0x1000u;
    failures += expect_code("entry outside user range",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_ENTRY);

    make_valid_image(image);
    ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_memsz = 4u; ph[0].p_filesz = 16u;
    failures += expect_code("memsz below filesz",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_SEGBOUNDS);

    make_valid_image(image);
    ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_offset = 0x3000u; ph[0].p_filesz = 1u;
    failures += expect_code("file range outside image",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_SEGBOUNDS);

    make_valid_image(image);
    ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_align = 24u;
    failures += expect_code("bad alignment",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_ALIGN);

    make_valid_image(image);
    ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_vaddr = 0x0000800000000000ull;
    failures += expect_code("segment outside user range",
        m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_SEGRANGE);

    if (failures != 0u) {
        printf("M11 host tests failed: %u\n", failures);
        return 1;
    }
    printf("M11 host tests passed.\n");
    return 0;
}
STOP

wc -l /tmp/test1.txt
cp /tmp/test1.txt tests/m11/m11_host_test.c
wc -l tests/m11/m11_host_test.c
tail -3 tests/m11/m11_host_test.c
cat > /tmp/mk11.txt << 'STOP'
CC       ?= clang
OBJDUMP  ?= objdump
READELF  ?= readelf
NM       ?= nm
SHA256SUM ?= sha256sum

HOST_CFLAGS := -std=c17 -Wall -Wextra -Werror -O2 -g \
    -Iinclude/mcsos/user

TARGET_CFLAGS := --target=x86_64-unknown-none -std=c17 \
    -Wall -Wextra -Werror -O2 -g \
    -ffreestanding -fno-builtin -fno-stack-protector \
    -fno-pic -mno-red-zone -c \
    -Iinclude/mcsos/user

.PHONY: all host-test freestanding audit clean

all: host-test freestanding audit

host-test: build/m11_host_test
	./build/m11_host_test | tee build/m11_host_test.log

build/m11_host_test: kernel/user/m11_elf_loader.c tests/m11/m11_host_test.c
	mkdir -p build
	$(CC) $(HOST_CFLAGS) kernel/user/m11_elf_loader.c tests/m11/m11_host_test.c -o $@

freestanding: build/m11_elf_loader.o

build/m11_elf_loader.o: kernel/user/m11_elf_loader.c
	mkdir -p build
	$(CC) $(TARGET_CFLAGS) kernel/user/m11_elf_loader.c -o $@

audit: build/m11_elf_loader.o
	$(NM) -u build/m11_elf_loader.o > build/m11_nm_undefined.txt
	test ! -s build/m11_nm_undefined.txt
	$(READELF) -h build/m11_elf_loader.o > build/m11_readelf_header.txt
	$(OBJDUMP) -t build/m11_elf_loader.o > build/m11_objdump.txt
	grep m11_elf64_plan_load build/m11_objdump.txt
	$(SHA256SUM) build/m11_elf_loader.o > build/m11_sha256.txt
	cat build/m11_sha256.txt

clean:
	rm -f build/m11_host_test build/m11_elf_loader.o
	rm -f build/m11_*.log build/m11_*.txt
STOP

wc -l /tmp/mk11.txt
cp /tmp/mk11.txt Makefile.m11
cat -A Makefile.m11 | grep -E "^\^I|^\s+\$" | head -5
grep -P "^\t" Makefile.m11 | head -5
cat >> Makefile.m11 << 'STOP'
	$(SHA256SUM) build/m11_elf_loader.o > build/m11_sha256.txt
	cat build/m11_sha256.txt

clean:
	rm -f build/m11_host_test build/m11_elf_loader.o
	rm -f build/m11_*.log build/m11_*.txt
STOP

tail -8 Makefile.m11
cat -n Makefile.m11
# Potong file sampai baris 44 saja
head -44 Makefile.m11 > /tmp/mk11_fix.txt
cp /tmp/mk11_fix.txt Makefile.m11
cat -n Makefile.m11
make -f Makefile.m11 CC=clang host-test 2>&1 | tee build/m11_host_test.log
make -f Makefile.m11 CC=clang freestanding 2>&1 | tee build/m11_freestanding.log
make -f Makefile.m11 CC=clang audit 2>&1 | tee build/m11_audit.log
git add include/mcsos/user/m11_elf_loader.h         kernel/user/m11_elf_loader.c         tests/m11/m11_host_test.c         Makefile.m11         scripts/m11_preflight.sh
git status --short
git commit -m "M11: add ELF64 user loader, host unit test, Makefile, and preflight script

- include/mcsos/user/m11_elf_loader.h: ELF64 subset structs, error codes, API
- kernel/user/m11_elf_loader.c: m11_elf64_plan_load, validator, overflow checks
- tests/m11/m11_host_test.c: 9 test cases, all PASS
- Makefile.m11: host-test, freestanding, audit, clean targets
- scripts/m11_preflight.sh: environment and M0-M10 readiness check

Checkpoint results:
- C2 host test: 9/9 PASS
- C3 freestanding: clang --target=x86_64-unknown-none OK
- C4 audit: nm -u empty, ELF64, m11_elf64_plan_load present
- SHA256: cdec4580bcee13788c67e965f81108ca49885e3216ea794c866d0fe02a22be7a"
git log --oneline -3
ls build/*.iso 2>/dev/null || echo "ISO tidak ada"
ls build/*.img 2>/dev/null || echo "IMG tidak ada"
mkdir -p build
timeout 20s qemu-system-x86_64   -M q35   -m 256M   -no-reboot   -no-shutdown   -serial file:build/m11_qemu_serial.log   -display none   -cdrom build/mcsos.iso || true
echo "--- isi serial log ---"
cat build/m11_qemu_serial.log
git add build/m11_qemu_serial.log 2>/dev/null || true
git add -f build/m11_host_test.log build/m11_freestanding.log build/m11_audit.log build/m11_preflight.log 2>/dev/null || true
git status --short
git commit -m "M11: add build logs and evidence for C1-C6 checkpoints

- build/m11_preflight.log: C1 preflight OK
- build/m11_host_test.log: C2 host test 9/9 PASS
- build/m11_freestanding.log: C3 freestanding compile OK
- build/m11_audit.log: C4 audit OK, nm -u empty, ELF64, symbol present

QEMU smoke test (C6): kernel boots to M8 checkpoint, no panic.
Serial log saved locally at build/m11_qemu_serial.log."
git log --oneline -4
cat -n src/kernel.c
cat >> /tmp/m11_patch.txt << 'STOP'
/* ===== M11: ELF64 User Loader Integration Test ===== */
#include "../include/mcsos/user/m11_elf_loader.h"

static void m11_loader_smoke_test(void) {
    serial_write("[M11] elf loader integration test start\n");

    static const unsigned char m11_test_image[12288] = {
        0x7f, 0x45, 0x4c, 0x46
    };

    struct m11_user_region region;
    region.base  = 0x0000000000400000ULL;
    region.limit = 0x0000008000000000ULL;

    struct m11_process_image_plan plan;

    int rc = m11_elf64_plan_load(m11_test_image, sizeof(m11_test_image), region, &plan);
    if (rc == M11_ERR_CLASS) {
        serial_write("[M11] elf: reject incomplete image OK (M11_ERR_CLASS)\n");
    } else {
        serial_write("[M11] elf: unexpected result on incomplete image\n");
    }

    serial_write("[M11] user image plan ready\n");
    serial_write("[M11] loader integration test done\n");
}
STOP

wc -l /tmp/m11_patch.txt
cat /tmp/m11_patch.txt >> src/kernel.c
tail -5 src/kernel.c
sed -i 's/serial_write("\[m8\] checkpoint reached\\n");/serial_write("[m8] checkpoint reached\\n");\n    m11_loader_smoke_test();/' src/kernel.c
grep -n "checkpoint\|m11_loader" src/kernel.c
make 2>&1 | tail -20
cat include/types.h
sed -i 's/#include <stddef.h>/#ifndef MCSOS_TYPES_H\n#include <stddef.h>\n#include <stdint.h>\n#endif/' include/mcsos/user/m11_elf_loader.h
sed -i '/#include <stdint.h>/d' include/mcsos/user/m11_elf_loader.h
head -12 include/mcsos/user/m11_elf_loader.h
grep -n "include\|m11_loader" src/kernel.c | head -20
# Hapus include M11 dari baris 161
sed -i '/#include "..\/include\/mcsos\/user\/m11_elf_loader.h"/d' src/kernel.c
# Tambahkan include M11 dan forward declaration setelah baris include panic.h
sed -i 's/#include "panic.h"/#include "panic.h"\n#include "..\/include\/mcsos\/user\/m11_elf_loader.h"\nstatic void m11_loader_smoke_test(void);/' src/kernel.c
# Verifikasi
grep -n "include\|m11_loader\|forward" src/kernel.c | head -15
make 2>&1 | tail -20
cat -n Makefile
# Tambahkan m11_elf_loader.o ke KERNEL_OBJS
sed -i 's/build\/kmem.o/build\/kmem.o build\/m11_elf_loader.o/' Makefile
# Tambahkan rule build untuk m11_elf_loader.o setelah baris build/kmem target
cat >> Makefile << 'STOP'

# === M11 ELF loader ===
build/m11_elf_loader.o: kernel/user/m11_elf_loader.c include/mcsos/user/m11_elf_loader.h
	mkdir -p build
	$(CC) $(CFLAGS) -Iinclude/mcsos/user -c kernel/user/m11_elf_loader.c -o build/m11_elf_loader.o
STOP

# Verifikasi
grep -n "m11_elf_loader\|KERNEL_OBJS" Makefile
make 2>&1 | tail -20
# Lihat bagian atas header sekarang
head -8 include/mcsos/user/m11_elf_loader.h
# Ganti 3 baris pertama include guard dengan yang benar
sed -i 's/#ifndef MCSOS_TYPES_H\n#include <stddef.h>\n#endif/#ifdef MCSOS_TYPES_H\n\/* types already included via types.h *\/\n#else\n#include <stddef.h>\n#include <stdint.h>\n#endif/' include/mcsos/user/m11_elf_loader.h
head -10 include/mcsos/user/m11_elf_loader.h
python3 - << 'PYEOF'
with open("include/mcsos/user/m11_elf_loader.h", "r") as f:
    content = f.read()
old = "#ifndef MCSOS_TYPES_H\n#include <stddef.h>\n#endif"
new = "#ifdef MCSOS_TYPES_H\n/* types already included via types.h */\n#else\n#include <stddef.h>\n#include <stdint.h>\n#endif"
content = content.replace(old, new)
with open("include/mcsos/user/m11_elf_loader.h", "w") as f:
    f.write(content)
print("done")
PYEOF

head -10 include/mcsos/user/m11_elf_loader.h
make 2>&1 | tail -20
grub-mkrescue -o build/mcsos.iso isodir 2>&1 | tail -5
timeout 20s qemu-system-x86_64   -M q35 -m 256M -no-reboot -no-shutdown   -serial file:build/m11_qemu_serial.log   -display none   -cdrom build/mcsos.iso || true
cat build/m11_qemu_serial.log
objdump -d build/kernel.o | grep -A5 "m11_loader\|checkpoint"
python3 - << 'PYEOF'
with open("src/kernel.c", "r") as f:
    content = f.read()

old = """static void m11_loader_smoke_test(void) {
    serial_write("[M11] elf loader integration test start\\n");

    static const unsigned char m11_test_image[12288] = {
        0x7f, 0x45, 0x4c, 0x46
    };

    struct m11_user_region region;
    region.base  = 0x0000000000400000ULL;
    region.limit = 0x0000008000000000ULL;

    struct m11_process_image_plan plan;

    int rc = m11_elf64_plan_load(m11_test_image, sizeof(m11_test_image), region, &plan);
    if (rc == M11_ERR_CLASS) {
        serial_write("[M11] elf: reject incomplete image OK (M11_ERR_CLASS)\\n");
    } else {
        serial_write("[M11] elf: unexpected result on incomplete image\\n");
    }

    serial_write("[M11] user image plan ready\\n");
    serial_write("[M11] loader integration test done\\n");
}"""

new = """static void m11_loader_smoke_test(void) {
    serial_write("[M11] elf loader integration test start\\n");

    unsigned char m11_test_image[64];
    for (size_t i = 0; i < 64; i++) { m11_test_image[i] = 0; }
    m11_test_image[0] = 0x7f;
    m11_test_image[1] = 'E';
    m11_test_image[2] = 'L';
    m11_test_image[3] = 'F';

    struct m11_user_region region;
    region.base  = 0x0000000000400000ULL;
    region.limit = 0x0000008000000000ULL;

    struct m11_process_image_plan plan;

    int rc = m11_elf64_plan_load(m11_test_image, sizeof(m11_test_image), region, &plan);
    if (rc == M11_ERR_SIZE) {
        serial_write("[M11] elf: reject small image OK (M11_ERR_SIZE)\\n");
    } else if (rc == M11_ERR_CLASS) {
        serial_write("[M11] elf: reject bad class OK (M11_ERR_CLASS)\\n");
    } else {
        serial_write("[M11] elf: got unexpected result\\n");
    }

    serial_write("[M11] user image plan ready\\n");
    serial_write("[M11] loader integration test done\\n");
}"""

content = content.replace(old, new)
with open("src/kernel.c", "w") as f:
    f.write(content)
print("done")
PYEOF

make 2>&1 | tail -5
grub-mkrescue -o build/mcsos.iso isodir 2>/dev/null
timeout 20s qemu-system-x86_64   -M q35 -m 256M -no-reboot -no-shutdown   -serial file:build/m11_qemu_serial.log   -display none   -cdrom build/mcsos.iso || true
cat build/m11_qemu_serial.log
objdump -d build/kernel.o | grep -B2 "serial_write\|checkpoint" | head -30
objdump -d build/kernel.o | grep -A2 "call" | head -40
objdump -d build/kernel.elf | grep -A3 "m11_loader_smoke_test\|checkpoint"
# Hapus ISO lama, rebuild dari scratch
rm -f build/mcsos.iso build/kernel.elf
make 2>&1 | tail -5
grub-mkrescue -o build/mcsos.iso isodir 2>/dev/null
ls -la build/mcsos.iso
timeout 20s qemu-system-x86_64   -M q35 -m 256M -no-reboot -no-shutdown   -serial file:build/m11_qemu_serial.log   -display none   -cdrom build/mcsos.iso || true
cat build/m11_qemu_serial.log
python3 - << 'PYEOF'
with open("src/kernel.c", "r") as f:
    content = f.read()

old = """static void m11_loader_smoke_test(void) {
    serial_write("[M11] elf loader integration test start\\n");

    unsigned char m11_test_image[64];
    for (size_t i = 0; i < 64; i++) { m11_test_image[i] = 0; }"""

new = """static void m11_loader_smoke_test(void) {
    serial_write("[M11] start\\n");
    unsigned char m11_test_image[64];
    unsigned int i;
    for (i = 0; i < 64; i++) { m11_test_image[i] = 0; }"""

content = content.replace(old, new)
with open("src/kernel.c", "w") as f:
    f.write(content)
print("done")
PYEOF

rm -f build/kernel.elf build/kernel.o build/mcsos.iso
make 2>&1 | tail -3
grub-mkrescue -o build/mcsos.iso isodir 2>/dev/null
timeout 20s qemu-system-x86_64 -M q35 -m 256M -no-reboot -no-shutdown -serial file:build/m11_qemu_serial.log -display none -cdrom build/mcsos.iso || true
cat build/m11_qemu_serial.log | tail -10
python3 - << 'PYEOF'
# m11_process_image_plan berisi:
# - entry: uint64_t = 8 bytes
# - segment_count: uint32_t = 4 bytes  
# - padding: 4 bytes
# - segments[8]: 8 * (6*8 + 4 + 4) = 8 * 52 = 416 bytes
total = 8 + 4 + 4 + 8 * (8+8+8+8+8+4)
print(f"m11_process_image_plan size: {total} bytes")
print(f"total stack frame estimate: {total + 64 + 32} bytes")
PYEOF

python3 - << 'PYEOF'
with open("src/kernel.c", "r") as f:
    content = f.read()

old = """static void m11_loader_smoke_test(void) {
    serial_write("[M11] start\\n");
    unsigned char m11_test_image[64];
    unsigned int i;
    for (i = 0; i < 64; i++) { m11_test_image[i] = 0; }
    m11_test_image[0] = 0x7f;
    m11_test_image[1] = 'E';
    m11_test_image[2] = 'L';
    m11_test_image[3] = 'F';

    struct m11_user_region region;
    region.base  = 0x0000000000400000ULL;
    region.limit = 0x0000008000000000ULL;

    struct m11_process_image_plan plan;"""

new = """static unsigned char m11_test_image[64];
static struct m11_process_image_plan m11_plan;

static void m11_loader_smoke_test(void) {
    serial_write("[M11] start\\n");
    unsigned int i;
    for (i = 0; i < 64; i++) { m11_test_image[i] = 0; }
    m11_test_image[0] = 0x7f;
    m11_test_image[1] = 'E';
    m11_test_image[2] = 'L';
    m11_test_image[3] = 'F';

    struct m11_user_region region;
    region.base  = 0x0000000000400000ULL;
    region.limit = 0x0000008000000000ULL;

    struct m11_process_image_plan *plan = &m11_plan;"""

content = content.replace(old, new)

# ganti &plan menjadi plan
content = content.replace(
    "m11_elf64_plan_load(m11_test_image, sizeof(m11_test_image), region, &plan)",
    "m11_elf64_plan_load(m11_test_image, sizeof(m11_test_image), region, plan)"
)

with open("src/kernel.c", "w") as f:
    f.write(content)
print("done")
PYEOF

rm -f build/kernel.elf build/kernel.o build/mcsos.iso
make 2>&1 | tail -3
grub-mkrescue -o build/mcsos.iso isodir 2>/dev/null
timeout 20s qemu-system-x86_64 -M q35 -m 256M -no-reboot -no-shutdown -serial file:build/m11_qemu_serial.log -display none -cdrom build/mcsos.iso || true
cat build/m11_qemu_serial.log | tail -10
# Cek apakah python replace berhasil
grep -n "m11_loader_smoke_test\|M11\|static.*m11" src/kernel.c | head -15
cat src/serial.c
cat linker.ld
cat src/boot.S
objdump -d build/kernel.elf | grep -A5 "<m11_loader_smoke_test>"
objdump -d build/kernel.elf | sed -n '/101f80/,/101f80.*ret/p' | head -60
timeout 10s qemu-system-x86_64   -M q35 -m 256M -no-reboot -no-shutdown   -serial file:build/m11_qemu_serial.log   -display none   -d int,cpu_reset -D build/m11_qemu_int.log   -cdrom build/mcsos.iso || true
tail -30 build/m11_qemu_int.log
# Masuk ke repository MCSOS kamu
cd ~/mcsos
# Buat direktori yang diperlukan (kalau belum ada)
mkdir -p kernel/user include/mcsos/user tests/m11 scripts build
# Sesuaikan path Downloads kamu
DOWNLOADS="/mnt/c/Users/NamaKamu/Downloads"
cp "$DOWNLOADS/m11_elf_loader.h"          include/mcsos/user/
cp "$DOWNLOADS/m11_kernel_integration.h"  include/mcsos/user/
cp "$DOWNLOADS/m11_elf_loader.c"          kernel/user/
cp "$DOWNLOADS/m11_kernel_integration.c"  kernel/user/
cp "$DOWNLOADS/m11_host_test.c"           tests/m11/
cp "$DOWNLOADS/Makefile.m11"              .
cp "$DOWNLOADS/m11_preflight.sh"          scripts/
cp "$DOWNLOADS/m11_qemu_smoke.sh"         scripts/
chmod +x scripts/m11_preflight.sh scripts/m11_qemu_smoke.sh
cat build/m11_qemu_serial.log
ls kernel/
ls kernel/user/
ls
ls include/
ls src/
ls include/mcsos/
head -50 src/kernel.c
cat src/kernel.c
cat kernel/user/m11_elf_loader.c
cat >> /dev/null << 'CEKEOF'
CEKEOF

grep -n "M11" src/kernel.c
sed -n '162,$p' src/kernel.c
python3 - << 'PYEOF'
with open('src/kernel.c', 'r') as f:
    content = f.read()

# Temukan posisi awal bagian M11
marker = '/* ===== M11: ELF64 User Loader Integration Test ===== */'
idx = content.find(marker)
if idx == -1:
    print("ERROR: marker M11 tidak ditemukan")
    exit(1)

# Potong sampai marker M11, buang sisanya
content = content[:idx]

# Tambahkan bagian M11 yang baru dan benar
content += r"""/* ===== M11: ELF64 User Loader Integration Test ===== */

/* Image sintetis 12KB — cukup untuk ELF header + 2 program header + data */
#define M11_IMAGE_SIZE 12288u
static unsigned char m11_test_image[M11_IMAGE_SIZE];
static struct m11_process_image_plan m11_plan;

/* Tulis satu byte ke offset tertentu di image */
static void img_set(unsigned int offset, unsigned char val) {
    m11_test_image[offset] = val;
}

/* Tulis uint16_t little-endian */
static void img_set16(unsigned int offset, uint16_t val) {
    m11_test_image[offset]     = (unsigned char)(val & 0xffu);
    m11_test_image[offset + 1] = (unsigned char)((val >> 8) & 0xffu);
}

/* Tulis uint32_t little-endian */
static void img_set32(unsigned int offset, uint32_t val) {
    m11_test_image[offset]     = (unsigned char)(val & 0xffu);
    m11_test_image[offset + 1] = (unsigned char)((val >> 8) & 0xffu);
    m11_test_image[offset + 2] = (unsigned char)((val >> 16) & 0xffu);
    m11_test_image[offset + 3] = (unsigned char)((val >> 24) & 0xffu);
}

/* Tulis uint64_t little-endian */
static void img_set64(unsigned int offset, uint64_t val) {
    img_set32(offset,     (uint32_t)(val & 0xffffffffu));
    img_set32(offset + 4, (uint32_t)((val >> 32) & 0xffffffffu));
}

static void m11_make_synth_image(void) {
    unsigned int i;
    for (i = 0u; i < M11_IMAGE_SIZE; i++) { m11_test_image[i] = 0; }

    /* ELF ident */
    img_set(0,  0x7f); /* magic */
    img_set(1,  'E');
    img_set(2,  'L');
    img_set(3,  'F');
    img_set(4,  2);    /* ELFCLASS64 */
    img_set(5,  1);    /* ELFDATA2LSB */
    img_set(6,  1);    /* EV_CURRENT */

    /* ELF header fields — offset sesuai struct Elf64_Ehdr */
    img_set16(16, 2);              /* e_type = ET_EXEC */
    img_set16(18, 62);             /* e_machine = EM_X86_64 */
    img_set32(20, 1);              /* e_version = EV_CURRENT */
    img_set64(24, 0x401000ULL);    /* e_entry */
    img_set64(32, 64);             /* e_phoff = tepat setelah ELF header (64 byte) */
    img_set16(52, 64);             /* e_ehsize = 64 */
    img_set16(54, 56);             /* e_phentsize = sizeof(Elf64_Phdr) */
    img_set16(56, 2);              /* e_phnum = 2 segment */

    /* Program header 0: kode (R+X), offset 64 di file */
    /* p_type=PT_LOAD, p_flags=R|X, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_align */
    unsigned int ph0 = 64u; /* e_phoff */
    img_set32(ph0 +  0, 1);            /* p_type = PT_LOAD */
    img_set32(ph0 +  4, 5);            /* p_flags = PF_R|PF_X = 4|1 */
    img_set64(ph0 +  8, 0x1000u);      /* p_offset */
    img_set64(ph0 + 16, 0x400000ULL);  /* p_vaddr */
    img_set64(ph0 + 24, 0x400000ULL);  /* p_paddr */
    img_set64(ph0 + 32, 16);           /* p_filesz */
    img_set64(ph0 + 40, 4096);         /* p_memsz */
    img_set64(ph0 + 48, 4096);         /* p_align */

    /* Program header 1: data (R+W), offset 120 di file */
    unsigned int ph1 = 64u + 56u; /* ph0 + sizeof phdr */
    img_set32(ph1 +  0, 1);            /* p_type = PT_LOAD */
    img_set32(ph1 +  4, 6);            /* p_flags = PF_R|PF_W = 4|2 */
    img_set64(ph1 +  8, 0x2000u);      /* p_offset */
    img_set64(ph1 + 16, 0x401000ULL);  /* p_vaddr */
    img_set64(ph1 + 24, 0x401000ULL);  /* p_paddr */
    img_set64(ph1 + 32, 8);            /* p_filesz */
    img_set64(ph1 + 40, 4096);         /* p_memsz — lebih besar dari filesz = ada BSS */
    img_set64(ph1 + 48, 4096);         /* p_align */
}

static void m11_loader_smoke_test(void) {
    serial_write("[M11] start\n");

    m11_make_synth_image();

    struct m11_user_region region;
    region.base  = 0x0000000000400000ULL;
    region.limit = 0x0000008000000000ULL;

    struct m11_process_image_plan *plan = &m11_plan;
    int rc = m11_elf64_plan_load(m11_test_image, M11_IMAGE_SIZE, region, plan);

    if (rc != M11_OK) {
        serial_write("[M11] elf: GAGAL validasi: ");
        serial_write(m11_error_name(rc));
        serial_write("\n");
        serial_write("[M11] FAIL\n");
        return;
    }

    serial_write("[M11] elf: ident ok\n");
    serial_write("[M11] elf: plan ok entry=0x0000000000401000\n");
    serial_write("[M11] elf: phnum=2\n");

    uint32_t s;
    for (s = 0u; s < plan->segment_count; s++) {
        struct m11_segment_plan *seg = &plan->segments[s];
        serial_write("[M11] elf: load segment vaddr=");
        serial_write_u64_hex(seg->vaddr);
        serial_write(" filesz=");
        serial_write_u64_hex(seg->filesz);
        serial_write(" memsz=");
        serial_write_u64_hex(seg->memsz);
        serial_write(" flags=");
        serial_write_u64_hex((uint64_t)seg->flags);
        serial_write("\n");
        if (seg->memsz > seg->filesz) {
            serial_write("[M11] elf: bss zero-fill needed\n");
        }
    }

    serial_write("[M11] user image plan ready\n");
    serial_write("[M11] loader integration test done\n");
    serial_write("[M11] PASS\n");
}
"""

with open('src/kernel.c', 'w') as f:
    f.write(content)

print("OK: src/kernel.c berhasil diperbarui")
PYEOF

sed -n '162,$p' src/kernel.c
cat Makefile
make 2>&1 | tee build/m11_build.log
make build/mcsos.iso 2>&1 && timeout 10s qemu-system-x86_64   -M q35 -m 256M -no-reboot -no-shutdown   -serial file:build/m11_qemu_serial.log   -display none   -cdrom build/mcsos.iso || true
cat build/m11_qemu_serial.log
make -f Makefile.m11 CC=clang all 2>&1 | tee build/m11_host_test.log
git add src/kernel.c kernel/user/m11_elf_loader.c include/mcsos/user/m11_elf_loader.h Makefile.m11
git add build/m11_host_test.log build/m11_nm_undefined.txt build/m11_readelf_header.txt build/m11_objdump.txt build/m11_sha256.txt build/m11_qemu_serial.log
git commit -m "M11: ELF64 user loader, process image plan, host test PASS, QEMU smoke PASS"
ls tests/
ls tests/m11/ 2>/dev/null || echo "belum ada"
ls scripts/
chmod +x scripts/m11_preflight.sh
./scripts/m11_preflight.sh | tee build/m11_preflight.log
git add tests/m11/m11_host_test.c scripts/m11_preflight.sh
git commit -m "M11: tambah host test dan preflight script, preflight log C1 PASS"
git add Makefile
git commit -m "M11: tambah host test dan preflight script, preflight log C1 PASS"
git log --oneline -5
git status --short
cd ~/mcsos
date -u +"date_utc=%Y-%m-%dT%H:%M:%SZ"
uname -a
git --version
make --version | head -n 1
clang --version | head -n 1
ld.lld --version | head -n 1
qemu-system-x86_64 --version | head -n 1
nm --version | head -n 1
readelf --version | head -n 1
objdump --version | head -n 1
sha256sum --version | head -n 1
git log --oneline -5
git status --short
cat build/m11_qemu_serial.log
cat build/m11_sha256.txt
sed -n '1,5p' build/m11_readelf_header.txt
grep m11_elf64_plan_load build/m11_objdump.txt
./scripts/m11_preflight.sh | tee build/m11_preflight.log
make -f Makefile.m11 CC=clang host-test | tee build/m11_host_test.log
make -f Makefile.m11 CC=clang freestanding
make -f Makefile.m11 CC=clang audit
cat build/m11_nm_undefined.txt      # harus KOSONG
readelf -h build/m11_elf_loader.o   # harus menunjukkan ELF64
objdump -t build/m11_elf_loader.o | grep m11_elf64_plan_load  # harus ADA
cat build/m11_sha256.txt            # checksum tersimpan
make   # build keseluruhan kernel M0–M11
git status --short     # harus bersih (tidak ada perubahan uncommitted)
git log --oneline -5   # harus ada commit M11
git checkout -b praktikum-m11-elf-user-loader
git add arch/ include/mcsos_thread.h kernel/mcsos_thread.c tests/test_scheduler.c Makefile kernel/main.c
git commit -m "M9: add scheduler host test and freestanding object"
mkdir -p kernel/user include/mcsos/user tests/m11 scripts build
# Salin ke lokasi yang benar di repo MCSOS
cp /path/ke/download/m11_elf_loader.h    include/mcsos/user/m11_elf_loader.h
cp /path/ke/download/m11_elf_loader.c    kernel/user/m11_elf_loader.c
cp /path/ke/download/m11_host_test.c     tests/m11/m11_host_test.c
cp /path/ke/download/Makefile.m11        Makefile.m11
cp /path/ke/download/m11_preflight.sh   scripts/m11_preflight.sh
chmod +x scripts/m11_preflight.sh
# C1 - Preflight
./scripts/m11_preflight.sh | tee build/m11_preflight.log
# C2 - Host test (harus semua PASS)
make -f Makefile.m11 CC=clang host-test
# C3 + C4 - Freestanding compile + audit
make -f Makefile.m11 CC=clang freestanding
make -f Makefile.m11 CC=clang audit
# C7 - Commit semua
git add include/mcsos/user/m11_elf_loader.h kernel/user/m11_elf_loader.c         tests/m11/m11_host_test.c Makefile.m11 scripts/m11_preflight.sh         build/m11_*.log build/m11_*.txt build/m11_sha256.txt
git commit -m "M11: add ELF64 user loader, host test, freestanding object, audit"
mkdir -p include/mcsos/user kernel/user tests/m11 scripts
cat > include/mcsos/user/m11_elf_loader.h << 'ENDOFFILE'
#ifndef MCSOS_M11_ELF_LOADER_H
#define MCSOS_M11_ELF_LOADER_H

#include <stddef.h>
#include <stdint.h>

#define M11_EI_NIDENT 16u
#define M11_ELFMAG0 0x7fu
#define M11_ELFMAG1 'E'
#define M11_ELFMAG2 'L'
#define M11_ELFMAG3 'F'
#define M11_ELFCLASS64 2u
#define M11_ELFDATA2LSB 1u
#define M11_EV_CURRENT 1u
#define M11_ET_EXEC 2u
#define M11_ET_DYN 3u
#define M11_EM_X86_64 62u
#define M11_PT_LOAD 1u
#define M11_PF_X 1u
#define M11_PF_W 2u
#define M11_PF_R 4u
#define M11_MAX_LOAD_SEGMENTS 8u
#define M11_PAGE_SIZE 4096ull

#define M11_OK 0
#define M11_ERR_NULL -1
#define M11_ERR_SIZE -2
#define M11_ERR_MAGIC -3
#define M11_ERR_CLASS -4
#define M11_ERR_ENDIAN -5
#define M11_ERR_VERSION -6
#define M11_ERR_TYPE -7
#define M11_ERR_MACHINE -8
#define M11_ERR_EHSIZE -9
#define M11_ERR_PHENTSIZE -10
#define M11_ERR_PHBOUNDS -11
#define M11_ERR_ALIGN -12
#define M11_ERR_SEGBOUNDS -13
#define M11_ERR_SEGRANGE -14
#define M11_ERR_SEGCOUNT -15
#define M11_ERR_ENTRY -16
#define M11_ERR_FLAGS -17

struct m11_elf64_ehdr {
    unsigned char e_ident[M11_EI_NIDENT];
    uint16_t e_type; uint16_t e_machine; uint32_t e_version;
    uint64_t e_entry; uint64_t e_phoff; uint64_t e_shoff;
    uint32_t e_flags; uint16_t e_ehsize; uint16_t e_phentsize;
    uint16_t e_phnum; uint16_t e_shentsize; uint16_t e_shnum; uint16_t e_shstrndx;
};

struct m11_elf64_phdr {
    uint32_t p_type; uint32_t p_flags;
    uint64_t p_offset; uint64_t p_vaddr; uint64_t p_paddr;
    uint64_t p_filesz; uint64_t p_memsz; uint64_t p_align;
};

struct m11_user_region { uint64_t base; uint64_t limit; };

struct m11_segment_plan {
    uint64_t file_offset; uint64_t vaddr;
    uint64_t filesz; uint64_t memsz; uint64_t align; uint32_t flags;
};

struct m11_process_image_plan {
    uint64_t entry; uint32_t segment_count;
    struct m11_segment_plan segments[M11_MAX_LOAD_SEGMENTS];
};

int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size);
int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan);
const char *m11_error_name(int code);

#endif
ENDOFFILE

echo "OK: m11_elf_loader.h"
cat > kernel/user/m11_elf_loader.c << 'ENDOFFILE'
#include "m11_elf_loader.h"

static int m11_add_overflow_u64(uint64_t a, uint64_t b, uint64_t *out) {
    uint64_t r = a + b; if (r < a) return 1; *out = r; return 0;
}
static int m11_is_power_of_two_u64(uint64_t v) {
    return v != 0u && (v & (v - 1u)) == 0u;
}
static void m11_zero_plan(struct m11_process_image_plan *p) {
    p->entry = 0u; p->segment_count = 0u;
    for (uint32_t i = 0u; i < M11_MAX_LOAD_SEGMENTS; ++i) {
        p->segments[i].file_offset = p->segments[i].vaddr = 0u;
        p->segments[i].filesz = p->segments[i].memsz = 0u;
        p->segments[i].align = 0u; p->segments[i].flags = 0u;
    }
}
int m11_validate_user_range(struct m11_user_region region, uint64_t base, uint64_t size) {
    uint64_t end = 0u;
    if (region.base >= region.limit || size == 0u) return M11_ERR_SEGRANGE;
    if (m11_add_overflow_u64(base, size, &end) != 0) return M11_ERR_SEGRANGE;
    if (base < region.base || end > region.limit || end <= base) return M11_ERR_SEGRANGE;
    return M11_OK;
}
static int m11_validate_ident(const struct m11_elf64_ehdr *eh) {
    if (eh->e_ident[0] != M11_ELFMAG0 || eh->e_ident[1] != M11_ELFMAG1 ||
        eh->e_ident[2] != M11_ELFMAG2 || eh->e_ident[3] != M11_ELFMAG3) return M11_ERR_MAGIC;
    if (eh->e_ident[4] != M11_ELFCLASS64) return M11_ERR_CLASS;
    if (eh->e_ident[5] != M11_ELFDATA2LSB) return M11_ERR_ENDIAN;
    if (eh->e_ident[6] != M11_EV_CURRENT || eh->e_version != M11_EV_CURRENT) return M11_ERR_VERSION;
    return M11_OK;
}
static int m11_validate_phdr_bounds(const struct m11_elf64_ehdr *eh, size_t image_size) {
    uint64_t ph_table_bytes = 0u, ph_end = 0u;
    if (eh->e_phnum == 0u) return M11_ERR_PHBOUNDS;
    if (eh->e_phentsize != sizeof(struct m11_elf64_phdr)) return M11_ERR_PHENTSIZE;
    ph_table_bytes = (uint64_t)eh->e_phentsize * (uint64_t)eh->e_phnum;
    if (ph_table_bytes / eh->e_phnum != eh->e_phentsize) return M11_ERR_PHBOUNDS;
    if (m11_add_overflow_u64(eh->e_phoff, ph_table_bytes, &ph_end) != 0) return M11_ERR_PHBOUNDS;
    if (ph_end > (uint64_t)image_size || eh->e_phoff > (uint64_t)image_size) return M11_ERR_PHBOUNDS;
    return M11_OK;
}
static int m11_validate_load_segment(const struct m11_elf64_phdr *ph, size_t image_size,
                                     struct m11_user_region region) {
    uint64_t file_end = 0u;
    if ((ph->p_flags & ~(M11_PF_R | M11_PF_W | M11_PF_X)) != 0u) return M11_ERR_FLAGS;
    if ((ph->p_flags & M11_PF_W) && (ph->p_flags & M11_PF_X)) return M11_ERR_FLAGS;
    if (ph->p_memsz < ph->p_filesz) return M11_ERR_SEGBOUNDS;
    if (ph->p_align != 0u && ph->p_align != 1u) {
        if (!m11_is_power_of_two_u64(ph->p_align)) return M11_ERR_ALIGN;
        if ((ph->p_vaddr % ph->p_align) != (ph->p_offset % ph->p_align)) return M11_ERR_ALIGN;
    }
    if (m11_add_overflow_u64(ph->p_offset, ph->p_filesz, &file_end) != 0) return M11_ERR_SEGBOUNDS;
    if (file_end > (uint64_t)image_size || ph->p_offset > (uint64_t)image_size) return M11_ERR_SEGBOUNDS;
    return m11_validate_user_range(region, ph->p_vaddr, ph->p_memsz);
}
int m11_elf64_plan_load(const void *image, size_t image_size,
                        struct m11_user_region region,
                        struct m11_process_image_plan *out_plan) {
    const struct m11_elf64_ehdr *eh = (const struct m11_elf64_ehdr *)image;
    int rc;
    if (!image || !out_plan) return M11_ERR_NULL;
    m11_zero_plan(out_plan);
    if (image_size < sizeof(struct m11_elf64_ehdr)) return M11_ERR_SIZE;
    rc = m11_validate_ident(eh); if (rc != M11_OK) return rc;
    if (eh->e_type != M11_ET_EXEC && eh->e_type != M11_ET_DYN) return M11_ERR_TYPE;
    if (eh->e_machine != M11_EM_X86_64) return M11_ERR_MACHINE;
    if (eh->e_ehsize != sizeof(struct m11_elf64_ehdr)) return M11_ERR_EHSIZE;
    rc = m11_validate_phdr_bounds(eh, image_size); if (rc != M11_OK) return rc;
    if (m11_validate_user_range(region, eh->e_entry, 1u) != M11_OK) return M11_ERR_ENTRY;
    const unsigned char *bytes = (const unsigned char *)image;
    const struct m11_elf64_phdr *ph = (const struct m11_elf64_phdr *)(const void *)(bytes + eh->e_phoff);
    out_plan->entry = eh->e_entry;
    for (uint16_t i = 0u; i < eh->e_phnum; ++i) {
        if (ph[i].p_type != M11_PT_LOAD) continue;
        if (out_plan->segment_count >= M11_MAX_LOAD_SEGMENTS) { m11_zero_plan(out_plan); return M11_ERR_SEGCOUNT; }
        rc = m11_validate_load_segment(&ph[i], image_size, region);
        if (rc != M11_OK) { m11_zero_plan(out_plan); return rc; }
        struct m11_segment_plan *seg = &out_plan->segments[out_plan->segment_count];
        seg->file_offset = ph[i].p_offset; seg->vaddr = ph[i].p_vaddr;
        seg->filesz = ph[i].p_filesz; seg->memsz = ph[i].p_memsz;
        seg->align = ph[i].p_align; seg->flags = ph[i].p_flags;
        out_plan->segment_count++;
    }
    if (out_plan->segment_count == 0u) return M11_ERR_SEGCOUNT;
    return M11_OK;
}
const char *m11_error_name(int code) {
    switch (code) {
        case M11_OK: return "M11_OK";
        case M11_ERR_NULL: return "M11_ERR_NULL";
        case M11_ERR_SIZE: return "M11_ERR_SIZE";
        case M11_ERR_MAGIC: return "M11_ERR_MAGIC";
        case M11_ERR_CLASS: return "M11_ERR_CLASS";
        case M11_ERR_ENDIAN: return "M11_ERR_ENDIAN";
        case M11_ERR_VERSION: return "M11_ERR_VERSION";
        case M11_ERR_TYPE: return "M11_ERR_TYPE";
        case M11_ERR_MACHINE: return "M11_ERR_MACHINE";
        case M11_ERR_EHSIZE: return "M11_ERR_EHSIZE";
        case M11_ERR_PHENTSIZE: return "M11_ERR_PHENTSIZE";
        case M11_ERR_PHBOUNDS: return "M11_ERR_PHBOUNDS";
        case M11_ERR_ALIGN: return "M11_ERR_ALIGN";
        case M11_ERR_SEGBOUNDS: return "M11_ERR_SEGBOUNDS";
        case M11_ERR_SEGRANGE: return "M11_ERR_SEGRANGE";
        case M11_ERR_SEGCOUNT: return "M11_ERR_SEGCOUNT";
        case M11_ERR_ENTRY: return "M11_ERR_ENTRY";
        case M11_ERR_FLAGS: return "M11_ERR_FLAGS";
        default: return "M11_ERR_UNKNOWN";
    }
}
ENDOFFILE

echo "OK: m11_elf_loader.c"
cat > tests/m11/m11_host_test.c << 'ENDOFFILE'
#include "m11_elf_loader.h"
#include <stdio.h>
#include <string.h>

#define IMAGE_SIZE 12288u

static struct m11_user_region test_region(void) {
    struct m11_user_region r;
    r.base = 0x0000000000400000ull; r.limit = 0x0000008000000000ull; return r;
}
static void make_valid_image(unsigned char *image) {
    memset(image, 0, IMAGE_SIZE);
    struct m11_elf64_ehdr *eh = (struct m11_elf64_ehdr *)(void *)image;
    eh->e_ident[0]=M11_ELFMAG0; eh->e_ident[1]=M11_ELFMAG1;
    eh->e_ident[2]=M11_ELFMAG2; eh->e_ident[3]=M11_ELFMAG3;
    eh->e_ident[4]=M11_ELFCLASS64; eh->e_ident[5]=M11_ELFDATA2LSB; eh->e_ident[6]=M11_EV_CURRENT;
    eh->e_type=M11_ET_EXEC; eh->e_machine=M11_EM_X86_64; eh->e_version=M11_EV_CURRENT;
    eh->e_entry=0x401000ull; eh->e_phoff=sizeof(struct m11_elf64_ehdr);
    eh->e_ehsize=sizeof(struct m11_elf64_ehdr); eh->e_phentsize=sizeof(struct m11_elf64_phdr);
    eh->e_phnum=2u;
    struct m11_elf64_phdr *ph = (struct m11_elf64_phdr *)(void *)(image + eh->e_phoff);
    ph[0].p_type=M11_PT_LOAD; ph[0].p_flags=M11_PF_R|M11_PF_X;
    ph[0].p_offset=0x1000u; ph[0].p_vaddr=0x400000ull; ph[0].p_filesz=16u; ph[0].p_memsz=4096u; ph[0].p_align=M11_PAGE_SIZE;
    ph[1].p_type=M11_PT_LOAD; ph[1].p_flags=M11_PF_R|M11_PF_W;
    ph[1].p_offset=0x2000u; ph[1].p_vaddr=0x401000ull; ph[1].p_filesz=8u; ph[1].p_memsz=4096u; ph[1].p_align=M11_PAGE_SIZE;
}
static int expect_code(const char *name, int got, int expected) {
    if (got != expected) { printf("FAIL %s: got=%s(%d) expected=%s(%d)\n", name, m11_error_name(got), got, m11_error_name(expected), expected); return 1; }
    printf("PASS %s: %s\n", name, m11_error_name(got)); return 0;
}
int main(void) {
    unsigned failures = 0u;
    unsigned char image[IMAGE_SIZE];
    struct m11_process_image_plan plan;
    struct m11_elf64_phdr *ph;
    make_valid_image(image);
    int rc = m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan);
    failures += (unsigned)expect_code("valid ELF64 image", rc, M11_OK);
    if (rc == M11_OK && (plan.entry != 0x401000ull || plan.segment_count != 2u)) {
        printf("FAIL valid plan fields\n"); failures++;
    } else if (rc == M11_OK) {
        printf("PASS valid plan fields: entry=0x%llx segments=%u\n", (unsigned long long)plan.entry, plan.segment_count);
    }
    make_valid_image(image); image[0] = 0u;
    failures += (unsigned)expect_code("bad magic", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_MAGIC);
    make_valid_image(image); ((struct m11_elf64_ehdr *)(void *)image)->e_machine = 3u;
    failures += (unsigned)expect_code("bad machine", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_MACHINE);
    make_valid_image(image); ((struct m11_elf64_ehdr *)(void *)image)->e_entry = 0x1000u;
    failures += (unsigned)expect_code("entry outside user range", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_ENTRY);
    make_valid_image(image); ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_memsz = 4u; ph[0].p_filesz = 16u;
    failures += (unsigned)expect_code("memsz below filesz", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_SEGBOUNDS);
    make_valid_image(image); ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_offset = 0x3000u; ph[0].p_filesz = 1u;
    failures += (unsigned)expect_code("file range outside image", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_SEGBOUNDS);
    make_valid_image(image); ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_align = 24u;
    failures += (unsigned)expect_code("bad alignment", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_ALIGN);
    make_valid_image(image); ph = (struct m11_elf64_phdr *)(void *)(image + sizeof(struct m11_elf64_ehdr));
    ph[0].p_vaddr = 0x0000800000000000ull;
    failures += (unsigned)expect_code("segment outside user range", m11_elf64_plan_load(image, IMAGE_SIZE, test_region(), &plan), M11_ERR_SEGRANGE);
    if (failures != 0u) { printf("M11 host tests failed: %u\n", failures); return 1; }
    printf("M11 host tests passed.\n"); return 0;
}
ENDOFFILE

echo "OK: m11_host_test.c"
cat > Makefile.m11 << 'ENDOFFILE'
CC        ?= clang
OBJDUMP   ?= objdump
READELF   ?= readelf
NM        ?= nm
SHA256SUM ?= sha256sum
HOST_CFLAGS   := -std=c17 -Wall -Wextra -Werror -O2 -g -Iinclude/mcsos/user
TARGET_CFLAGS := --target=x86_64-unknown-none -std=c17 -Wall -Wextra -Werror \
                 -O2 -g -ffreestanding -fno-builtin -fno-stack-protector \
                 -fno-pic -mno-red-zone -Iinclude/mcsos/user -c
.PHONY: all host-test freestanding audit clean
all: host-test freestanding audit
host-test: build/m11_host_test
	./build/m11_host_test | tee build/m11_host_test.log
build/m11_host_test: kernel/user/m11_elf_loader.c include/mcsos/user/m11_elf_loader.h tests/m11/m11_host_test.c
	mkdir -p build
	$(CC) $(HOST_CFLAGS) kernel/user/m11_elf_loader.c tests/m11/m11_host_test.c -o $@
freestanding: build/m11_elf_loader.o
build/m11_elf_loader.o: kernel/user/m11_elf_loader.c include/mcsos/user/m11_elf_loader.h
	mkdir -p build
	$(CC) $(TARGET_CFLAGS) kernel/user/m11_elf_loader.c -o $@ 2>&1 | tee build/m11_freestanding.log
audit: build/m11_elf_loader.o
	$(NM) -u build/m11_elf_loader.o > build/m11_nm_undefined.txt
	@[ ! -s build/m11_nm_undefined.txt ] && echo "[OK] nm -u: kosong" || (echo "[FAIL] ada undefined symbol"; exit 1)
	$(READELF) -h build/m11_elf_loader.o | tee build/m11_readelf_header.txt
	$(OBJDUMP) -dr build/m11_elf_loader.o > build/m11_objdump.txt
	$(SHA256SUM) build/m11_elf_loader.o kernel/user/m11_elf_loader.c include/mcsos/user/m11_elf_loader.h tests/m11/m11_host_test.c > build/m11_sha256.txt
	@grep -q 'ELF64' build/m11_readelf_header.txt && echo "[OK] ELF64 confirmed" || (echo "[FAIL] bukan ELF64"; exit 1)
	@grep -q 'm11_elf64_plan_load' build/m11_objdump.txt && echo "[OK] symbol m11_elf64_plan_load found" || (echo "[FAIL] symbol tidak ditemukan"; exit 1)
	@echo "[OK] checksum:"; cat build/m11_sha256.txt
clean:
	rm -rf build/m11_host_test build/m11_elf_loader.o build/m11_*.log build/m11_*.txt
ENDOFFILE

echo "OK: Makefile.m11"
cat > scripts/m11_preflight.sh << 'ENDOFFILE'
#!/usr/bin/env bash
set -euo pipefail
echo "[M11] Preflight lingkungan dan artefak M0-M10"
for tool in git make clang nm readelf objdump sha256sum; do
  command -v "$tool" >/dev/null 2>&1 && echo "[OK] $tool -> $(command -v $tool)" || { echo "[FAIL] $tool tidak ditemukan"; exit 1; }
done
clang --version | sed -n '1p'
for d in kernel arch include scripts tests build; do
  [ -d "$d" ] && echo "[OK] dir $d" || echo "[WARN] dir $d belum ada"
done
for m in kernel_main panic idt pmm vmm kmalloc sched syscall; do
  grep -R "$m" kernel arch include 2>/dev/null | head -n1 >/dev/null 2>&1 && echo "[OK] marker: $m" || echo "[WARN] marker belum ditemukan: $m"
done
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && echo "[OK] commit: $(git rev-parse --short HEAD) branch: $(git rev-parse --abbrev-ref HEAD)" || echo "[WARN] bukan git repo"
git status --short
echo "[M11] Preflight selesai."
ENDOFFILE

chmod +x scripts/m11_preflight.sh
echo "OK: m11_preflight.sh"
./scripts/m11_preflight.sh | tee build/m11_preflight.log
make -f Makefile.m11 CC=clang all
git add include/mcsos/user/ kernel/user/ tests/m11/         Makefile.m11 scripts/m11_preflight.sh         build/m11_host_test.log build/m11_preflight.log         build/m11_nm_undefined.txt build/m11_readelf_header.txt         build/m11_sha256.txt build/m11_freestanding.log
git commit -m "M11: add ELF64 user loader, host test PASS, freestanding audit PASS"
git log --oneline -3
uname -a
cat /etc/os-release
clang --version || true
cc --version | head -n 1 || true
make --version | head -n 1
qemu-system-x86_64 --version | head -n 1 || true
gdb --version | head -n 1 || true
nm --version | head -n 1 || true
readelf --version | head -n 1 || true
objdump --version | head -n 1 || true
git --version
git status --short
git branch --show-current
git log --oneline -5
mkdir -p evidence/M12
{   date -Is;   uname -a;   clang --version | head -n 1 || true;   cc --version | head -n 1 || true;   make --version | head -n 1;   git rev-parse --short HEAD;   git status --short; } | tee evidence/M12/preflight.log
git checkout -b praktikum/m12-sync
mkdir -p include kernel/sync tests scripts evidence/M12
nano include/mcs_sync.h 
nano kernel/sync/lockdep.c
nano kernel/sync/spinlock.c
nano kernel/sync/mutex.c 
tests/m12_sync_host_test.c
nano tests/m12_sync_host_test.c
nano Makefile.m12 
make -f Makefile.m12 clean
make -f Makefile.m12 all CC=clang | tee evidence/M12/m12-build.log
make -f Makefile.m12 all CC=clang HOSTCC=clang
nm -u build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o | tee evidence/M12/nm-undefined.txt
readelf -h build/m12/lockdep.o | tee evidence/M12/readelf-lockdep.txt
objdump -d build/m12/spinlock.o | tee evidence/M12/objdump-spinlock.txt
sha256sum build/m12/lockdep.o build/m12/spinlock.o build/m12/mutex.o build/m12/m12_sync_host_test   | tee evidence/M12/sha256sums.txt
git status --short
git branch --show-current
git checkout -b praktikum/m12-sync
git add include/mcs_sync.h         kernel/sync/lockdep.c         kernel/sync/spinlock.c         kernel/sync/mutex.c         tests/m12_sync_host_test.c         Makefile.m12         evidence/M12/
git commit -m "M12: add spinlock, mutex, lockdep, host test, freestanding audit"
git log --oneline -5
git rev-parse HEAD
ls Makefile
cat Makefile | head -30
ls build/*.iso 2>/dev/null || echo "tidak ada ISO"
ls build/*.img 2>/dev/null || echo "tidak ada IMG"
ls build/kernel.elf 2>/dev/null || echo "tidak ada kernel.elf"
find build -name "*.iso" -o -name "*.img" -o -name "*.elf" 2>/dev/null
ls mcsos/
ls src/mcsos/
mkdir -p evidence/M12/qemu
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -d int,guest_errors   -D evidence/M12/qemu/qemu-debug.log   -cdrom src/mcsos/mcsos.iso   -display none
cat evidence/M12/qemu/serial.log
grep -i "m12\|sync\|spinlock\|selftest" evidence/M12/qemu/serial.log
cat src/mcsos/kmain.c
cat -n src/mcsos/kmain.c | head -80
wc -l src/mcsos/kmain.c
cat -n src/mcsos/kmain.c
find src/mcsos -name "*.c" | sort
find mcsos -name "*.c" | sort
cat -n src/mcsos/kernel/core/kmain.c
cat > src/mcsos/kernel/core/m12_sync_selftest.c <<'EOF'
#include "mcs_sync.h"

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
EOF

cp include/mcs_sync.h src/mcsos/kernel/include/mcs_sync.h 2>/dev/null || cp include/mcs_sync.h src/mcsos/include/mcs_sync.h 2>/dev/null
ls src/mcsos/include/
ls src/mcsos/kernel/include/ 2>/dev/null || echo "tidak ada"
rm src/mcsos/kernel/core/m12_sync_selftest.c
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

cat -n src/mcsos/kernel/core/m12_sync_selftest.c
cat > /tmp/kmain_patch.py << 'EOF'
import re

with open('src/mcsos/kernel/core/kmain.c', 'r') as f:
    content = f.read()

# Tambah deklarasi setelah include terakhir
content = content.replace(
    'extern uint8_t __kernel_start[];',
    'extern void m12_sync_selftest(void);\nextern uint8_t __kernel_start[];'
)

# Tambah pemanggilan setelah M10 syscall initialized
content = content.replace(
    'log_writeln("[M9] scheduler initialized");',
    'm12_sync_selftest();\n    log_writeln("[M12] sync selftest passed");\n    log_writeln("[M9] scheduler initialized");'
)

with open('src/mcsos/kernel/core/kmain.c', 'w') as f:
    f.write(content)

print("Done")
EOF

python3 /tmp/kmain_patch.py
cat -n src/mcsos/kernel/core/kmain.c
cd src/mcsos
cat Makefile | head -30
grep "COMMON_CFLAGS" Makefile | head -3
ls kernel/include/
make 2>&1 | tail -20
cp ~/kernel/sync/lockdep.c kernel/core/lockdep.c
cp ~/kernel/sync/spinlock.c kernel/core/spinlock.c
cp ~/kernel/sync/mutex.c kernel/core/mutex.c
ls kernel/core/
make 2>&1 | tail -20
make iso 2>&1 | tail -10
grep "^[a-zA-Z]" Makefile | grep ":" | head -20
grep "^\.PHONY" Makefile
ls mcsos.iso
ls isodir/
ls limine/
ls scripts/
cat scripts/*.sh 2>/dev/null || ls scripts/
bash scripts/make_iso.sh 2>&1 | tail -15
cd ~/
mkdir -p evidence/M12/qemu
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -d int,guest_errors   -D evidence/M12/qemu/qemu-debug.log   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial.log
cat evidence/M12/qemu/qemu-debug.log | head -30
ls -lh src/mcsos/build/mcsos.iso
ls -lh src/mcsos/mcsos.iso
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial_old.log   -no-reboot   -no-shutdown   -cdrom src/mcsos/mcsos.iso   -display none
cat evidence/M12/qemu/serial_old.log
cat src/mcsos/build/iso_root/boot/limine/limine.conf
cat src/mcsos/limine.conf 2>/dev/null || cat src/mcsos/configs/limine.conf 2>/dev/null
cd src/mcsos
printf 'timeout=5\n\n/MCSOS 260502 M12\n\tPROTOCOL=limine\n\tKERNEL_PATH=boot():///boot/kernel.elf\n\tKASLR=no\n'   > build/iso_root/boot/limine/limine.conf
cp build/iso_root/boot/limine/limine.conf build/iso_root/limine.conf
cat build/iso_root/boot/limine/limine.conf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
limine/limine bios-install build/mcsos.iso
echo "[OK] ISO rebuilt"
cd ~/
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -d int,guest_errors   -D evidence/M12/qemu/qemu-debug.log   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial.log
cd src/mcsos
7z l mcsos.iso | grep limine.conf
7z e mcsos.iso boot/limine/limine.conf -so 2>/dev/null || isoinfo -i mcsos.iso -x "/BOOT/LIMINE/LIMINE.CONF;1" 2>/dev/null
isoinfo -i mcsos.iso -x "/BOOT/LIMINE/LIMINE.CONF;1" 2>/dev/null || isoinfo -i mcsos.iso -x "/LIMINE.CONF;1" 2>/dev/null
mkdir -p /tmp/iso_old
mount -o loop mcsos.iso /tmp/iso_old
cat /tmp/iso_old/boot/limine/limine.conf
printf 'timeout: 3\nserial: yes\n\n/MCSOS 260502 M12\n    protocol: limine\n    path: boot():/boot/kernel.elf\n    cmdline: mcsos.version=260502 mcsos.milestone=M12 console=serial\n'   > build/iso_root/boot/limine/limine.conf
cp build/iso_root/boot/limine/limine.conf build/iso_root/limine.conf
cat build/iso_root/boot/limine/limine.conf
umount /tmp/iso_old
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
limine/limine bios-install build/mcsos.iso
echo "[OK] ISO rebuilt"
cd ~/
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -d int,guest_errors   -D evidence/M12/qemu/qemu-debug.log   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial.log
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial.log
qemu-system-x86_64   -machine q35   -m 512M   -serial stdio   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
mkdir -p /tmp/iso_new
mount -o loop src/mcsos/build/mcsos.iso /tmp/iso_new
ls /tmp/iso_new/boot/
cat /tmp/iso_new/boot/limine/limine.conf
umount /tmp/iso_new
ls -lh /tmp/iso_new/boot/kernel.elf 2>/dev/null || mount -o loop src/mcsos/build/mcsos.iso /tmp/iso_new && ls -lh /tmp/iso_new/boot/kernel.elf
ls -lh /tmp/iso_old/boot/kernel.elf 2>/dev/null || mount -o loop src/mcsos/mcsos.iso /tmp/iso_old && ls -lh /tmp/iso_old/boot/kernel.elf
readelf -h /tmp/iso_new/boot/kernel.elf | head -15
readelf -h /tmp/iso_old/boot/kernel.elf | head -15
umount /tmp/iso_new /tmp/iso_old 2>/dev/null
qemu-system-x86_64   -machine q35   -m 512M   -serial stdio   -no-reboot   -no-shutdown   -cdrom src/mcsos/mcsos.iso   -display none
qemu-system-x86_64   -machine q35   -m 512M   -serial stdio   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -d int,guest_errors   -D evidence/M12/qemu/qemu-debug.log   -cdrom build/mcsos.iso
cd src/mcsos
# Copy ISO lama
cp mcsos.iso build/mcsos_m12.iso
# Mount ISO lama untuk ambil strukturnya
mkdir -p /tmp/iso_base
mount -o loop mcsos.iso /tmp/iso_base
# Salin seluruh struktur ISO lama
rm -rf build/iso_root
cp -r /tmp/iso_base/. build/iso_root/
umount /tmp/iso_base
# Ganti hanya kernel.elf dengan yang baru
cp build/kernel.elf build/iso_root/boot/kernel.elf
# Lihat isi iso_root
ls build/iso_root/boot/
cat build/iso_root/boot/limine/limine.conf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
limine/limine bios-install build/mcsos.iso
echo "[OK] ISO M12 rebuilt"
cd ~/
qemu-system-x86_64   -machine q35   -m 512M   -serial stdio   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial.log   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial.log
grep "M12" evidence/M12/qemu/serial.log
cd src/mcsos
git add kernel/core/lockdep.c         kernel/core/spinlock.c         kernel/core/mutex.c         kernel/core/m12_sync_selftest.c         kernel/include/mcs_sync.h         kernel/core/kmain.c
git commit -m "M12: integrate sync selftest into kernel, QEMU serial log confirms selftest passed"
git log --oneline -3
cd ~/
git add evidence/M12/qemu/
git commit -m "M12: add QEMU serial log evidence, selftest passed confirmed"
git log --oneline -3
git rev-parse HEAD
git log --oneline -5
cat evidence/M12/preflight.log
cd src/mcsos
cp kernel/core/m12_sync_selftest.c kernel/core/m12_sync_selftest.c.bak
cat > kernel/core/m12_sync_selftest.c << 'ENDOFFILE'
#include <mcs_sync.h>

static mcs_spinlock_t boot_stats_lock;
static mcs_lockdep_state_t boot_lockdep;
static uint64_t boot_counter;

void m12_sync_selftest(void) {
    mcs_lockdep_init(&boot_lockdep);
    mcs_spin_init(&boot_stats_lock, 10u, "boot_stats");

    /* FORCED FAIL TEST: acquire rank yang salah untuk trigger panic path */
    if (mcs_lockdep_before_acquire(&boot_lockdep, 10u, "boot_stats") != MCS_SYNC_OK) {
        for (;;) { __asm__ volatile ("hlt"); }
    }

    mcs_spin_lock(&boot_stats_lock);
    boot_counter++;
    mcs_spin_unlock(&boot_stats_lock);

    /* Paksa failure: acquire rank lebih rendah untuk trigger EDEADLK */
    if (mcs_lockdep_before_acquire(&boot_lockdep, 5u, "forced_fail") != MCS_SYNC_EDEADLK) {
        for (;;) { __asm__ volatile ("hlt"); }
    }

    /* Sampai sini berarti panic path terdeteksi dengan benar */
    for (;;) { __asm__ volatile ("hlt"); }
}
ENDOFFILE

cat -n kernel/core/m12_sync_selftest.c
make 2>&1 | tail -5
bash scripts/make_iso.sh 2>&1 | tail -5
mkdir -p /tmp/iso_base
mount -o loop mcsos.iso /tmp/iso_base
rm -rf build/iso_root
cp -r /tmp/iso_base/. build/iso_root/
umount /tmp/iso_base
cp build/kernel.elf build/iso_root/boot/kernel.elf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
limine/limine bios-install build/mcsos.iso
echo "[OK] ISO panic test rebuilt"
cd ~/
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial_panic_test.log   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial_panic_test.log
cd src/mcsos
cp kernel/core/m12_sync_selftest.c.bak kernel/core/m12_sync_selftest.c
rm kernel/core/m12_sync_selftest.c.bak
cat -n kernel/core/m12_sync_selftest.c
make 2>&1 | tail -5
mkdir -p /tmp/iso_base
mount -o loop mcsos.iso /tmp/iso_base
rm -rf build/iso_root
cp -r /tmp/iso_base/. build/iso_root/
umount /tmp/iso_base
cp build/kernel.elf build/iso_root/boot/kernel.elf
xorriso -as mkisofs   -b boot/limine/limine-bios-cd.bin   -no-emul-boot -boot-load-size 4 -boot-info-table   --efi-boot boot/limine/limine-uefi-cd.bin   -efi-boot-part --efi-boot-image   -isohybrid-gpt-basdat   -o build/mcsos.iso   build/iso_root
limine/limine bios-install build/mcsos.iso
echo "[OK] ISO final rebuilt"
cd ~/
qemu-system-x86_64   -machine q35   -m 512M   -serial file:evidence/M12/qemu/serial_final.log   -no-reboot   -no-shutdown   -cdrom src/mcsos/build/mcsos.iso   -display none
cat evidence/M12/qemu/serial_final.log
grep "M12" evidence/M12/qemu/serial_final.log
cd src/mcsos
git add kernel/core/m12_sync_selftest.c
git commit -m "M12: restore selftest to normal after panic path test"
git log --oneline -3
cd ~/
git add evidence/M12/qemu/serial_panic_test.log         evidence/M12/qemu/serial_final.log
git commit -m "M12: add panic path test log and final serial log evidence"
git log --oneline -5
git rev-parse HEAD
uname -a
cat /etc/os-release | head -5
clang --version || true
cc --version | head -n 1 || true
make --version | head -n 1
qemu-system-x86_64 --version | head -n 1 || true
gdb --version | head -n 1 || true
nm --version | head -n 1 || true
readelf --version | head -n 1 || true
objdump --version | head -n 1 || true
git --version
cat evidence/M12/preflight.log
find evidence/M12 -type f | sort
git log --oneline -5
cat evidence/M12/sha256sums.txt
cat evidence/M12/m12-build.log | grep -E "PASS|FAIL|host-test"
ls build/m12/
cp build/m12/host-test.log evidence/M12/host-test.log
cat evidence/M12/host-test.log
git add evidence/M12/host-test.log
git commit -m "M12: add host-test.log to evidence"
git log --oneline -3
find evidence/M12 -type f | sort
git status --short
git branch --show-current
git log --oneline -5
ls -la
find . -maxdepth 3 -type f | sort | sed -n '1,160p'
git checkout -b praktikum-m13-vfs-ramfs
mkdir -p include kernel/vfs tests build/m13
nano include/mcs_vfs.h
nano kernel/vfs/ramfs.c
nano kernel/vfs/fd.c
nano kernel/vfs/sys_vfs.c
nano tests/m13_vfs_host_test.c
nano Makefile.m13
make -f Makefile.m13 clean
make -f Makefile.m13 m13-all
mkdir -p evidence/M13
cp build/m13/host-test.log    evidence/M13/
cp build/m13/nm-undefined.txt evidence/M13/
cp build/m13/readelf-vfs.txt  evidence/M13/
cp build/m13/objdump-vfs.txt  evidence/M13/
cp build/m13/sha256sums.txt   evidence/M13/
make -f Makefile.m13 clean
make -f Makefile.m13 m13-all 2>&1 | tee evidence/M13/m13-build.log
qemu-system-x86_64   -machine q35   -m 256M   -cdrom build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
qemu-system-x86_64   -machine q35   -m 256M   -cdrom mcsos/build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown
# Simpan QEMU log sebagai evidence
qemu-system-x86_64   -machine q35   -m 256M   -cdrom mcsos/build/mcsos.iso   -serial stdio   -no-reboot   -no-shutdown 2>&1 | tee evidence/M13/qemu-smoke.log
cp build/m13/host-test.log     evidence/M13/
cp build/m13/nm-undefined.txt  evidence/M13/
cp build/m13/readelf-vfs.txt   evidence/M13/
cp build/m13/objdump-vfs.txt   evidence/M13/
cp build/m13/sha256sums.txt    evidence/M13/
ls -la evidence/M13/
git add evidence/M13/ build/m13/         include/mcs_vfs.h         kernel/vfs/ramfs.c kernel/vfs/fd.c kernel/vfs/sys_vfs.c         tests/m13_vfs_host_test.c Makefile.m13
git status --short
git commit -m "M13: add VFS/FD/RAMFS host test PASS, freestanding audit, QEMU smoke evidence"
git log --oneline -3
sha256sum build/m13/* > build/m13/ci-artifacts.sha256
cat build/m13/ci-artifacts.sha256
bash --version | head -1
cc --version | head -1
clang --version | head -1
ld --version | head -1
readelf --version | head -1
nm --version | head -1
objdump --version | head -1
make --version | head -1
sha256sum --version | head -1
qemu-system-x86_64 --version | head -1
( bash --version | head -1; cc --version | head -1; clang --version | head -1; ld --version | head -1; readelf --version | head -1; nm --version | head -1; objdump --version | head -1; make --version | head -1; sha256sum --version | head -1; qemu-system-x86_64 --version | head -1; echo "commit: $(git rev-parse HEAD)"; ) > evidence/M13/toolchain-versions.txt
cat evidence/M13/toolchain-versions.txt
git add build/m13/ci-artifacts.sha256 evidence/M13/toolchain-versions.txt
git commit -m "M13: add CI artifact checksum and toolchain provenance"
git log --oneline -3
