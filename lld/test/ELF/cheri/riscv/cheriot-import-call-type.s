# REQUIRES: riscv
# RUN: rm -rf %t && split-file %s %t && cd %t
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj a.s -o a.o
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj b.s -o b.o
# RUN: not ld.lld a.o b.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK: error: {{.*}}: imports library function '__library_export_a_g' as cross-compartment call
# CHECK: error: {{.*}}: imports compartment function '__export_b_f' as library call

#--- a.s
.section .compartment_import_table,"a"
.word __library_export_b_g + 1, 0
.word __export_b_f + 1, 0
## Allowed for a file's own exports.
.word __export_a_f + 1, 0
.word __library_export_a_g, 0

.section .compartment_export_table,"a"
__export_a_f:
.word 0
__library_export_a_g:
.word 0

#--- b.s
.section .compartment_export_table,"a"
.globl __export_b_f, __library_export_b_g
__export_b_f:
.word 0
__library_export_b_g:
.word 0
