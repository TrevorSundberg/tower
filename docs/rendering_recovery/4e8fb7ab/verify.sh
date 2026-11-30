#!/bin/bash
set -euo pipefail
b=$1; e=$b/e; r=/dev/shm/castle-4e8fb7ab
cd "$e"
export PATH="$b/book/usr/bin:$PATH" LD_LIBRARY_PATH="$b/book/usr/lib/x86_64-linux-gnu"
{ printf 'P2\n7 9\n255\n'; rg -o '"[#.]{7}"' published-game.tower |sed -e 's/"//g' -e 's/#/255 /g' -e 's/\./0 /g'; } > "$r/tiles.pgm"
# All six source UNORM channels, quantized to RGB8, are independent of the captures.
expected(){
  local w=$1 h=$2 bg=$3
  local t=$((h / 15))
  if ((w/11 < t)); then t=$((w/11)); fi
  ppmmake "#$bg" "$w" "$h" > "$r/bg.ppm"
  pgmtoppm "#$bg-white" "$r/tiles.pgm" | pnmenlarge "$t" > "$r/castle.ppm"
  pnmpaste "$r/castle.ppm" "$(((w-7*t)/2))" "$(((h-9*t)/2))" "$r/bg.ppm" > "$r/$w-$h-$bg.ppm"
}
for wh in '1280 800' '640 400' '912 517'; do
  read -r w h <<< "$wh"
  for bg in 209fbf df6020; do expected "$w" "$h" "$bg"; done
done
pngtopnm producer-x11.png > "$r/prior.ppm"
cmp "$r/prior.ppm" "$r/1280-800-209fbf.ppm"
prior=$(tail -c $((1280*800*3)) "$r/prior.ppm"|sha256sum|cut -d' ' -f1)
test "$prior" = 9cd42d2b0a5ae6a7d9e6225b30471bb1d666ec80c919dcd80cb07bb7f217a31f
pngtopnm "$b/prior/during.png" > "$r/prior.ppm"
cmp "$r/prior.ppm" "$r/640-400-209fbf.ppm"
for run in . ordinary; do
  cd "$e/$run"
  cmp before.png after.png
  cmp before.outputs after.outputs
  for name in before after; do
    jq -e '[..|objects|select(.type?=="workspace" and .output=="HEADLESS-1")]|length==1 and .[0].nodes==[] and .[0].floating_nodes==[]' "$name.tree" >/dev/null
    jq 'walk(if type=="object" and .type?=="workspace" and .output=="HEADLESS-1" then del(.representation) else . end)' "$name.tree" > "$r/$name.tree"
  done
  cmp "$r/before.tree" "$r/after.tree"
  test "$(cat game.exit)" = 0
  for line in 'effective_window_mode=2' 'VK_KHR_wayland_surface' 'discrete GPU (hardware)' '615.71.09' 'device_uuid=ede38fa85d359c56d65f1daa39181f4c' 'presented_frames=1080'; do rg -Fx "$line" game.log; done
  for state in change restore; do jq -e 'length==1 and .[0].success' "$state.reply" >/dev/null; done
  for stage in initial changed restored; do
    if [[ $stage == changed ]]; then w=912; h=517; else w=640; h=400; fi
    jq -e --argjson w "$w" --argjson h "$h" 'length==1 and (.[0]|.id==3 and .active and .name=="HEADLESS-1" and .scale==1 and .transform=="normal" and .current_mode=={width:$w,height:$h,refresh:60000})' "$stage.outputs" >/dev/null
    pid=$(cut -d' ' -f1 initial.procstat)
    jq -ec --argjson w "$w" --argjson h "$h" --argjson p "$pid" '[..|objects|select(.pid?==$p and .shell=="xdg_shell" and .visible and .focused and .fullscreen_mode==1 and .rect==.window_rect and .rect=={x:0,y:0,width:$w,height:$h})]|select(length==1)|.[0]|{id,pid,name}' "$stage.tree" > "$r/$stage.node"
    cmp "$r/initial.node" "$r/$stage.node"
    test "$(awk '{print $1,$22}' initial.procstat)" = "$(awk '{print $1,$22}' "$stage.procstat")"
    for image in "$stage" "$stage-next"; do
      pngtopnm "$image.png" > "$r/observed.ppm"
      matched=''
      for bg in 209fbf df6020; do
        if cmp -s "$r/$w-$h-$bg.ppm" "$r/observed.ppm"; then matched=$bg; fi
      done
      test -n "$matched"
      printf '%s %s %sx%s #%s ' "$run" "$image" "$w" "$h" "$matched"
      sha256sum "$r/observed.ppm" |cut -d' ' -f1
      if [[ $image == "$stage" ]]; then first=$matched; else test "$matched" != "$first"; fi
    done
  done
done
test "$(cat "$e/ordinary/sway.exit")" = 0
printf '%s\n' 'Source pixel, phase change, compositor geometry, process, normal game exit and desktop checks passed.'
