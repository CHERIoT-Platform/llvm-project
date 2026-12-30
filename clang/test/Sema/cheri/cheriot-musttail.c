// RUN: %riscv32_cheri_cc1 -triple riscv32-unknown-cheriotrtos -target-abi cheriot -cheri-compartment=x -Wno-cheri-prototypes -verify %s

__attribute__((cheriot_ccallback)) void callback(void);
__attribute__((cheriot_ccallback)) void test_callback(void) {
  __attribute__((musttail)) return callback(); // expected-error {{'musttail' attribute may not be used with cross-compartment or library calls}}
}

__attribute__((cheriot_libcall)) void library(void);
__attribute__((cheriot_libcall)) static void test_library(void) {
  __attribute__((musttail)) return library(); // expected-error {{'musttail' attribute may not be used with cross-compartment or library calls}}
}

__attribute__((cheriot_compartment("x"))) void entry(void);
__attribute__((cheriot_compartment("x"))) void test_entry(void) {
  __attribute__((musttail)) return entry();
}
