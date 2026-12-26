# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK: error: {{.*}}:(.compartment_export_table): sealing key export 'marked_function' has non-zero function fields

.section .compartment_export_table,"a"
.zero 20
.word 0x10000140
.word 0x20000000
.type marked_function, @object
.size marked_function, 4
marked_function:
.word 0x30000140
