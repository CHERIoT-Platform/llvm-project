; RUN: llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot \
; RUN:   -target-abi=cheriot -mattr=+xcheriot -verify-machineinstrs \
; RUN:   %s -o - | FileCheck %s --check-prefixes=CHECK,DEFAULT
; RUN: llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot \
; RUN:   -target-abi=cheriot -mattr=+xcheriot,+cheriot-minimal-ccall-calleesaves \
; RUN:   -verify-machineinstrs %s -o - \
; RUN:   | FileCheck %s --check-prefixes=CHECK,MINIMAL
; RUN: llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot \
; RUN:   -target-abi=cheriot -mattr=+xcheriot,+cheriot-minimal-ccall-calleesaves \
; RUN:   -filetype=obj %s -o %t.o
; RUN: llvm-dwarfdump --eh-frame %t.o \
; RUN:   | FileCheck %s --check-prefix=DWARF

target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
target triple = "riscv32-unknown-cheriotrtos"

declare cheriot_compartmentcallcc i32 @other_comp(i32) addrspace(200) #1
declare cheriot_compartmentcallcc void @other_comp_void() addrspace(200) #1
declare cheriot_compartmentcallcc i32 @other_comp_b(i32) addrspace(200) #1
declare cheriot_compartmentcallcc i32 @other_comp_many(i32, i32, i32, i32, i32, i32, i32) addrspace(200) #1
declare cheriot_compartmentcallcc i32 @same_comp(i32) addrspace(200) #2
declare i32 @local_c_helper(i32) addrspace(200) #2
declare i32 @local_c_may_throw(i32) addrspace(200) #9
declare cheriot_librarycallcc i32 @lib_helper(i32) addrspace(200) #3
declare i32 @__gxx_personality_v0(...) addrspace(200)
declare ptr addrspace(200) @llvm.frameaddress.p200(i32 immarg)

; 1. Caller with 0 live values across a direct cross-compartment call:
; neither mode spills s0/s1.
define cheriot_compartmentcalleecc i32 @caller_0_live(i32 %x) addrspace(200) #0 {
; CHECK-LABEL: caller_0_live:
; CHECK-NOT: csc s0
; CHECK-NOT: csc s1
; CHECK: .compartment_switcher
; CHECK: cret
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  ret i32 %r
}

; 2. Caller with 1 live value across a direct cross-compartment call:
; DEFAULT keeps it in s0 (spilling s0 in prologue); MINIMAL spills/reloads on
; stack instead of relying on s0 preservation across the call.
define cheriot_compartmentcalleecc i32 @caller_1_live(i32 %a, i32 %b) addrspace(200) #0 {
; DEFAULT-LABEL: caller_1_live:
; DEFAULT: csc s0,
; DEFAULT: .compartment_switcher
; DEFAULT: clc s0,
; DEFAULT: cret
;
; MINIMAL-LABEL: caller_1_live:
; MINIMAL-NOT: csc s0,
; MINIMAL: csw
; MINIMAL: .compartment_switcher
; MINIMAL: clw
; MINIMAL-NOT: clc s0,
; MINIMAL: cret
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %a)
  %sum = add i32 %r, %b
  ret i32 %sum
}

; 3. Caller with 2 live values across a direct cross-compartment call:
; DEFAULT uses s0 and s1; MINIMAL spills both to stack slots (no csc s0/s1).
define cheriot_compartmentcalleecc i32 @caller_2_live(i32 %a, i32 %b, i32 %c) addrspace(200) #0 {
; DEFAULT-LABEL: caller_2_live:
; DEFAULT: csc s0,
; DEFAULT: csc s1,
; DEFAULT: .compartment_switcher
;
; MINIMAL-LABEL: caller_2_live:
; MINIMAL-NOT: csc s0,
; MINIMAL-NOT: csc s1,
; MINIMAL: .compartment_switcher
; MINIMAL-NOT: clc s0,
; MINIMAL-NOT: clc s1,
; MINIMAL: cret
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %a)
  %s1 = add i32 %r, %b
  %s2 = add i32 %s1, %c
  ret i32 %s2
}

; 4. Same-compartment direct call and indirect callback inherit CSR_CHERIOT_CCall.
define cheriot_compartmentcalleecc i32 @caller_same_comp(i32 %a, i32 %b) addrspace(200) #0 {
; DEFAULT-LABEL: caller_same_comp:
; DEFAULT: csc s0,
; DEFAULT: ccall same_comp
;
; MINIMAL-LABEL: caller_same_comp:
; MINIMAL-NOT: csc s0,
; MINIMAL: ccall same_comp
; MINIMAL-NOT: clc s0,
; MINIMAL: cret
entry:
  %r = call cheriot_compartmentcallcc i32 @same_comp(i32 %a)
  %sum = add i32 %r, %b
  ret i32 %sum
}

define cheriot_compartmentcalleecc i32 @caller_indirect_cb(ptr addrspace(200) %cb, i32 %a, i32 %b) addrspace(200) #0 {
; DEFAULT-LABEL: caller_indirect_cb:
; DEFAULT: csc s0,
; DEFAULT: .compartment_switcher
;
; MINIMAL-LABEL: caller_indirect_cb:
; MINIMAL-NOT: csc s0,
; MINIMAL: .compartment_switcher
; MINIMAL-NOT: clc s0,
; MINIMAL: cret
entry:
  %r = call cheriot_compartmentcallcc i32 %cb(i32 %a)
  %sum = add i32 %r, %b
  ret i32 %sum
}

; 5. Compartment callee using many live values at -O2 under Zca:
; DEFAULT must spill s0/s1 (or use t0-t2 before s0/s1); MINIMAL uses s0/s1
; without prologue spills and allocates compressible s0/s1 ahead of t0-t2.
define cheriot_compartmentcalleecc i32 @callee_uses_s0_s1(i32 %a0, i32 %a1, i32 %a2, i32 %a3, i32 %a4, i32 %a5) addrspace(200) #0 {
; DEFAULT-LABEL: callee_uses_s0_s1:
; DEFAULT: add t0, a0, a1
; DEFAULT-NEXT: sub t1, a1, a2
;
; MINIMAL-LABEL: callee_uses_s0_s1:
; MINIMAL-NOT: csc s0,
; MINIMAL-NOT: csc s1,
; MINIMAL: add s0, a0, a1
; MINIMAL-NEXT: sub s1, a1, a2
; MINIMAL: cret
entry:
  %v0 = add i32 %a0, %a1
  %v1 = sub i32 %a1, %a2
  %v2 = xor i32 %a2, %a3
  %v3 = mul i32 %a3, %a4
  %v4 = add i32 %a4, %a5
  %v5 = sub i32 %a5, %a0
  %v6 = xor i32 %v0, %v1
  %v7 = add i32 %v2, %v3
  %t0 = add i32 %v6, %v4
  %t1 = xor i32 %v7, %v5
  %t2 = add i32 %t0, %a0
  %t3 = xor i32 %t1, %a1
  %t4 = add i32 %t2, %a2
  %t5 = add i32 %t3, %a3
  %t6 = xor i32 %t4, %a4
  %t7 = add i32 %t5, %a5
  %res = add i32 %t6, %t7
  ret i32 %res
}

; 5b. Compartment callee with 8 live capabilities (YGPR) prefers compressible
; cs0/cs1 (s0/s1) ahead of t0-t2 without prologue spills under MINIMAL.
define cheriot_compartmentcalleecc void @callee_uses_cs0_cs1(ptr addrspace(200) %p0, ptr addrspace(200) %p1, ptr addrspace(200) %p2, ptr addrspace(200) %p3, ptr addrspace(200) %p4, ptr addrspace(200) %p5) addrspace(200) #0 {
; DEFAULT-LABEL: callee_uses_cs0_cs1:
; DEFAULT: clc t0, 0(a0)
; DEFAULT-NEXT: clc t1, 0(a1)
;
; MINIMAL-LABEL: callee_uses_cs0_cs1:
; MINIMAL-NOT: csc s0,
; MINIMAL-NOT: csc s1,
; MINIMAL: clc s0, 0(a0)
; MINIMAL-NEXT: clc s1, 0(a1)
; MINIMAL: cret
entry:
  %c0 = load volatile ptr addrspace(200), ptr addrspace(200) %p0, align 8
  %c1 = load volatile ptr addrspace(200), ptr addrspace(200) %p1, align 8
  store volatile ptr addrspace(200) %c0, ptr addrspace(200) %p2, align 8
  store volatile ptr addrspace(200) %c1, ptr addrspace(200) %p3, align 8
  store volatile ptr addrspace(200) %p0, ptr addrspace(200) %p4, align 8
  store volatile ptr addrspace(200) %p1, ptr addrspace(200) %p5, align 8
  ret void
}

; 6. Compartment callee calling a CallingConv::C helper under pressure at -O2:
; zero s0/s1 prologue spills under MINIMAL while preserving live values across
; the CallingConv::C call in s0/s1.
define cheriot_compartmentcalleecc i32 @callee_calls_c_pressure(i32 %a0, i32 %a1, i32 %a2, i32 %a3, i32 %a4, i32 %a5) addrspace(200) #0 {
; MINIMAL-LABEL: callee_calls_c_pressure:
; MINIMAL-NOT: csc s0,
; MINIMAL-NOT: csc s1,
; MINIMAL: ccall local_c_helper
; MINIMAL-NOT: clc s0,
; MINIMAL-NOT: clc s1,
; MINIMAL: cret
entry:
  %k0 = xor i32 %a1, %a2
  %k1 = add i32 %a3, %a4
  %r = call i32 @local_c_helper(i32 %a0)
  %s0 = add i32 %r, %k0
  %s1 = add i32 %s0, %k1
  %s2 = add i32 %s1, %a5
  ret i32 %s2
}

; 7. CallingConv::C caller calling a cross-compartment callee:
; MINIMAL automatically saves/restores s0/s1 in CallingConv::C caller prologue
; via UsedPhysRegMask because the cross-compartment call clobbers them.
define i32 @c_caller_calls_comp(i32 %a, i32 %b) addrspace(200) #2 {
; MINIMAL-LABEL: c_caller_calls_comp:
; MINIMAL: csc s0,
; MINIMAL: csc s1,
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0,
; MINIMAL: clc s1,
; MINIMAL: cret
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %a)
  %sum = add i32 %r, %b
  ret i32 %sum
}

; 8. Intra-compartment CallingConv::C and CHERIoT_LibraryCall calls stay
; unchanged (s0 preserved across both calls even under MINIMAL; no s1 save and
; no stack spill of %b).
define i32 @c_and_lib_calls_unchanged(i32 %a, i32 %b) addrspace(200) #2 {
; MINIMAL-LABEL: c_and_lib_calls_unchanged:
; MINIMAL: csc s0,
; MINIMAL-NOT: csc s1,
; MINIMAL-NOT: csw
; MINIMAL: mv s0, a1
; MINIMAL: ccall local_c_helper
; MINIMAL: libcalls
; MINIMAL: cjalr
; MINIMAL: add a0, a0, s0
; MINIMAL: clc s0,
; MINIMAL-NOT: clc s1,
; MINIMAL: cret
entry:
  %r1 = call i32 @local_c_helper(i32 %a)
  %r2 = call cheriot_librarycallcc i32 @lib_helper(i32 %r1)
  %sum = add i32 %r2, %b
  ret i32 %sum
}

; 9. hasFP static-frame caller (with CFI): tight-bracket 16B push/pop,
; DW_CFA_def_cfa_expression, .cfi_restore_state before cincoffset +16,
; and +16B exported stackSize.
define cheriot_compartmentcalleecc i32 @caller_has_fp(i32 %x) addrspace(200) #4 {
; DEFAULT-LABEL: caller_has_fp:
; DEFAULT: .cfi_startproc
; DEFAULT: csc s0, 0(sp)
; DEFAULT-NOT: .cfi_remember_state
; DEFAULT: .compartment_switcher
; DEFAULT-NOT: .cfi_restore_state
; DEFAULT: .cfi_endproc
;
; MINIMAL-LABEL: caller_has_fp:
; MINIMAL: .cfi_startproc
; MINIMAL: cincoffset s0, sp, 16
; MINIMAL-NEXT: .cfi_def_cfa s0, 0
; MINIMAL-NEXT: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NEXT: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
; MINIMAL: .cfi_endproc
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  ret i32 %r
}

; 10. hasFP caller with explicit minimum-stack-size=256: export table keeps
; .byte 32 (256 / 8), never inflated to 34.
define cheriot_compartmentcalleecc i32 @caller_has_fp_min_stack(i32 %x) addrspace(200) #5 {
; MINIMAL-LABEL: caller_has_fp_min_stack:
; MINIMAL: cincoffset s0, sp, 16
; MINIMAL-NEXT: .cfi_def_cfa s0, 0
; MINIMAL-NEXT: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL: cincoffset sp, sp, 16
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  ret i32 %r
}

; 11. hasFP + dynamic alloca caller.
define cheriot_compartmentcalleecc i32 @caller_alloca(i32 %n, i32 %x) addrspace(200) #6 {
; MINIMAL-LABEL: caller_alloca:
; MINIMAL: csetbounds
; MINIMAL: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NEXT: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
entry:
  %buf = alloca i32, i32 %n, align 4, addrspace(200)
  store i32 %x, ptr addrspace(200) %buf, align 4
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  %v = load i32, ptr addrspace(200) %buf, align 4
  %sum = add i32 %r, %v
  ret i32 %sum
}

; 12. hasFP + alignas(32) + alloca -> hasBP (spills/restores BOTH s0 and s1).
define cheriot_compartmentcalleecc i32 @caller_has_bp(i32 %n, i32 %x) addrspace(200) #6 {
; MINIMAL-LABEL: caller_has_bp:
; MINIMAL: csetbounds
; MINIMAL: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NEXT: csc s1, 8(sp)
; MINIMAL-NEXT: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s1, 8(sp)
; MINIMAL-NEXT: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
entry:
  %aligned = alloca i32, align 32, addrspace(200)
  %dyn = alloca i32, i32 %n, align 4, addrspace(200)
  store i32 %x, ptr addrspace(200) %aligned, align 32
  store i32 %n, ptr addrspace(200) %dyn, align 4
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  %v1 = load i32, ptr addrspace(200) %aligned, align 32
  %v2 = load i32, ptr addrspace(200) %dyn, align 4
  %s1 = add i32 %r, %v1
  %s2 = add i32 %s1, %v2
  ret i32 %s2
}

; 13. hasFP + stack arguments (ct0 / X5_Y): csetbounds t0 happens BEFORE
; cincoffset sp, -16 so saved cfp sits strictly below ct0.
define cheriot_compartmentcalleecc i32 @caller_has_fp_stack_args(i32 %x) addrspace(200) #4 {
; MINIMAL-LABEL: caller_has_fp_stack_args:
; MINIMAL: csetbounds t0,
; MINIMAL: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp_many(i32 %x, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6)
  ret i32 %r
}

; 14. -O2 branching if/else hasFP caller calling two different compartment
; targets: NoMerge on clc s0 prevents BranchFolding from splitting
; .cfi_remember_state / .cfi_restore_state across blocks.
define cheriot_compartmentcalleecc i32 @caller_branch_cfi(i1 %cond, i32 %x) addrspace(200) #4 {
; MINIMAL-LABEL: caller_branch_cfi:
; MINIMAL: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL: .cfi_endproc
entry:
  br i1 %cond, label %then, label %else

then:
  %r1 = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  ret i32 %r1

else:
  %r2 = call cheriot_compartmentcallcc i32 @other_comp_b(i32 %x)
  ret i32 %r2
}

; 15. nounwind hasFP caller: push/pop emitted, zero .cfi_* directives.
define cheriot_compartmentcalleecc i32 @caller_has_fp_nounwind(i32 %x) addrspace(200) #7 {
; MINIMAL-LABEL: caller_has_fp_nounwind:
; MINIMAL-NOT: .cfi_
; MINIMAL: cincoffset s0, sp, 16
; MINIMAL-NEXT: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NOT: .cfi_
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: cincoffset sp, sp, 16
; MINIMAL-NOT: .cfi_
; MINIMAL: cret
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  ret i32 %r
}

; 16. Attribute::Naked caller with an actual compartment call: Step 8 returns
; early, emitting zero cfp/csp spills.
define cheriot_compartmentcalleecc void @caller_naked() addrspace(200) #8 {
; MINIMAL-LABEL: caller_naked:
; MINIMAL-NOT: csc s0,
; MINIMAL: .compartment_switcher
; MINIMAL-NOT: clc s0,
; MINIMAL-NOT: csc s0,
entry:
  call cheriot_compartmentcallcc void @other_comp_void()
  unreachable
}

; 16b. Standalone alignas(32) without alloca (hasFP, !hasBP): spills only s0.
define cheriot_compartmentcalleecc i32 @caller_realign_no_bp(i32 %x) addrspace(200) #6 {
; MINIMAL-LABEL: caller_realign_no_bp:
; MINIMAL: andi {{.*}}, sp, -32
; MINIMAL: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NEXT: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
entry:
  %aligned = alloca i32, align 32, addrspace(200)
  store volatile i32 %x, ptr addrspace(200) %aligned, align 32
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  %v = load volatile i32, ptr addrspace(200) %aligned, align 32
  %sum = add i32 %r, %v
  ret i32 %sum
}

; 16c. CallingConv::C caller with hasFP: saves s0/s1 in prologue AND wraps the
; clobbering compartment call with tight-bracket cfp push/pop.
define i32 @c_caller_has_fp(i32 %x) addrspace(200) #4 {
; MINIMAL-LABEL: c_caller_has_fp:
; MINIMAL: csc s0,
; MINIMAL: cincoffset s0, sp,
; MINIMAL: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NEXT: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
entry:
  %r = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  ret i32 %r
}

; 16d. Plain compartment call inside an EH landingpad that ALSO has a nested
; non-clobbering C invoke (so %lpad has hasEHPadSuccessor() == true and begins
; with an unpaired LandingPadLabel): exercises InvokeBeginLabels/EndLabels
; filtering and isInvokeCall's later-call check.
define cheriot_compartmentcalleecc i32 @caller_lpad_plain_ccall(i32 %x) addrspace(200) #4 personality ptr addrspace(200) @__gxx_personality_v0 {
; MINIMAL-LABEL: caller_lpad_plain_ccall:
; MINIMAL: ccall local_c_may_throw
; MINIMAL: cincoffset sp, sp, -16
; MINIMAL-NEXT: csc s0, 0(sp)
; MINIMAL-NEXT: .cfi_remember_state
; MINIMAL-NEXT: .cfi_escape 0x0f, 0x04, 0x72, 0x00, 0x94, 0x04
; MINIMAL: .compartment_switcher
; MINIMAL: clc s0, 0(sp)
; MINIMAL-NEXT: .cfi_restore_state
; MINIMAL-NEXT: cincoffset sp, sp, 16
; MINIMAL: ccall local_c_may_throw
entry:
  %r = invoke i32 @local_c_may_throw(i32 %x)
          to label %ok unwind label %lpad

ok:
  ret i32 %r

lpad:
  %lp = landingpad { ptr addrspace(200), i32 }
          catch ptr addrspace(200) null
  %f = call cheriot_compartmentcallcc i32 @other_comp(i32 %x)
  %r2 = invoke i32 @local_c_may_throw(i32 %f)
          to label %ok2 unwind label %lpad2

ok2:
  ret i32 %r2

lpad2:
  %lp2 = landingpad { ptr addrspace(200), i32 }
          catch ptr addrspace(200) null
  ret i32 -1
}

; 17. Leaf hasFP compartment callee with llvm.frameaddress(0): ShrinkWrap is
; disabled so prologue sets up s0 before conditional branch / frameaddress read.
define cheriot_compartmentcalleecc ptr addrspace(200) @callee_frameaddress(i1 %cond) addrspace(200) #0 {
; MINIMAL-LABEL: callee_frameaddress:
; MINIMAL: cincoffset s0, sp,
; MINIMAL: beqz
; MINIMAL: cret
entry:
  br i1 %cond, label %fast, label %slow

fast:
  ret ptr addrspace(200) null

slow:
  %fa = call ptr addrspace(200) @llvm.frameaddress.p200(i32 0)
  ret ptr addrspace(200) %fa
}

; Export table checks for caller_has_fp (+16B over baseline),
; caller_has_fp_min_stack (explicit 256B -> 32 unchanged), and caller_naked (0).
; DEFAULT: __export_me_caller_has_fp:
; DEFAULT-NEXT: .half caller_has_fp-__compartment_pcc_start
; DEFAULT-NEXT: .byte 2
; MINIMAL: __export_me_caller_has_fp:
; MINIMAL-NEXT: .half caller_has_fp-__compartment_pcc_start
; MINIMAL-NEXT: .byte 4
; MINIMAL: __export_me_caller_has_fp_min_stack:
; MINIMAL-NEXT: .half caller_has_fp_min_stack-__compartment_pcc_start
; MINIMAL-NEXT: .byte 32
; MINIMAL: __export_me_caller_naked:
; MINIMAL-NEXT: .half caller_naked-__compartment_pcc_start
; MINIMAL-NEXT: .byte 0

; Decoded DWARF .eh_frame verification: verify remember/def_cfa_expression/
; restore sequence and both balanced pairs in caller_branch_cfi's FDE.
; DWARF: .eh_frame contents:
; DWARF: FDE cie=00000000
; DWARF: DW_CFA_remember_state:
; DWARF-NEXT: DW_CFA_def_cfa_expression: DW_OP_breg2 X2+0, DW_OP_deref_size 0x4
; DWARF: DW_CFA_restore_state:
; DWARF: CFA=DW_OP_breg2 X2+0, DW_OP_deref_size 0x4: X1=[CFA-8]
; DWARF-NEXT: CFA=X8: X1=[CFA-8]
; Verify caller_branch_cfi (FDE with two balanced mid-call pairs).
; DWARF: FDE cie=00000000
; DWARF: FDE cie=00000000
; DWARF: FDE cie=00000000
; DWARF: FDE cie=00000000
; DWARF: FDE cie=00000000
; DWARF: DW_CFA_remember_state:
; DWARF-NEXT: DW_CFA_def_cfa_expression: DW_OP_breg2 X2+0, DW_OP_deref_size 0x4
; DWARF: DW_CFA_restore_state:
; DWARF: DW_CFA_remember_state:
; DWARF-NEXT: DW_CFA_def_cfa_expression: DW_OP_breg2 X2+0, DW_OP_deref_size 0x4
; DWARF: DW_CFA_restore_state:
; DWARF: CFA=DW_OP_breg2 X2+0, DW_OP_deref_size 0x4: X1=[CFA-8]
; DWARF-NEXT: CFA=X8: X1=[CFA-8]
; DWARF-NEXT: CFA=DW_OP_breg2 X2+0, DW_OP_deref_size 0x4: X1=[CFA-8]
; DWARF-NEXT: CFA=X8: X1=[CFA-8]

attributes #0 = { nounwind "cheri-compartment"="me" "frame-pointer"="none" }
attributes #1 = { "cheri-compartment"="other" }
attributes #2 = { nounwind "cheri-compartment"="me" "frame-pointer"="none" }
attributes #3 = { "cheri-compartment"="libcalls" }
attributes #4 = { "cheri-compartment"="me" "frame-pointer"="all" }
attributes #5 = { "cheri-compartment"="me" "frame-pointer"="all" "minimum-stack-size"="256" }
attributes #6 = { "cheri-compartment"="me" "frame-pointer"="none" }
attributes #7 = { nounwind "cheri-compartment"="me" "frame-pointer"="all" }
attributes #8 = { naked nounwind "cheri-compartment"="me" "frame-pointer"="all" }
attributes #9 = { "cheri-compartment"="me" }
