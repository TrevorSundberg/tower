set -euo pipefail
source .local-check/record/env.sh
for driver in wayland x11; do
 out="$r/pixels-$driver"; mkdir "$out"
 xdotool mousemove 0 0
 SDL_VIDEO_DRIVER=$driver timeout -k 2 10 "$d/final" --adapter 0 --frames 120 >"$out/stdout" 2>"$out/stderr" & job=$!
 for i in {1..100}; do if rg -q 'first frame presented' "$out/stdout"; then break; fi; sleep .03; done
 rg -q 'first frame presented' "$out/stdout"
 sleep .15
 if [[ $driver == wayland ]]; then
   weston-debug scene-graph >"$out/scene"
   read -r x y right bottom < <(sed -n "/top-level window 'Tower Vulkan Window'/{n;s/.*(\([-0-9]*\), \([-0-9]*\)) -> (\([-0-9]*\), \([-0-9]*\)).*/\1 \2 \3 \4/p;}" "$out/scene")
   (cd "$out" && weston-screenshooter)
   pngtopnm "$out"/wayland-screenshot-*.png | pamcut -left="$x" -top="$y" -width="$((right-x))" -height="$((bottom-y))" | pamtopnm >"$out/window.ppm"
 else
   xwd -silent -name 'Tower Vulkan Window' -out "$out/window.xwd"
   bash "$r/xwd_rgb.sh"
   cp "$out/decoded.ppm" "$out/window.ppm"
 fi
 wait "$job"
 rg -Fx presented_frames=120 "$out/stdout"
 cmp "$out/window.ppm" <(gzip -dc "$d/prior/reference-720x450.ppm.gz")
 sha256sum "$out/window.ppm"
done
