# Run make -f /absolute/path/to/this/Makefile in a separate build directory.
site := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
host ?= $(site)/vulkan.tower
guest ?= $(site)/main.tower
transform ?= $(site)/../transforms.tower

.DELETE_ON_ERROR:
all: compute cpu mix_word.spv

include $(site)/native.mk

mix_word.spv: $(transform) $(TOWERC)
	$(TOWERC) $< --jobs 1 --target vulkan1.1 --shader-stage compute --entry mix_word --depfile $@.d -o $@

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
