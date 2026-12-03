rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)/../..)
shader_dir ?= $(here)
JOBS ?= 1
common := --foundation $(src)/foundation.tower --jobs $(JOBS)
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
# Each typed selector owns one accessor object per ABI. The one-shot roots
# import these same units and application bodies.
# Read a complete source tree in place so new transitive imports resolve
# beside their author. Keep the original four-file shader_dir override.
pair_dir ?= $(if $(wildcard $(shader_dir)/pair_vertex_stage.tower),$(abspath $(shader_dir)),.)
pair_modules := pair_stages pair_vertex_stage pair_fragment_stage vertex_product fragment_product pair_app native_pair_app
$(addsuffix .tower,$(pair_modules)) pair.tower native_pair.tower: %.tower: $(here)%.tower
	cp $< $@

indexed_vertex.tower indexed_fragment.tower: %.tower: $(shader_dir)/%.tower pair.sources.config
	cp $< $@

VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
vk := --target x86_64-pc-linux-gnu --api vulkan
wgsl_flags := $(web) --webidl $(providers)
spv_flags := $(vk) $(providers)
spv_tools := --shader-tools $(abspath $(SDK))
web_objects := vertex.web.o fragment.web.o
vk_objects := vertex.vk.o fragment.vk.o

# Make timestamps cover edits at a selected path. Also track changes of path
# and flags, including switches back to an older compiler, SDK or sysroot.
.PHONY: FORCE
pair.web.config: private tools := $(TOWERC)
pair.vk.config: private tools := $(TOWERC) $(SDK)/bin/spirv-as $(SDK)/bin/spirv-val
pair.web.config: private settings := $(abspath $(TOWERC)) $(abspath $(pair_dir)) $(abspath $(shader_dir)) $(common) $(wgsl_flags)
pair.vk.config: private settings := $(abspath $(TOWERC)) $(abspath $(pair_dir)) $(abspath $(shader_dir)) $(common) $(spv_flags) $(spv_tools) $(CC) $(SYSROOT) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
pair.sources.config: private settings := $(abspath $(shader_dir))
pair.web.config pair.vk.config pair.sources.config: FORCE
	@set -e; { printf '%s\n' "$(settings)"; $(if $(tools),stat -L -c '%d %i %s %y %z' $(tools),:); } >$@.tmp
	@cmp -s $@.tmp $@ && rm $@.tmp || mv -f $@.tmp $@

# Compile in a private sibling directory with the final target basename so
# the driver's depfile names the Make target. Publish the product last.
define compile_pair
	@set -eu; tmp=$$(mktemp -d .pair-build.XXXXXXXX); trap 'rm -rf "$$tmp"' EXIT; \
	(cd "$$tmp" && "$(abspath $(TOWERC))" "$(abspath $<)" $(common) $(1) $(TRACE) --depfile "$@.d" -o "$@"); \
	mv -f "$$tmp/$@.d" "$@.d"; mv -f "$$tmp/$@" "$@"
endef

$(web_objects): %.web.o: $(pair_dir)/pair_%_stage.tower $(pair_dir)/indexed_%.tower $(pair_dir)/%_product.tower pair.web.config $(TOWERC) $(rules)
	$(call compile_pair,$(wgsl_flags) --emit shader-object)
$(vk_objects): %.vk.o: $(pair_dir)/pair_%_stage.tower $(pair_dir)/indexed_%.tower $(pair_dir)/%_product.tower pair.vk.config $(TOWERC) $(rules)
	$(call compile_pair,$(spv_flags) $(spv_tools) --emit shader-object)

pair.wasm: $(pair_dir)/pair_app.tower $(pair_dir)/vertex_product.tower $(pair_dir)/fragment_product.tower $(web_objects) pair.web.config $(TOWERC) $(rules)
	$(call compile_pair,$(web) $(addprefix --link ,$(abspath $(web_objects))))
native_pair: $(pair_dir)/native_pair_app.tower $(pair_dir)/vertex_product.tower $(pair_dir)/fragment_product.tower $(vk_objects) pair.vk.config $(TOWERC) $(rules) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
	$(call compile_pair,--target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) $(addprefix --link ,$(abspath $(vk_objects) $(VULKAN_LOADER) $(ATOMIC_LIBRARY))))

# The driver writes absolute input paths even for locally built files.
pair_local_inputs := $(addsuffix .tower,$(pair_modules)) indexed_vertex.tower indexed_fragment.tower $(web_objects) $(vk_objects)
$(foreach input,$(pair_local_inputs),$(eval $(abspath $(input)): $(input) ;))

# An interrupted publication or missing depfile must retry before reuse.
pair_outputs := $(web_objects) $(vk_objects) pair.wasm native_pair
$(foreach out,$(pair_outputs),$(eval $(out): $(if $(wildcard $(out).d),$(out).d,FORCE)))
-include fragment.wgsl.d fragment.spv.d $(wildcard $(addsuffix .d,$(pair_outputs)))


vertex.wgsl vertex.wgsl.manifest fragment.wgsl fragment.wgsl.manifest: pair.web.config
vertex.spv vertex.spv.manifest fragment.spv fragment.spv.manifest: pair.vk.config

check_pair_image: $(here)check_pair_image.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --cc $(CC) --sysroot $(SYSROOT) --depfile $@.d -o $@

LOCATION ?= 0
.PHONY: check-pair
check-pair: pair check_pair_image vertex.wgsl.manifest fragment.wgsl.manifest vertex.spv.manifest fragment.spv.manifest
	@set -eu; for stage in vertex fragment; do for ext in wgsl spv; do \
	  unset VERTEX WGSL; if test "$$stage" = vertex; then export VERTEX=1; fi; \
	  if test "$$ext" = wgsl; then export WGSL=1; abi=web; app=pair.wasm; else abi=vk; app=native_pair; fi; \
	  for image in "$$stage.$$abi.o" "$$app"; do \
	    IMAGE=$$image LOCATION=$(LOCATION) ARTIFACT=$$stage.$$ext MANIFEST=$$stage.$$ext.manifest ./check_pair_image; \
	  done; \
	done; done
-include check_pair_image.d
