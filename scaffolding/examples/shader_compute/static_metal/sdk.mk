# SDK host, after Linux prepare. All four prepared files must be transferred together.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
TARGET ?= arm64-apple-macos11
ifneq ($(TARGET),arm64-apple-macos11)
$(error The static Metal word application requires TARGET=arm64-apple-macos11)
endif
sdk := $(shell xcrun --sdk macosx --show-sdk-path)
metal := $(shell xcrun --sdk macosx --find metal)
metallib := $(shell xcrun --sdk macosx --find metallib)
cc := $(shell xcrun --sdk macosx --find clang)
frameworks := $(foreach f,Foundation Metal,$(sdk)/System/Library/Frameworks/$(f).framework/$(f).tbd)
inputs := app.o runtime.o section.o words.metallib
.DELETE_ON_ERROR:

app: $(inputs) $(frameworks) $(sdk)/usr/lib/libSystem.tbd $(sdk)/usr/lib/libobjc.tbd $(cc) $(recipe)
	$(cc) -target $(TARGET) -isysroot $(sdk) app.o runtime.o section.o -framework Foundation -framework Metal -lobjc -Wl,-sectcreate,__TEXT,__tower_metallib,words.metallib -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

words.air: words.metal $(metal) $(recipe)
	xcrun --sdk macosx metal -mmacosx-version-min=11.0 -std=macos-metal2.2 -c $< -o $@

words.metallib: words.air $(metallib) $(recipe)
	xcrun --sdk macosx metallib $< -o $@

-include app.d
