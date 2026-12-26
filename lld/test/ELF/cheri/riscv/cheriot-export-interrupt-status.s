# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: echo "SECTIONS { .compartment_export_tables : { *(.compartment_export_table) } }" > %t.lds
# RUN: not ld.lld -T %t.lds %t.o -o /dev/null --compartment-report=/dev/null 2>&1 | FileCheck %s

# CHECK: error: {{.*}}:(function): export has an invalid interrupt status

.section .compartment_export_table,"a"
.zero 20
.type function, @object
.size function, 4
function:
.word 0x18000000
