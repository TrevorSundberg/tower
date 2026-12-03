# Linux native compute applications select their shaders from the Tower entry.
SDK ?= /usr
TARGET ?= x86_64-pc-linux-gnu
API ?= vulkan
ifneq ($(API),vulkan)
$(error The native compute example requires API=vulkan)
endif
ifeq ($(filter x86_64-linux-gnu x86_64-pc-linux-gnu x86_64-unknown-linux-gnu,$(TARGET)),)
$(error The Vulkan compute application requires an x86-64 Linux GNU target)
endif
VULKAN_LOADER ?= $(SDK)/lib/libvulkan.so.1

vulkan: $(example)vulkan.tower $(TOWERC) $(rules) $(lastword $(MAKEFILE_LIST)) $(VULKAN_LOADER)
	$(TOWERC) $< --foundation $(sources)/foundation.tower --jobs $(JOBS) --target $(TARGET) \
	    --api $(API) --providers $(sources)/library/graphics/providers/catalog.tower \
	    --shader-tools $(SDK) --link $(VULKAN_LOADER) \
	    $(if $(TOWER_LLVM_ROOT),--cc $(TOWER_LLVM_ROOT)/bin/clang) $(if $(TOWER_SYSROOT),--sysroot $(TOWER_SYSROOT)) \
	    --depfile $@.d -o $@

-include vulkan.d
