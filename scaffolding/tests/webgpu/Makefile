rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)/../..)
shader_dir ?= $(here)
common := --foundation $(src)/foundation.tower --jobs 1
package := $(common) --providers $(src)/library/graphics/providers/catalog.tower --emit shader
web := --target wasm32-unknown-unknown
SDK ?= /usr
SYSROOT ?= /

.PHONY: all
all: caller.wasm vertex.spv

define stage_rule
$(1).$(2) $(1).$(2).manifest &: $(shader_dir)/select_$(1).tower $(shader_dir)/indexed_$(1).tower $(TOWERC) $(rules)
	$(TOWERC) $$< $(package) $(3) --shader-asset $(1) --shader-stage $(1) --symbol selected_$(1) --depfile $(1).$(2).d -o $(1).$(2)
endef
$(foreach stage,vertex fragment,$(eval $(call stage_rule,$(stage),wgsl,$(web) --webidl)))
$(foreach stage,vertex fragment,$(eval $(call stage_rule,$(stage),spv,--target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK))))

embed: $(src)/examples/shader_package/color/embed.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --cc $(CC) --sysroot $(SYSROOT) --depfile embed.d -o $@

vertex_input.tower fragment_input.tower: %_input.tower: %.wgsl %.wgsl.manifest embed
	ARTIFACT=$< MANIFEST=$<.manifest OUTPUT=$@.tmp ./embed && mv $@.tmp $@

vertex_native.tower fragment_native.tower: %_native.tower: %.spv %.spv.manifest embed
	EMBED_SPIRV=1 ARTIFACT=$< MANIFEST=$<.manifest OUTPUT=$@.tmp ./embed && mv $@.tmp $@

caller_indexed.tower: $(here)caller_indexed.tower
	cp $< $@

caller.wasm: caller_indexed.tower vertex_input.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) $(web) --depfile caller.d -o $@

.DELETE_ON_ERROR:
# The package driver stages checked outputs. Keep every accepted peer when a grouped recipe rejects an edit.
.PRECIOUS: vertex.wgsl vertex.wgsl.manifest vertex.spv vertex.spv.manifest fragment.wgsl fragment.wgsl.manifest fragment.spv fragment.spv.manifest
-include vertex.wgsl.d vertex.spv.d embed.d caller.d


.PHONY: pair
pair: pair.wasm native_pair vertex.wgsl fragment.wgsl vertex.spv fragment.spv

providers := --providers $(src)/library/graphics/providers/catalog.tower
pair_sources := pair_stages.tower indexed_vertex.tower indexed_fragment.tower

pair.wasm: pair.tower $(pair_sources) $(TOWERC) $(rules)
	$(TOWERC) $< $(common) $(web) --webidl $(providers) --depfile pair.wasm.d -o $@

VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
native_pair: native_pair.tower $(pair_sources) $(TOWERC) $(rules) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK) $(providers) --cc $(CC) --sysroot $(SYSROOT) --link $(VULKAN_LOADER) --link $(ATOMIC_LIBRARY) --depfile native_pair.d -o $@

pair.tower native_pair.tower pair_stages.tower: %.tower: $(here)%.tower
	cp $< $@

indexed_vertex.tower indexed_fragment.tower: %.tower: $(shader_dir)/%.tower
	cp $< $@

-include fragment.wgsl.d fragment.spv.d pair.wasm.d native_pair.d
