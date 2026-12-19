; RUN: llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -verify-machineinstrs -o - %s | FileCheck %s
; RUN: llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zfbfmin,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -verify-machineinstrs -o - %s | FileCheck %s --check-prefix=CHECK-BF16

target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"

; Scalar i32 <-> f32 conversions emit hardware fcvt.*, never libcalls.
define float @uitofp_i32_f32(i32 %x) addrspace(200) nounwind {
; CHECK-LABEL: uitofp_i32_f32:
; CHECK:       fcvt.s.wu fa5, a0
; CHECK-NOT:   ccall
entry:
  %r = uitofp i32 %x to float
  ret float %r
}

define float @sitofp_i32_f32(i32 %x) addrspace(200) nounwind {
; CHECK-LABEL: sitofp_i32_f32:
; CHECK:       fcvt.s.w fa5, a0
; CHECK-NOT:   ccall
entry:
  %r = sitofp i32 %x to float
  ret float %r
}

define i32 @fptosi_f32_i32(float %x) addrspace(200) nounwind {
; CHECK-LABEL: fptosi_f32_i32:
; CHECK:       fcvt.w.s a0, fa5, rtz
; CHECK-NOT:   ccall
entry:
  %r = fptosi float %x to i32
  ret i32 %r
}

define i32 @fptoui_f32_i32(float %x) addrspace(200) nounwind {
; CHECK-LABEL: fptoui_f32_i32:
; CHECK:       fcvt.wu.s a0, fa5, rtz
; CHECK-NOT:   ccall
entry:
  %r = fptoui float %x to i32
  ret i32 %r
}

; Scalar bf16 -> f32 under +zfbfmin (no assertion in lowerVectorFPExtendOrRound).
define float @bf16_to_f32(bfloat %x) addrspace(200) nounwind {
; CHECK-BF16-LABEL: bf16_to_f32:
; CHECK-BF16:       fcvt.s.bf16
entry:
  %r = fpext bfloat %x to float
  ret float %r
}

; Bare-metal soft f64 (incl. strict FP) and i64 div libcalls use CallingConv::C (ct.ccall).
define double @sitofp_i32_f64(i32 %x) addrspace(200) nounwind {
; CHECK-LABEL: sitofp_i32_f64:
; CHECK:       ct.ccall __floatsidf
entry:
  %r = sitofp i32 %x to double
  ret double %r
}

define i32 @fptoui_f64_i32(double %x) addrspace(200) nounwind {
; CHECK-LABEL: fptoui_f64_i32:
; CHECK:       ct.ccall __fixunsdfsi
entry:
  %r = fptoui double %x to i32
  ret i32 %r
}

define double @strict_uitofp_i32_f64(i32 %x) addrspace(200) nounwind strictfp {
; CHECK-LABEL: strict_uitofp_i32_f64:
; CHECK:       ct.ccall __floatunsidf
entry:
  %r = call double @llvm.experimental.constrained.uitofp.f64.i32(i32 %x, metadata !"round.tonearest", metadata !"fpexcept.ignore") #0
  ret double %r
}

define i32 @strict_fptosi_f64_i32(double %x) addrspace(200) nounwind strictfp {
; CHECK-LABEL: strict_fptosi_f64_i32:
; CHECK:       ct.ccall __fixdfsi
entry:
  %r = call i32 @llvm.experimental.constrained.fptosi.i32.f64(double %x, metadata !"fpexcept.ignore") #0
  ret i32 %r
}

define i64 @udiv_i64_libcall(i64 %a, i64 %b) addrspace(200) nounwind {
; CHECK-LABEL: udiv_i64_libcall:
; CHECK:       ct.ccall __udivdi3
entry:
  %r = udiv i64 %a, %b
  ret i64 %r
}

attributes #0 = { strictfp }
