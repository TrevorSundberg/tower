# Invoke with make -f /path/to/this/Makefile in a private build directory.
here := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
rules := $(here)Makefile
src := $(abspath $(here)../../../..)
TOWERC ?= $(src)/../build/linux_x64/towerc
SDK ?= /usr
SYSROOT ?= /
JOBS ?= 1
common := --foundation $(src)/foundation.tower --jobs $(JOBS)
static := $(here)
SHADER_TOWERC := $(TOWERC)
.DEFAULT_GOAL := all
include $(static)stage.mk
app_target := wasm32-unknown-unknown

.PHONY: all
all: app.wasm words.spv

words.wgsl words.wgsl.manifest &: $(here)select.tower $(TOWERC) $(rules) $(stage_rules)
	$(TOWERC) $< $(stage) --indexed-storage 3:23 --target $(app_target) --webidl --depfile words.wgsl.d -o words.wgsl

browser_artifact.tower: words.wgsl words.wgsl.manifest embed
	NATIVE_ELF= INDEXED_STORAGE=3:23 ARTIFACT=$< MANIFEST=$<.manifest OUTPUT=$@.tmp ./embed && mv $@.tmp $@

# One checked program resolves the generated definitions against the application's
# nominal extern signatures. Only the build root names the generated modules.
program.tower: $(rules)
	printf '%s\n' 'import examples.shader_compute.indexed.static.app;' 'import browser_artifact;' 'import vulkan_artifact;' > $@

app.wasm: program.tower $(here)app.tower browser_artifact.tower vulkan_artifact.tower $(TOWERC) $(rules)
	$(TOWERC) $< $(common) --target $(app_target) --depfile app.wasm.d -o $@

-include words.wgsl.d words.spv.d embed.d app.wasm.d

.PHONY: check
check: all
	bash $(here)check_receipt.sh
