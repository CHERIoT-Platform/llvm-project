; RUN: llc --mtriple=riscv32-unknown-cheriotrtos --mcpu=cheriot --target-abi=cheriot < %s | FileCheck %s

; CHECK-NOT: prefetch
define void @f(ptr addrspace(200) %p) addrspace(200) {
  call void @llvm.prefetch.p200(ptr addrspace(200) %p, i32 0, i32 3, i32 1)
  ret void
}
