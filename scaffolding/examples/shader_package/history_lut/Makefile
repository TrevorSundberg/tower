rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)../../..)
SYSROOT ?= /
LOADER ?= $(SDK)/lib/libvulkan.so.1

vulkan_check: $(here)vulkan_check.tower $(TOWERC) $(rules)
	$(TOWERC) $< --foundation $(src)/foundation.tower --jobs 1 --target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) --link $(LOADER) --depfile $@.d -o $@

.DELETE_ON_ERROR:
-include vulkan_check.d
