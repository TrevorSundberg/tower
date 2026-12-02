rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
site := $(abspath $(example)../../webgpu)
host := $(example)host.tower
TOWERC ?= $(abspath $(example)../../../../../build/linux_x64/towerc)
SDK ?= /usr
# All required transformations are defined here or in native.mk.
.SUFFIXES:
.DELETE_ON_ERROR:
.DEFAULT_GOAL := linked
include $(site)/native.mk
build_rules := $(MAKEFILE_LIST)

host.ll host.o runtime.o: $(build_rules)

provider := $(native) --api vulkan --providers $(sources)/library/graphics/providers/catalog.tower --shader-tools $(SDK)
main.o alternate.o: %.o: $(example)%.tower $(TOWERC) $(build_rules)
	$(TOWERC) $< $(provider) --emit object --depfile $@.d -o $@
	objcopy --redefine-sym tower_main=native_gpu_script $@

linked: app_object := main.o
alternate: app_object := alternate.o
linked: main.o
alternate: alternate.o
linked alternate: host.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY) $(runtime) $(build_rules)
	$(CC) -Wl,--gc-sections,-Map,$@.map,--dependency-file=$@.d $(app_object) host.o runtime.o $(VULKAN_LOADER) $(ATOMIC_LIBRARY) -o $@
	@printf '%s: %s\n' '$@' '$(runtime)' >> $@.d

.PHONY: check
check: linked alternate
	SDK=$(SDK) bash $(example)check.sh linked 975577b098f1afadc35300f793a458c53132dbb4131a501336da3e52c4bc0622
	SDK=$(SDK) bash $(example)check.sh alternate 966a47ee7116a73520a71e0454f9359ec2f482477aaa2bb062c4ec06eeca3613

-include $(wildcard *.d)
