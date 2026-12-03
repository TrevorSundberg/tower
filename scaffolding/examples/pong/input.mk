# Build in an empty output directory with -f /absolute/path/to/this/input.mk.
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
repo := $(abspath $(example)../../..)
resources = $(dir $(TOWERC))share/tower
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

# Use a compiler built from the smooth-stage renderer revision or later.
PONG_SOURCE ?= $(example)
project_sources := play_script.tower play.tower browser_session.tower platform_session.tower game.tower scene.tower frame.tower webgpu.tower webgpu_commands.tower stages.tower shading.tower commands.tower
providers := $(repo)/scaffolding/library/graphics/providers/catalog.tower
project_options := --jobs 1 --target wasm32-unknown-unknown --foundation $(repo)/scaffolding/foundation.tower --providers $(providers) --webidl
resource_files := $(shell cat $(repo)/scaffolding/builtin_modules.txt) library/graphics/indexed_indirect.tower

.PHONY: gpu
gpu: play.wasm play_script.wasm play.html play_page.mjs graphics-imports.mjs host-bytes.mjs shader-assets.mjs project_files.txt resources/builtin_modules.txt $(addprefix source/,$(project_sources)) $(addprefix resources/,$(resource_files))
play.wasm: $(PONG_SOURCE)/play.tower multi3.o $(TOWERC) $(rules)
	$(TOWERC) $< $(project_options) --link $(abspath multi3.o) --depfile $@.d -o $@
play_script.o: $(PONG_SOURCE)/play_script.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(project_options) --emit object --depfile $@.d -o $@
play_script.wasm: play_script.o runtime.o multi3.o $(rules)
	$(WASM_LD) --no-entry --export=tower_main $(addprefix --export=,$(exports) pong_completed pong_visible pong_install_compute pong_release_compute) $(filter %.o,$^) -o $@
	@printf '%s: %s\n' '$@' '$(filter %.o,$^)' > $@.d
play_page.mjs: $(example)play_page.tower $(TOWERC) $(rules)
	$(TOWERC) $< --jobs 1 --interpret --depfile $@.d -o $@ > $@
play.html: $(example)play.html
	cp $< $@
graphics-imports.mjs host-bytes.mjs: %.mjs: $(repo)/playground/src/%.mjs
	cp $< $@
shader-assets.mjs: $(repo)/playground/src/shader-assets.mjs $(rules)
	$(repo)/playground/node_modules/.bin/esbuild $< --bundle --format=esm --platform=browser --outfile=$@ --metafile=$@.meta
	@jq -r --arg target '$@' '$$target + ": " + (.inputs | keys | join(" "))' $@.meta > $@.d
project_files.txt: $(rules)
	@printf '%s\n' $(project_sources) > $@
resources/builtin_modules.txt: $(repo)/scaffolding/builtin_modules.txt $(rules)
	@mkdir -p $(@D)
	@printf '%s\n' $(resource_files) > $@
resources/%: $(repo)/scaffolding/%
	@mkdir -p $(@D)
	@cp $< $@
source/%: $(PONG_SOURCE)/%
	@mkdir -p $(@D)
	@cp $< $@

-include play.wasm.d play_script.o.d play_script.wasm.d play_page.mjs.d shader-assets.mjs.d
