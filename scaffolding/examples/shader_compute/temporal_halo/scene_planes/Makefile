rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(dir $(rules))../../../..)
TOWERC ?= $(abspath $(sources)/../build/linux_x64/towerc)
JOBS ?= 1
webidl_guest := scene.wasm
include $(dir $(rules))../../webidl_guest.mk
-include scene.wasm.d

# Native replay is an explicit target alongside the default browser guest.
SDK ?= /usr
VULKAN_LOADER ?= $(SDK)/lib/libvulkan.so.1
vulkan: $(example)vulkan.tower $(TOWERC) $(rules) $(VULKAN_LOADER)
	$(TOWERC) $< --foundation $(sources)/foundation.tower --jobs $(JOBS) --target x86_64-pc-linux-gnu \
	    --api vulkan --providers $(sources)/library/graphics/providers/catalog.tower --shader-tools $(SDK) \
	    --link $(VULKAN_LOADER) $(if $(TOWER_LLVM_ROOT),--cc $(TOWER_LLVM_ROOT)/bin/clang) \
	    $(if $(TOWER_SYSROOT),--sysroot $(TOWER_SYSROOT)) --depfile $@.d -o $@
-include vulkan.d
