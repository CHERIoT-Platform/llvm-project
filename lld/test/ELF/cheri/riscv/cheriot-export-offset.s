# REQUIRES: riscv
# RUN: llvm-mc -filetype=obj -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot %s -o %t.o
# RUN: not ld.lld --defsym=start=1 --defsym=near=65536 --defsym=far=65537 %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK: error: {{.*}}:(.compartment_export_table): offset 65536 of exported function 'far' does not fit in 16 bits

.section .compartment_export_table,"a"
.half near - start
.half far - start
