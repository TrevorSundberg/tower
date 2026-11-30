#!/bin/bash
set -eu -o pipefail
source .lsan/out/env.sh
version=$1 scene=$2 schedule=$3 layer=$4 rep=$5
bin=$w/$version/bin
dir=$o/$version-$scene-$schedule-$layer-$rep
mkdir "$dir"; cd "$dir"
case "$layer" in
 off) unset VK_INSTANCE_LAYERS; export VK_LOADER_LAYERS_DISABLE='~implicit' ;;
 trace) export VK_INSTANCE_LAYERS=$VK_INSTANCE_LAYERS:VK_LAYER_LUNARG_gfxreconstruct GFXRECON_CAPTURE_FILE="$dir/draw.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_MEMORY_TRACKING_MODE=unassisted ;;
 no_sync) export VK_LAYER_SETTINGS_PATH="$w/no_sync"; mkdir -p "$VK_LAYER_SETTINGS_PATH"; touch "$VK_LAYER_SETTINGS_PATH/vk_layer_settings.txt" ;;
esac
args=(--bound-vertex); if [[ $scene == perspective ]]; then args+=(--perspective); fi
/usr/bin/time -o time -f '%e %U %S %M %x' bash -c 'echo $$ > "$1"; shift; exec "$@"' _ "$dir/pid" "$bin/run" "${args[@]}" --adapter 0 --frames 150 > window.log 2> loader.log &
job=$!
trap 'wait "$job" || true' EXIT
for ((i=0; i<1200; i++)); do
 if grep -Fxq 'first frame presented' window.log; then break; fi
 if ! kill -0 "$job" 2>/dev/null; then wait "$job"; exit 2; fi
 sleep .01
done
grep -Fxq 'first frame presented' window.log
start=$EPOCHREALTIME
at() {
 perl -MTime::HiRes=time,sleep -e 'my $remaining=$ARGV[0]+$ARGV[1]-time(); sleep($remaining) if $remaining>0' "$start" "$1"
 echo "$1 $EPOCHREALTIME" >> clock
}
pid=$(cat pid)
cat "/proc/$pid/maps" > maps
id=$(xdotool search --onlyvisible --all --pid "$pid" --name '^Tower Vulkan Window$')
xdotool windowactivate --sync "$id"
capture() {
 local state=$1 width=$2 height=$3 changed=$4
 xwininfo -id "$id" > "$state.geometry"
 local x=$(awk '/Absolute upper-left X:/ {print $4}' "$state.geometry")
 local y=$(awk '/Absolute upper-left Y:/ {print $4}' "$state.geometry")
 test "$(awk '/Width:/ {print $2;exit}' "$state.geometry")" = "$width"
 test "$(awk '/Height:/ {print $2;exit}' "$state.geometry")" = "$height"
 xwd -silent -root | xwdtopnm | pamdepth 255 | pamcut -left "$x" -top "$y" -width "$width" -height "$height" > "$state.ppm"
 if [[ $scene == flat ]]; then
   local ref=original; if ((changed)); then ref=swapped; fi
   if (( width == 64 )); then cmp "$root/input/final-flat/$ref-reference.ppm" "$state.ppm"; else cmp "$w/oracle/$ref.ppm" "$state.ppm"; fi
 else
   local check=original
   if (( width == 192 )); then if ((changed)); then check=resized; else check=resized_original; fi; elif ((changed)); then check=edited; fi
   local fixture=$root/input/final-perspective/fixture
   if [[ $check == resized_original ]]; then fixture=$w/oracle/perspective; fi
   tail -c "$((width*height*3))" "$state.ppm" | "$fixture" "$check" > "$state.pixels"
 fi
 sha256sum "$state.ppm" >> pixels
}
at .25; capture initial 64 32 0
changed=0
at .65; if [[ $schedule == edit* ]]; then xdotool key c; changed=1; fi
at .95; capture middle 64 32 "$changed"
at 1.30; width=64; height=32
if [[ $schedule == *resize ]]; then width=192; height=96; xdotool windowsize "$id" "$width" "$height"; fi
at 1.65; capture final "$width" "$height" "$changed"
rc=0; wait "$job" || rc=$?
trap - EXIT
echo "$rc" > exit
grep -Fxq 'presented_frames=150' window.log
if [[ $rc != 0 ]]; then [[ $rc == 1 ]] && grep -q '^SUMMARY: AddressSanitizer: .* leaked in ' loader.log; fi
