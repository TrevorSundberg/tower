rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)../../..)
common := --foundation $(src)/foundation.tower --jobs 1
SYSROOT ?= /
LOADER ?= $(SDK)/lib/libvulkan.so.1

.PHONY: all
all: vulkan_check reference.wasm

vulkan_check: $(here)vulkan_check.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) --link $(LOADER) --depfile $@.d -o $@

reference.wasm: $(here)reference.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target wasm32-unknown-unknown --depfile $@.d -o $@

.DELETE_ON_ERROR:
-include vulkan_check.d reference.wasm.d
