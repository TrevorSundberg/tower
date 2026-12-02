# Use GNU Make 4.3+ from a private Linux x64 build directory.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)../../..)
TOWERC ?= $(CURDIR)/tower-linux-x64/towerc
SDK ?= /usr
SYSROOT ?= /
LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
common := --foundation $(src)/foundation.tower --jobs 1
package := $(common) --providers $(src)/library/graphics/providers/catalog.tower --emit shader
wgsl := --target wasm32-unknown-unknown --webidl
spv := --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK)

.PHONY: all check
all: history.wgsl history.spv transpose.wgsl transpose.spv vertex.spv

define shader
$(1).$(2) $(1).$(2).manifest &: $(3) $(TOWERC) $(rules)
	$(TOWERC) $$< $(package) $($(2)) --shader-stage $(4) --symbol $(5) --shader-asset $(1) --depfile $(1).$(2).d -o $(1).$(2)
endef
$(foreach format,wgsl spv,$(eval $(call shader,history,$(format),$(here)select.tower,fragment,selected_fragment)))
$(foreach format,wgsl spv,$(eval $(call shader,transpose,$(format),$(here)transpose.tower,fragment,selected_transpose)))
$(eval $(call shader,vertex,spv,$(here)../color/select_vertex.tower,vertex,selected_vertex))

# Marshal precompiled little-endian words into aligned Tower data segments.
history/products.tower transpose/products.tower: %/products.tower: %.spv vertex.spv $(rules)
	mkdir -p $*
	{ echo 'import tower;'; echo 'var check_transpose = $(if $(filter transpose,$*),true,false);'; \
	  for stage in vertex fragment; do \
	    path=vertex.spv; if [[ $$stage == fragment ]]; then path=$<; fi; \
	    size=$$(wc -c < "$$path"); test $$((size % 4)) -eq 0; \
	    echo "var $${stage}_words: u32[$$((size / 4))] = {"; \
	    od --endian=little -An -v -tu4 "$$path" | tr -s ' ' | sed 's/^ //;s/ /, /g;s/$$/,/'; \
	    echo '};'; done; } > $@.tmp
	mv $@.tmp $@

history/vulkan_check.tower transpose/vulkan_check.tower: %/vulkan_check.tower: $(here)vulkan_check.tower
	mkdir -p $*
	cp $< $@

history/check transpose/check: %/check: %/vulkan_check.tower %/products.tower $(TOWERC) $(LOADER) $(rules)
	$(TOWERC) $< $(common) --cc $(CC) --target x86_64-pc-linux-gnu --sysroot $(SYSROOT) --link $(LOADER) --depfile $*.native.d -o $@

check: all history/check transpose/check
	for module in history transpose vertex; do $(SDK)/bin/spirv-val --target-env vulkan1.1 $$module.spv; done
	./history/check
	./transpose/check

.DELETE_ON_ERROR:
-include history.wgsl.d history.spv.d transpose.wgsl.d transpose.spv.d vertex.spv.d history.native.d transpose.native.d

# PR 24 supplies the independent control and the WebGPU device harness.
repo := $(src)/..
control := 63f78a24569d0ee2e096f7afbba24ad24342fae4
webtest := scaffolding/tests/webgpu
get = git -C $(repo) show $(control):
.PHONY: browser
browser: site/storage.wasm site/control.wasm site/$(webtest)/check_storage_read.mjs site/playground/src/graphics-imports.mjs site/playground/src/host-bytes.mjs

guest/browser_texture.tower: $(rules)
	mkdir -p guest
	$(get)scaffolding/library/graphics/webgpu/browser_texture.tower | sed 's/import \.gpu;/import library.graphics.gpu;/;s/import \.providers/import library.graphics.providers/' > $@
guest/control.tower: $(rules)
	mkdir -p guest
	$(get)$(webtest)/storage_read.tower | sed 's/import library.graphics.webgpu.browser_texture;/import browser_texture;/' > $@
guest/selected.tower: guest/control.tower
	sed -e '/^var fragment = /d' -e '/^import tower;/a import generated_fragment;' $< > $@
guest/generated_fragment.tower: history.wgsl $(rules)
	mkdir -p guest
	{ echo 'import tower;'; echo "var code: u8[$$(($$(wc -c < $<) + 1))] = {"; \
	  od -An -v -tu1 $< | tr -s ' ' | sed 's/^ //;s/ /, /g;s/$$/,/'; \
	  echo '0}; var fragment: u8* = &code[0];'; } > $@

site/storage.wasm: guest/selected.tower guest/generated_fragment.tower guest/browser_texture.tower $(TOWERC) $(rules)
	mkdir -p site
	$(TOWERC) $< $(common) --target wasm32-unknown-unknown --depfile storage.wasm.d -o $@
site/control.wasm: guest/control.tower guest/browser_texture.tower $(TOWERC) $(rules)
	mkdir -p site
	$(TOWERC) $< $(common) --target wasm32-unknown-unknown --depfile control.wasm.d -o $@

site/$(webtest)/check_storage_read.mjs site/playground/src/graphics-imports.mjs site/playground/src/host-bytes.mjs: site/%: $(rules)
	mkdir -p $(dir $@)
	$(get)$* > $@

-include storage.wasm.d control.wasm.d
