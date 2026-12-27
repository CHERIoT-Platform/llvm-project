# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK: error: {{.*}}:(.sealed_objects+0x8): sealing type is not a sealing key export
# CHECK: error: {{.*}}:(.sealed_objects+0x10): sealing type is not a sealing key export

.section .compartment_export_table,"a"
.zero 20
key:
.word 0x20000000
.word 0

.section .sealed_objects,"a"
.word key, 0
.word key + 1, 0
.word key + 4, 0
