# Invoke on the SDK host in the prepared words directory.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
fixture := $(dir $(recipe))
root := $(abspath $(fixture)/../../..)
runtime_ir ?= $(root)/bootstrap/linux-x64/share/tower/runtime-macos-arm64.ll
sdk ?= $(shell xcrun --sdk macosx --show-sdk-path)
CC := xcrun clang
NM := xcrun nm
sdk_libs := $(foreach f,Foundation Metal,$(sdk)/System/Library/Frameworks/$(f).framework/$(f).tbd) $(sdk)/usr/lib/libobjc.tbd $(sdk)/usr/lib/libSystem.tbd
mac := -target arm64-apple-macos11 -isysroot "$(sdk)"
objc := $(mac) -O2 -Wall -Wextra -Werror -fno-objc-arc
san := -fsanitize=address,undefined -fno-sanitize-recover=all
variants := stock edited restored
apps := $(addsuffix /run,$(variants))
checked := $(addsuffix /run-asan,$(variants))
.PHONY: all
.DELETE_ON_ERROR:
all: $(apps) $(checked)

$(addsuffix /entry.o,$(variants)): %/entry.o: $(libs)/words/%/SHA256SUMS
$(addsuffix /entry.asan.o,$(variants)): %/entry.asan.o: $(libs)/words/%/SHA256SUMS
$(addsuffix /entry.asan.o,$(variants)) abi.asan.o: instrumentation := $(san)
$(addsuffix /entry.o,$(variants)) $(addsuffix /entry.asan.o,$(variants)): $(fixture)sdk_reference.m $(recipe)
	@set -e; pin=$$(shasum -a 256 "$(libs)/words/$(@D)/SHA256SUMS"); \
	$(CC) $(objc) $(instrumentation) "-DTOWER_METAL_WORD_RECEIPT=\"$${pin%% *}\"" -MD -MF $@.d -c $(fixture)sdk_reference.m -o $@

abi.o abi.asan.o: $(root)/scaffolding/library/graphics/metal/frame_abi.m $(recipe)
	$(CC) $(objc) $(instrumentation) -MD -MF $@.d -c $< -o $@

runtime.asan.o: ../runtime.asan.ll
$(addsuffix /words.asan.o,$(variants)): %/words.asan.o: %/words.asan.ll
runtime.asan.o $(addsuffix /words.asan.o,$(variants)): $(recipe)
	$(CC) $(mac) -O1 -fsanitize=address -c $(filter %.ll,$^) -o $@
	$(NM) -u $@ > $@.imports
	grep -Eq '__asan(_abi)?_(report_|load|store)' $@.imports

$(apps): %/run: %/words.o %/entry.o abi.o ../runtime.o
$(checked): %/run-asan: %/words.asan.o %/entry.asan.o abi.asan.o runtime.asan.o
$(checked): instrumentation := $(san)
$(apps) $(checked): $(runtime_ir) $(sdk_libs) $(recipe)
	$(CC) $(mac) $(LDFLAGS) $(instrumentation) $(filter %.o,$^) -framework Foundation -framework Metal -lobjc -Wl,-dependency_info,$@.inputs -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

-include $(wildcard *.o.d */*.o.d */run.d */run-asan.d)
