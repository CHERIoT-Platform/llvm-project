# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK: error: {{.*}}: imports non-existent sealed object at {{.*}}:(.sealed_objects)+0x8
# CHECK: error: {{.*}}: import of sealed object 'object' has length 24, but the object has length 16
# CHECK: error: {{.*}}: sealed object 'small' is smaller than its header

.section .sealed_objects,"a"
.type object, @object
.size object, 16
object:
.zero 16
.type small, @object
.size small, 4
small:
.zero 4

.section .compartment_import_table,"a"
.word object, 16
.word object + 8, 16
.word object, 24
.word small, 4
