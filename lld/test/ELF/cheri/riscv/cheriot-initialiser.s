# REQUIRES: riscv
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK-DAG: error: {{.*}}:(.cheriot_initialiser.2): initialiser must be a compartment export that takes no arguments and disables interrupts
# CHECK-DAG: error: {{.*}}:(.cheriot_initialiser.3): initialiser must be
# CHECK-DAG: error: {{.*}}:(.cheriot_initialiser.4): initialiser must be
# CHECK-DAG: error: {{.*}}:(.cheriot_initialiser.5): initialiser section size (4) must be a multiple of the record size (8)

.section .compartment_export_table,"a"
valid:
.word 0x10000000
one_argument:
.word 0x11000000
interrupts_enabled:
.word 0x08000000

.section .cheriot_initialiser.1,"a"
.word valid, 0
.section .cheriot_initialiser.2,"a"
.word one_argument, 0
.section .cheriot_initialiser.3,"a"
.word interrupts_enabled, 0
.section .cheriot_initialiser.4,"a"
.word 0x1234, 0
.section .cheriot_initialiser.5,"a"
.word valid
