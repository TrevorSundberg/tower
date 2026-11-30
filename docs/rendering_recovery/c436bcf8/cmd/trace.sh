#!/bin/bash
set -euo pipefail
source "$ENVFILE"
cd "$1"
t=$(mktemp -d); trap 'rm -r "$t"' EXIT
gfxrecon-convert window.gfxr --output "$t/calls"
jq -es --argjson shader true -f "$w/prev/commands/trace.jq" "$t/calls" >retirement.json
awk -f "$w/out/cmd/submissions.awk" wire >commits.txt
jq -r '.generations[] | . as $g|range(.frames)|"\($g.extent.width)x\($g.extent.height)"' retirement.json | cmp - <(cut -d' ' -f4 commits.txt)
jq -es '[.[]|select(.vkFunc?) | .vkFunc+{i:.index}] | map(select(.name=="vkDestroyDevice" or .name=="vkDestroySurfaceKHR" or .name=="vkDestroyInstance"))|sort_by(.i)|map(.name)==["vkDestroyDevice","vkDestroySurfaceKHR","vkDestroyInstance"]' "$t/calls" >/dev/null
gfxrecon-extract --dir "$t/modules" window.gfxr
cmp "$w/kit/Tower shaders/color.spv" "$t/modules/sh9"
cmp "$w/kit/Tower shaders/triangle.spv" "$t/modules/sh8"
if rg -i 'VUID-|Validation (Warning|Error)|SYNC-HAZARD' game.log wire; then exit 1; fi
