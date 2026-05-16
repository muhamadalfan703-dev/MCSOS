SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

.PHONY: help meta check smoke qemu-version proof qemu-probe repro test clean distclean tree

BUILD_DIR := build
SMOKE_DIR := smoke

help:
	@echo "MCSOS Makefile - M0 + M1 targets:"
	@echo "  make smoke        - build freestanding smoke object (M0)"
	@echo "  make qemu-version - check QEMU version (M0)"
	@echo "  make tree         - show repository structure"
	@echo "  make meta         - collect host and toolchain metadata"
	@echo "  make check        - verify required tools and repository path"
	@echo "  make proof        - build freestanding x86_64 ELF proof"
	@echo "  make qemu-probe   - verify QEMU machine and OVMF availability"
	@echo "  make repro        - run reproducibility check for proof artifact"
	@echo "  make test         - run all M1 checks"
	@echo "  make clean        - remove generated proof output"
	@echo "  make distclean    - remove all generated build output"

smoke:
	@mkdir -p \$(BUILD_DIR)/smoke
	clang --target=x86_64-unknown-none \
	  -ffreestanding \
	  -fno-stack-protector \
	  -fno-pic \
	  -mno-red-zone \
	  -mno-mmx -mno-sse -mno-sse2 \
	  -Wall -Wextra -Werror \
	  -std=c17 \
	  -c \$(SMOKE_DIR)/freestanding.c \
	  -o \$(BUILD_DIR)/smoke/freestanding.o
	readelf -h \$(BUILD_DIR)/smoke/freestanding.o | tee \$(BUILD_DIR)/smoke/readelf-header.txt
	objdump -drwC \$(BUILD_DIR)/smoke/freestanding.o | tee \$(BUILD_DIR)/smoke/objdump.txt >/dev/null
	file \$(BUILD_DIR)/smoke/freestanding.o | tee \$(BUILD_DIR)/smoke/file.txt

qemu-version:
	@qemu-system-x86_64 --version
	@echo "QEMU exists. M0 does not boot a kernel image."

tree:
	@tree -a -L 3

meta:
	@./tools/scripts/collect_meta.sh

check:
	@./tools/scripts/check_toolchain.sh

proof:
	@./tools/scripts/proof_compile.sh

qemu-probe:
	@./tools/scripts/qemu_probe.sh

repro:
	@./tools/scripts/repro_check.sh

test: meta check proof qemu-probe repro
	@echo "OK: M1 test suite passed"

clean:
	@rm -rf \$(BUILD_DIR)/proof \$(BUILD_DIR)/repro \$(BUILD_DIR)/smoke
	@echo "OK: cleaned build outputs"

distclean:
	@rm -rf \$(BUILD_DIR)
	@echo "OK: removed all build output"
