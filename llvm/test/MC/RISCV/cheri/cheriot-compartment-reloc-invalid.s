# RUN: not llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj %s -o /dev/null 2>&1 \
# RUN:     | FileCheck %s

# CHECK-COUNT-5: error: operand must be a symbol or label, not a constant
ct.auipcc a0, %cheriot_compartment_code_hi(1)
ct.auipcc.data a0, %cheriot_compartment_data_hi(1)
ct.clw a0, %cheriot_compartment_lo_i(0)(a0)
ct.csw a0, %cheriot_compartment_lo_s(1)(a0)
ct.csetbounds a0, a0, %cheriot_compartment_size(1)
