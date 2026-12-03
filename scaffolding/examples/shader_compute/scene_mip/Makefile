rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(dir $(rules))../../..)
TOWERC ?= $(abspath $(sources)/../build/linux_x64/towerc)
JOBS ?= 1
webidl_guest := scene_mip.wasm
include $(dir $(rules))../webidl_guest.mk
-include scene_mip.wasm.d

# A relocated entry may predate the product built from a different tree.
ifneq ($(wildcard $(webidl_guest)),)
ifeq ($(filter $(abspath $(example)$(webidl_entry)),$(file <$(webidl_guest).d)),)
.PHONY: scene_mip_entry_changed
$(webidl_guest): scene_mip_entry_changed
endif
endif

DESTDIR ?= install
host := $(dir $(rules))
provider_host := $(host)../../../../playground/src
.PHONY: install
install: $(webidl_guest)
	install -d "$(DESTDIR)"
	install -m 644 $< "$(DESTDIR)/scene_mip.wasm"
	install -m 644 $(host)webgpu.mjs "$(DESTDIR)/scene_mip.mjs"
	install -m 644 $(host)../temporal_halo/scene_planes/webgpu.mjs "$(DESTDIR)/scene_planes.mjs"
	install -m 644 $(host)../array_mip/webgpu.mjs "$(DESTDIR)/array_mip.mjs"
	install -m 644 $(provider_host)/graphics-imports.mjs $(provider_host)/host-bytes.mjs "$(DESTDIR)"

ifneq ($(filter vulkan install-vulkan,$(MAKECMDGOALS)),)
include $(dir $(rules))../vulkan_guest.mk
.PHONY: install-vulkan
install-vulkan: vulkan
	install -D -m 755 $< "$(DESTDIR)/bin/scene_mip"
endif
