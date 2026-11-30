#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
dir="$R/e/perf"; mkdir "$dir"; cd "$dir"
export LD_LIBRARY_PATH="$P/lib:$LD_LIBRARY_PATH"
shader=(--shaders "$P/triangle.spv" "$(stat -c%s "$P/triangle.spv")" "$(sha256sum <"$P/triangle.spv"|cut -d' ' -f1)" "$P/color.spv" "$(stat -c%s "$P/color.spv")" "$(sha256sum <"$P/color.spv"|cut -d' ' -f1)")
run() {
 local tag=$1 exe=$2 mode=$3
 local cmd=("$exe" "${shader[@]}" --frames 120)
 if [[ $mode == trace ]]; then cmd=(ltrace -ttt -T -o "$tag.calls" -e 'SDL_PollEvent+vkGetPhysicalDeviceSurfacePresentModesKHR+vkCreateSwapchainKHR+vkQueuePresentKHR+vkDeviceWaitIdle+vkDestroySwapchainKHR' "${cmd[@]}"); fi
 /usr/bin/time -f '%e %U %S %M %w %c %x' -o "$tag.time" stdbuf -oL "${cmd[@]}" >"$tag.log" 2>&1 &
 local pid=$!
 trap 'kill "$pid" 2>/dev/null || :; wait "$pid" || :' EXIT
 for n in {1..300}; do if rg -qx 'first frame presented' "$tag.log"; then break; fi; kill -0 "$pid"; sleep .02; done
 rg -qx 'first frame presented' "$tag.log"
 local id; id=$(xdotool search --name '^Tower Vulkan Window$'); xdotool windowactivate --sync "$id"
 for i in 1 2; do sleep .21; date +%s.%N >>"$tag.keys"; xdotool key v; done
 wait "$pid"; trap - EXIT
 rg -qx 'presented_frames=120' "$tag.log"
 local modes; modes=$(sed -n 's/^present_mode=//p' "$tag.log" | paste -sd' ')
 if [[ $exe == "$R/orig/window" ]]; then test "$modes" = 2; else test "$modes" = '2 0 2'; fi
}
for item in warm-A warm-B 1A 1B 2B 2A 3A 3B trace-A trace-B; do
 exe="$P/tower_vulkan_window"; if [[ $item == *A ]]; then exe="$R/orig/window"; fi
 mode=normal; if [[ $item == trace* ]]; then mode=trace; fi
 run "$item" "$exe" "$mode"
done
