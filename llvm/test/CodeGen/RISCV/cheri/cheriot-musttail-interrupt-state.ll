; RUN: not llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot -target-abi cheriot -mattr=+xcheri,+xcheripurecap %s -o /dev/null 2>&1 | FileCheck %s

; CHECK: cannot perform a musttail call that changes the interrupt state

declare void @callee() addrspace(200) "interrupt-state"="disabled"

define void @caller() addrspace(200) {
  musttail call void @callee()
  ret void
}
