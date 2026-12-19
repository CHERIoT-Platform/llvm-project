; RUN: split-file %s %t
; RUN: not llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -o /dev/null %t/masked-vle.ll 2>&1 | FileCheck %s --check-prefix=ERR-UNSUP
; RUN: not llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+v,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -o /dev/null %t/vle64.ll 2>&1 | FileCheck %s --check-prefix=ERR-UNSUP
; RUN: not llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -o /dev/null %t/vlm.ll 2>&1 | FileCheck %s --check-prefix=ERR-UNSUP
; RUN: not llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -o /dev/null %t/vlse.ll 2>&1 | FileCheck %s --check-prefix=ERR-UNSUP
; RUN: not llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -o /dev/null %t/addrspace-mismatch.ll 2>&1 | FileCheck %s --check-prefix=ERR-MISMATCH
; RUN: not llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheri -target-abi=ilp32e \
; RUN:   -o /dev/null %t/addrspace-mismatch-noncap.ll 2>&1 | FileCheck %s --check-prefix=ERR-MISMATCH

; ERR-UNSUP: LLVM ERROR: Unsupported RVV memory intrinsic in CHERI pure-capability mode
; ERR-MISMATCH: LLVM ERROR: RVV load/store pointer address space does not match CHERI pure-capability mode

;--- masked-vle.ll
target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
define <vscale x 2 x i32> @f(<vscale x 2 x i32> %p, ptr addrspace(200) %ptr, <vscale x 2 x i1> %m, i32 %vl) addrspace(200) {
  %r = call <vscale x 2 x i32> @llvm.riscv.vle.mask.nxv2i32.p200.i32(<vscale x 2 x i32> %p, ptr addrspace(200) %ptr, <vscale x 2 x i1> %m, i32 %vl, i32 3)
  ret <vscale x 2 x i32> %r
}

;--- vle64.ll
target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
define <vscale x 1 x i64> @f(ptr addrspace(200) %ptr, i32 %vl) addrspace(200) {
  %r = call <vscale x 1 x i64> @llvm.riscv.vle.nxv1i64.p200.i32(<vscale x 1 x i64> poison, ptr addrspace(200) %ptr, i32 %vl)
  ret <vscale x 1 x i64> %r
}

;--- vlm.ll
target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
define <vscale x 2 x i1> @f(ptr addrspace(200) %ptr, i32 %vl) addrspace(200) {
  %r = call <vscale x 2 x i1> @llvm.riscv.vlm.nxv2i1.p200.i32(ptr addrspace(200) %ptr, i32 %vl)
  ret <vscale x 2 x i1> %r
}

;--- vlse.ll
target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
define <vscale x 2 x i32> @f(ptr addrspace(200) %ptr, i32 %stride, i32 %vl) addrspace(200) {
  %r = call <vscale x 2 x i32> @llvm.riscv.vlse.nxv2i32.p200.i32(<vscale x 2 x i32> poison, ptr addrspace(200) %ptr, i32 %stride, i32 %vl)
  ret <vscale x 2 x i32> %r
}

;--- addrspace-mismatch.ll
target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
define <vscale x 2 x i32> @f(ptr %ptr, i32 %vl) addrspace(200) {
  %r = call <vscale x 2 x i32> @llvm.riscv.vle.nxv2i32.p0.i32(<vscale x 2 x i32> poison, ptr %ptr, i32 %vl)
  ret <vscale x 2 x i32> %r
}

;--- addrspace-mismatch-noncap.ll
target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128"
define <vscale x 2 x i32> @f(ptr addrspace(200) %ptr, i32 %vl) {
  %r = call <vscale x 2 x i32> @llvm.riscv.vle.nxv2i32.p200.i32(<vscale x 2 x i32> poison, ptr addrspace(200) %ptr, i32 %vl)
  ret <vscale x 2 x i32> %r
}
