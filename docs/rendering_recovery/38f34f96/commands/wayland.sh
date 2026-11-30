#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
source "$R/e/commands/wayland-env"
export WAYLAND_DISPLAY=wayland-1 SWAYSOCK="$XDG_RUNTIME_DIR/sway-ipc.$(id -u).$(cat "$R/run/sway.pid").sock"
dir="$R/e/wayland"; mkdir "$dir"; cd "$dir"
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE=$PWD/window.gfxr
export VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
stdbuf -oL "$P/open_fragment" --frames 100 >game.log 2>&1 &
pid=$!
trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || echo "reaped $?"' EXIT
for n in {1..150}; do if rg -qx 'first frame presented' game.log; then break; fi; kill -0 "$pid"; sleep .02; done
rg -qx 'first frame presented' game.log
snap() {
  swaymsg -rt get_tree >"$1.tree"
  read -r x y w h < <(jq -r --argjson pid "$pid" '..|objects|select(.pid?==$pid and .focused==true)|[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv' "$1.tree")
  grim -o HEADLESS-1 "$1.png"
  pngtopnm "$1.png" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm | tail -c "$((w*h*3))" >"$R/run/wayland.rgb"
  "$R/orig/e/fixtures/cpu_rgb" "$w" "$h" >"$R/run/wayland-ref.rgb"; cmp "$R/run/wayland-ref.rgb" "$R/run/wayland.rgb"
  echo "$1 $w $h $(sha256sum <"$R/run/wayland.rgb")" >>pixels.log
}
sleep .12; snap initial
WAYLAND_DEBUG=client wtype -s 180 -P v -s 450 -p v -s 80 2>keyboard.log
rg -qx 'retained_present_mode=2' game.log
snap refused
wait "$pid"; echo $? > exit; trap - EXIT
test "$(rg -cx 'refused_present_mode=0' game.log)" = 1
rg -qx 'presented_frames=100' game.log
gfxrecon-convert window.gfxr --output window.jsonl >convert.log 2>&1
mkdir modules; gfxrecon-extract --dir modules window.gfxr >extract.log 2>&1
sha256sum modules/* >modules.sha256
