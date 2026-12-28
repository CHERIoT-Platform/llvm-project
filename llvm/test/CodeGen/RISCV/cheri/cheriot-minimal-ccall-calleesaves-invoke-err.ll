; RUN: not llc -mtriple=riscv32-unknown-cheriotrtos -mcpu=cheriot \
; RUN:   -target-abi=cheriot -mattr=+xcheriot,+cheriot-minimal-ccall-calleesaves \
; RUN:   -verify-machineinstrs %s -o /dev/null 2>&1 \
; RUN:   | FileCheck %s

target datalayout = "e-m:e-pf200:64:64:64:32-p:32:32-i64:64-n32-S128-A200-P200-G200"
target triple = "riscv32-unknown-cheriotrtos"

declare cheriot_compartmentcallcc i32 @other_comp(i32) addrspace(200) #1
declare i32 @__gxx_personality_v0(...) addrspace(200)

; CHECK: error: {{.*}}Exception-handling invoke clobbering reserved frame or base pointer is not supported.
define cheriot_compartmentcalleecc i32 @invoke_with_fp(i32 %x) addrspace(200) #0 personality ptr addrspace(200) @__gxx_personality_v0 {
entry:
  %r = invoke cheriot_compartmentcallcc i32 @other_comp(i32 %x)
          to label %ok unwind label %lpad

ok:
  ret i32 %r

lpad:
  %lp = landingpad { ptr addrspace(200), i32 }
          catch ptr addrspace(200) null
  ret i32 -1
}

attributes #0 = { "cheri-compartment"="me" "frame-pointer"="all" }
attributes #1 = { "cheri-compartment"="other" }
