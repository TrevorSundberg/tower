#!/bin/bash
set -euo pipefail
source "$W/evidence/commands/env.sh"
tag=$1
case "$tag" in
  key-phases) ;;
  refusal) P="$W/recorder/package";;
  healthy) ;;
  *) exit 2;;
esac
mkdir "$E/$tag"; cd "$E/$tag"
if [[ "$tag" != healthy ]]; then
    export VK_LAYER_PATH="$T/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct
    export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$PWD/window.gfxr" GFXRECON_CAPTURE_FILE_FLUSH=true
else
    unset VK_INSTANCE_LAYERS VK_LAYER_PATH GFXRECON_CAPTURE_FILE
fi
launcher="Z:${P//\//\\}\\Open Shader.cmd"
sha256sum "$P/"{tower_vulkan_window.exe,SDL3.dll} > binary.sha256
timeout 100 "$WINELOADER" cmd /d /c call "$launcher" > game.log 2>stderr.log & pid=$!
id=
cleanup() {
    if [[ -n $id ]] && xdotool getwindowname "$id" >/dev/null 2>&1; then
        xdotool keyup v; xdotool windowactivate --sync "$id" key alt+F4
    fi
    wait "$pid" || echo "cleanup rc=$?" >&2
}
trap cleanup EXIT
for i in {1..900}; do
    if rg -q 'first frame presented' game.log; then break; fi
    kill -0 "$pid"; sleep .06
done
rg -q 'first frame presented' game.log
id=$(xdotool search --onlyvisible --name '^Tower Vulkan Window$'); [[ "$id" =~ ^[0-9]+$ ]]
xdotool windowactivate --sync "$id"; xdotool mousemove 4 4
mark() {
    test "$(xdotool getactivewindow)" = "$id"
    local bytes=0
    if [[ "$tag" != healthy ]]; then bytes=$(stat -c%s window.gfxr); fi
    printf '%s %s %s %s\n' "$1" "$bytes" "$(date +%s%N)" "$id" >> marks.txt
}
sleep .28; mark initial; xdotool keydown v; sleep 1.48; mark held
xdotool keyup v; sleep .55; mark released
if [[ "$tag" != refusal ]]; then xdotool key v; sleep .6; mark pressed; fi
xdotool key alt+F4; rc=0; wait "$pid" || rc=$?; trap - EXIT
echo "$rc" > exit; test "$rc" = 0
