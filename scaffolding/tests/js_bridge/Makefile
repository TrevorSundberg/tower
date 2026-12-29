# JavaScript bridge checks: compile bridge_checks.tower, await_checks.tower,
# fiber_checks.tower and mixed_checks.tower to wasm32 and run them in Node (ES module and CommonJS
# hosts, with a worker_threads worker; fibers with JavaScript Promise
# Integration where Node has it, and with asyncify where Binaryen's wasm-opt
# is available) and in headless Chromium under a strict Content-Security-Policy.
# Run from a build directory:
# make -f scaffolding/tests/js_bridge/Makefile TOWERC=... check
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
sources := $(abspath $(here)../..)
TOWERC ?= $(abspath $(sources)/../build/native/towerc)
NODE ?= node
BROWSERS ?= chromium
# Binaryen's wasm-opt (on the PATH by default; the binaryen npm package's
# bin/wasm-opt works as "node .../bin/wasm-opt") makes
# fiber_checks.asyncify.wasm, which runs the fiber checks on engines without
# JavaScript Promise Integration.
WASM_OPT ?= $(shell command -v wasm-opt 2>/dev/null)

%.wasm: $(here)%.tower
	$(TOWERC) $< --foundation $(sources)/foundation.tower --target wasm32-unknown-unknown --depfile $@.d -o $@
%.asyncify.wasm: %.wasm
	$(WASM_OPT) $< --asyncify --pass-arg=asyncify-imports@env.jsb_await -O1 -o $@
-include bridge_checks.wasm.d await_checks.wasm.d fiber_checks.wasm.d mixed_checks.wasm.d

.PHONY: check
check: bridge_checks.wasm await_checks.wasm fiber_checks.wasm mixed_checks.wasm $(if $(WASM_OPT),fiber_checks.asyncify.wasm mixed_checks.asyncify.wasm)
	$(NODE) $(here)run.mjs bridge_checks.wasm
	$(NODE) $(here)run.cjs bridge_checks.wasm
	$(NODE) $(here)await_run.mjs await_checks.wasm mixed_checks.wasm
	$(NODE) $(here)fiber_run.mjs fiber_checks.wasm
	$(NODE) $(here)browsers.mjs bridge_checks.wasm $(BROWSERS)
