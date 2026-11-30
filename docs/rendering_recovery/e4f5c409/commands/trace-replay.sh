#!/bin/bash
# Reconstruct the two independent frame streams and compare all submissions.
set -euo pipefail
cmds=$(cd -- "$(dirname -- "$0")" && pwd)
cd "$1"
tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
gfxrecon-convert window.gfxr --output "$tmp/window.jsonl"
jq -es --argjson shader true -f "$cmds/trace.jq" "$tmp/window.jsonl" >"$tmp/retirement"
awk -f "$cmds/submissions.awk" wayland.log >"$tmp/wayland"
cmp "$tmp/retirement" retirement.json
cmp "$tmp/wayland" committed-buffers.txt
# Expand each chain by its number of successful presentations. This also works
# for adjacent generations with identical extents in the scale-one control.
jq -r '.generations[] | . as $g | range($g.frames) | "\($g.extent.width)x\($g.extent.height)"' "$tmp/retirement" >"$tmp/presents"
awk '{print $4}' "$tmp/wayland" | cmp - "$tmp/presents"
