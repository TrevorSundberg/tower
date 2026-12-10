# Invoke from a private output directory with make -f /path/to/this/Makefile.
here := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
src := $(abspath $(here)../..)
rules := $(here)Makefile
TOWERC ?= $(src)/../build/linux_x64/towerc
CC ?= clang-19
SYSROOT ?= /
project_exe := project-config
project_mk := project-config.mk
common = --foundation $(src)/foundation.tower --jobs $(JOBS) --target $(APP_TARGET)

.DELETE_ON_ERROR:
.PHONY: all
all: libtransformed.a

# The entry module emits the typed project settings. This generated include is
# disposable build output and never becomes a second project manifest.
$(project_exe): $(here)project.tower $(TOWERC)
	$(TOWERC) $< --foundation $(src)/foundation.tower --target x86_64-pc-linux-gnu --cc $(CC) --sysroot $(SYSROOT) --depfile $@.d -o $@

$(project_mk): $(project_exe)
	./$(project_exe) > $@.tmp && mv $@.tmp $@

-include $(project_mk)
-include $(project_exe).d

transformed.o: $(here)select.tower $(here)project.tower $(rules) $(TOWERC) $(project_mk)
	$(TOWERC) $< $(common) --emit object --symbol selected --object-target $(OBJECT_TARGET) --depfile $@.d -o $@

embedded_linux_x64.o: $(here)embedded_linux_x64.S transformed.o $(rules)
	$(LLVM_BIN)/clang --target=$(APP_TARGET) -c $< -o $@

package: $(here)package.tower embedded_linux_x64.o $(rules) $(TOWERC)
	$(TOWERC) $< $(common) --cc $(CC) --sysroot $(SYSROOT) --link embedded_linux_x64.o --depfile $@.d -o $@

libtransformed.a: package
	ARCHIVE=$@.tmp ./package && mv $@.tmp $@

-include transformed.o.d package.d

# The executable and its runtime are built for the reference target. QEMU runs
# the resulting Linux process on the x86-64 development host.
LLVM_BIN ?= /usr/lib/llvm-19/bin
QEMU ?= qemu-aarch64
arm_runtime := $(dir $(TOWERC))share/tower/runtime-linux-arm64.ll

reference.o: $(here)reference.tower $(TOWERC) $(rules)
	$(TOWERC) $< --foundation $(src)/foundation.tower --jobs $(JOBS) --target $(OBJECT_TARGET) --emit object --depfile $@.d -o $@

guest.o: $(arm_runtime) $(rules)
	$(LLVM_BIN)/clang --target=$(OBJECT_TARGET) -O2 -ffreestanding -fno-builtin -fno-stack-protector -mllvm -disable-loop-idiom-all -c $< -o $@

reference: reference.o guest.o libtransformed.a
	$(LLVM_BIN)/ld.lld -static --build-id=none -e _start $^ -o $@

.PHONY: check
check: reference
	$(LLVM_BIN)/llvm-ar p libtransformed.a transformed.o > member.o
	$(LLVM_BIN)/llvm-objcopy --dump-section .tower.aarch64=extracted.o package /dev/null
	cmp transformed.o extracted.o
	cmp extracted.o member.o
	$(LLVM_BIN)/llvm-objcopy --strip-sections package package_stripped
	ARCHIVE=stripped.a ./package_stripped
	cmp libtransformed.a stripped.a
	sha256sum transformed.o extracted.o member.o > object.sha256
	$(QEMU) ./reference > reference.stdout
	cmp $(here)reference.expected reference.stdout

-include reference.o.d
