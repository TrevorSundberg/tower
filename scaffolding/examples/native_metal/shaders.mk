# Linux x64. Invoke from an output directory. MSL is input to the offline Apple SDK build.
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
color := $(sources)/examples/shader_vertex_color
.DEFAULT_GOAL := shaders
.PHONY: shaders
shaders: draw.metal vertex.metal fragment.metal three_quarter/vertex.metal three_quarter/fragment.metal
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

# Metal export, Tower source, Vulkan stage, Tower export, optional push slot, optional standalone asset (host entry main).
define shader
$(1).spv: $(2) $(tc) $(recipe)
	$(tc) $$< --jobs 1 --target vulkan1.1 --shader-stage $(3) --entry $(4) --depfile $$@.d -o $$@
$(or $(6),$(1).msl): $(1).spv translate
	LD_LIBRARY_PATH="$(CROSS_LIBDIR):$$$$LD_LIBRARY_PATH" ./translate $$< $(3) $(if $(6),main,$(1)) $$@ $(5)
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

$(eval $(call shader,perspective_vertex,$(color)/smooth_vertex.tower,vertex,perspective,,vertex.metal))
$(eval $(call shader,smooth_fragment,$(color)/smooth_fragment.tower,fragment,pixel,,fragment.metal))
$(eval $(call shader,three_quarter_fragment,$(color)/literal_factors.tower,fragment,three_quarters,,three_quarter/fragment.metal))

three_quarter:
	mkdir -p $@
three_quarter/fragment.metal three_quarter/vertex.metal: | three_quarter
three_quarter/vertex.metal: vertex.metal
	cp $< $@

-include translate.o.d translate.d $(addsuffix .spv.d,$(entries))
