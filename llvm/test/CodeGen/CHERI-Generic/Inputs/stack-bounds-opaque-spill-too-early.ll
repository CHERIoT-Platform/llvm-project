;; After merging to LLVM 15 the stack bounds pass the switch to opqaue pointers caused
;; miscompilations in the stack bounding pass (the unbounded value was used instead of
;; the bounded one due to the removal of the bitcast instructions).
; RUN: opt @PURECAP_HARDFLOAT_ARGS@ -passes=cheri-bound-allocas -o - -S %s | FileCheck %s
; RUN: llc @PURECAP_HARDFLOAT_ARGS@ %s -o - | FileCheck %s -check-prefix ASM
target datalayout = "@PURECAP_DATALAYOUT@"

declare void @llvm.lifetime.start.p200(ptr addrspace(200) nocapture) addrspace(200)

declare ptr addrspace(200) @cheribsdtest_dynamic_identity_cap(ptr addrspace(200) noundef) addrspace(200)

declare void @cheribsdtest_check_cap_eq(ptr addrspace(200) noundef, ptr addrspace(200) noundef) addrspace(200)

define dso_local void @lazy_bind_args() addrspace(200) nounwind {
entry:
  %cap = alloca ptr addrspace(200), align @CAP_BYTES@, addrspace(200)
  call void @llvm.lifetime.start.p200(ptr addrspace(200) nonnull %cap)
  store ptr addrspace(200) %cap, ptr addrspace(200) %cap, align @CAP_BYTES@
  %call = call ptr addrspace(200) @cheribsdtest_dynamic_identity_cap(ptr addrspace(200) noundef nonnull %cap)
  %0 = load ptr addrspace(200), ptr addrspace(200) %cap, align @CAP_BYTES@
  call void @cheribsdtest_check_cap_eq(ptr addrspace(200) noundef %0, ptr addrspace(200) noundef %call)
  ret void
}
