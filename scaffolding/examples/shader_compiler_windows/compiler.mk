# Run in a build directory on Linux with Debian LLVM 19 and x64 MinGW-w64.
recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
src := $(abspath $(dir $(recipe))/../..)
pin := $(src)/../bootstrap/linux-x64/towerc
flags := --library --jobs 1 --target x86_64-pc-windows-msvc --foundation $(src)/foundation.tower --bedrock $(src)/bedrock.tower
mingw := x86_64-w64-mingw32-gcc-posix
mingw_lib := $(dir $(shell $(mingw) -print-libgcc-file-name))
mingw_root ?= /usr/x86_64-w64-mingw32
clang := clang-19
coff := $(clang) --target=x86_64-w64-windows-gnu -Wno-override-module -O2 -ffunction-sections -fdata-sections
units := compiler/units/shader_windows_x64 compiler/units/parser compiler/parser_presentation compiler/parser_integration \
         compiler/units/template_build host/syntax_baseline library/graph_components compiler/units/semantics \
         compiler/frontend_units compiler/units/entities host/entity_lifecycle host/legacy compiler/utf8 library/bytes \
         compiler/units/interpreter compiler/units/host_windows_driver host/work_dispatch host/work_windows host/memory_output_windows
runtime := host/legacy_storage host/memory_runtime host/memory_trap
objects := $(addsuffix .obj,$(units)) $(addsuffix .bound.obj,$(runtime))
.DELETE_ON_ERROR:
.PHONY: all
all: towerc.exe check.exe

checker := examples/shader_compiler_windows/check
$(addsuffix .ll,$(units) $(runtime) $(checker)): %.ll: $(src)/%.tower $(recipe) $(pin)
	@mkdir -p "$(@D)"
	$(pin) "$<" $(flags) --emit llvm-optimized --depfile "$@.d" -o "$@"

$(objects) $(checker).obj: %.obj: %.ll
	$(coff) -c "$<" -o "$@"

runtime_bind.o: $(src)/host/runtime_bind.tower $(recipe) $(pin)
	$(pin) "$<" --library --jobs 1 --target x86_64-pc-linux-gnu --foundation $(src)/foundation.tower --depfile "$@.d" -o "$@"
llvm := $(shell llvm-config-19 --libdir)/libLLVM.so.19.1
runtime_bind: runtime_bind.o $(llvm)
	$(clang) $(host_link_flags) "$<" "$(llvm)" -o "$@"

host/legacy_storage.bound.ll: bindings := --state compiler-host
host/memory_runtime.bound.ll: bindings := compiler_runtime_allocate tower_allocate compiler_runtime_reallocate tower_reallocate compiler_runtime_deallocate tower_deallocate
host/memory_trap.bound.ll: bindings := compiler_runtime_trap tower_trap
$(addsuffix .bound.ll,$(runtime)): %.bound.ll: %.ll runtime_bind
	./runtime_bind "$<" "$@" $(bindings)

# The Windows work pool resolves this callback in the executable by name.
towerc.exe: link_objects := $(objects)
towerc.exe: $(objects) $(dir $(recipe))worker.def
check_objects := $(checker).obj compiler/utf8.obj library/bytes.obj host/memory_runtime.bound.obj compiler/units/host_windows_driver.obj host/memory_trap.bound.obj host/memory_output_windows.obj
check.exe: link_objects := $(check_objects)
check.exe: $(check_objects)
towerc.exe check.exe: $(recipe)
	$(coff) -fuse-ld=lld --sysroot="$(mingw_root)" -L"$(mingw_lib)" \
	  -Wl,--verbose,--gc-sections,--no-insert-timestamp,-Map,$@.map -o "$@" $(link_objects) $(filter %.def,$^) > "$@.link" 2>&1 || { cat "$@.link" >&2; exit 1; }
	@awk '/^ld.lld: Reading / && /\.(obj|o|a|def)$$/ { sub(/^ld.lld: Reading /, ""); gsub(/ /, "\\ "); print "$@: " $$0; inputs++ } END { if (!inputs) exit 1 }' "$@.link" > "$@.d"
	@printf '%s: %s\n' '$@' '$(filter %.def,$^)' >> "$@.d"

.SECONDARY:
-include $(addsuffix .ll.d,$(units) $(runtime) $(checker)) runtime_bind.o.d towerc.exe.d check.exe.d
