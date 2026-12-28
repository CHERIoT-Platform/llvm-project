# REQUIRES: riscv
# RUN: echo "SECTIONS { .thread_config : { SHORT(0) . += 18; } }" > %t.lds
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld -T %t.lds %t.o -o /dev/null --compartment-report=/dev/null 2>&1 | FileCheck %s

# CHECK: error: Thread section size does not match the thread count
