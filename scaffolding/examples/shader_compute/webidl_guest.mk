# The project executable selects the guest, target, providers and flags.
webidl_rule := $(lastword $(MAKEFILE_LIST))
webidl_project := $(dir $(rules))webidl_project.tower
webidl_driver := $(webidl_guest).project
TOWER_BOOTSTRAP_COMPILER ?= $(TOWERC)
webidl_source ?= $(example)
# Resolve bare tool names in the same PATH used for execution. Explicit paths
# retain their spelling so retargeting a symlink invalidates a previous build.
webidl_tool = $(if $(findstring /,$(1)),$(1),$(or $(shell command -v "$(1)"),$(1)))
webidl_compiler := $(call webidl_tool,$(TOWERC))
webidl_bootstrap := $(call webidl_tool,$(TOWER_BOOTSTRAP_COMPILER))
webidl_empty :=
webidl_space := $(webidl_empty) $(webidl_empty)
webidl_escape = $(subst $(webidl_space),\$(webidl_space),$(1))
# The native driver can itself outlive a change of project or host compiler.
webidl_hash := \#
webidl_host_selection := $(webidl_hash) WebIDL host "$(realpath $(webidl_project))" "$(shell realpath -e -- "$(webidl_bootstrap)")"
webidl_env = TOWERC="$(webidl_compiler)" TOWER_WEBIDL_OWNER="$(dir $(rules))" TOWER_WEBIDL_SOURCE="$(webidl_source)" TOWER_SCAFFOLDING_ROOT="$(sources)"

$(webidl_guest): $(webidl_driver) $(call webidl_escape,$(webidl_compiler)) $(rules) $(webidl_rule)
	$(webidl_env) TOWER_WEBIDL_DESCRIBE= JOBS="$(JOBS)" TOWER_WEBIDL_OUTPUT="$@" "$(abspath $(webidl_driver))"

$(webidl_driver): $(webidl_project) $(call webidl_escape,$(webidl_bootstrap))
	"$(webidl_bootstrap)" "$<" --depfile "$@.d" -o "$@"
	@printf '%s\n' '$(webidl_host_selection)' >> "$@.d"

-include $(webidl_driver).d
ifneq ($(wildcard $(webidl_driver)),)
ifeq ($(findstring $(webidl_host_selection),$(file <$(webidl_driver).d)),)
.PHONY: webidl_driver_changed
$(webidl_driver): webidl_driver_changed
endif
endif

# The previous build may have imported the new guest as a dependency.
# Ask the project which input it compiled as the entry.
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
