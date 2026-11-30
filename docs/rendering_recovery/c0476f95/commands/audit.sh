#!/bin/bash
set -euo pipefail
source "$W/out/commands/env.sh"
N="$W/out/$1"; cd "$N"
t=$(mktemp -d "$W/audit.XXXXXX"); trap 'rm -r -- "$t"' EXIT
gfxrecon-convert window.gfxr --output "$t/all.jsonl"
jq -s -f "$W/accepted/commands/base-trace.jq" "$t/all.jsonl" > retirement.json
sed 's/NVIDIA GeForce RTX 3060"/NVIDIA GeForce RTX 3060 Laptop GPU"/' "$W/accepted/commands/identity.jq" > "$t/identity.jq"
jq -s -f "$t/identity.jq" "$t/all.jsonl" > identity.json
mkdir "$t/modules"
gfxrecon-extract --dir "$t/modules" window.gfxr >extract.log
diff <(sha256sum "$t/modules/"* | cut -d' ' -f1 | sort) <(sha256sum "$P/"*.spv | cut -d' ' -f1 | sort)
printf 'phase\tns\tbytes\tacquire\tsubmit\tpresent\twaits\tdevice_idle\tqueue_idle\tlast_present_chain\n' >counts.tsv
while read -r phase ns bytes events; do
    head -c "$bytes" window.gfxr > "$t/cut.gfxr"
    gfxrecon-convert "$t/cut.gfxr" --output "$t/cut.jsonl"
    counts=$(jq -sr 'map(.vkFunc?|select(.return=="VK_SUCCESS")) | def n($s):map(select(.name==$s))|length; [n("vkAcquireNextImageKHR"),n("vkQueueSubmit"),n("vkQueuePresentKHR"),n("vkWaitForFences"),n("vkDeviceWaitIdle"),n("vkQueueWaitIdle"),(map(select(.name=="vkQueuePresentKHR"))|last.args.pPresentInfo.pSwapchains[0])]|@tsv' "$t/cut.jsonl")
    printf '%s\t%s\t%s\t%s\n' "$phase" "$ns" "$bytes" "$counts" >>counts.tsv
done <marks
while read -r phase w h sha; do
    pngtopnm "$phase.png" | pamdepth 255 | pamtopnm > "$t/view.ppm"
    tail -c "$((w*h*3))" "$t/view.ppm" > "$t/rgb"
    "$W/accepted/oracle/cpu_rgb" "$w" "$h" > "$t/ref"
    cmp "$t/ref" "$t/rgb"
    echo "$sha  $t/rgb" | sha256sum -c --quiet
done <pixels
cmp resized.png restored.png
cmp full.png back.png
cmp full.png fresh.png
cmp resized.png "$W/prev/live/restored.png"
test "$(cat exit)" = 0
