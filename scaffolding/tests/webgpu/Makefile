rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
src := $(abspath $(here)/../..)
shader_dir ?= $(here)
common := --foundation $(src)/foundation.tower --jobs 1
package := $(common) --providers $(src)/library/graphics/providers/catalog.tower --emit shader --shader-asset vertex --shader-stage vertex --symbol selected_vertex
web := --target wasm32-unknown-unknown
SDK ?= /usr
SYSROOT ?= /

.PHONY: all
all: caller.wasm vertex.spv

vertex.wgsl vertex.wgsl.manifest &: $(shader_dir)/select_vertex.tower $(shader_dir)/indexed_vertex.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(package) $(web) --webidl --depfile vertex.wgsl.d -o vertex.wgsl

vertex.spv vertex.spv.manifest &: $(shader_dir)/select_vertex.tower $(shader_dir)/indexed_vertex.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(package) --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK) --depfile vertex.spv.d -o vertex.spv

embed: $(src)/examples/shader_package/color/embed.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --cc $(CC) --sysroot $(SYSROOT) --depfile embed.d -o $@

vertex_input.tower: vertex.wgsl vertex.wgsl.manifest embed
	FLAT_RGB_VERTEX=1 ARTIFACT=$< MANIFEST=$<.manifest ENTRY=indexed_vertex OUTPUT=$@.tmp ./embed
	mv $@.tmp $@

caller_indexed.tower: $(here)caller_indexed.tower
	cp $< $@

caller.wasm: caller_indexed.tower vertex_input.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) $(web) --depfile caller.d -o $@

.DELETE_ON_ERROR:
-include vertex.wgsl.d vertex.spv.d embed.d caller.d
