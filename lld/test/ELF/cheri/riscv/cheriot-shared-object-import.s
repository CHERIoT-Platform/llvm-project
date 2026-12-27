# REQUIRES: riscv
## Reject oversized shared object imports that reach the top of the address space.

# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null -Ttext=0x20000 \
# RUN:   --section-start=.compartment_import_table=0x30000 \
# RUN:   --section-start=__cheriot_shared_object_section_foo=0xfffffff0 2>&1 | \
# RUN:   FileCheck %s --implicit-check-not=error:

# CHECK: error: {{.*}}: import refers to address range 0xfffffff0 to 0x100000000, which extends past the end of shared object 'foo'

.section .compartment_import_table,"a"
.word foo, 8
.word foo, 16

.section __cheriot_shared_object_section_foo,"aw"
foo:
.zero 8
