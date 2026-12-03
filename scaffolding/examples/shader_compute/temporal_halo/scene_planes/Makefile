rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(dir $(rules))../../../..)
TOWERC ?= $(abspath $(sources)/../build/linux_x64/towerc)
JOBS ?= 1
webidl_guest := scene.wasm
include $(dir $(rules))../../webidl_guest.mk
-include scene.wasm.d

# A caller can point the same output directory at a relocated, older source.
ifneq ($(wildcard scene.wasm),)
ifeq ($(filter $(abspath $(example)$(webidl_entry)),$(file <scene.wasm.d)),)
.PHONY: scene_entry_changed
scene.wasm: scene_entry_changed
endif
endif
