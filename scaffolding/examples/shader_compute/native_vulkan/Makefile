rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../..)
TOWERC ?= $(sources)/../build/linux_x64/towerc
SDK ?= /usr
HOST_SYSROOT ?= /
CC := clang
VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
native := --jobs 1 --target x86_64-pc-linux-gnu --foundation $(sources)/foundation.tower
provider := $(native) --api vulkan --providers $(sources)/library/graphics/providers/catalog.tower \
    --shader-tools $(SDK) --cc $(CC) --sysroot $(HOST_SYSROOT)
app := $(provider) --link host.o --link $(VULKAN_LOADER) --link $(ATOMIC_LIBRARY)
.DELETE_ON_ERROR:
.PHONY: all check
all: linked

# The separately compiled recording host has its own file-scope initialization.
host.o: $(example)host.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(native) --emit object --depfile $@.d -o $@
	objcopy --redefine-sym tower_main=initialize_compute_host $@

linked: $(example)main.tower host.o $(TOWERC) $(rules)
	$(TOWERC) $< $(app) --depfile $@.d -o $@

short_range: $(example)short_span.tower host.o $(TOWERC) $(rules)
	$(TOWERC) $< $(app) --depfile $@.d -o $@

EXPECTED ?= $(example)../webgpu/expected.bin
# Reparse the request metadata and both relocated declaration references.
request_foundation.tower: $(example)request_check.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(native) --emit foundation --depfile $@.d -o $@

request_check: request_foundation.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(provider) --depfile $@.d -o $@

check: linked short_range request_check
	./request_check
	bash $(example)check.sh $(EXPECTED)

-include $(wildcard *.d)
