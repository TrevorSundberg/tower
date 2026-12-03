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

# Only the installation root brings the checked layout and recorder together.
# The query calls the actual application selector, including on relocated inputs.
mip_dir := $(dir $(rules))
mip_entry := $(abspath $(example)$(webidl_entry))
mip_import := import "$(mip_entry)" as app;
ifeq ($(findstring $(mip_import),$(file <.mip/query.tower)),)
.PHONY: mip_entry_changed
.mip/query.tower: mip_entry_changed
endif
mip_flags := --jobs $(JOBS) --foundation $(sources)/foundation.tower --target wasm32-unknown-unknown \
    --webidl --providers $(sources)/library/graphics/providers/catalog.tower

.mip:
	mkdir -p $@

.mip/query.tower: $(rules) $(webidl_binding) | .mip
	printf '%s\n' 'import tower;' '$(mip_import)' \
	    'export fn selection(): decltype(app.selected_reduce()) { return app.selected_reduce(); }' > $@.tmp
	mv $@.tmp $@

.mip/selected.wgsl .mip/selected.wgsl.manifest &: .mip/query.tower $(mip_entry) $(TOWERC)
	$(TOWERC) $< $(mip_flags) --emit shader --shader-stage compute --symbol selection --shader-asset array_mip \
	    --workgroup-size 8x8x1 --depfile .mip/selected.d -o .mip/selected.wgsl

.mip/install_layout: $(mip_dir)install_layout.tower $(rules) $(TOWERC) | .mip
	$(TOWERC) $< --jobs 1 --foundation $(abspath $(mip_dir)../../..)/foundation.tower \
	    $(if $(TOWER_LLVM_ROOT),--cc $(TOWER_LLVM_ROOT)/bin/clang) $(if $(TOWER_SYSROOT),--sysroot $(TOWER_SYSROOT)) \
	    --depfile $@.d -o $@

.mip/mip_layout.tower: .mip/selected.wgsl.manifest .mip/selected.wgsl .mip/install_layout
	MANIFEST=$< SHADER=.mip/selected.wgsl OUTPUT=$@.tmp .mip/install_layout
	mv $@.tmp $@

$(webidl_root): .mip/query.tower .mip/mip_layout.tower
	printf '%s\n' 'import "$(mip_entry)";' 'import "$(mip_dir)installed_level.tower";' 'import mip_layout;' > $@.tmp
	mv $@.tmp $@

-include mip.wasm.d .mip/selected.d .mip/install_layout.d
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
