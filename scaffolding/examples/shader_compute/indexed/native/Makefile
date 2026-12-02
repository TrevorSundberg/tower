# Run with -f in a separate build directory for each frozen layout.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
indexed := $(abspath $(example)..)
static := $(indexed)/static/
site := $(abspath $(indexed)/../webgpu)
host := $(example)host.tower
guest := $(abspath linked_guest.tower)
.DELETE_ON_ERROR:
.DEFAULT_GOAL := linked
include $(site)/native.mk

src := $(sources)
common := --foundation $(src)/foundation.tower --jobs 1
include $(site)/../native_vulkan/compiler.mk
SDK ?= /usr
SYSROOT ?= /
BUILD_CC ?= clang
layout_file := storage.layout
native_elf := 1
include $(static)stage.mk

storage.layout:
	printf '%s\n' '3:23' > $@

# Use the published command sequence and CPU oracle with the resident package.
$(guest): $(indexed)/main.tower $(rules) vulkan_artifact.tower
	sed -e 's/^import words;/import examples.shader_compute.indexed.words;\nimport examples.shader_compute.indexed.native.linked;\nimport vulkan_artifact;/' \
	    -e '/^struct Packet/i extern fn indexed_seed(): u32;' \
	    -e '/^var reference = input;/i input.words[3] = indexed_seed();' \
	    -e 's/gpu_shader(commands, "words")/linked_words_shader(commands, words_storage, words_bytes)/' \
	    -e 's/pipeline, 3, 23, storage/pipeline, words_storage.group, words_storage.binding, storage/' $< > $@

embedded.o: $(site)/../native_vulkan/embedded_linux_x64.S words.spv vulkan_artifact.tower $(rules)
	$(CC) -DSHADER_ACCESSOR=linked_words_bytes -DSHADER_FILE='"words.spv"' -c $< -o $@

objects := embedded.o guest.o host.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
linked: $(objects) $(runtime)
	$(CC) -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d $(objects) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

.PHONY: check
check: linked embed
	SDK=$(SDK) bash $(example)check.sh

-include $(wildcard *.d)
