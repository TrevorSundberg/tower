# Invoke from a private output directory with make -f /path/to/this/Makefile.
here := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
src := $(abspath $(here)../..)
TOWERC ?= $(src)/../build/linux_x64/towerc
LLVM_BIN ?= /usr/lib/llvm-19/bin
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

# Use the launcher's source inputs so a host relink leaves guest objects clean.
# Make's filter splits escaped spaces. Leave those depfiles to Make's parser.
launcher_deps := $(file <project-build.d)
launcher_sources := $(if $(findstring \ ,$(launcher_deps)),project-build,$(filter %.tower,$(launcher_deps)))
transformed.o embedded_linux_x64.o package libtransformed.a reference.o guest.o reference: $(here)project.tower $(TOWERC) $(launcher_sources) | project-build
	TOWER_BUILD_STEP="$@" ./project-build

# Consider the symlink time as well as the selected IR's time. A changed
# selection can point at a runtime older than the previous object.
MAKEFLAGS += --check-symlink-times
.PHONY: select-runtime
guest-runtime-input: select-runtime | project-build
	@TOWER_BUILD_STEP="$@" ./project-build

-include project-build.d transformed.o.d package.d reference.d

.PHONY: check
check: reference
	TOWER_BUILD_STEP="$@" ./project-build

-include reference.o.d
