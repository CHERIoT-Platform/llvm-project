// RUN: %clang_cc1 %s -o - "-triple" "riscv32-unknown-cheriotrtos" "-emit-llvm" "-mframe-pointer=none" "-mcmodel=small" "-target-abi" "cheriot" "-target-feature" "+xcheriot" "-Oz" "-Werror" "-cheri-compartment=example" | FileCheck %s

// CHECK: define dso_local cheriot_compartmentcalleecc i32 @_Z5test2ii(i32 noundef %a0, i32 noundef %a1) local_unnamed_addr addrspace(200) #0
__attribute__((cheriot_compartment("example"))) int test2(int a0, int a1) {
  return a0 + a1;
}

__attribute__((cheriot_compartment("other"))) int test6callee(int *a0, int *a1, int *a2, int *a3, int *a4, int *a5);

int testcall6() {
  static int stack_arg;
  int args[8];
  // CHECK: call cheriot_compartmentcallcc addrspace(200) i32 @_Z11test6calleePiS_S_S_S_S_
  return test6callee(
      &args[0],
      &args[1],
      &args[2],
      &args[3],
      &args[4],
      &stack_arg);
}

// CHECK: declare cheriot_compartmentcallcc i32 @_Z11test6calleePiS_S_S_S_S_(ptr addrspace(200) noundef, ptr addrspace(200) noundef, ptr addrspace(200) noundef, ptr addrspace(200) noundef, ptr addrspace(200) noundef, ptr addrspace(200) noundef) local_unnamed_addr addrspace(200) #3

// Callback declarations need the compartment name too.
__attribute__((cheriot_ccallback)) int callback(void);

int testcallback(void) { return callback(); }

// CHECK: declare cheriot_compartmentcallcc i32 @callback() {{.*}} #[[CALLBACK:[0-9]+]]

// CHECK: attributes #0 = {
// CHECK-SAME: "cheri-compartment"="example"
// CHECK: attributes #3 = {
// CHECK-SAME: "cheri-compartment"="other"
// CHECK: attributes #[[CALLBACK]] = {
// CHECK-SAME: "cheri-compartment"="example"
