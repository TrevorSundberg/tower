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
shaders := count.spv flat_vertex.spv flat_fragment.spv
libraries := $(SDL3_LIBRARY) $(VULKAN_LOADER) $(ATOMIC_LIBRARY)

.PHONY: all check
.DELETE_ON_ERROR:
all: window reference $(shaders)

guest.ll: $(sources)/examples/playground_indirect/main.tower $(TOWERC)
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

window: joined.o runtime.o $(libraries) $(runtime)
	$(CC) -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d,-u,tower_main,--defsym=native_gpu_script=tower_main joined.o runtime.o $(libraries) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

reference.o: $(indirect)/fixture.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

color.o: $(indirect)/shaders/draw_color.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

reference: reference.o color.o runtime.o $(runtime) $(ATOMIC_LIBRARY)
	$(CC) -Wl,--gc-sections,--dependency-file=$@.d reference.o color.o runtime.o $(ATOMIC_LIBRARY) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

count.spv: stage := compute
count.spv: entry := vertex_count
flat_vertex.spv: stage := vertex
flat_vertex.spv: entry := vertex
flat_fragment.spv: stage := fragment
flat_fragment.spv: entry := pixel
$(shaders): %.spv: $(indirect)/shaders/%.tower $(SHADER_TOWERC)
	$(SHADER_TOWERC) $< --jobs 1 --target vulkan1.1 --shader-stage $(stage) --entry $(entry) --depfile $@.d -o $@
	spirv-val --target-env vulkan1.1 $@

compute_failure.o: $(example)/compute_failure.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

failure: joined.o runtime.o compute_failure.o $(libraries) $(runtime)
	$(CC) -Wl,--gc-sections,--dependency-file=$@.d,-u,tower_main,--defsym=native_gpu_script=tower_main,--wrap=vkCreateComputePipelines,--wrap=vkQueueSubmit joined.o runtime.o compute_failure.o $(libraries) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

check: all failure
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

-include guest.ll.d window.ll.d reference.o.d color.o.d $(addsuffix .d,$(shaders)) window.d reference.d compute_failure.o.d failure.d
