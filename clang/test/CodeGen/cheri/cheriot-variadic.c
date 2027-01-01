// RUN: %clang_cc1 %s -o - "-triple" "riscv32-unknown-cheriotrtos" "-emit-llvm" "-mframe-pointer=none" "-mcmodel=small" "-target-abi" "cheriot" "-target-feature" "+xcheriot" "-Oz" "-Werror" "-cheri-compartment=example" -std=c2x | FileCheck %s

typedef __builtin_va_list va_list;
#define va_start(v, l) __builtin_va_start((v), l)
#define va_end __builtin_va_end
#define va_arg __builtin_va_arg
#define va_copy __builtin_va_copy

typedef struct {
  void *a;
  int b;
  char c[4];
} bar_t;

extern int onward(void *, int, char *);

// CHECK-LABEL: @foo
int foo(va_list ap) {
  // Make sure that we don't see a memcpy in address space zero!
  // CHECK-NOT: p0i8
  bar_t x = va_arg(ap, bar_t);
  return onward(x.a, x.b, x.c);
}

// CHECK-LABEL: @bar
double bar(const char* c, ...) {
// Make sure that a double is dynamically aligned up to 8 bytes.
// CHECK: ptrmask
    va_list ap;
    va_start((ap), c);
    int i1 = va_arg(ap, int);
    double f = va_arg(ap, double);
    va_end(ap);
    return f;
}

typedef struct {
  int a;
  void *b;
} baz_t;

// Make sure that callers and va_arg agree on the struct's layout.
// CHECK-LABEL: @baz_callee
// CHECK: getelementptr inbounds {{.*}}, i32 16
void *baz_callee(int n, ...) {
  va_list ap;
  va_start(ap, n);
  baz_t x = va_arg(ap, baz_t);
  va_end(ap);
  return x.b;
}

// CHECK-LABEL: @baz_caller
// CHECK: @baz_callee(i32 {{[^,]*}}, [2 x ptr addrspace(200)]
void *baz_caller(baz_t x) {
  return baz_callee(1, x);
}

typedef struct {
  _Alignas(16) void *a;
  void *b;
} qux_t;

// Variadic arguments are only aligned to 8 bytes, whatever their type.
// CHECK-LABEL: @qux
// CHECK-NOT: i32 -16
// CHECK: ret
void *qux(int n, ...) {
  va_list ap;
  va_start(ap, n);
  qux_t x = va_arg(ap, qux_t);
  va_end(ap);
  return x.b;
}
