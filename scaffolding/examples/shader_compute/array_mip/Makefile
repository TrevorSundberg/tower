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
.DEFAULT_GOAL := vulkan
include $(dir $(rules))../vulkan_guest.mk
endif
