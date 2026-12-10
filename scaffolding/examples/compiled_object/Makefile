# Invoke from a private output directory with make -f /path/to/this/Makefile.
here := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
src := $(abspath $(here)../..)
TOWERC ?= $(src)/../build/linux_x64/towerc
LLVM_BIN ?= /usr/lib/llvm-19/bin
QEMU ?= qemu-aarch64
arm_runtime := $(dir $(TOWERC))share/tower/runtime-linux-arm64.ll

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
guest.o: $(arm_runtime)

transformed.o embedded_linux_x64.o package libtransformed.a reference.o guest.o: project-build
	TOWER_PROJECT_DIR="$(here)" TOWERC="$(TOWERC)" TOWER_BUILD_STEP="$@" TOWER_GUEST_RUNTIME="$(arm_runtime)" ./project-build

-include project-build.d transformed.o.d package.d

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
