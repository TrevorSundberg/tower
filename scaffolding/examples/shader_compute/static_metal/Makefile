# Linux object/MSL producer. See sdk.mk for the Apple finalization step.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(recipe))
src := $(abspath $(here)../../..)
TOWERC ?= $(src)/../build/linux_x64/towerc
SPIRV_SDK ?= /usr
TARGET ?= arm64-apple-macos11
ifneq ($(TARGET),arm64-apple-macos11)
$(error The static Metal word application requires TARGET=arm64-apple-macos11)
endif
APP ?= $(here)app.tower
common := --foundation $(src)/foundation.tower --jobs 1
catalog := --providers $(src)/library/graphics/providers/catalog.tower
runtime := $(dir $(TOWERC))share/tower/runtime-macos-arm64.ll
sources := $(src)
kit := $(sources)/../bootstrap/linux-x64
tc := $(kit)/towerc
include $(src)/examples/native_metal/translate.mk
.DEFAULT_GOAL := prepare
# The unmodified translator recipe verifies its SPIRV-Cross library.
.DELETE_ON_ERROR:
.PHONY: prepare
prepare: words.metal words.metal.manifest app.o runtime.o section.o

words.metal words.metal.manifest &: $(APP) translate $(TOWERC) $(recipe)
	$(TOWERC) $< $(common) $(catalog) --emit shader --shader-asset words --symbol selected_words --shader-stage compute --target $(TARGET) --api metal --shader-tools $(SPIRV_SDK) --metal-translator ./translate --depfile words.metal.d -o words.metal

app.ll: $(APP) $(TOWERC) $(recipe)
	$(TOWERC) $< $(common) --target $(TARGET) --emit llvm-optimized --depfile $@.d -o $@

host.ll: $(here)host.tower $(TOWERC) $(recipe)
	$(TOWERC) $< $(common) --target $(TARGET) $(catalog) --api metal --library --emit llvm-optimized --depfile $@.d -o $@

app.o: app.ll host.ll $(recipe)
	llvm-link app.ll host.ll -o joined.bc
	opt -verify-each -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=tower_main joined.bc -o app.bc
	llc -mtriple=$(TARGET) -filetype=obj -relocation-model=pic app.bc -o $@

runtime.o: $(runtime) $(recipe)
	opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_reallocate,tower_deallocate,tower_print $< -o runtime.bc
	llc -mtriple=$(TARGET) -filetype=obj -relocation-model=pic runtime.bc -o $@

section.o: $(here)section.m $(recipe)
	clang -target $(TARGET) -O2 -c $< -o $@

-include words.metal.d app.ll.d host.ll.d
