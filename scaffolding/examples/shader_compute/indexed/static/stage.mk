# The native consumer can supply a tracked group:binding input file.
layout := $(if $(layout_file),$$(cat "$(layout_file)"),3:23)
stage_rules := $(abspath $(lastword $(MAKEFILE_LIST)))
stage := $(common) --providers $(src)/library/graphics/providers/catalog.tower --emit shader --shader-asset words --symbol selected_words --shader-stage compute

words.spv words.spv.manifest &: $(static)select.tower $(SHADER_TOWERC) $(rules) $(stage_rules) $(layout_file)
	$(SHADER_TOWERC) $< $(stage) --indexed-storage "$(layout)" --target x86_64-pc-linux-gnu --api vulkan --shader-tools $(SDK) --depfile words.spv.d -o words.spv

embed: $(static)embed.tower $(SHADER_TOWERC) $(rules) $(stage_rules)
	$(SHADER_TOWERC) $< $(common) --target x86_64-pc-linux-gnu --cc $(BUILD_CC) --sysroot $(SYSROOT) --depfile embed.d -o $@

BUILD_CC ?= $(CC)
vulkan_artifact.tower: words.spv words.spv.manifest embed $(layout_file) $(stage_rules)
	NATIVE_ELF="$(native_elf)" INDEXED_STORAGE="$(layout)" ARTIFACT=$< MANIFEST=$<.manifest OUTPUT=$@.tmp ./embed && mv $@.tmp $@
