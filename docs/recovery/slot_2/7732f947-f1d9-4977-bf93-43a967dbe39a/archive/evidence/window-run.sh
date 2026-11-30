set -euo pipefail
umask 077
w=$PWD
cd "$w/evidence/window"
export PATH="$w/deps/usr/bin:$PATH"
export LD_LIBRARY_PATH="$w/deps/usr/lib/x86_64-linux-gnu:$w/retained/linux/lib"
export XDG_CACHE_HOME="$w/session/cache" XDG_CONFIG_HOME="$w/session/config" XDG_RUNTIME_DIR="$w/session/runtime"
mkdir -p "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR"
export DISPLAY=:173 XAUTHORITY="$w/session/Xauthority"
test ! -e /tmp/.X11-unix/X173
test ! -e /tmp/.X173-lock
touch "$XAUTHORITY"
xauth add "$DISPLAY" . "$(mcookie)"
xp= wm= app=
cleanup() {
 for child in "$app" "$wm" "$xp"; do if [[ -n $child ]]; then kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; fi; done
 rm -f -- "$XAUTHORITY"
}
trap cleanup EXIT
trap 'exit 124' TERM INT
set -x
Xtigervnc "$DISPLAY" -geometry 1280x800 -depth 24 -localhost -nolisten tcp -rfbport -1 -SecurityTypes None -auth "$XAUTHORITY" > xvnc.log 2>&1 &
xp=$!
for ((i=0;i<100;i++)); do if xdpyinfo >/dev/null 2>&1; then break; fi; kill -0 "$xp"; sleep .05; done
xdpyinfo > display.txt
openbox --sm-disable --config-file /etc/xdg/openbox/rc.xml > openbox.log 2>&1 &
wm=$!
for ((i=0;i<100;i++)); do if xprop -root _NET_SUPPORTING_WM_CHECK | rg -q 'window id #'; then break; fi; kill -0 "$wm"; sleep .05; done
xprop -root _NET_SUPPORTING_WM_CHECK | tee supporting-wm.txt
xprop -id "$(awk '{print $NF}' supporting-wm.txt)" _NET_WM_NAME | tee wm-name.txt
rg -i 'Openbox' wm-name.txt
export SDL_VIDEO_DRIVER=x11 VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
vert=../shaders/vulkan1.1-vertex.spv
frag=color.spv
vhash=$(sha256sum "$vert"); fhash=$(sha256sum "$frag")
stdbuf -oL -eL ./tower_vulkan_window --shaders "$vert" "$(wc -c < "$vert")" "${vhash%% *}" "$frag" "$(wc -c < "$frag")" "${fhash%% *}" --adapter 0 --frames 900 > game.log 2>&1 &
app=$!
for ((i=0;i<200;i++)); do if rg -qx 'first frame presented' game.log; then break; fi; kill -0 "$app"; sleep .04; done
rg -qx 'first frame presented' game.log
rg -i 'libSDL3|libvulkan|libnvidia' /proc/"$app"/maps > libraries.maps
id=$(xdotool search --pid "$app" --name '^Tower Vulkan Window$')
xdotool windowactivate --sync "$id" windowsize --sync "$id" 511 293 windowmove "$id" 120 90
xdotool mousemove 1199 799
sleep .3
shot() {
 name=$1
 xwininfo -id "$id" > "$name.geometry"
 xprop -id "$id" _NET_WM_STATE _NET_FRAME_EXTENTS _MOTIF_WM_HINTS > "$name.props"
 read -r x y width height < <(awk '/Absolute upper-left [XY]|Width:|Height:/{printf "%s ",$NF}END{print ""}' "$name.geometry")
 echo "$x $y $width $height" > "$name.xywh"
 xwd -silent -root | xwdtopnm | pamcut -left "$x" -top "$y" -width "$width" -height "$height" | pamdepth 255 | pamtopnm | tail -c "$((width*height*3))" > "$name.rgb"
 ./cpu_rgb "$width" "$height" > "$name.expected"
 sha256sum "$name.rgb" "$name.expected" >> pixel-hashes
 test "$(wc -c < "$name.rgb")" -eq "$((width*height*3))"
 cmp "$name.rgb" "$name.expected"
}
shot decorated
rg '511 293$' decorated.xywh
rg '1, 1, 20, 5' decorated.props
xdotool key b
sleep .3
shot borderless
cmp decorated.xywh borderless.xywh
rg '0, 0, 0, 0' borderless.props
xdotool key b
sleep .3
shot redecorated
cmp decorated.xywh redecorated.xywh
rg '1, 1, 20, 5' redecorated.props
xdotool key alt+Return
sleep .4
shot fullscreen
rg '_NET_WM_STATE_FULLSCREEN' fullscreen.props
rg -x '0 0 1280 800' fullscreen.xywh
xdotool key alt+Return
sleep .4
shot restored
cmp decorated.xywh restored.xywh
rg '1, 1, 20, 5' restored.props
if rg -q '_NET_WM_STATE_FULLSCREEN' restored.props; then exit 1; fi
wait "$app"
app=
rg -x 'presented_frames=900' game.log
if rg 'ungranted_window_mode|unconfirmed_window_mode' game.log; then exit 1; fi
