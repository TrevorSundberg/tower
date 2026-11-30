set -euo pipefail
source .local-check/record/env.sh
exe=$1
action=$2
tag=$3
out=$r/$tag
mkdir "$out"
frames=700
if [[ $action == bounded || $action == x11 ]]; then frames=30; fi
if [[ $action == x11 ]]; then export SDL_VIDEO_DRIVER=x11; fi
export SDL_EVENT_LOGGING=2 WAYLAND_DEBUG=client
args=("$d/$exe" --adapter 0 --frames "$frames")
if [[ $action == kill ]]; then args+=(--desktop); fi
if [[ -n ${GDB_COMMANDS:-} ]]; then args=(gdb -nx -q -batch -return-child-result -x "$GDB_COMMANDS" --args "${args[@]}"); fi
/usr/bin/time -v -o "$out/time" timeout -k 2 14 "${args[@]}" >"$out/stdout" 2>"$out/stderr" & job=$!
for i in {1..120}; do
 if rg -q 'first frame presented' "$out/stdout"; then break; fi
 if ! kill -0 "$job" 2>/dev/null; then break; fi
 sleep .05
done
rg -q 'first frame presented' "$out/stdout"
unset WAYLAND_DEBUG SDL_EVENT_LOGGING
if [[ $action != x11 ]]; then
 weston-debug scene-graph > "$out/initial.scene"
 read -r x y right bottom < <(sed -n "/top-level window 'Tower Vulkan Window'/{n;s/.*(\([-0-9]*\), \([-0-9]*\)) -> (\([-0-9]*\), \([-0-9]*\)).*/\1 \2 \3 \4/p;}" "$out/initial.scene")
fi
case $action in
 decor|close)
 xdotool windowfocus "$(xdotool search --class 'Weston Compositor' | head -1)"
 if [[ $action == close ]]; then
    if ((y < 64)); then
      xdotool mousemove "$((x+100))" "$((y+100))" keydown Super_L mousedown 1 mousemove "$((x+100))" "$((y+228))" mouseup 1 keyup Super_L
      sleep .2
      weston-debug scene-graph > "$out/positioned.scene"
      read -r x y right bottom < <(sed -n "/top-level window 'Tower Vulkan Window'/{n;s/.*(\([-0-9]*\), \([-0-9]*\)) -> (\([-0-9]*\), \([-0-9]*\)).*/\1 \2 \3 \4/p;}" "$out/positioned.scene")
    fi
    xdotool mousemove "$((right-13))" "$((y-12))" click 1
 else
    xdotool mousemove "$((x+100))" "$((y+100))" click 1 key Super_L+Shift_L+m
    sleep .4
    xdotool key Alt_L+Return
    sleep .4
    xdotool key Alt_L+Return
 fi
 ;;
 kill) kill -TERM "$(cat "$d/wpid")" ;;
esac
status=0; wait "$job" || status=$?
echo "$status" > "$out/exit"
if [[ $action != kill && $action != x11 ]]; then weston-debug scene-graph > "$out/final.scene"; fi
tail -5 "$out/stdout"
rg 'error 4|fatal\)|CLOSE_REQUESTED|SDL_EVENT_QUIT ' "$out/stderr" | tail -5 || :
echo "exit=$status"
