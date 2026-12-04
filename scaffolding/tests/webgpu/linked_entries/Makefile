rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../..)
TOWERC ?= $(abspath $(sources)/../build/native/towerc)
JOBS ?= 1
webidl_guest := linked_entries.wasm

include $(sources)/examples/shader_compute/webidl_guest.mk
-include $(webidl_guest).d

.PHONY: check
check: $(webidl_guest)
	node $(dir $(rules))run.mjs $<
