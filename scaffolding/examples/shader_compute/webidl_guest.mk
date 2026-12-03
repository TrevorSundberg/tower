# The caller sets webidl_guest (output), rules (owning Makefile), example
# (possibly a relocated source tree) and sources (scaffolding root).
webidl_rule := $(lastword $(MAKEFILE_LIST))
webidl_binding := $(dir $(rules))webgpu_browser.entry
webidl_entry := $(strip $(file <$(webidl_binding)))
ifneq ($(words $(webidl_entry)),1)
$(error $(webidl_binding) must name one sibling Tower entry)
endif
ifneq ($(webidl_entry),$(notdir $(filter %.tower,$(webidl_entry))))
$(error $(webidl_binding) must name one sibling Tower entry)
endif

webidl_root ?= $(example)$(webidl_entry)
$(webidl_guest): $(webidl_root) $(example)$(webidl_entry) $(TOWERC) $(rules) $(webidl_binding) $(webidl_rule)
	$(TOWERC) $< --jobs $(JOBS) --foundation $(sources)/foundation.tower --target wasm32-unknown-unknown \
	    --webidl --providers $(sources)/library/graphics/providers/catalog.tower --depfile $@.d -o $@

# A retained depfile can still name the previous entry. Give recorded local
# sources empty Make rules so a removed one triggers a fresh dependency scan.
# The configured entry itself remains a required input.
webidl_local_sources := $(filter $(abspath $(example))/%.tower,$(file <$(webidl_guest).d))
$(filter-out $(abspath $(example)$(webidl_entry)),$(webidl_local_sources)):
