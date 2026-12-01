# Run make -f /absolute/path/to/this/Makefile in a separate build directory.
site := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
sources := $(abspath $(site)/../../..)
TOWERC ?= $(sources)/../bootstrap/linux-x64/towerc
CC := clang
VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
runtime := $(dir $(TOWERC))share/tower/runtime-host-linux-x64.ll
native := --jobs 1 --target x86_64-unknown-linux-gnu --bedrock $(sources)/bedrock.tower --foundation $(sources)/foundation.tower
host ?= $(site)/vulkan.tower
guest ?= $(site)/main.tower
transform ?= $(site)/../transforms.tower

.DELETE_ON_ERROR:
all: compute cpu mix_word.spv

mix_word.spv: $(transform) $(TOWERC)
	$(TOWERC) $< --jobs 1 --target vulkan1.1 --shader-stage compute --entry mix_word --depfile $@.d -o $@

guest.ll: $(guest) $(TOWERC)
	$(TOWERC) $< $(native) --emit llvm-optimized --depfile $@.d -o $@
host.ll: $(host) $(TOWERC)
	$(TOWERC) $< $(native) --emit llvm-optimized --depfile $@.d -o $@
%.o: %.ll
	$(CC) -O2 -ffunction-sections -fdata-sections -c $< -o $@
guest.o: guest.ll
	$(CC) -O2 -ffunction-sections -fdata-sections -c $< -o $@
	objcopy --redefine-sym tower_main=native_gpu_script $@
runtime.o: $(runtime)
	$(CC) -O2 -ffunction-sections -fdata-sections -c $< -o $@
	objcopy --localize-symbol main $@
oracle.o: $(site)/../guarded_words.tower $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@
transform.o: $(transform) $(TOWERC)
	$(TOWERC) $< $(native) --library --depfile $@.d -o $@

compute: objects := guest.o host.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY)
cpu: objects := oracle.o transform.o runtime.o
compute: guest.o host.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY) $(runtime)
cpu: oracle.o transform.o runtime.o $(runtime)
compute cpu:
	$(CC) -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d $(objects) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

-include $(wildcard *.d)
