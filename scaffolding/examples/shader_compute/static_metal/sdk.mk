# SDK host, after Linux prepare. All five prepared files must be transferred together.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
TARGET ?= arm64-apple-macos11
ifneq ($(TARGET),arm64-apple-macos11)
$(error The static Metal word application requires TARGET=arm64-apple-macos11)
endif
.DEFAULT_GOAL := app
# This receipt check also runs on the Linux producer before transfer.
.PHONY: check-prepared
check-prepared: words.metal words.metal.manifest
	@set -eu; test "$$(sed -n '1p' words.metal.manifest)" = tower.shader.prepare.v1 || { echo "Invalid prepared Metal receipt version" >&2; exit 1; }; \
	for field in target=$(TARGET) provider=metal api=metal format=msl profile=macos-metal2.2 sdk=macosx finalArtifact=words.metallib deviceEntry=main stage=compute workgroup=1,1,1 layout=storage-rw-u32,group0,binding0,stride4; do \
	    test "$$(sed -n "/^$${field%%=*}=/p" words.metal.manifest)" = "$$field" || { echo "Invalid prepared Metal receipt: expected $$field" >&2; exit 1; }; \
	done; digest=$$(sed -n 's/^sha256=//p' words.metal.manifest); \
	actual=$$(shasum -a 256 words.metal); test "$$digest" = "$${actual%% *}" || { echo "Prepared MSL digest mismatch" >&2; exit 1; }

ifneq ($(MAKECMDGOALS),check-prepared)
ifeq ($(shell command -v xcrun),)
$(error Apple SDK finalization requires xcrun and the macOS metal and metallib tools)
endif
sdk := $(shell xcrun --sdk macosx --show-sdk-path)
metal := $(shell xcrun --sdk macosx --find metal)
metallib := $(shell xcrun --sdk macosx --find metallib)
cc := $(shell xcrun --sdk macosx --find clang)
ifeq ($(strip $(sdk)),)
$(error Cannot locate the macOS SDK root)
endif
ifeq ($(strip $(cc)),)
$(error Missing macOS SDK clang linker driver)
endif
ifeq ($(strip $(metal)),)
$(error Missing macOS SDK metal compiler)
endif
ifeq ($(strip $(metallib)),)
$(error Missing macOS SDK metallib finalizer)
endif
frameworks := $(foreach f,Foundation Metal,$(sdk)/System/Library/Frameworks/$(f).framework/$(f).tbd)
inputs := app.o runtime.o section.o words.metallib
.DELETE_ON_ERROR:

app: $(inputs) $(frameworks) $(sdk)/usr/lib/libSystem.tbd $(sdk)/usr/lib/libobjc.tbd $(cc) $(recipe)
	$(cc) -target $(TARGET) -isysroot $(sdk) app.o runtime.o section.o -framework Foundation -framework Metal -lobjc -Wl,-sectcreate,__TEXT,__tower_metallib,words.metallib -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

words.air: words.metal words.metal.manifest $(metal) $(recipe) | check-prepared
	"$(metal)" -mmacosx-version-min=11.0 -std=macos-metal2.2 -c $< -o $@

words.metallib: words.air $(metallib) $(recipe)
	"$(metallib)" $< -o $@

-include app.d
endif
