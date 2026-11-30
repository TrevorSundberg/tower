#!/usr/bin/env bash
set -euo pipefail
. build/castle/session.env
driver=$1
export VK_ICD_FILENAMES=$2
unset SDL_VIDEO_DRIVER SDL_VIDEODRIVER XDG_SESSION_TYPE WAYLAND_DISPLAY
if [[ $driver = wayland ]]; then export WAYLAND_DISPLAY=castle-wl SDL_VIDEO_WAYLAND_ALLOW_LIBDECOR=0; fi
cd "$d/Relocated castle"
./open --list-display-modes > "$ev/$driver-list.txt"
grep -Fx "$driver" "$ev/$driver-list.txt"
if [[ $driver = x11 ]]; then
    tuple=$(awk '/^current /{print "--exclusive",$2,$3,$4,$5}' "$ev/$driver-list.txt")
else
    tuple=$(grep -E '^--exclusive 800 600 ' "$ev/$driver-list.txt")
fi
grep -Fx -- "$tuple" "$ev/$driver-list.txt"
read -ra args <<< "$tuple"
observe() {
    if [[ $driver = x11 ]]; then xrandr --current; else wayland-info | grep -A7 "interface: 'wl_output'"; fi
}
observe > "$ev/$driver-before.output"
./open "${args[@]}" --frames 240 > "$ev/$driver-run.txt" 2>&1 &
pid=$!
trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || true' EXIT
for ((i=0;i<200;i++)); do
    if grep -Fxq 'first frame presented' "$ev/$driver-run.txt"; then break; fi
    if ! kill -0 "$pid" 2>/dev/null; then wait "$pid"; exit 1; fi
    sleep 0.02
done
grep -Fx 'first frame presented' "$ev/$driver-run.txt"
grep -F '/Relocated castle/' "/proc/$pid/maps" > "$ev/$driver-installed.maps"
sha256sum "/proc/$pid/exe" "$PWD/lib/libSDL3.so.0" > "$ev/$driver-installed.sha256"
observe > "$ev/$driver-during.output"
if [[ $driver = x11 ]]; then
    gm import -silent -window root "$ev/x11.png"
else
    (cd "$ev" && weston-screenshooter && mv wayland-screenshot-*.png wayland.png)
fi
wait "$pid"
trap - EXIT
observe > "$ev/$driver-after.output"
cmp "$ev/$driver-before.output" "$ev/$driver-after.output"
grep -Fx 'effective_window_mode=3' "$ev/$driver-run.txt"
grep -Fx 'presented_frames=240' "$ev/$driver-run.txt"
gm identify "$ev/$driver.png"
for sample in castle background; do
    if [[ $sample = castle ]]; then pos=+640+400; else pos=+250+100; fi
    gm convert "$ev/$driver.png" -crop "1x1$pos" +repage -depth 8 rgb:- | od -An -tu1 > "$ev/$driver-$sample.rgb"
done
grep -Ex ' *255 +255 +255' "$ev/$driver-castle.rgb"
grep -Ex ' *32 +159 +191| *223 +96 +32' "$ev/$driver-background.rgb"
