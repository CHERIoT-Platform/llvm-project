; RUN: llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -verify-machineinstrs -o - %s | FileCheck %s
; RUN: llc -mtriple=riscv32-unknown-unknown \
; RUN:   -mattr=+e,+m,+f,+c,+zve32f,+xcheriot -target-abi=cheriot-baremetal \
; RUN:   -filetype=obj -o - %s | llvm-objdump -d --mattr=+e,+m,+f,+c,+zve32f,+xcheriot - \
; RUN:   | FileCheck %s --check-prefix=CHECK-OBJ

target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"

declare void @ext_call() addrspace(200)
declare void @use_ptr(ptr addrspace(200)) addrspace(200)

; 1. Unit-stride vle/vse across eew = 8, 16, 32 and MF4..M8.
define void @vle_vse_e8_mf4(ptr addrspace(200) %in, ptr addrspace(200) %out, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: vle_vse_e8_mf4:
; CHECK:       vsetvli zero, a2, e8, mf4, ta, ma
; CHECK-NEXT:  vle8.v v8, (a0)
; CHECK-NEXT:  vse8.v v8, (a1)
; CHECK-NEXT:  ct.cret
; CHECK-OBJ-LABEL: <vle_vse_e8_mf4>:
; CHECK-OBJ:       vle8.v v8, (a0)
; CHECK-OBJ:       vse8.v v8, (a1)
entry:
  %v = call <vscale x 2 x i8> @llvm.riscv.vle.nxv2i8.p200.i32(<vscale x 2 x i8> poison, ptr addrspace(200) %in, i32 %vl)
  call void @llvm.riscv.vse.nxv2i8.p200.i32(<vscale x 2 x i8> %v, ptr addrspace(200) %out, i32 %vl)
  ret void
}

define void @vle_vse_e16_m4(ptr addrspace(200) %in, ptr addrspace(200) %out, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: vle_vse_e16_m4:
; CHECK:       vsetvli zero, a2, e16, m4, ta, ma
; CHECK-NEXT:  vle16.v v8, (a0)
; CHECK-NEXT:  vse16.v v8, (a1)
; CHECK-NEXT:  ct.cret
entry:
  %v = call <vscale x 16 x i16> @llvm.riscv.vle.nxv16i16.p200.i32(<vscale x 16 x i16> poison, ptr addrspace(200) %in, i32 %vl)
  call void @llvm.riscv.vse.nxv16i16.p200.i32(<vscale x 16 x i16> %v, ptr addrspace(200) %out, i32 %vl)
  ret void
}

define void @vle_vse_e32_m8(ptr addrspace(200) %in, ptr addrspace(200) %out, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: vle_vse_e32_m8:
; CHECK:       vsetvli zero, a2, e32, m8, ta, ma
; CHECK-NEXT:  vle32.v v8, (a0)
; CHECK-NEXT:  vse32.v v8, (a1)
; CHECK-NEXT:  ct.cret
; CHECK-OBJ-LABEL: <vle_vse_e32_m8>:
; CHECK-OBJ:       vle32.v v8, (a0)
; CHECK-OBJ:       vse32.v v8, (a1)
entry:
  %v = call <vscale x 16 x float> @llvm.riscv.vle.nxv16f32.p200.i32(<vscale x 16 x float> poison, ptr addrspace(200) %in, i32 %vl)
  call void @llvm.riscv.vse.nxv16f32.p200.i32(<vscale x 16 x float> %v, ptr addrspace(200) %out, i32 %vl)
  ret void
}

; 2. vsetvlmax unit-stride load/store (stays PseudoCVLE/PseudoCVSE, not whole-reg).
define void @vle_vse_vlmax(ptr addrspace(200) %in, ptr addrspace(200) %out) addrspace(200) nounwind {
; CHECK-LABEL: vle_vse_vlmax:
; CHECK:       vsetvli a2, zero, e32, m1, ta, ma
; CHECK-NEXT:  vle32.v v8, (a0)
; CHECK-NEXT:  vse32.v v8, (a1)
; CHECK-NEXT:  ct.cret
entry:
  %v = call <vscale x 2 x float> @llvm.riscv.vle.nxv2f32.p200.i32(<vscale x 2 x float> poison, ptr addrspace(200) %in, i32 -1)
  call void @llvm.riscv.vse.nxv2f32.p200.i32(<vscale x 2 x float> %v, ptr addrspace(200) %out, i32 -1)
  ret void
}

; 3. Generic cPTR vector load/store SDNodes.
define void @generic_vec_load_store(ptr addrspace(200) %in, ptr addrspace(200) %out) addrspace(200) nounwind {
; CHECK-LABEL: generic_vec_load_store:
; CHECK:       vsetvli a2, zero, e32, m2, ta, ma
; CHECK-NEXT:  vle32.v v8, (a0)
; CHECK-NEXT:  vse32.v v8, (a1)
; CHECK-NEXT:  ct.cret
entry:
  %v = load <vscale x 4 x float>, ptr addrspace(200) %in, align 16
  store <vscale x 4 x float> %v, ptr addrspace(200) %out, align 16
  ret void
}

; 4. VL == 1 scalar splat-load bailout (must use pure-cap cflw + vfmv, never integer vle).
define void @splat_load_vl1(ptr addrspace(200) %scalar_ptr, ptr addrspace(200) %out) addrspace(200) nounwind {
; CHECK-LABEL: splat_load_vl1:
; CHECK:       cflw fa5, 0(a0)
; CHECK-NOT:   vle32.v
; CHECK:       vfmv.s.f
; CHECK:       vse32.v
entry:
  %s = load float, ptr addrspace(200) %scalar_ptr, align 4
  %v = call <vscale x 2 x float> @llvm.riscv.vfmv.s.f.nxv2f32.i32(<vscale x 2 x float> poison, float %s, i32 1)
  call void @llvm.riscv.vse.nxv2f32.p200.i32(<vscale x 2 x float> %v, ptr addrspace(200) %out, i32 1)
  ret void
}

; 5. VSETVLI SEW/LMUL ratio elision: e32,m8 -> vle16 (e16,m4, same ratio 4) needs no extra vsetvli.
define void @vsetvli_ratio_elision(ptr addrspace(200) %in32, ptr addrspace(200) %in16, ptr addrspace(200) %out16, ptr addrspace(200) %out32, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: vsetvli_ratio_elision:
; CHECK:       vsetvli zero, a4, e32, m8, ta, ma
; CHECK-NEXT:  vle32.v
; CHECK-NOT:   vsetvli
; CHECK:       vle16.v
; CHECK-NOT:   vsetvli
; CHECK:       vse16.v
; CHECK-NOT:   vsetvli
; CHECK:       vse32.v
entry:
  %v32 = call <vscale x 16 x float> @llvm.riscv.vle.nxv16f32.p200.i32(<vscale x 16 x float> poison, ptr addrspace(200) %in32, i32 %vl)
  %v16 = call <vscale x 16 x i16> @llvm.riscv.vle.nxv16i16.p200.i32(<vscale x 16 x i16> poison, ptr addrspace(200) %in16, i32 %vl)
  call void @llvm.riscv.vse.nxv16i16.p200.i32(<vscale x 16 x i16> %v16, ptr addrspace(200) %out16, i32 %vl)
  call void @llvm.riscv.vse.nxv16f32.p200.i32(<vscale x 16 x float> %v32, ptr addrspace(200) %out32, i32 %vl)
  ret void
}

; 6. VLOptimizer VL narrowing on PseudoCVLE32: VLMAX load fed only to narrow vfadd narrows to %vl.
define void @vlopt_narrow_vle(ptr addrspace(200) %a, ptr addrspace(200) %b, ptr addrspace(200) %out, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: vlopt_narrow_vle:
; CHECK:       vsetvli zero, a3, e32, m2, ta, ma
; CHECK-NOT:   vsetvli {{.*}}, zero
; CHECK:       vle32.v
; CHECK:       vle32.v
; CHECK:       vfadd.vv
; CHECK:       vse32.v
entry:
  %va = call <vscale x 4 x float> @llvm.riscv.vle.nxv4f32.p200.i32(<vscale x 4 x float> poison, ptr addrspace(200) %a, i32 -1)
  %vb = call <vscale x 4 x float> @llvm.riscv.vle.nxv4f32.p200.i32(<vscale x 4 x float> poison, ptr addrspace(200) %b, i32 -1)
  %vc = call <vscale x 4 x float> @llvm.riscv.vfadd.nxv4f32.nxv4f32.i32(<vscale x 4 x float> poison, <vscale x 4 x float> %va, <vscale x 4 x float> %vb, i32 7, i32 %vl)
  call void @llvm.riscv.vse.nxv4f32.p200.i32(<vscale x 4 x float> %vc, ptr addrspace(200) %out, i32 %vl)
  ret void
}

; 7. Forced VR..VRM8 spills in VLA (vlenb) mode: must use vsNr.v/vlNre8.v + csrr vlenb + ct.cincoffset sp.
define void @spill_vla_vrm8(ptr addrspace(200) %in, ptr addrspace(200) %out, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: spill_vla_vrm8:
; CHECK:       csrr [[VLENB:.*]], vlenb
; CHECK:       slli [[SCALED:.*]], [[VLENB]], 3
; CHECK:       neg [[NEG:.*]], [[SCALED]]
; CHECK:       ct.cincoffset sp, sp, [[NEG]]
; CHECK:       vs8r.v
; CHECK:       ct.ccall ext_call
; CHECK:       vl8r.v
; CHECK:       ct.cincoffset sp, sp,
; CHECK:       ct.cret
; CHECK-OBJ-LABEL: <spill_vla_vrm8>:
; CHECK-OBJ:       vs8r.v
; CHECK-OBJ:       vl8r.v
entry:
  %v = call <vscale x 16 x float> @llvm.riscv.vle.nxv16f32.p200.i32(<vscale x 16 x float> poison, ptr addrspace(200) %in, i32 %vl)
  call void @ext_call()
  call void @llvm.riscv.vse.nxv16f32.p200.i32(<vscale x 16 x float> %v, ptr addrspace(200) %out, i32 %vl)
  ret void
}

; 8. Forced VR/VRM2/VRM4 spills in fixed-VLEN (vscale_range(2,2) => VLEN=128) mode.
define void @spill_fixed_vlen_all_lmuls(ptr addrspace(200) %in1, ptr addrspace(200) %in2, ptr addrspace(200) %in4, ptr addrspace(200) %out1, ptr addrspace(200) %out2, ptr addrspace(200) %out4, i32 %vl) addrspace(200) nounwind vscale_range(2,2) {
; CHECK-LABEL: spill_fixed_vlen_all_lmuls:
; CHECK-NOT:   vlenb
; CHECK-DAG:   vs1r.v
; CHECK-DAG:   vs2r.v
; CHECK-DAG:   vs4r.v
; CHECK:       ct.ccall ext_call
; CHECK-DAG:   vl1r.v
; CHECK-DAG:   vl2r.v
; CHECK-DAG:   vl4r.v
; CHECK:       ct.cret
entry:
  %v1 = call <vscale x 2 x float> @llvm.riscv.vle.nxv2f32.p200.i32(<vscale x 2 x float> poison, ptr addrspace(200) %in1, i32 %vl)
  %v2 = call <vscale x 4 x float> @llvm.riscv.vle.nxv4f32.p200.i32(<vscale x 4 x float> poison, ptr addrspace(200) %in2, i32 %vl)
  %v4 = call <vscale x 8 x float> @llvm.riscv.vle.nxv8f32.p200.i32(<vscale x 8 x float> poison, ptr addrspace(200) %in4, i32 %vl)
  call void @ext_call()
  call void @llvm.riscv.vse.nxv2f32.p200.i32(<vscale x 2 x float> %v1, ptr addrspace(200) %out1, i32 %vl)
  call void @llvm.riscv.vse.nxv4f32.p200.i32(<vscale x 4 x float> %v2, ptr addrspace(200) %out2, i32 %vl)
  call void @llvm.riscv.vse.nxv8f32.p200.i32(<vscale x 8 x float> %v4, ptr addrspace(200) %out4, i32 %vl)
  ret void
}

; 9. Spilled vfmv.f.s must NOT fold into integer-base flw.
define float @spilled_vfmv_f_s(ptr addrspace(200) %in, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: spilled_vfmv_f_s:
; CHECK:       vs1r.v
; CHECK:       ct.ccall ext_call
; CHECK-NOT:   flw fa0,
; CHECK:       vl1r.v
; CHECK:       vfmv.f.s
entry:
  %v = call <vscale x 2 x float> @llvm.riscv.vle.nxv2f32.p200.i32(<vscale x 2 x float> poison, ptr addrspace(200) %in, i32 %vl)
  call void @ext_call()
  %f = call float @llvm.riscv.vfmv.f.s.nxv2f32(<vscale x 2 x float> %v)
  ret float %f
}

; 10. > 2 KiB local buffer (4 KiB S_buf[1024]) + RVV spill under RV32E.
define void @large_buffer_plus_rvv_spill(ptr addrspace(200) %in, ptr addrspace(200) %out, i32 %vl) addrspace(200) nounwind {
; CHECK-LABEL: large_buffer_plus_rvv_spill:
; CHECK-NOT:   add sp,
; CHECK:       ct.cincoffset sp, sp,
; CHECK:       vs8r.v
; CHECK:       ct.ccall use_ptr
; CHECK:       vl8r.v
; CHECK:       vse32.v
; CHECK:       ct.cincoffset sp, sp,
; CHECK:       ct.cret
entry:
  %buf = alloca [1024 x float], align 4, addrspace(200)
  %v = call <vscale x 16 x float> @llvm.riscv.vle.nxv16f32.p200.i32(<vscale x 16 x float> poison, ptr addrspace(200) %in, i32 %vl)
  call void @use_ptr(ptr addrspace(200) %buf)
  call void @llvm.riscv.vse.nxv16f32.p200.i32(<vscale x 16 x float> %v, ptr addrspace(200) %out, i32 %vl)
  ret void
}
