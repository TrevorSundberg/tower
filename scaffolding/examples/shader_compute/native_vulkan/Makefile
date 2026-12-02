# Invoke in an empty build directory with make -f /path/to/this/Makefile.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
site := $(abspath $(example)../webgpu)
.DELETE_ON_ERROR:
.PHONY: all check
all: linked
host := $(example)host.tower
guest := $(abspath linked_guest.tower)
include $(site)/native.mk

# The checked-in application bootstrap predates shader symbol requests.
SHADER_TOWERC ?= $(abspath compiler/tower-linux-x64/towerc)
SDK ?= /usr
$(abspath compiler/tower-linux-x64/towerc): $(sources)/../distributions/tower-linux-x64-0323b8ae.tar.gz
	mkdir -p compiler
	tar -xzf $< -C compiler
	cd compiler/tower-linux-x64 && sha256sum -c SHA256SUMS
	touch $@

selected.spv selected.spv.manifest &: $(example)select.tower $(SHADER_TOWERC) $(rules)
	$(SHADER_TOWERC) $< --foundation $(sources)/foundation.tower --jobs 1 --emit shader \
	    --target x86_64-pc-linux-gnu --api vulkan --providers $(sources)/library/graphics/providers/catalog.tower \
	    --shader-tools $(SDK) --shader-asset mix_word --symbol selected_mix --shader-stage compute \
	    --depfile selected.spv.d -o selected.spv

# Keep the portable command sequence. Only resolve its shader in the linked
# program and qualify the relative transform import in this generated location.
$(guest): $(site)/main.tower $(rules)
	sed -e 's/^import \.transforms;/import examples.shader_compute.transforms;\nimport examples.shader_compute.native_vulkan.linked;/' \
	    -e 's/gpu_shader(commands, "webgpu\/mix_word")/linked_mix_shader(commands)/' $< > $@

HOST_SYSROOT ?= /
verify: $(example)verify.tower $(SHADER_TOWERC) $(rules)
	$(SHADER_TOWERC) $< --foundation $(sources)/foundation.tower --jobs 1 --target x86_64-pc-linux-gnu \
	    --sysroot $(HOST_SYSROOT) --depfile $@.d -o $@

embedded.o: $(example)embedded_linux_x64.S selected.spv selected.spv.manifest verify $(rules)
	./verify
	$(CC) -c $< -o $@

objects := guest.o host.o embedded.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
short_span.o: $(example)short_span.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

short_range: extra := -Wl,--wrap=linked_mix_bytes short_span.o
short_range: short_span.o
linked short_range: $(objects) $(runtime)
	$(CC) -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d $(objects) $(extra) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

EXPECTED ?= $(site)/expected.bin
check: linked short_range
	bash $(example)check.sh $(EXPECTED)

-include $(wildcard *.d)
