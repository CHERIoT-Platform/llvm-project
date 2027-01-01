// RUN: %clang_cc1 %s -o - -triple riscv32-unknown-cheriotrtos -target-abi cheriot -target-feature +xcheriot -emit-llvm -O1 | FileCheck %s

// Check that unset parts of returned structs and unions are zeroed.

struct S {
  int a, b;
  S() : a(1) {}
};

union U {
  int a;
  int b[2];
};

// CHECK-LABEL: @_Z11constructorv(
// CHECK: ret [2 x i32] [i32 1, i32 0]
S constructor() { return S(); }

// FIXME: Structs copied out of a local should be zeroed too.
// CHECK-LABEL: @_Z5localv(
// CHECK: ret [2 x i32] [i32 1, i32 undef]
S local() {
  struct { S s; } o;
  return o.s;
}

// FIXME: Unions copied from a constant should be zeroed too.
// CHECK-LABEL: @_Z12static_constv(
// CHECK: ret [2 x i32] [i32 1, i32 undef]
U static_const() {
  static const U u = {1};
  return u;
}

// FIXME: Structs copied out of a temporary should be zeroed too.
// CHECK-LABEL: @_Z9temporaryv(
// CHECK: ret [2 x i32] [i32 1, i32 undef]
S temporary() {
  struct T { S s; };
  return T{S()}.s;
}

// FIXME: Unset scalars should be zeroed too.
// CHECK-LABEL: @_Z6scalarv(
// CHECK: ret i32 undef
int scalar() {
  int i;
  return i;
}

// FIXME: Arguments to other compartments should be zeroed too.
// CHECK-LABEL: @_Z8argumentv(
// CHECK: call {{.*}}@_Z4take1S([2 x i32] [i32 1, i32 undef])
__attribute__((cheri_compartment("other"))) void take(S);
void argument() {
  S s;
  take(s);
}
