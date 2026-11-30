#!/bin/bash
# Arguments: fresh evidence directory, verified extracted sample directory, private desktop prefix
set -euo pipefail
cmds=$(cd -- "$(dirname -- "$0")" && pwd)
app=$(realpath "$2")
sys=$(realpath "$3")
mkdir "$1"
out=$(realpath "$1")
cd "$out"
export PATH="$sys/usr/bin:$PATH" LD_LIBRARY_PATH="$sys/usr/lib/x86_64-linux-gnu"
export XDG_RUNTIME_DIR=$(mktemp -d) XDG_DATA_DIRS="$sys/usr/share:/usr/share" XDG_SESSION_TYPE=wayland
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1
unset WAYLAND_DISPLAY DISPLAY SWAYSOCK SDL_VIDEO_DRIVER SDL_VIDEODRIVER
jq --arg lib "$sys/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so" '.ICD.library_path=$lib' "$sys/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >lvp.json
export VK_ICD_FILENAMES="$out/lvp.json" VK_LAYER_PATH="$sys/usr/share/vulkan/explicit_layer.d"
swaycmd=(sway); if [[ -n ${MODERN_SYS:-} ]]; then lib=$MODERN_SYS/usr/lib/x86_64-linux-gnu; swaycmd=("$lib/ld-linux-x86-64.so.2" --library-path "$lib:$LD_LIBRARY_PATH" "$MODERN_SYS/usr/bin/sway"); fi
scale=$5; test "$scale" = 1 || test "$scale" = 2
sed "s/1600x1000@60Hz pos 0 0 scale 1/$((1600*scale))x$((1000*scale))@60Hz pos 0 0 scale $scale/" "$cmds/sway.conf" >profile.conf
"${swaycmd[@]}" --unsupported-gpu -d -c "$out/profile.conf" >sway.log 2>&1 &
spid=$!
pid=''
cleanup(){
 if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || :; wait "$pid" || :; fi
 kill -CONT "$spid" 2>/dev/null || :; kill "$spid" 2>/dev/null || :; wait "$spid" || :
 rm -r -- "$XDG_RUNTIME_DIR"
}
trap cleanup EXIT
for ((i=0;i<100;i++)); do
 sockets=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
 displays=("$XDG_RUNTIME_DIR"/wayland-*)
 if [[ -S ${sockets[0]} && -S ${displays[0]} ]]; then break; fi
 kill -0 "$spid"; sleep .05
done
export SWAYSOCK=${sockets[0]} WAYLAND_DISPLAY=$(basename "${displays[0]}")
ctl(){ swaymsg -r "$*" | tee -a controls.jsonl | jq -e 'length>0 and all(.[];.success)'; }
ctl 'workspace 1'
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT VK_LAYER_SETTINGS_PATH="$cmds"
root=$(realpath "$4")
for threads in 1 4; do
 cpus=0; if ((threads==4)); then cpus=0-3; fi
 for form in window; do
  args=(--frames 60); dims=(720 450)
  if [[ $form == desktop ]]; then args+=(--desktop); dims=(1600 1000); fi
  # Pair each run with the other binary and alternate their order.
  for iteration in 0 1 2 3; do
   versions=(rebuilt fixed); if ((iteration%2)); then versions=(fixed rebuilt); fi
   for version in "${versions[@]}"; do
    t="$threads-$form-$iteration-$version"; a="$root/$version/Tower shaders"
    LP_NUM_THREADS=$threads "$sys/usr/bin/time" -f '%e %U %S %M %F %R %c %w' -o "$t.time" taskset -c "$cpus" env WAYLAND_DEBUG=client stdbuf -oL "$a/open_fragment" "${args[@]}" >"$t.log" 2>"$t.wire" &
    timer=$!
    for ((i=0;i<200;i++)); do rg -qx 'first frame presented' "$t.log" && break; kill -0 "$timer"; sleep .02; done
    rg -qx 'first frame presented' "$t.log"; sleep .42
    swaymsg -r -t get_tree >"$t.tree"
    grim -s "$scale" -o HEADLESS-1 "$t.png"
    rc=0; wait "$timer" || rc=$?; test "$rc" = 0; rg -qx presented_frames=60 "$t.log"
    if rg -i 'VUID-|Validation (Error|Warning)|SYNC-HAZARD' "$t.log"; then exit 1; fi
    read -r x y cw ch < <(jq -r '..|objects|select(.name?=="Tower Vulkan Window")|[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv' "$t.tree")
    test "$cw $ch" = "${dims[*]}"
    x=$((x*scale)); y=$((y*scale)); cw=$((cw*scale)); ch=$((ch*scale))
    awk -f "$cmds/submissions.awk" "$t.wire" | cut -d' ' -f4 | uniq -c >"$t.extents"
    test "$(awk '{$1=$1;print}' "$t.extents")" = "60 ${cw}x${ch}"
    pngtopnm "$t.png"|pamcut -left "$x" -top "$y" -width "$cw" -height "$ch"|pamdepth 255|pamtopnm|tail -c "$((cw*ch*3))" >active.rgb
    "$root/parent/input/cpu_rgb" "$cw" "$ch" >oracle.rgb; cmp active.rgb oracle.rgb
    echo "$t $(cat "$t.time") $(sha256sum active.rgb|cut -d' ' -f1)" >>samples.txt
   done
  done
 done
done
rm -- active.rgb oracle.rgb
swaymsg exit >sway-exit.txt || { test ! -S "$SWAYSOCK" || exit 1; }; wait "$spid"; trap - EXIT; rm -r -- "$XDG_RUNTIME_DIR"
