# Linux preparation. Invoke in a separate output directory.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
sources := $(abspath $(dir $(recipe))/../..)
tc := $(sources)/../bootstrap/linux-x64/towerc
app := $(sources)/examples/playground_vertex_color/main.tower
color := $(sources)/examples/shader_vertex_color
flags := --jobs 1 --foundation $(sources)/foundation.tower
windows := $(flags) --target x86_64-pc-windows-msvc
.DELETE_ON_ERROR:
.PHONY: prepare
prepare: original.obj swapped.obj restored.obj indexed-direct.obj indexed-indirect.obj bound_vertex.hlsl flat_fragment.hlsl fixture
	mkdir -p oracles
	cd oracles && ../fixture
	cmp oracles/positions.bin $(color)/webgpu/positions.bin
	cmp oracles/colors.bin $(color)/webgpu/colors.bin
	cmp $(app) restored.tower
	cmp original.obj restored.obj
	sha256sum -c $(dir $(recipe))/vertex.sha256

swapped.tower: $(app)
	grep -Fxq 'var swap_colors = false;' $<
	sed 's/^var swap_colors = false;/var swap_colors = true;/' $< > $@
restored.tower: swapped.tower
	sed 's/^var swap_colors = true;/var swap_colors = false;/' $< > $@

original.obj: $(app)
swapped.obj: swapped.tower
restored.obj: restored.tower
original.obj swapped.obj restored.obj: $(tc) $(recipe)
	$(tc) $(if $(filter original.obj,$@),$(app),$(@:.obj=.tower)) $(windows) --emit object --depfile $@.d -o $@

indexed-%.obj: $(sources)/tests/gpu_indexed/%_scene.tower $(tc) $(recipe)
	$(tc) $< $(windows) --emit object --depfile $@.d -o $@

bound_vertex.spv: $(color)/vertex.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target vulkan1.1 --shader-stage vertex --entry vertex --depfile $@.d -o $@
flat_fragment.spv: $(sources)/examples/shader_indirect/shaders/flat_fragment.tower $(tc) $(recipe)
	$(tc) $< $(flags) --target vulkan1.1 --shader-stage fragment --entry pixel --depfile $@.d -o $@
bound_vertex.hlsl: flip := --flip-vert-y
%.hlsl: %.spv $(recipe)
	spirv-val --target-env vulkan1.1 $<
	spirv-cross $< --hlsl --shader-model 50 $(flip) --output $@

fixture.o: $(color)/webgpu/fixture.tower $(tc) $(recipe)
	$(tc) $< $(flags) --library --depfile $@.d -o $@
# This library object's only externals are standard C file I/O.
fixture: fixture.o $(recipe)
	$(CC) $(LDFLAGS) -Wl,--dependency-file=$@.d $< -o $@

-include original.obj.d swapped.obj.d restored.obj.d indexed-direct.obj.d indexed-indirect.obj.d bound_vertex.spv.d flat_fragment.spv.d fixture.o.d fixture.d
