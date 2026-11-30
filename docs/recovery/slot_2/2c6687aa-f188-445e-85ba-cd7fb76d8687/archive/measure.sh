#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
export SDL_VIDEO_DRIVER=x11 LP_NUM_THREADS=1
trial() {
    local tag=$1 bin=$2 lanes=$3 count=$4; shift 4
    /usr/bin/time -o "$ev/timing.tsv" -a -f "$tag\t$lanes\t$count\t%e\t%U\t%S\t%M" \
        taskset -c "$lanes" "$bin" "$@" > "$ev/$tag-last.txt"
}
echo -e 'binary/action\tcpu_set\tsample\twall_s\tuser_s\tsys_s\tpeak_kib' > "$ev/timing.tsv"
for cpus in 2 2-5; do
  for i in 0 1 2 3 4 5; do
    if test $((i%2)) = 0; then order=(before after); else order=(after before); fi
    for v in "${order[@]}"; do
      bin=$d/$v
      if test "$v" = after; then bin=$d/tower_vulkan_window; fi
      trial "$v" "$bin" "$cpus" "$i" --exclusive 1280 800 61440000 1024000 --frames 12
    done
    cmp "$ev/before-last.txt" "$ev/after-last.txt"
    rg -qx 'presented_frames=12' "$ev/after-last.txt"
    trial list "$d/tower_vulkan_window" "$cpus" "$i" --list-display-modes
    cmp "$ev/list-last.txt" "$ev/x11-list.txt"
  done
done
