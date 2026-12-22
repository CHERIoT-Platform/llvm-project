// RUN: %clang --target=riscv32-unknown-cheriotrtos -### %s 2>&1 \
// RUN:   | FileCheck %s --check-prefix=DEFAULT
// RUN: %clang --target=riscv32-unknown-cheriotrtos -### %s \
// RUN:   -mcheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ENABLED
// RUN: %clang --target=riscv32-unknown-cheriotrtos -### %s \
// RUN:   -mno-cheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=DISABLED
// RUN: %clang --target=riscv32-unknown-unknown -march=rv32emc_xcheriot \
// RUN:   -mabi=cheriot-baremetal -### %s -mcheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ENABLED

// Verify last-flag-wins behavior.
// RUN: %clang --target=riscv32-unknown-cheriotrtos -### %s \
// RUN:   -mcheriot-minimal-ccall-calleesaves -mno-cheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=DISABLED
// RUN: %clang --target=riscv32-unknown-cheriotrtos -### %s \
// RUN:   -mno-cheriot-minimal-ccall-calleesaves -mcheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ENABLED

// DEFAULT-NOT: "{{[+-]}}cheriot-minimal-ccall-calleesaves"
// ENABLED: "-target-feature" "+cheriot-minimal-ccall-calleesaves"
// DISABLED: "-target-feature" "-cheriot-minimal-ccall-calleesaves"

// Reject on non-RISC-V targets (via TargetSpecific).
// RUN: not %clang --target=x86_64-unknown-linux-gnu -c -### %s \
// RUN:   -mcheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ERR-POS
// RUN: not %clang --target=x86_64-unknown-linux-gnu -c -### %s \
// RUN:   -mno-cheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ERR-NEG

// Reject on non-CHERIoT RISC-V targets and non-CHERIoT ABIs.
// RUN: not %clang --target=riscv32-unknown-elf -### %s \
// RUN:   -mcheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ERR-POS
// RUN: not %clang --target=riscv32-unknown-elf -### %s \
// RUN:   -mno-cheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ERR-NEG
// RUN: not %clang --target=riscv32-unknown-cheriotrtos -mabi=ilp32 -### %s \
// RUN:   -mcheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ERR-POS
// RUN: not %clang --target=riscv32-unknown-cheriotrtos -mabi=ilp32 -### %s \
// RUN:   -mno-cheriot-minimal-ccall-calleesaves 2>&1 \
// RUN:   | FileCheck %s --check-prefix=ERR-NEG

// ERR-POS: error: unsupported option '-mcheriot-minimal-ccall-calleesaves' for target
// ERR-NEG: error: unsupported option '-mno-cheriot-minimal-ccall-calleesaves' for target
