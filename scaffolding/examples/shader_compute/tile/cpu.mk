# Use a separate build directory for each caller and host toolchain.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
tile := $(dir $(recipe))
sources := $(abspath $(tile)../../..)
caller ?= $(tile)cpu_dispatch.tower
TOWERC ?= $(sources)/../bootstrap/linux-x64/towerc
LLVM_CONFIG ?= llvm-config-19
llvm_bin := $(shell $(LLVM_CONFIG) --bindir)
llvm_lib := $(shell $(LLVM_CONFIG) --link-shared --libfiles)
CC := $(llvm_bin)/clang
TOWER_SYSROOT ?= /
native := --target x86_64-pc-linux-gnu --jobs 1
source_flags := $(native) --library --foundation $(sources)/foundation.tower
runtime := $(dir $(TOWERC))share/tower/runtime-host-linux-x64.ll
.DEFAULT_GOAL := tile_cpu
.DELETE_ON_ERROR:

link_cpu_tile.o: $(sources)/tools/link_cpu_tile.tower $(TOWERC) $(recipe)
	$(TOWERC) $< $(source_flags) --depfile $@.d -o $@
link_cpu_tile: link_cpu_tile.o $(llvm_lib) $(TOWERC) $(recipe)
	$(TOWERC) --link-executable $< --link $(llvm_lib) $(native) --sysroot $(TOWER_SYSROOT) -o $@
	@printf '%s: %s %s\n' '$@' '$<' '$(llvm_lib)' > $@.d
caller.ll: $(caller) $(TOWERC) $(recipe)
	$(TOWERC) $< $(source_flags) --emit llvm --depfile $@.d -o $@
promoted.ll: caller.ll $(llvm_bin)/opt
	$(llvm_bin)/opt -S -passes=mem2reg $< -o $@
linked.ll: promoted.ll link_cpu_tile
	./link_cpu_tile $< $@
tile_cpu.o: linked.ll
	$(CC) -O2 -ffunction-sections -fdata-sections -c $< -o $@
runtime.o: $(runtime) $(recipe)
	$(CC) -O2 -ffunction-sections -fdata-sections -c $< -o $@
	$(llvm_bin)/llvm-objcopy --localize-symbol main $@
tile_cpu: tile_cpu.o runtime.o $(runtime) $(recipe)
	$(CC) --sysroot=$(TOWER_SYSROOT) -fuse-ld=lld -static-libgcc -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d tile_cpu.o runtime.o -o $@
	@printf '%s: tile_cpu.o runtime.o %s\n' '$@' '$(runtime)' >> $@.d

-include $(wildcard *.d)
