# The project executable selects the guest, target, providers and flags.
webidl_rule := $(lastword $(MAKEFILE_LIST))
webidl_project := $(dir $(rules))webidl_project.tower
webidl_driver := $(webidl_guest).project
TOWER_BOOTSTRAP_COMPILER ?= $(TOWERC)
webidl_source ?= $(example)
webidl_env = TOWER_WEBIDL_OWNER="$(dir $(rules))" TOWER_WEBIDL_SOURCE="$(webidl_source)" TOWER_SCAFFOLDING_ROOT="$(sources)"

$(webidl_guest): $(webidl_driver) $(TOWERC) $(rules) $(webidl_rule)
	$(webidl_env) TOWERC="$(TOWERC)" JOBS="$(JOBS)" TOWER_WEBIDL_OUTPUT="$@" "$(abspath $(webidl_driver))"

$(webidl_driver): $(webidl_project) $(TOWER_BOOTSTRAP_COMPILER)
	"$(TOWER_BOOTSTRAP_COMPILER)" "$<" --depfile "$@.d" -o "$@"

-include $(webidl_driver).d

# The compiler records absolute paths, including a caller's relocated source.
# A previous output may be newer than everything in the requested directory.
ifneq ($(and $(wildcard $(webidl_guest)),$(wildcard $(webidl_driver))),)
webidl_input := $(shell $(webidl_env) TOWER_WEBIDL_DESCRIBE=input "$(abspath $(webidl_driver))")
webidl_empty :=
webidl_space := $(webidl_empty) $(webidl_empty)
webidl_escape = $(subst $(webidl_space),\$(webidl_space),$(1))
webidl_deps := $(file <$(webidl_guest).d)
ifeq ($(and $(webidl_input),$(findstring $(call webidl_escape,$(webidl_input)) ,$(webidl_deps) )),)
.PHONY: webidl_source_changed
$(webidl_guest): webidl_source_changed
endif

# Keep removed source files from an earlier compiler depfile eligible for a
# fresh dependency scan. Preserve Make's escaped spaces while filtering paths.
webidl_encoded := $(subst \$(webidl_space),\:,$(webidl_deps))
$(subst \:,\$(webidl_space),$(sort $(filter %.tower,$(webidl_encoded)))):
endif
