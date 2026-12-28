# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null --compartment-report=/dev/null 2>&1 | \
# RUN:   FileCheck %s --implicit-check-not="not a valid export"

# CHECK: error: Entry point for thread 1 refers to address 0x{{.*}}, which is not a valid export

.section .compartment_export_tables,"a"
.zero 20
.type __export_test__Z5entryv, @object
.size __export_test__Z5entryv, 4
__export_test__Z5entryv:
.word 0

.section .thread_config,"a"
.short 2
.short 0
.word __export_test__Z5entryv
.zero 12
.short 0
.word __export_test__Z5entryv + 1
.zero 12
