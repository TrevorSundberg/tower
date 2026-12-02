# Run in an output directory. The SDK consumes the three HLSL files and guest object.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
sources := $(abspath $(dir $(recipe))/../..)
color := $(sources)/examples/shader_vertex_color
tc := $(sources)/../bootstrap/linux-x64/towerc
flags := --jobs 1 --foundation $(sources)/foundation.tower
stages := vertex fragment three_quarter/fragment
.PHONY: prepare shaders stock
.DELETE_ON_ERROR:
prepare: shaders perspective_memory.obj memory_provider.obj perspective.obj perspective_provider.obj perspective_window.obj window_provider.obj perspective_desktop.obj
shaders: $(addsuffix .hlsl,$(stages))
stock: prepare
	sha256sum -c $(dir $(recipe))perspective.sha256

perspective.obj: $(color)/webgpu/perspective/main.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target x86_64-pc-windows-msvc --emit object --depfile $@.d -o $@

perspective_provider.obj: $(dir $(recipe))perspective_sample.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target x86_64-pc-windows-msvc --library --depfile $@.d -o $@

perspective_memory.obj: perspective.obj $(recipe)
	llvm-objcopy-19 --redefine-sym gpu_render_pipeline=perspective_pipeline $< $@

memory_provider.obj: $(dir $(recipe))perspective_memory.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target x86_64-pc-windows-msvc --library --depfile $@.d -o $@

perspective_window.obj: perspective.obj $(recipe)
	llvm-objcopy-19 --redefine-sym tower_main=native_gpu_script $< $@

perspective_desktop.obj: $(dir $(recipe))perspective_desktop.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target x86_64-pc-windows-msvc --library --depfile $@.d -o $@

window_provider.obj: $(dir $(recipe))perspective_window.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target x86_64-pc-windows-msvc --emit object --depfile $@.d -o $@

define shader
$(1).spv: $(color)/$(2).tower $(tc) $(recipe)
	$(tc) $$< $(flags) --target vulkan1.1 --shader-stage $(3) --entry $(4) --depfile $$@.d -o $$@
endef
$(eval $(call shader,vertex,smooth_vertex,vertex,perspective))
$(eval $(call shader,fragment,smooth_fragment,fragment,pixel))
$(eval $(call shader,three_quarter/fragment,literal_factors,fragment,three_quarters))

three_quarter/fragment.spv: | three_quarter
three_quarter:
	mkdir -p $@

vertex.hlsl: flip := --flip-vert-y
%.hlsl: %.spv $(recipe)
	spirv-val --target-env vulkan1.1 $<
	spirv-cross $< --hlsl --shader-model 50 $(flip) --output $@

-include memory_provider.obj.d perspective_desktop.obj.d window_provider.obj.d perspective_provider.obj.d perspective.obj.d $(addsuffix .spv.d,$(stages))
