# The project executable selects the guest, target, providers and flags.
webidl_rule := $(lastword $(MAKEFILE_LIST))
webidl_project := $(dir $(rules))webidl_project.tower
webidl_driver := $(webidl_guest).project
TOWER_BOOTSTRAP_COMPILER ?= $(TOWERC)
webidl_source ?= $(example)
webidl_env = TOWERC="$(TOWERC)" TOWER_WEBIDL_OWNER="$(dir $(rules))" TOWER_WEBIDL_SOURCE="$(webidl_source)" TOWER_SCAFFOLDING_ROOT="$(sources)"

$(webidl_guest): $(webidl_driver) $(TOWERC) $(rules) $(webidl_rule)
	$(webidl_env) TOWER_WEBIDL_DESCRIBE= JOBS="$(JOBS)" TOWER_WEBIDL_OUTPUT="$@" "$(abspath $(webidl_driver))"

$(webidl_driver): $(webidl_project) $(TOWER_BOOTSTRAP_COMPILER)
	"$(TOWER_BOOTSTRAP_COMPILER)" "$<" --depfile "$@.d" -o "$@"

-include $(webidl_driver).d
ifneq ($(wildcard $(webidl_driver)),)
ifeq ($(wildcard $(webidl_driver).d),)
.PHONY: webidl_driver_inputs_missing
$(webidl_driver): webidl_driver_inputs_missing
endif
endif

# The previous build may have imported the new guest as a dependency.
# Ask the project which input it compiled as the entry.
webidl_empty :=
webidl_space := $(webidl_empty) $(webidl_empty)
webidl_deps := $(file <$(webidl_guest).d)
ifneq ($(and $(wildcard $(webidl_guest)),$(wildcard $(webidl_driver))),)
webidl_selection := $(shell $(webidl_env) TOWER_WEBIDL_OUTPUT="$(webidl_guest)" TOWER_WEBIDL_DESCRIBE=recorded "$(abspath $(webidl_driver))")
ifneq ($(webidl_selection),current)
.PHONY: webidl_source_changed
$(webidl_guest): webidl_source_changed
endif
endif

# Keep removed source files from an earlier compiler depfile eligible for a
# fresh dependency scan. Preserve Make's escaped spaces while filtering paths.
webidl_encoded := $(subst \$(webidl_space),\:,$(webidl_deps) $(file <$(webidl_driver).d))
$(subst \:,\$(webidl_space),$(sort $(filter %.tower,$(webidl_encoded)))):
