# REQUIRES: riscv
# RUN: rm -rf %t && split-file %s %t && cd %t
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj a.s -o a.o
# RUN: touch report.json
# RUN: not ld.lld -T lds a.o -o /dev/null --compartment-report=report.json 2>&1 | FileCheck %s
# RUN: not ls report.json

# CHECK: error: {{.*}}: import of sealed object 'object' has length 1, but the object has length 4
# CHECK: error: {{.*}}: sealed object 'object' is smaller than its header

#--- lds
SECTIONS {
  .compartment_export_tables : { *(.compartment_export_table) }
  .sealed_objects : { *(.sealed_objects) }
  test_code : { *(.compartment_import_table) }
}

#--- a.s
.section .compartment_export_table,"a"
.zero 20
.type __export.sealing_type.test.key, @object
.size __export.sealing_type.test.key, 4
__export.sealing_type.test.key:
.word 0x20000000

.section .sealed_objects,"a"
.type object, @object
.size object, 4
object:
.word __export.sealing_type.test.key

.section .compartment_import_table,"a"
## Switcher entry.
.word 0, 0
.word object, 1
.word object, 4
