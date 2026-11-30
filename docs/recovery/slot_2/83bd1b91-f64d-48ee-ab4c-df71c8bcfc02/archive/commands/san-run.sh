#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
tag=$1; build=$2; leaks=$3
cd "$E/san"; ulimit -c 0
if [[ $tag == software* ]]; then
 sed "s|/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so|$L/libvulkan_lvp.so|" "$SDK/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >"$R/run/software.json"
 export VK_ICD_FILENAMES="$R/run/software.json" LP_NUM_THREADS=2
 [[ $tag != software-serial* ]] || export LP_NUM_THREADS=0
fi
env LD_LIBRARY_PATH="/usr/lib/llvm-19/lib/clang/19/lib/linux:$L" ASAN_OPTIONS="detect_leaks=$leaks:external_symbolizer_path=/usr/bin/llvm-symbolizer-19" TSAN_OPTIONS=halt_on_error=1 "$R/sanitized/$build/open_fragment" --frames 160 >"$tag.log" 2>&1 &
pid=$!
trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || true' EXIT
for n in {1..300}; do rg -qx 'first frame presented' "$tag.log" && break; kill -0 "$pid" 2>/dev/null || break; sleep .02; done
if rg -qx 'first frame presented' "$tag.log"; then
 id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$'); xdotool windowactivate --sync "$id"
 cat "/proc/$pid/maps" >"$tag.maps"
 for n in {1..4}; do xdotool key b; sleep .10; done
 if [[ $tag == software* ]]; then
  xdotool mousemove 0 0
  xwininfo -id "$id" >"$tag.geometry"; x=$(awk '/Absolute upper-left X/{print $NF}' "$tag.geometry"); y=$(awk '/Absolute upper-left Y/{print $NF}' "$tag.geometry")
  xwd -root -silent | xwdtopnm 2>>"$tag.capture" | pamcut -left "$x" -top "$y" -width 720 -height 450 | pamdepth 255 | pamtopnm >"$R/run/software.ppm"
  pnmtopng "$R/run/software.ppm" >"$tag.png"; tail -c $((720*450*3)) "$R/run/software.ppm" >"$R/run/software.rgb"
  "$E/oracle/cpu_rgb" 720 450 | cmp - "$R/run/software.rgb"
 fi
fi
rc=0; wait "$pid" || rc=$?; trap - EXIT
echo "$rc" >"$tag.exit"; [[ $rc == 0 ]] || exit "$rc"
rg -qx 'presented_frames=160' "$tag.log"
expected='0 1 0 1 0'; [[ $build != baseline* ]] || expected=0
[[ $(sed -n 's/^effective_window_mode=//p' "$tag.log"|paste -sd' ') == "$expected" ]]
