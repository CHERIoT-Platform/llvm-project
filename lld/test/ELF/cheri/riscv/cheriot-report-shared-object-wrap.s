# REQUIRES: riscv
## Reject oversized shared object imports that reach the top of the address space.

# RUN: rm -rf %t && split-file %s %t && cd %t
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj a.s -o a.o
# RUN: not ld.lld -T lds a.o -o /dev/null --compartment-report=report.json 2>&1 | \
# RUN:   FileCheck %s --implicit-check-not=error:

# CHECK: error: Shared object import from compartment 'test' refers to address range 0xFFFFFFF0 to 0x100000000 which overlaps shared object foo

#--- lds
SECTIONS {
  .sealed_objects : { BYTE(0) }
  test_code : { *(.compartment_import_table) }
  . = 0xfffffff0;
  __shared_objects_start = .;
  __cheriot_shared_object_section_foo : { *(.foo) }
  __shared_objects_end = .;
}

#--- a.s
.section .compartment_import_table,"a"
## Switcher entry.
.word 0, 0
.word foo, 16

.section .foo,"aw"
foo:
.zero 8
