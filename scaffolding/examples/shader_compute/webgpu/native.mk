sources := $(abspath $(site)/../../..)
TOWERC ?= $(sources)/../bootstrap/linux-x64/towerc
CC := clang
VULKAN_LOADER ?= /usr/lib/x86_64-linux-gnu/libvulkan.so.1
ATOMIC_LIBRARY ?= /usr/lib/x86_64-linux-gnu/libatomic.so.1
runtime := $(dir $(TOWERC))share/tower/runtime-host-linux-x64.ll
native := --jobs 1 --target x86_64-unknown-linux-gnu --bedrock $(sources)/bedrock.tower --foundation $(sources)/foundation.tower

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
