#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
bin=$d/tower_vulkan_window
expected_exit() {
    local expected=$1 log=$2 actual=0; shift 2
    timeout 20 "$@" >"$ev/$log" 2>&1 || actual=$?
    echo "$actual" >"$ev/$log.status"
    test "$actual" -eq "$expected"
}
for driver in x11 wayland dummy; do
    export SDL_VIDEO_DRIVER=$driver
    expected_exit 0 "$driver-list.txt" env VK_ICD_FILENAMES=/missing/list-only.json "$bin" --list-display-modes
done
rg -x 'mode_count=0' "$ev/dummy-list.txt"
rg -x 'current 1024 768 0 0' "$ev/dummy-list.txt"
expected_exit 1 init-failure.log env SDL_VIDEO_DRIVER=tower-missing-driver "$bin" --list-display-modes
rg 'initialize SDL video' "$ev/init-failure.log"
for args in '--list-display-modes --frames 3' '--frames 3 --list-display-modes' '--exclusive 800 600 0 1'; do
    read -ra a <<< "$args"
    expected_exit 2 "arg-${a[*]}.log" "$bin" "${a[@]}"
done
expected_exit 1 no-offer.log env SDL_VIDEO_DRIVER=x11 "$bin" --exclusive 1 1 60 1 --frames 1
rg -x 'requested exclusive resolution and refresh unavailable' "$ev/no-offer.log"
xrandr --current > "$ev/x11-before.current"
xwininfo -root -tree > "$ev/x11-before.tree"
SDL_VIDEO_DRIVER=x11 "$bin" --list-display-modes > "$ev/x11-second-list.txt"
xwininfo -root -tree > "$ev/x11-after.tree"
diff -u "$ev/x11-before.tree" "$ev/x11-after.tree"
export SDL_VIDEO_DRIVER=x11
xrandr --newmode Tower5994 60 1152 1168 1192 1300 720 725 730 770
xrandr --addmode VNC-0 Tower5994
xrandr --verbose > "$ev/x11-fractional.xrandr"
expected_exit 0 x11-fractional.txt "$bin" --list-display-modes
rg -x -- '--exclusive 1152 720 60000000 1001000' "$ev/x11-fractional.txt"
expected_exit 1 fractional-selection.txt "$bin" --exclusive 1152 720 60000000 1001000 --frames 1
expected_exit 1 rounded-selection.txt "$bin" --exclusive 1152 720 60 1 --frames 1
rg -x 'exclusive timing change refused on X11 VNC output: desktop restoration unavailable' "$ev/fractional-selection.txt"
rg -x 'requested exclusive resolution and refresh unavailable' "$ev/rounded-selection.txt"
xrandr --delmode VNC-0 Tower5994
xrandr --rmmode Tower5994
rg -x -- '--exclusive 1280 800 61440000 1024000' "$ev/x11-list.txt"
rg -x -- '--exclusive 800 600 60000 1000' "$ev/wayland-list.txt"
expected_exit 0 x11-grant.txt "$bin" --exclusive 1280 800 61440000 1024000 --frames 8
xrandr --current > "$ev/x11-after.current"
cmp "$ev/x11-before.current" "$ev/x11-after.current"
export SDL_VIDEO_DRIVER=wayland
"$deps/usr/bin/wayland-info" > "$ev/wl-before.info"
expected_exit 0 wayland-grant.txt "$bin" --exclusive 800 600 60000 1000 --frames 8
"$deps/usr/bin/wayland-info" > "$ev/wl-after.info"
diff -u <(grep -A7 "interface: 'wl_output'" "$ev/wl-before.info") <(grep -A7 "interface: 'wl_output'" "$ev/wl-after.info")
for driver in x11 wayland; do
    rg -x 'effective_window_mode=3' "$ev/$driver-grant.txt"
    rg -x 'presented_frames=8' "$ev/$driver-grant.txt"
done
rg -x 'swapchain_width=800' "$ev/wayland-grant.txt"
rg -x 'swapchain_height=600' "$ev/wayland-grant.txt"
WAYLAND_DEBUG=client "$bin" --list-display-modes > "$ev/wl-protocol-list.txt" 2> "$ev/wl-protocol.trace"
