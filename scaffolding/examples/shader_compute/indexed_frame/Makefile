rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../..)
TOWERC ?= $(sources)/../build/linux_x64/tower
JOBS ?= 1
webidl_guest := app.wasm
include $(dir $(rules))../webidl_guest.mk
-include app.wasm.d
