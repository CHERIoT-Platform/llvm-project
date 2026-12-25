# REQUIRES: riscv

# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld --unresolved-symbols=ignore-all --fatal-warnings %t.o -o /dev/null 2>&1 | \
# RUN:   FileCheck %s --implicit-check-not=error:

# CHECK: error: cap_reloc against undefined symbol: foo

.data
.p2align 3
.globl _start
_start:
.chericap foo
