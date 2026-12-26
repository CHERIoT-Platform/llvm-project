# REQUIRES: riscv
## Reject CHERIoT imports of another file's local export table entries.

# RUN: rm -rf %t && split-file %s %t && cd %t
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj provider.s -o provider.o
# RUN: llvm-mc -triple=riscv32-unknown-cheriotrtos -mcpu=cheriot -filetype=obj importer.s -o importer.o
# RUN: not ld.lld -T lds importer.o provider.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

## The errors are the same after a relocatable link.
# RUN: mkdir r && ld.lld -r importer.o -o r/importer.o && ld.lld -r provider.o -o r/provider.o && cd r
# RUN: not ld.lld -T ../lds importer.o provider.o -o /dev/null 2>&1 | FileCheck %s --implicit-check-not=error:

# CHECK: error: importer.o:(.compartment_import_table+0x8): import refers to provider.o:(local), which is not an exported entry
# CHECK: error: importer.o:(.compartment_import_table+0x10): import refers to provider.o:(local), which is not an exported entry
# CHECK: error: importer.o:(.compartment_import_table+0x18): import refers to provider.o:(local_alias), which is not an exported entry

#--- lds
SECTIONS {
  .compartment_export_tables 0x10000 : { *(.compartment_export_table) }
  local_address = 0x10000;
}

#--- provider.s
.section .compartment_export_table,"a"
local:
.word 0
.size local, 4

.globl global
global:
local_alias:
.word 0
.size global, 4
.size local_alias, 4

## Importing a local export from the same file is allowed.
.section .compartment_import_table,"a"
.word local, 0

#--- importer.s
.section .compartment_import_table,"a"
.word global, 0
.word local_address, 0
## Library call with a nonzero size.
.word 0x10001, 4
.word global + 2, 0
