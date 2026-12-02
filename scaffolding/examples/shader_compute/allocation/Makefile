rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../..)
TOWERC ?= $(sources)/../build/linux_x64/towerc
SDK ?= /usr
CC := clang
JOBS ?= 1
VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
runtime := $(dir $(TOWERC))share/tower/runtime-host-linux-x64.ll
common := --jobs $(JOBS) --foundation $(sources)/foundation.tower --providers $(sources)/library/graphics/providers/catalog.tower
.SUFFIXES:
.PHONY: all
all: allocation allocation.wasm

allocation.o: $(example)native.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK) --library --emit object --depfile $@.d -o $@

runtime.o: $(runtime) $(rules)
	$(CC) -O2 -ffunction-sections -fdata-sections -c $< -o $@
	objcopy --localize-symbol main $@

allocation: allocation.o runtime.o $(runtime) $(VULKAN_LOADER) $(ATOMIC_LIBRARY) $(rules)
	$(CC) -Wl,--gc-sections,--dependency-file=$@.d allocation.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

allocation.wasm: $(example)browser.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target wasm32-unknown-unknown --webidl --depfile $@.d -o $@

-include allocation.wasm.d allocation.o.d allocation.d
