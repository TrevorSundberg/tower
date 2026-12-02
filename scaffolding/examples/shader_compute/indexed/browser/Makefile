rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../../..)
TOWERC ?= $(sources)/../build/linux_x64/towerc
JOBS ?= 1
.SUFFIXES:
.DEFAULT_GOAL := all
.PHONY: all
all: main.wasm alternate.wasm

main.wasm alternate.wasm: %.wasm: $(example)%.tower $(TOWERC) $(rules)
	$(TOWERC) $< --jobs $(JOBS) --target wasm32-unknown-unknown --webidl \
	    --providers $(sources)/library/graphics/providers/catalog.tower \
	    --foundation $(sources)/foundation.tower --depfile $@.d -o $@

-include $(wildcard *.wasm.d)
