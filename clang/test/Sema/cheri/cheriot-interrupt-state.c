// RUN: %clang_cc1 -triple riscv32-unknown-cheriotrtos -target-feature +xcheriot -target-abi cheriot -verify %s

__attribute__((cheriot_interrupt_state(disabled))) void valid(void);
__attribute__((cheriot_interrupt_state(disable))) void unknown(void); // expected-error {{invalid interrupt state 'disable'; expected 'enabled', 'disabled' or 'inherit'}}
__attribute__((cheriot_interrupt_state("disabled"))) void string(void); // expected-error {{'cheriot_interrupt_state' attribute requires an identifier}}
__attribute__((cheriot_interrupt_state)) void missing(void); // expected-error {{'cheriot_interrupt_state' attribute takes one argument}}

__attribute__((cheriot_interrupt_state(inherit))) void internal(void) {}

__attribute__((cheriot_compartment("test"))) int exported(void);
__attribute__((cheriot_interrupt_state(inherit))) int exported(void) { return 0; } // expected-error {{function exported from a compartment cannot inherit its interrupt state}}
__attribute__((cheriot_interrupt_state(inherit), cheriot_ccallback)) void callback(void) {} // expected-error {{function exported from a compartment cannot inherit its interrupt state}}
