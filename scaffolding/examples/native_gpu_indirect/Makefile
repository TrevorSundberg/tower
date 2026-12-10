# Invoke from a separate build directory with make -f /path/to/this/Makefile.
example := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
sources := $(abspath $(example)/../..)
repo := $(abspath $(sources)/..)
TOWERC ?= $(repo)/bootstrap/linux-x64/towerc
SHADER_TOWERC ?= $(repo)/build/native/towerc
libdir ?= /usr/lib/x86_64-linux-gnu
SDL3_LIBRARY ?= $(libdir)/libSDL3.so.0
VULKAN_LOADER ?= $(libdir)/libvulkan.so.1
ATOMIC_LIBRARY ?= $(libdir)/libatomic.so.1
runtime := $(dir $(TOWERC))share/tower/runtime-host-linux-x64.ll
api := tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer
native := --target x86_64-unknown-linux-gnu --jobs 1 --bedrock $(sources)/bedrock.tower --foundation $(sources)/foundation.tower
indirect := $(sources)/examples/shader_indirect
color_sample := $(sources)/examples/shader_vertex_color
bound_archive := $(repo)/distributions/tower-vertex-color-b4f16158-linux-x64.tar.gz
shaders := count.spv flat_vertex.spv flat_fragment.spv triangle.spv
bound_shaders := vertex.spv perspective_vertex.spv smooth_fragment.spv
libraries := $(SDL3_LIBRARY) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)

.PHONY: all check
.DELETE_ON_ERROR:
all: window bound.window perspective.window reference $(shaders) $(bound_shaders) draw_color.spv

bound := $(sources)/examples/playground_vertex_color/main.tower
perspective := $(color_sample)/webgpu/perspective/main.tower
indirect_guest := $(sources)/examples/playground_indirect/main.tower
scenes := bound perspective vertex_ranges vertex_rebind computed_color uniform_ranges swapped edited uniform wrong_format wrong_usage unknown_usage wrong_uniform frame_readbacks
scenes += resident
build_scenes = $(scenes) compiled_perspective
frame_readbacks := $(sources)/examples/playground_webgpu/frame_readbacks.tower
vertex_ranges := $(example)/vertex_ranges.tower
vertex_rebind := $(example)/vertex_rebind.tower
computed_color := $(example)/computed_color.tower
uniform_ranges := $(example)/uniform_ranges.tower
swapped.tower: $(bound)
	sed 's/swap_colors = false/swap_colors = true/' $< > $@
edited.tower: $(perspective)
	sed 's/vertex_one_red: f32 = 0.5/vertex_one_red: f32 = 0.75/' $< > $@
resident.tower: $(perspective)
	sed -e '/^import library.graphics.gpu;/a import examples.native_gpu_indirect.resident_stages;' \
	    -e 's/var vertex = gpu_shader(frame, "vertex");/var stages = resident_stages(frame); var vertex = stages.vertex;/' \
	    -e 's/gpu_shader(frame, "fragment")/stages.fragment/' $< > $@
uniform.tower: $(indirect_guest)
	sed 's/flat_color = true/flat_color = false/' $< > $@
wrong_format.tower: $(bound)
	sed 's/format: GpuUint32/format: GpuFloat32/' $< > $@
unknown_usage.tower: $(bound)
	sed 's/GpuCopyDestination | GpuVertex/GpuCopyDestination | ~convert(u32, 0)/' $< > $@
wrong_usage.tower: $(bound)
	sed 's/GpuCopyDestination | GpuVertex/GpuCopyDestination/' $< > $@
wrong_uniform.tower: uniform.tower
	sed 's/gpu_buffer(frame, GpuUniform/gpu_buffer(frame, GpuCopySource/' $< > $@

# Resolve one source per guest. Keep every variant's IR and executable independent.
.SECONDEXPANSION:
$(addsuffix .guest.ll,$(build_scenes)): %.guest.ll: $$(or $$($$*),$$*.tower) $(TOWERC)
	$(TOWERC) $< $(native) --emit llvm-optimized --depfile $@.d -o $@

$(addsuffix .opt.bc,$(build_scenes)): %.opt.bc: %.guest.ll window.ll
	llvm-link $^ -o $*.joined.bc
	opt -passes='default<O2>' $*.joined.bc -o $@

$(addsuffix .joined.o,$(build_scenes)): %.joined.o: %.opt.bc
	llc -relocation-model=pic -function-sections -data-sections -filetype=obj $< -o $@

vertex_rebind.window: private scene_wrap := -Wl,--wrap=vkBindBufferMemory,--wrap=vkDestroyBuffer,--wrap=vkCmdBindVertexBuffers
window: scene_object := joined.o
$(addsuffix .window,$(build_scenes)): scene_object = $(@:.window=.joined.o)
window: joined.o
$(addsuffix .window,$(build_scenes)): %.window: %.joined.o
window $(addsuffix .window,$(build_scenes)): runtime.o $(libraries) $(runtime)
	$(CC) $(scene_wrap) -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d,-u,tower_main,--defsym=native_gpu_script=tower_main $(scene_object) runtime.o $(libraries) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

$(bound_shaders): %.spv: $(bound_archive)
	tar -xOzf $< tower-vertex-color/$@ > $@
	spirv-val --target-env vulkan1.1 $@

draw_color.spv: $(indirect)/shaders/draw_color.spv
	cp $< $@
	spirv-val --target-env vulkan1.1 $@

guest.ll: $(indirect_guest) $(TOWERC)
	$(TOWERC) $< $(native) --emit llvm-optimized --depfile $@.d -o $@

window.ll: $(example)/window.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --emit llvm-optimized --depfile $@.d -o $@

joined.bc: guest.ll window.ll
	llvm-link $^ -o $@

joined-opt.bc: joined.bc
	opt -passes='default<O2>' $< -o $@

joined.o: joined-opt.bc
	llc -relocation-model=pic -function-sections -data-sections -filetype=obj $< -o $@

runtime.bc: $(runtime)
	opt -passes=internalize,globaldce -internalize-public-api-list=$(api) $< -o $@

runtime.o: runtime.bc
	llc -relocation-model=pic -function-sections -data-sections -filetype=obj $< -o $@

reference.o: $(indirect)/fixture.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

color.o: $(indirect)/shaders/draw_color.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

reference: reference.o color.o runtime.o $(runtime) $(ATOMIC_LIBRARY)
	$(CC) -Wl,--gc-sections,--dependency-file=$@.d reference.o color.o runtime.o $(ATOMIC_LIBRARY) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

triangle.spv: stage := vertex
triangle.spv: entry := vertex
count.spv: stage := compute
count.spv: entry := vertex_count
flat_vertex.spv: stage := vertex
flat_vertex.spv: entry := vertex
flat_fragment.spv: stage := fragment
flat_fragment.spv: entry := pixel
$(shaders): %.spv: $(indirect)/shaders/%.tower $(SHADER_TOWERC)
	$(SHADER_TOWERC) $< --jobs 1 --target vulkan1.1 --shader-stage $(stage) --entry $(entry) --depfile $@.d -o $@
	spirv-val --target-env vulkan1.1 $@

# The headless contract uses the same emitted and validated indirect stages.
.PHONY: check-timestamps
check-timestamps: vulkan_offscreen count.spv flat_vertex.spv flat_fragment.spv
	./vulkan_offscreen

vulkan_offscreen: $(sources)/tests/gpu_timestamps/vulkan_offscreen.tower $(TOWERC) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
	$(TOWERC) $< $(native) --providers $(sources)/library/graphics/providers/catalog.tower --api vulkan --link $(VULKAN_LOADER) --link $(ATOMIC_LIBRARY) --depfile $@.d -o $@
-include vulkan_offscreen.d

compute_failure.o: $(example)/compute_failure.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

failure: joined.o runtime.o compute_failure.o $(libraries) $(runtime)
	$(CC) -Wl,--gc-sections,--dependency-file=$@.d,-u,tower_main,--defsym=native_gpu_script=tower_main,--wrap=vkCreateComputePipelines,--wrap=vkQueueSubmit joined.o runtime.o compute_failure.o $(libraries) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

check: all failure check-bindings
	./reference flat-zero 720 450 > expected.rgba
	./window > window.log 2>&1 || { cat window.log; exit 1; }
	cat window.log
	grep -qx 'vertex_count=3' window.log
	if grep -Ei 'VUID-|validation (error|warning)|SYNC-HAZARD' window.log; then exit 1; fi
	cmp expected.rgba surface.rgba
	sha256sum surface.rgba
	@rc=0; ./failure > failure.log 2>&1 || rc=$$?; cat failure.log; test "$$rc" = 1
	grep -qx 'VkResult=-2' failure.log
	if grep -Ei 'VUID-|validation (error|warning)|SYNC-HAZARD|unexpected submission' failure.log; then exit 1; fi

-include $(wildcard *.guest.ll.d *.window.d) guest.ll.d window.ll.d reference.o.d color.o.d $(addsuffix .d,$(shaders)) window.d reference.d compute_failure.o.d failure.d

pixels.o: $(sources)/examples/native_metal/check_pixels.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

pixels: pixels.o runtime.o $(runtime) $(ATOMIC_LIBRARY)
	$(CC) -Wl,--gc-sections,--dependency-file=$@.d pixels.o runtime.o $(ATOMIC_LIBRARY) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

descriptor_checks.o: $(example)/descriptor_checks.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

comma := ,
wrap := vkCreateDescriptorPool vkAllocateDescriptorSets vkDestroyDescriptorPool vkQueueSubmit vkWaitForFences vkDeviceWaitIdle
controls: uniform.joined.o descriptor_checks.o runtime.o $(libraries) $(runtime)
	$(CC) $(addprefix -Wl$(comma)--wrap=,$(wrap)) -Wl,--gc-sections,--dependency-file=$@.d,-u,tower_main,--defsym=native_gpu_script=tower_main uniform.joined.o descriptor_checks.o runtime.o $(libraries) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

-include pixels.o.d pixels.d descriptor_checks.o.d controls.d


.PHONY: check-bindings
check-bindings: all $(addsuffix .window,$(scenes)) controls pixels check-resident
	bash $(example)/check_bindings.sh

.PHONY: check-resident
check-resident: resident.window perspective.window pixels perspective_vertex.spv smooth_fragment.spv
	bash $(example)/check_resident.sh

# Build the two imported declarations separately, so a stage import edit
# only invalidates its own SPIR-V, receipt and generated Tower module.
compiled_rules := $(example)/Makefile
SDK ?= /usr
shader_jobs ?= 1
compiled_flags := --foundation $(sources)/foundation.tower --jobs $(shader_jobs) --emit shader --target x86_64-pc-linux-gnu --api vulkan --providers $(sources)/library/graphics/providers/catalog.tower --shader-tools $(SDK)
compiled_%.spv compiled_%.spv.manifest &: $(example)/compiled/%.tower $(SHADER_TOWERC) $(compiled_rules)
	$(SHADER_TOWERC) $< $(compiled_flags) --shader-asset $* --shader-stage $* --symbol selected_$* --depfile compiled_$*.spv.d -o compiled_$*.spv

# This host program uses the shader SDK's own link runtime. The guest uses
# the application compiler's runtime through its existing native link rule.
HOST_SYSROOT ?= /
embed_graphics: $(sources)/examples/shader_package/embed_graphics.tower $(SHADER_TOWERC) $(compiled_rules)
	$(SHADER_TOWERC) $< --foundation $(sources)/foundation.tower --jobs 1 --target x86_64-pc-linux-gnu --sysroot $(HOST_SYSROOT) --depfile $@.d -o $@

compiled_vertex.tower: entry := perspective
compiled_fragment.tower: entry := pixel
compiled_vertex.tower compiled_fragment.tower: compiled_%.tower: compiled_%.spv compiled_%.spv.manifest embed_graphics
	STAGE=$* ENTRY=$(entry) ARTIFACT=$< MANIFEST=$<.manifest OUTPUT=$@.tmp ./embed_graphics && mv $@.tmp $@

compiled_perspective.tower: $(perspective) $(compiled_rules)
	sed -e '/^import library.graphics.gpu;/a import library.graphics.vulkan.memory_shader;\
import compiled_vertex as vs;\
import compiled_fragment as fs;' \
	    -e 's/var vertex = gpu_shader(frame, "vertex");/var vi = vs.stage_input(); var vertex = vk_gpu_shader_memory(frame, \&vi);/' \
	    -e 's/var pixel = gpu_shader(frame, "fragment");/var fi = fs.stage_input(); var pixel = vk_gpu_shader_memory(frame, \&fi);/' $< > $@

compiled_perspective.guest.ll: compiled_vertex.tower compiled_fragment.tower

-include compiled_vertex.spv.d compiled_fragment.spv.d embed_graphics.d

.PHONY: check-compiled-perspective
check-compiled-perspective: compiled_perspective.window perspective.window pixels perspective_vertex.spv smooth_fragment.spv
	bash $(example)/check_compiled.sh
