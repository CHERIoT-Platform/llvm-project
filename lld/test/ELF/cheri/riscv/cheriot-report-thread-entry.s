# REQUIRES: riscv
# RUN: rm -rf %t && split-file %s %t && cd %t
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj a.s -o a.o
# RUN: not ld.lld -T lds a.o -o /dev/null --compartment-report=/dev/null 2>&1 | \
# RUN:   FileCheck %s --implicit-check-not="not a valid export"

# CHECK: error: Entry point for thread 1 refers to address 0x10015, which is not a valid export

#--- lds
SECTIONS {
  .compartment_export_tables 0x10000 : { *(.compartment_export_table) }
  .thread_config : {
    SHORT(2)
    SHORT(0) LONG(__export_test__Z5entryv) . += 12;
    SHORT(0) LONG(__export_test__Z5entryv + 1) . += 12;
  }
}

#--- a.s
.section .compartment_export_table,"a"
.zero 20
.globl __export_test__Z5entryv
.type __export_test__Z5entryv, @object
.size __export_test__Z5entryv, 4
__export_test__Z5entryv:
.word 0
