# Invoke with make -C build/requested_frames -f /path/to/this/Makefile.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
repo := $(abspath $(example)../../..)
bootstrap := $(repo)/bootstrap/linux-x64
TOWERC ?= $(bootstrap)/towerc
CLANG ?= clang
WASM_LD ?= wasm-ld
LIBDIR ?= /usr/lib/x86_64-linux-gnu
native_libs := $(addprefix $(LIBDIR)/,libX11.so.6 libX11-xcb.so.1 libxcb.so.1 libxcb-present.so.0)
clock_exports := colors_open colors_close colors_start colors_stop colors_done colors_error colors_rejected browser_display_event
resources := $(bootstrap)/share/tower
wasm_runtime := $(resources)/runtime-wasm32.ll
native_runtime := $(resources)/runtime-host-linux-x64.ll

.PHONY: all web native check
.DELETE_ON_ERROR:
all: native web
web: requested.wasm page.mjs index.html
native: linux linux_checks
check: native
	$(TOWERC) --test $(repo)/scaffolding/tests/frame_clock.tower --jobs 1 --test-details
	timeout 10 ./linux_checks
	FRAME_EXPLICIT_RATE=1 FRAME_CHECK=1 timeout 10 ./linux
	FRAME_CHECK=1 timeout 10 ./linux

linux: $(example)linux.tower $(TOWERC) $(rules) $(native_libs) $(native_runtime)
	$(TOWERC) $< --jobs 1 $(NATIVE_FLAGS) $(addprefix --link ,$(native_libs)) --depfile $@.d -o $@
linux_checks: $(example)linux_checks.tower $(TOWERC) $(rules) $(native_runtime)
	$(TOWERC) $< --jobs 1 $(NATIVE_FLAGS) --depfile $@.d -o $@
browser.o: $(example)browser.tower $(TOWERC) $(rules)
	$(TOWERC) $< --jobs 1 --target wasm32-unknown-unknown --emit object --depfile $@.d -o $@
runtime.o: $(wasm_runtime) $(rules)
	$(CLANG) --target=wasm32-unknown-unknown -Wno-override-module -O2 -ffunction-sections -c $< -o $@
requested.wasm: browser.o runtime.o $(rules)
	$(WASM_LD) --no-entry $(addprefix --export=,$(clock_exports)) $(filter %.o,$^) -o $@
	@printf '%s: %s\n' '$@' '$(filter %.o,$^)' > $@.d
page.mjs: $(example)page.tower $(example)bindings.tower $(resources)/library/graphics/browser/frame_bindings.tower $(resources)/library/platform.tower $(TOWERC) $(rules)
	$(TOWERC) $< --jobs 1 --interpret > $@
index.html: $(example)index.html
	cp $< $@

-include linux.d linux_checks.d browser.o.d requested.wasm.d
