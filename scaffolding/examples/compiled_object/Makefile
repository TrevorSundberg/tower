# Invoke from a private output directory with make -f /path/to/this/Makefile.
here := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
src := $(abspath $(here)../..)
TOWERC ?= $(src)/../build/linux_x64/towerc
LLVM_BIN ?= /usr/lib/llvm-19/bin
QEMU ?= qemu-aarch64
export TOWER_PROJECT_DIR := $(here)
export TOWERC
ifdef arm_runtime
export TOWER_GUEST_RUNTIME := $(arm_runtime)
endif

.DELETE_ON_ERROR:
.PHONY: all
all: libtransformed.a

project-build: $(here)project.tower $(TOWERC)
	"$(TOWERC)" "$<" --cc "$(LLVM_BIN)/clang" --depfile "$@.d" -o "$@"

transformed.o: $(here)select.tower
embedded_linux_x64.o: $(here)embedded_linux_x64.S transformed.o
package: $(here)package.tower embedded_linux_x64.o
libtransformed.a: package
reference.o: $(here)reference.tower
guest.o: guest-runtime-input
reference: reference.o guest.o libtransformed.a

transformed.o embedded_linux_x64.o package libtransformed.a reference.o guest.o reference: project-build
	TOWER_BUILD_STEP="$@" ./project-build

# Consider the symlink time as well as the selected IR's time. A changed
# selection can point at a runtime older than the previous object.
MAKEFLAGS += --check-symlink-times
.PHONY: select-runtime
guest-runtime-input: project-build select-runtime
	@TOWER_BUILD_STEP="$@" ./project-build

-include project-build.d transformed.o.d package.d reference.d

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
