# Linux x64. Invoke from an output directory; only draw.metal goes to the Mac.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(recipe))
sources := $(abspath $(example)/../..)
kit := $(sources)/../bootstrap/linux-x64
tc := $(kit)/towerc
host_runtime := $(kit)/share/tower/runtime-host-linux-x64.ll
SYSROOT ?= /
sdk_lib := $(abspath $(SYSROOT)/usr/lib/x86_64-linux-gnu)
startup := $(addprefix $(sdk_lib)/,Scrt1.o crti.o crtn.o libc.so.6)
CROSS_LIBDIR ?= /usr/lib/x86_64-linux-gnu
cross := $(CROSS_LIBDIR)/libspirv-cross-c-shared.so.0
cross_hash := 9ae0f964e6670dfef0d7166481cf741793294bea0f416e25d6dfb018fd007e10
indirect := $(sources)/examples/shader_indirect/shaders
.DEFAULT_GOAL := draw.metal
.DELETE_ON_ERROR:

translate.o: $(example)translate.tower $(tc) $(recipe)
	$(tc) $< --library --jobs 1 --bedrock $(sources)/bedrock.tower --foundation $(sources)/foundation.tower --depfile $@.d -o $@

translate_runtime.o: $(host_runtime) $(recipe)
	opt -passes=internalize,globaldce -internalize-public-api-list=tower_reallocate,tower_deallocate $< -o translate_runtime.bc
	llc -relocation-model=pic -filetype=obj translate_runtime.bc -o $@

translate: translate.o translate_runtime.o $(host_runtime) $(cross) $(startup) $(tc) $(recipe)
	printf '%s  %s\n' '$(cross_hash)' '$(cross)' | sha256sum -c -
	$(tc) --jobs 1 --link-executable translate.o translate_runtime.o $(cross) --sysroot $(SYSROOT) -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

# Metal export, Tower source, Vulkan stage, Tower export, optional fragment push-buffer index.
define shader
$(1).spv: $(2) $(tc) $(recipe)
	$(tc) $$< --jobs 1 --target vulkan1.1 --shader-stage $(3) --entry $(4) --depfile $$@.d -o $$@
$(1).msl: $(1).spv translate
	LD_LIBRARY_PATH="$(CROSS_LIBDIR):$$$$LD_LIBRARY_PATH" ./translate $$< $(3) $(1) $$@ $(5)
entries += $(1)
endef
$(eval $(call shader,vertex_count,$(indirect)/count.tower,compute,vertex_count))
$(eval $(call shader,flat_vertex,$(indirect)/flat_vertex.tower,vertex,vertex))
$(eval $(call shader,flat_fragment,$(indirect)/flat_fragment.tower,fragment,pixel))
$(eval $(call shader,uniform_vertex,$(indirect)/triangle.tower,vertex,vertex))
$(eval $(call shader,uniform_fragment,$(indirect)/draw_color.tower,fragment,pixel,1))
$(eval $(call shader,bound_vertex,$(sources)/examples/shader_vertex_color/vertex.tower,vertex,vertex))

draw.metal: $(addsuffix .msl,$(entries))
	cat $^ > $@.tmp && mv $@.tmp $@

-include translate.o.d translate.d $(addsuffix .spv.d,$(entries))
