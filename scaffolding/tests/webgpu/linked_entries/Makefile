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
	$(webidl_env) TOWER_WEBIDL_DESCRIBE=check-selection TOWER_WEBIDL_TEST_RULES="$(rules)" TOWER_WEBIDL_TEST_DRIVER="$(abspath $(webidl_driver))" TOWERC="$(abspath $(TOWERC))" TOWER_WEBIDL_OUTPUT="$(abspath $(webidl_guest))" "$(abspath $(webidl_driver))"
