rules := $(abspath $(lastword $(MAKEFILE_LIST)))
src := $(abspath $(dir $(rules))../..)
PONG_SOURCE ?= $(dir $(rules))
example := $(abspath $(PONG_SOURCE))/
TOWERC ?= $(CURDIR)/tower-linux-x64/towerc
SYSROOT ?= /
SDK ?= /usr
JOBS ?= 1
VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
common := --foundation $(src)/foundation.tower --providers $(src)/library/graphics/providers/catalog.tower --jobs $(JOBS)

.PHONY: all test
all: $(abspath pong) $(abspath browser.wasm)
test:
	$(TOWERC) --test $(PONG_SOURCE)/game_test.tower --foundation $(src)/foundation.tower --test-details
	$(TOWERC) --test $(PONG_SOURCE)/scene_test.tower --foundation $(src)/foundation.tower --test-details
$(abspath pong): $(PONG_SOURCE)/vulkan.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK) --cc $(CC) --sysroot $(SYSROOT) --link $(VULKAN_LOADER) --link $(ATOMIC_LIBRARY) --depfile $(abspath $@.d) -o $(abspath $@)
sources := $(src)
webidl_guest := $(abspath browser.wasm)
include $(dir $(rules))../shader_compute/webidl_guest.mk

.DELETE_ON_ERROR:
-include pong.d browser.wasm.d
