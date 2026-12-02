fire\ output.spv:
	$(RUNNER) "$(KIT)/towerc.exe" "fire input.tower" --target vulkan1.1 --shader-stage vertex --entry fire_vertex --jobs 1 --depfile "fire deps.d" -o "$@"
	@echo built >> runs
-include fire\ deps.d
