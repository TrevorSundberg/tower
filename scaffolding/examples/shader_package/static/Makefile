# Run from a private build directory with GNU Make 4.3 or later.
here := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
rules := $(here)Makefile
src := $(abspath $(here)../../..)
TOWERC ?= $(CURDIR)/tower-linux-x64/towerc
SYSROOT ?= /
common := --foundation $(src)/foundation.tower --jobs 1
target := wasm32-unknown-unknown
shader := $(common) --providers $(src)/library/graphics/providers/catalog.tower --emit shader --target $(target) --webidl

.PHONY: all
all: site/index.html site/resident.wasm site/graphics-imports.mjs site/host-bytes.mjs

# Keep the resolver and selector names in the build.
define stage_rule
$(1).wgsl $(1).wgsl.manifest &: $(here)select.tower $(TOWERC) $(rules)
	$(TOWERC) $$< $(shader) --shader-asset $(2) --symbol selected_$(1) --shader-stage $(2) --depfile $(1).d -o $(1).wgsl
endef
$(eval $(call stage_rule,vertex,vertex))
$(eval $(call stage_rule,original,fragment))
$(eval $(call stage_rule,edited,fragment))

embed: $(here)embed.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) --depfile embed.d -o $@

vertex_input.tower: entry := perspective
original_input.tower: entry := pixel
edited_input.tower: entry := three_quarters
vertex_input.tower original_input.tower edited_input.tower: %_input.tower: %.wgsl %.wgsl.manifest embed
	ARTIFACT=$< MANIFEST=$<.manifest ENTRY=$(entry) OUTPUT=$@.tmp ./embed && mv $@.tmp $@

# Resolve the generated imports beside the application root in the build tree.
program.tower: $(here)app.tower $(rules)
	cp $< $@

resident.wasm: program.tower vertex_input.tower original_input.tower edited_input.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target $(target) --raw-ir resident.ll --depfile resident.d -o $@

site:
	mkdir -p $@
site/resident.wasm: resident.wasm | site
	cp $< $@
site/index.html: $(here)index.html | site
	cp $< $@
site/graphics-imports.mjs site/host-bytes.mjs: site/%.mjs: $(src)/../playground/src/%.mjs | site
	cp $< $@

.DELETE_ON_ERROR:
-include vertex.d original.d edited.d embed.d resident.d
