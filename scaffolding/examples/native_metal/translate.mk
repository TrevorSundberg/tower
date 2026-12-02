translator_recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
host_runtime := $(kit)/share/tower/runtime-host-linux-x64.ll
SYSROOT ?= /
sdk_lib := $(abspath $(SYSROOT)/usr/lib/x86_64-linux-gnu)
startup := $(addprefix $(sdk_lib)/,Scrt1.o crti.o crtn.o libc.so.6)
CROSS_LIBDIR ?= /usr/lib/x86_64-linux-gnu
cross := $(CROSS_LIBDIR)/libspirv-cross-c-shared.so.0
cross_hash := 9ae0f964e6670dfef0d7166481cf741793294bea0f416e25d6dfb018fd007e10
translate.o: $(dir $(translator_recipe))translate.tower $(tc) $(translator_recipe)
	$(tc) $< --library --jobs 1 --bedrock $(sources)/bedrock.tower --foundation $(sources)/foundation.tower --depfile $@.d -o $@

translate_runtime.o: $(host_runtime) $(translator_recipe)
	opt -passes=internalize,globaldce -internalize-public-api-list=tower_reallocate,tower_deallocate $< -o translate_runtime.bc
	llc -relocation-model=pic -filetype=obj translate_runtime.bc -o $@

translate: translate.o translate_runtime.o $(host_runtime) $(cross) $(startup) $(tc) $(translator_recipe)
	printf '%s  %s\n' '$(cross_hash)' '$(cross)' | sha256sum -c -
	$(tc) --jobs 1 --link-executable translate.o translate_runtime.o $(cross) --sysroot $(SYSROOT) -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

-include translate.o.d translate.d
