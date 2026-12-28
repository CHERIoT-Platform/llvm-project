# RUN: llvm-mc -filetype=obj -triple=riscv32 -mattr=+xcheri %s -o - \
# RUN:     | llvm-readelf -r -x .data - | FileCheck %s --check-prefixes=CHECK,RV32
# RUN: llvm-mc -filetype=obj -triple=riscv64 -mattr=+xcheri %s -o - \
# RUN:     | llvm-readelf -r -x .data - | FileCheck %s --check-prefixes=CHECK,RV64

## Constants defined after use.
# CHECK:     There are no relocations in this file.
# RV32:      0x00000000 fcffffff 00000000 00000000 00000000
# RV64:      0x00000000 fcffffff ffffffff 00000000 00000000
# RV64-NEXT: 0x00000010 00000000 00000000 00000000 00000000

.data
.chericap a - b
.chericap a - a
a:
.word 0
b:
