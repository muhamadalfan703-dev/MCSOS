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
