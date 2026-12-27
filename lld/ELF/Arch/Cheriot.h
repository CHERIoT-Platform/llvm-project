//===- Cheriot.h ------------------------------------------------*- C++ -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//

#ifndef LLD_ELF_ARCH_CHERIOT_H
#define LLD_ELF_ARCH_CHERIOT_H

#include "llvm/Support/Endian.h"
#include <cstdint>

namespace lld::elf {

/// CHERIoT import table entry.
struct ImportTableEntry {
  /// Start address
  llvm::support::ulittle32_t start;
  /// Length and permissions
  llvm::support::ulittle32_t length;

  /// Length without the permissions.
  uint32_t size() const { return length & 0xffffff; }
};

/**
 * Export table entry.  Metadata associated with a function that is exported
 * from a compartment.
 */
struct ExportTableEntry {
  /// The offset of the start of the function in PCC.
  llvm::support::ulittle16_t functionStart;
  /// The minimum stack space that the entry point requires (in units of 8
  /// bytes).
  uint8_t minimumStackSize;
  /**
   * Flags.  See the accessors for how these are used.
   */
  uint8_t flags;

  /// minimumStackSize is stored in units of 8 bytes (switcher/entry.S)
  static constexpr unsigned stackSizeGranule = 8;
  static constexpr uint8_t argumentRegistersMask = 0b111;
  static constexpr uint8_t interruptStatusMask = 0b11000;
  static constexpr uint8_t interruptsDisabled = 0b10000;
  static constexpr uint8_t sealingKey = 0b100000;

  /// Return the number of argument registers used for the call
  uint8_t argument_registers() const { return flags & argumentRegistersMask; }

  /// Return a string indicating the interrupt status for this function.
  const char *interrupt_status() const {
    const char *interrupt_status[] = {"inherit", "enabled", "disabled",
                                      "invalid"};
    int field = (flags & interruptStatusMask) >> 3;
    return interrupt_status[field];
  }

  /// Returns true if this is an exported sealing type, false otherwise.
  bool is_sealing_type() const { return flags & sealingKey; }
};

/// Export table header, see export-table-assembly.h (cheriot-rtos)
struct ExportTable {
  /// 0xffff in both error-handler slots means no handler (switcher/entry.S)
  static constexpr uint16_t noErrorHandler = 0xffff;

  /// Filled in by the loader.
  llvm::support::ulittle64_t pcc;
  llvm::support::ulittle64_t cgp;
  llvm::support::ulittle16_t errorHandler;
  llvm::support::ulittle16_t errorHandlerStackless;
};
static_assert(sizeof(ExportTable) == 20);

/// Sealing type and padding.
constexpr uint32_t sealedObjectHeaderSize = 8;

} // namespace lld::elf

#endif
