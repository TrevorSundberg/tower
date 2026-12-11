# Invoke from an output directory. Build objects on Linux, link and run on macOS.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(patsubst %/,%,$(dir $(recipe)))
sources := $(abspath $(example)/../..)
repo := $(abspath $(sources)/..)
kit := $(repo)/bootstrap/linux-x64
tc := $(kit)/towerc
runtime := $(kit)/share/tower/runtime-macos-arm64.ll
triple := arm64-apple-macos11
flags := --target $(triple) --jobs 1 --bedrock $(sources)/bedrock.tower --foundation $(sources)/foundation.tower
scenes := indirect vertex_color perspective timed indexed_direct indexed_indirect
objects := $(addsuffix .o,$(scenes)) pixels.o runtime.o indirect.asan.ll runtime.asan.ll
apps := $(addsuffix .window,$(scenes))
sdkroot ?= $(shell xcrun --sdk macosx --show-sdk-path)
frameworks := AppKit QuartzCore Metal CoreGraphics Foundation CoreFoundation IOKit
sdk_libs = $(foreach f,$(frameworks),$(sdkroot)/System/Library/Frameworks/$(f).framework/$(f).tbd) $(sdkroot)/usr/lib/libobjc.tbd $(sdkroot)/usr/lib/libSystem.tbd
macflags = -arch arm64 -mmacosx-version-min=11.0 -isysroot "$(sdkroot)"
.DELETE_ON_ERROR:
.PHONY: objects native checked
objects: $(objects)
native: $(apps) check_pixels sdk_control.window
checked: indirect.asan.window

goals := $(if $(MAKECMDGOALS),$(MAKECMDGOALS),objects)
ifneq ($(filter objects,$(goals)),)
app_indirect := $(sources)/examples/playground_indirect/main.tower
indirect.ll: $(app_indirect)
app_timed := $(sources)/tests/gpu_timestamps/main.tower
timed.ll: $(app_timed)
app_vertex_color := $(sources)/examples/playground_vertex_color/main.tower
vertex_color.ll: $(app_vertex_color)
app_perspective := $(sources)/examples/shader_vertex_color/webgpu/perspective/main.tower
perspective.ll: $(app_perspective)
# The indexed contract fixture draws the bound-color frame through an index buffer.
app_indexed_direct := $(sources)/tests/gpu_indexed/direct_scene.tower
indexed_direct.ll: $(app_indexed_direct) $(sources)/tests/gpu_indexed/indexed_colors.tower
app_indexed_indirect := $(sources)/tests/gpu_indexed/indirect_scene.tower
indexed_indirect.ll: $(app_indexed_indirect) $(sources)/tests/gpu_indexed/indexed_colors.tower
$(addsuffix .ll,$(scenes)): %.ll: $(tc)
	$(tc) $(app_$*) $(flags) --emit llvm-optimized --depfile $@.d -o $@

window.ll: $(example)/window.tower $(tc)
	$(tc) $< $(flags) --library --emit llvm-optimized --depfile $@.d -o $@

$(addsuffix .bc,$(scenes)): %.bc: %.ll window.ll
	llvm-link $(filter %.ll,$^) -o $*.linked.bc
	opt -verify-each -passes='default<O2>' $*.linked.bc -o $@

$(addsuffix .o,$(scenes)) runtime.o: %.o: %.bc
	llc -mtriple=$(triple) -relocation-model=pic -filetype=obj $< -o $@

indirect.asan.ll runtime.asan.ll: %.asan.ll: %.bc
	opt -S -verify-each -passes=forceattrs -force-attribute=sanitize_address $< -o $@

pixels.o: $(example)/check_pixels.tower $(tc)
	$(tc) $< $(flags) --library --depfile $@.d -o $@

runtime.bc: $(runtime)
	opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer $< -o $@

$(objects) $(addsuffix .ll,$(scenes)) $(addsuffix .bc,$(scenes)) window.ll runtime.bc: $(recipe)
-include $(addsuffix .ll.d,$(scenes)) window.ll.d pixels.o.d
endif

ifneq ($(filter native checked,$(MAKECMDGOALS)),)
indirect.asan.o runtime.asan.o: %.asan.o: %.asan.ll $(recipe)
	$(CC) $(macflags) -O1 -fsanitize=address -c $< -o $@
	xcrun nm -u $@ > $*.asan-imports.txt
	grep -Eq '__asan(_abi)?_(report_|load|store)' $*.asan-imports.txt

cocoa.o: $(example)/cocoa_window.m
sdk_control.o: $(example)/sdk_control.m
cocoa.o sdk_control.o:
	$(CC) $(macflags) -fobjc-arc -O2 -Wall -Wextra -Werror -MD -MF $@.d -c $(filter %.m,$^) -o $@

abi.o: $(sources)/library/graphics/metal/frame_abi.m
	$(CC) $(macflags) -fno-objc-arc -O2 -Wall -Wextra -Werror -MD -MF $@.d -c $< -o $@

$(apps): %.window: %.o runtime.o cocoa.o abi.o $(runtime) $(sdk_libs)
sdk_control.window: sdk_control.o cocoa.o $(sdk_libs)
$(apps) sdk_control.window:
	$(CC) $(macflags) $(LDFLAGS) $(filter %.o,$^) $(addprefix -framework ,$(frameworks)) -lobjc -Wl,-dependency_info,$@.inputs -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

indirect.asan.window: indirect.asan.o runtime.asan.o cocoa.o abi.o $(runtime) $(sdk_libs)
	$(CC) $(macflags) $(LDFLAGS) -fsanitize=address $(filter %.o,$^) $(addprefix -framework ,$(frameworks)) -lobjc -Wl,-dependency_info,$@.inputs -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

check_pixels: pixels.o runtime.o $(runtime) $(sdkroot)/usr/lib/libSystem.tbd
	$(CC) $(macflags) $(LDFLAGS) $(filter %.o,$^) -Wl,-dependency_info,$@.inputs -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

$(apps) sdk_control.window indirect.asan.window check_pixels cocoa.o sdk_control.o abi.o: $(recipe)
-include cocoa.o.d sdk_control.o.d abi.o.d $(addsuffix .d,$(apps)) sdk_control.window.d check_pixels.d indirect.asan.window.d
endif
