// REQUIRES: riscv-registered-target

// Verify preprocessor macro and module flag on default cheriot ABI.
// RUN: %clang --target=riscv32-unknown-cheriotrtos -mabi=cheriot \
// RUN:   -S -emit-llvm -o - %s | FileCheck %s --check-prefix=OFF
// RUN: %clang --target=riscv32-unknown-cheriotrtos -mabi=cheriot \
// RUN:   -mcheriot-minimal-ccall-calleesaves -S -emit-llvm -o - %s \
// RUN:   | FileCheck %s --check-prefix=ON
// RUN: %clang --target=riscv32-unknown-cheriotrtos -mabi=cheriot \
// RUN:   -mcheriot-minimal-ccall-calleesaves -mno-cheriot-minimal-ccall-calleesaves \
// RUN:   -S -emit-llvm -o - %s | FileCheck %s --check-prefix=OFF

// Verify cheriot-baremetal ABI as well.
// RUN: %clang --target=riscv32-unknown-unknown -march=rv32emc_xcheriot \
// RUN:   -mabi=cheriot-baremetal -mcheriot-minimal-ccall-calleesaves \
// RUN:   -S -emit-llvm -o - %s | FileCheck %s --check-prefix=ON

// Direct -cc1 on non-CHERIoT ABI must not leak the macro or module flag.
// RUN: %clang_cc1 -triple riscv32-unknown-elf -target-abi ilp32 \
// RUN:   -target-feature +cheriot-minimal-ccall-calleesaves -emit-llvm -o - %s \
// RUN:   | FileCheck %s --check-prefix=NON-CHERIOT

// Verify LTO link-time error on mixed bitcode modules.
// RUN: %clang --target=riscv32-unknown-cheriotrtos -mabi=cheriot \
// RUN:   -DFN=fn_off -emit-llvm -c %s -o %t.off.bc
// RUN: %clang --target=riscv32-unknown-cheriotrtos -mabi=cheriot \
// RUN:   -DFN=fn_on -mcheriot-minimal-ccall-calleesaves -emit-llvm -c %s -o %t.on.bc
// RUN: not llvm-link %t.on.bc %t.off.bc -o /dev/null 2>&1 \
// RUN:   | FileCheck %s --check-prefix=LTO-ERR

// Verify non-ISA feature is never emitted into .riscv.attributes.
// RUN: %clang --target=riscv32-unknown-cheriotrtos -mabi=cheriot \
// RUN:   -mcheriot-minimal-ccall-calleesaves -c %s -o %t.o
// RUN: llvm-readelf -A %t.o | FileCheck %s --check-prefix=ATTRS

#ifndef FN
#define FN has_minimal_ccall_calleesaves
#endif

int FN(void) {
#ifdef __CHERIOT_MINIMAL_CCALL_CALLEESAVES__
  return 1;
#else
  return 0;
#endif
}

// OFF: define {{.*}}i32 @has_minimal_ccall_calleesaves()
// OFF: ret i32 0
// OFF: !{i32 1, !"cheriot-minimal-ccall-calleesaves", i32 0}

// ON: define {{.*}}i32 @has_minimal_ccall_calleesaves()
// ON: ret i32 1
// ON: !{i32 1, !"cheriot-minimal-ccall-calleesaves", i32 1}

// NON-CHERIOT: define {{.*}}i32 @has_minimal_ccall_calleesaves()
// NON-CHERIOT: ret i32 0
// NON-CHERIOT-NOT: !"cheriot-minimal-ccall-calleesaves"

// LTO-ERR: linking module flags 'cheriot-minimal-ccall-calleesaves': IDs have conflicting values

// ATTRS: TagName: arch
// ATTRS-NEXT: Value: rv32e
// ATTRS-NOT: cheriot-minimal-ccall-calleesaves
