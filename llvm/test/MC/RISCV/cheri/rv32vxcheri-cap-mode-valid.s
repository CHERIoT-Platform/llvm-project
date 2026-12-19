# RUN: llvm-mc -triple=riscv32 -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -show-encoding < %s \
# RUN:     | FileCheck -check-prefixes=CHECK-ASM,CHECK-INST,CHECK-ALIAS %s
# RUN: llvm-mc -triple=riscv32 -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -riscv-no-aliases -show-encoding < %s \
# RUN:     | FileCheck -check-prefixes=CHECK-ASM,CHECK-INST,CHECK-NOALIAS %s
# RUN: llvm-mc -filetype=obj -triple=riscv32 -mattr=+e,+m,+f,+c,+zve32f,+xcheriot < %s \
# RUN:     | llvm-objdump --mattr=+e,+m,+f,+c,+zve32f,+xcheriot -d - \
# RUN:     | FileCheck -check-prefixes=CHECK-INST,CHECK-ALIAS %s
# RUN: llvm-mc -filetype=obj -triple=riscv32 -mattr=+e,+m,+f,+c,+zve32f,+xcheriot < %s \
# RUN:     | llvm-objdump --mattr=+e,+m,+f,+c,+zve32f,+xcheriot -M no-aliases -d - \
# RUN:     | FileCheck -check-prefixes=CHECK-INST,CHECK-NOALIAS %s

## Same test again with integer ABI register names ((a0) / 0(a0)) coerced to YGPR.
# RUN: sed -e 's/(ca0)/(a0)/g' < %s > %t.s
# RUN: llvm-mc -triple=riscv32 -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -show-encoding < %t.s \
# RUN:     | FileCheck -check-prefixes=CHECK-ASM,CHECK-INST,CHECK-ALIAS %s
# RUN: llvm-mc -filetype=obj -triple=riscv32 -mattr=+e,+m,+f,+c,+zve32f,+xcheriot < %t.s \
# RUN:     | llvm-objdump --mattr=+e,+m,+f,+c,+zve32f,+xcheriot -d - \
# RUN:     | FileCheck -check-prefixes=CHECK-INST,CHECK-ALIAS %s

# Unit-stride loads and stores: (ca0), 0(ca0), plus v0.t spot-check.
# CHECK-INST: vle8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x05,0x02]
vle8.v v8, (ca0)

# CHECK-INST: vle16.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x54,0x05,0x02]
vle16.v v8, 0(ca0)

# CHECK-INST: vle32.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x64,0x05,0x02]
vle32.v v8, (ca0)

# CHECK-INST: vle32.v v8, (a0), v0.t
# CHECK-ASM-SAME: encoding: [0x07,0x64,0x05,0x00]
vle32.v v8, 0(ca0), v0.t

# CHECK-INST: vse8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x04,0x05,0x02]
vse8.v v8, (ca0)

# CHECK-INST: vse16.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x54,0x05,0x02]
vse16.v v8, 0(ca0)

# CHECK-INST: vse32.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x64,0x05,0x02]
vse32.v v8, (ca0)

# CHECK-INST: vse32.v v8, (a0), v0.t
# CHECK-ASM-SAME: encoding: [0x27,0x64,0x05,0x00]
vse32.v v8, 0(ca0), v0.t

# Whole-register loads (canonical vl*re8.v and vl*r.v aliases).
# CHECK-ALIAS: vl1r.v v8, (a0)
# CHECK-NOALIAS: vl1re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0x02]
vl1re8.v v8, (ca0)

# CHECK-ALIAS: vl2r.v v8, (a0)
# CHECK-NOALIAS: vl2re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0x22]
vl2re8.v v8, 0(ca0)

# CHECK-ALIAS: vl4r.v v8, (a0)
# CHECK-NOALIAS: vl4re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0x62]
vl4re8.v v8, (ca0)

# CHECK-ALIAS: vl8r.v v8, (a0)
# CHECK-NOALIAS: vl8re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0xe2]
vl8re8.v v8, 0(ca0)

# CHECK-ALIAS: vl1r.v v8, (a0)
# CHECK-NOALIAS: vl1re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0x02]
vl1r.v v8, (ca0)

# CHECK-ALIAS: vl2r.v v8, (a0)
# CHECK-NOALIAS: vl2re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0x22]
vl2r.v v8, 0(ca0)

# CHECK-ALIAS: vl4r.v v8, (a0)
# CHECK-NOALIAS: vl4re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0x62]
vl4r.v v8, (ca0)

# CHECK-ALIAS: vl8r.v v8, (a0)
# CHECK-NOALIAS: vl8re8.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x07,0x04,0x85,0xe2]
vl8r.v v8, 0(ca0)

# Whole-register stores.
# CHECK-INST: vs1r.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x04,0x85,0x02]
vs1r.v v8, (ca0)

# CHECK-INST: vs2r.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x04,0x85,0x22]
vs2r.v v8, 0(ca0)

# CHECK-INST: vs4r.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x04,0x85,0x62]
vs4r.v v8, (ca0)

# CHECK-INST: vs8r.v v8, (a0)
# CHECK-ASM-SAME: encoding: [0x27,0x04,0x85,0xe2]
vs8r.v v8, 0(ca0)
