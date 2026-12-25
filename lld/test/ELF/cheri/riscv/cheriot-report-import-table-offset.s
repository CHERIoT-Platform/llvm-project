# REQUIRES: riscv
# RUN: rm -rf %t && split-file %s %t && cd %t
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -filetype=obj a.s -o a.o
# RUN: ld.lld -T lds a.o -o /dev/null --compartment-report=- | FileCheck %s

# CHECK: "start": 4096

#--- lds
SECTIONS {
  .sealed_objects : { BYTE(0) }
  test_code : {
    *(.compartment_sealing_keys)
    *(.compartment_import_table)
  }
}

#--- a.s
## Privileged compartments have their sealing keys before the import table.
.section .compartment_sealing_keys,"a"
.zero 8

.section .compartment_import_table,"a"
## Switcher entry.
.word 0, 0
.word 0x1000, 4
