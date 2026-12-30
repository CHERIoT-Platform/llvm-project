; RUN: sed 's/CC/cheriot_librarycallcc/' %s | not --crash llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot -target-abi cheriot -mattr=+xcheri,+xcheripurecap -o /dev/null 2>&1 | FileCheck %s
; RUN: sed 's/CC/cheriot_compartmentcallcc/' %s | not --crash llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot -target-abi cheriot -mattr=+xcheri,+xcheripurecap -o /dev/null 2>&1 | FileCheck %s

; CHECK: failed to perform tail call elimination on a call site marked musttail

declare CC void @callee() addrspace(200)

define CC void @caller() addrspace(200) {
  musttail call CC void @callee()
  ret void
}
