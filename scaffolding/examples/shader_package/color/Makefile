# Invoke with make -C <private build directory> -f <absolute path to this file>.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)../../..)
TOWERC ?= $(CURDIR)/tower-linux-x64/towerc
SYSROOT ?= /
SDK ?= /usr
common := --foundation $(src)/foundation.tower --jobs 1
package := $(common) --providers $(src)/library/graphics/providers/catalog.tower --emit shader
web := --target wasm32-unknown-unknown
vk := --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK)

.PHONY: all vulkan
all: color.wasm reference.wasm graphics-imports.mjs host-bytes.mjs
vulkan: vertex.spv fragment.spv

define shader_rule
$(1).$(2) $(1).$(2).manifest &: $(here)select_$(1).tower $(TOWERC) $(rules)
	$(TOWERC) $$< $(package) $(3) --shader-asset $(1) --shader-stage $(1) --symbol selected_$(1) --depfile $(1).$(2).d -o $(1).$(2)
endef
$(foreach stage,vertex fragment,$(eval $(call shader_rule,$(stage),wgsl,$(web) --webidl)))
$(foreach stage,vertex fragment,$(eval $(call shader_rule,$(stage),spv,$(vk))))

embed: $(here)embed.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) --depfile embed.d -o $@

vertex_input.tower: entry := vertex
fragment_input.tower: entry := columns
vertex_input.tower fragment_input.tower: %_input.tower: %.wgsl %.wgsl.manifest embed
	ARTIFACT=$< MANIFEST=$<.manifest ENTRY=$(entry) OUTPUT=$@.tmp ./embed && mv $@.tmp $@

program.tower: $(here)app.tower
	cp $< $@
color.wasm: program.tower vertex_input.tower fragment_input.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) $(web) --depfile color.d -o $@
reference.wasm: $(here)../color_reference.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) $(web) --depfile reference.d -o $@
graphics-imports.mjs host-bytes.mjs: %.mjs: $(src)/../playground/src/%.mjs
	cp $< $@

.DELETE_ON_ERROR:
-include vertex.wgsl.d fragment.wgsl.d vertex.spv.d fragment.spv.d embed.d color.d reference.d

# Build each native descriptor from its complete compiler receipt.
VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
vertex_native.tower: entry := vertex
fragment_native.tower: entry := columns
vertex_native.tower fragment_native.tower: %_native.tower: %.spv %.spv.manifest embed
	EMBED_SPIRV=1 ENTRY=$(entry) ARTIFACT=$< MANIFEST=$<.manifest OUTPUT=$@.tmp ./embed && mv $@.tmp $@

native.tower: $(here)native.tower
	cp $< $@
native_color: native.tower vertex_native.tower fragment_native.tower $(TOWERC) $(rules) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) --link $(VULKAN_LOADER) --link $(ATOMIC_LIBRARY) --depfile $@.d -o $@

-include native_color.d

.PHONY: check-native
check-native: native_color reference.wasm
	./native_color
	node $(here)check_native.mjs reference.wasm .
