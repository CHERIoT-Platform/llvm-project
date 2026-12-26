# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:
# RUN: not ld.lld -r %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK-DAG: error: {{.*}}:(.compartment_export_table): export table size (25) must be a multiple of the entry size (4)
# CHECK-DAG: error: {{.*}}:(.compartment_exports): export table size (5) must be a multiple of the entry size (4)
# CHECK-DAG: error: {{.*}}:(.compartment_exports.f): export table size (6) must be a multiple of the entry size (4)

.section .compartment_export_table,"a"
.zero 25

.section .compartment_exports,"aR",@progbits
.zero 5

.section .compartment_exports.f,"aR",@progbits
.zero 6
