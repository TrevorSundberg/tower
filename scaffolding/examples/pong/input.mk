# Build in an empty output directory with -f /absolute/path/to/this/Makefile.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
repo := $(abspath $(example)../../..)
resources := $(repo)/bootstrap/linux-x64/share/tower
TOWERC ?= $(repo)/bootstrap/linux-x64/towerc
CLANG ?= clang
WASM_LD ?= wasm-ld
BUILTINS ?= $(repo)/third_party/llvm-project/compiler-rt/lib/builtins
exports := browser_display_event pong_open pong_play pong_stop pong_resize pong_close canvas_input_focus canvas_input_key canvas_input_motion canvas_input_cancel
target := --target=wasm32-unknown-unknown

.PHONY: web check
.DELETE_ON_ERROR:
web: input.html input_page.mjs pong.wasm
check: web
	$(TOWERC) --test $(example)platform_session_test.tower --jobs 1 --test-details
	$(TOWERC) --test $(example)game_test.tower --jobs 1 --test-details

input.html: $(example)input.html
	cp $< $@
input_page.mjs: $(example)input_page.tower $(TOWERC) $(rules)
	$(TOWERC) $< --jobs 1 --interpret --depfile $@.d -o $@ > $@
pong.o: $(example)input_reference.tower $(TOWERC) $(rules)
	$(TOWERC) $< --jobs 1 --target wasm32-unknown-unknown --emit object --depfile $@.d -o $@
runtime.o: $(resources)/runtime-wasm32.ll $(rules)
	$(CLANG) $(target) -Wno-override-module -O2 -ffunction-sections -c $< -o $@
multi3.o: $(BUILTINS)/multi3.c $(rules)
	$(CLANG) $(target) -O2 -ffreestanding -MD -MF $@.d -c $< -o $@
pong.wasm: pong.o runtime.o multi3.o $(rules)
	$(WASM_LD) --no-entry $(addprefix --export=,$(exports)) $(filter %.o,$^) -o $@
	@printf '%s: %s\n' '$@' '$(filter %.o,$^)' > $@.d

-include pong.o.d input_page.mjs.d multi3.o.d pong.wasm.d
