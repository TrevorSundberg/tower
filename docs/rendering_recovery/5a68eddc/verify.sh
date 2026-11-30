#!/bin/bash
set -euo pipefail
set -x
b=$1
cd "$b/evidence"
export PATH="$b/book/usr/bin:$PATH" LD_LIBRARY_PATH="$b/book/usr/lib/x86_64-linux-gnu"
test "$(cat game.exit)" = 0
test "$(cat sway.exit)" = 0
test "$(cat unavailable.exit)" = 1
rg -Fx 'requested exclusive resolution and refresh unavailable' unavailable.log
cmp before.outputs during.outputs
cmp before.outputs after.outputs
cmp before.png after.png
for state in before after; do
  jq -e '[..|objects|select(.type?=="workspace" and .output=="HEADLESS-1")]|length==1 and .[0].nodes==[] and .[0].floating_nodes==[]' "$state.tree"
  jq 'walk(if type=="object" and .type?=="workspace" and .output=="HEADLESS-1" then del(.representation) else . end)' "$state.tree" >"$b/$state.canonical"
done
cmp "$b/before.canonical" "$b/after.canonical"
rg -Fx 'effective_window_mode=3' game.log
rg -Fx 'presented_frames=240' game.log
rg -Fx 'VK_KHR_wayland_surface' game.log
rg -Fx 'NVIDIA GeForce RTX 3060 Laptop GPU' game.log
rg -Fx 'device_uuid=ede38fa85d359c56d65f1daa39181f4c' game.log
awk -F= '$1=="swapchain_width"{w=$2}$1=="swapchain_height"{h=$2}$1=="present_mode"{m=$2}END{exit !(w==640 && h==400 && m==2)}' game.log
jq -e '.focused and .visible and .fullscreen_mode==1 and .shell=="xdg_shell" and .rect==.window_rect and .rect=={x:0,y:0,width:640,height:400}' window.json
jq -e 'length==1 and .[0].name=="HEADLESS-1" and .[0].scale==1 and .[0].transform=="normal" and .[0].current_mode=={width:640,height:400,refresh:60000}' during.outputs
pngtopnm producer-x11.png > "$b/reference.ppm"
# The producer receipt hashes its packed 1280x800 RGB data.
tail -c $((1280*800*3)) "$b/reference.ppm" | sha256sum | tee reference.rgb.sha256
test "$(cut -d' ' -f1 reference.rgb.sha256)" = 9cd42d2b0a5ae6a7d9e6225b30471bb1d666ec80c919dcd80cb07bb7f217a31f
# paint_tower at b111f81d uses centered 7x9 tiles, min(h/15,w/11).
# At 1280x800, tiles are 53x53 and start at (454,161).
pamcut -left 454 -top 161 -width 371 -height 477 "$b/reference.ppm" | pamscale -nomix -width 7 -height 9 > "$b/tiles.ppm"
# At 640x400, tiles are 26x26 and start at (229,83).
pnmenlarge 26 "$b/tiles.ppm" > "$b/castle.ppm"
pamcut -left 250 -top 100 -width 1 -height 1 "$b/reference.ppm" | pamscale -nomix -width 640 -height 400 > "$b/background.ppm"
pnmpaste "$b/castle.ppm" 229 83 "$b/background.ppm" > "$b/expected.ppm"
pngtopnm during.png > "$b/observed.ppm"
ppmhist "$b/observed.ppm" > histogram.txt
cmp "$b/expected.ppm" "$b/observed.ppm"
pnmtopng "$b/expected.ppm" > expected.png
sha256sum "$b/expected.ppm" "$b/observed.ppm"
