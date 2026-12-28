# JavaScript bridge checks: compile bridge_checks.tower and fiber_checks.tower
# to wasm32 and run them in Node (ES module and CommonJS hosts, with a
# worker_threads worker; fibers where Node has JavaScript Promise Integration)
# and in headless Chromium under a strict Content-Security-Policy. Run from a
# build directory: make -f scaffolding/tests/js_bridge/Makefile TOWERC=... check
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
here := $(dir $(rules))
sources := $(abspath $(here)../..)
TOWERC ?= $(abspath $(sources)/../build/native/towerc)
NODE ?= node
BROWSERS ?= chromium

%.wasm: $(here)%.tower
	$(TOWERC) $< --foundation $(sources)/foundation.tower --target wasm32-unknown-unknown --depfile $@.d -o $@
-include bridge_checks.wasm.d fiber_checks.wasm.d

.PHONY: check
check: bridge_checks.wasm fiber_checks.wasm
	$(NODE) $(here)run.mjs bridge_checks.wasm
	$(NODE) $(here)run.cjs bridge_checks.wasm
	$(NODE) $(here)fiber_run.mjs fiber_checks.wasm
	$(NODE) $(here)browsers.mjs bridge_checks.wasm $(BROWSERS)
