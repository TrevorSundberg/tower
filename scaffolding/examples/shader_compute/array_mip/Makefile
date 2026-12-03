rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../..)
TOWERC ?= $(abspath $(sources)/../build/linux_x64/towerc)
SDK ?= /usr
TARGET ?= x86_64-pc-linux-gnu
JOBS ?= 1
.SUFFIXES:
ifeq ($(TARGET),wasm32-unknown-unknown)
API ?= webgpu
ifneq ($(API),webgpu)
$(error The wasm32 array mip application requires API=webgpu)
endif

webidl_guest := mip.wasm
webidl_root := .mip/installed.tower
include $(dir $(rules))../webidl_guest.mk

# Refresh relocated entries and roots produced by the previous layout installer.
mip_import := import "$(abspath $(example)$(webidl_entry))";
mip_recorder := import "$(dir $(rules))installed_level.tower";
ifneq ($(mip_import) $(mip_recorder),$(strip $(file <$(webidl_root))))
.PHONY: mip_entry_changed
$(webidl_root): mip_entry_changed
endif

$(webidl_root): $(rules) $(webidl_binding)
	mkdir -p $(@D)
	printf '%s\n' '$(mip_import)' '$(mip_recorder)' > $@.tmp
	mv $@.tmp $@

-include mip.wasm.d
else
API ?= vulkan
ifneq ($(API),vulkan)
$(error The native array mip example requires API=vulkan)
endif
ifeq ($(filter x86_64-linux-gnu x86_64-pc-linux-gnu x86_64-unknown-linux-gnu,$(TARGET)),)
$(error The Vulkan array mip application requires an x86-64 Linux GNU target)
endif
VULKAN_LOADER ?= $(SDK)/lib/libvulkan.so.1
.DEFAULT_GOAL := vulkan

vulkan: $(example)vulkan.tower $(TOWERC) $(rules)
	$(TOWERC) $< --foundation $(sources)/foundation.tower --jobs $(JOBS) --target $(TARGET) \
	    --api $(API) --providers $(sources)/library/graphics/providers/catalog.tower \
	    --shader-tools $(SDK) --link $(VULKAN_LOADER) \
	    $(if $(TOWER_LLVM_ROOT),--cc $(TOWER_LLVM_ROOT)/bin/clang) $(if $(TOWER_SYSROOT),--sysroot $(TOWER_SYSROOT)) \
	    --depfile $@.d -o $@

-include vulkan.d
endif
