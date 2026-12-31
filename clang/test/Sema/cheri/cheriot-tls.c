// RUN: %clang_cc1 -triple riscv32-unknown-cheriotrtos -target-feature +xcheriot -target-abi cheriot -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple riscv32-unknown-cheriotrtos -target-feature +xcheriot -target-abi cheriot-baremetal -fsyntax-only -verify %s
_Thread_local int x; // expected-error {{thread-local storage is not supported for the current target}}
