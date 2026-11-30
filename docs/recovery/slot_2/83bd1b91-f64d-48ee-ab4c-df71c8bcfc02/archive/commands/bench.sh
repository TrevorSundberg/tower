#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
mkdir -p "$E/perf"; cd "$E/perf"
for tag in warmA warmB 1A 1B 2B 2A 3A 3B; do
 pkg=$A; [[ $tag != *B ]] || pkg=$P
 /usr/bin/time -f '%e %U %S %M %w %c %x' -o "$tag.time" stdbuf -oL "$pkg/open_fragment" --frames 220 >"$tag.log" 2>&1 &
 job=$!
 for i in {1..200}; do rg -qx 'first frame presented' "$tag.log" && break; kill -0 "$job"; sleep .01; done
 rg -qx 'first frame presented' "$tag.log"
 id=$(xdotool search --name '^Tower Vulkan Window$')
 xdotool windowactivate --sync "$id" windowmove "$id" 134 107 windowsize --sync "$id" 511 293
 sleep .12
 for i in {1..4}; do date +%s%N >>"$tag.keys"; xdotool key b; sleep .12; xprop -id "$id" _NET_FRAME_EXTENTS >>"$tag.extents"; done
 wait "$job"
 modes=$(sed -n 's/^effective_window_mode=//p' "$tag.log" | paste -sd' ')
 expected=0; [[ $tag != *B ]] || expected='0 1 0 1 0'
 test "$modes" = "$expected"
 test "$(rg -c '0, 0, 0, 0' "$tag.extents" || true)" = "$(if [[ $tag == *B ]]; then echo 2; fi)"
 rg -qx 'presented_frames=220' "$tag.log"
done
