# REQUIRES: riscv
# RUN: llvm-mc --triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o %t.o
# RUN: not ld.lld %t.o -o /dev/null 2>&1 | FileCheck %s

# CHECK:      error: {{.*}}.o:(.text+0x0): could not find R_RISCV_CHERIOT1_COMPARTMENT_CODE_HI relocation for nohi
# CHECK-NEXT: error: {{.*}}.o:(.text+0x8): store to read-only symbol hi

nohi:
  ct.clw a1, %cheriot_compartment_lo_i(nohi)(a0)
hi:
  ct.auipcc a0, %cheriot_compartment_hi(hi)
  ct.csw a1, %cheriot_compartment_lo_s(hi)(a0)
