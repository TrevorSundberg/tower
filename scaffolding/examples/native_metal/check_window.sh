#!/usr/bin/env bash
# From the repository root after receiving the arm64 objects for this revision.
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo "Requires arm64 macOS with a window session" >&2; exit 2; }
out=$(cd "${1:?usage: check_window.sh object-directory}" && pwd)
example="$PWD/scaffolding/examples/native_metal"
(cd "$out" && shasum -a 256 -c SHA256SUMS)
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { echo "Window object/source revision mismatch" >&2; exit 1; }
{
    sw_vers
    sysctl hw.model hw.ncpu
    system_profiler SPDisplaysDataType
} | tee "$out/display.txt"
make -j2 -C "$out" -f "$example/Makefile" native 2>&1 | tee "$out/window-link.log"
window_status=0
run_window() {
    local name=$1 assets=$2
    # Use only the drawable captured by this invocation, including on a retry.
    rm -f "$out/$name.rgba"
    local result=0
    (cd "$assets" && MTL_DEBUG_LAYER=1 "$out/$name.window" "$out/$name.rgba") 2>&1 | tee "$out/$name.log" || result=$?
    echo "$name window exit $result" | tee -a "$out/$name.log"
    if (( result != 0 )); then window_status=$result; fi
    [[ -s "$out/$name.rgba" ]] || { echo "Missing $name drawable capture" >&2; return 1; }
}
for scene in indirect vertex_color perspective; do
    assets=$out
    if [[ $scene == perspective ]]; then assets=$example; fi
    run_window "$scene" "$assets"
    if [[ $scene == indirect ]]; then
        grep -A1 -x 'Metal vertex count' "$out/$scene.log" | grep -qx '3'
        (cd "$out" && echo 'e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d  indirect.rgba' | shasum -a 256 -c -)
    else
        "$out/check_pixels" "$scene" < "$out/$scene.rgba" | tee -a "$out/$scene.log"
    fi
    shasum -a 256 "$out/$scene.rgba" | tee -a "$out/$scene.log"
done
make -j2 -C "$out" -f "$example/Makefile" checked 2>&1 | tee "$out/window-asan-link.log"
run_window indirect.asan "$out"
cmp "$out/indirect.rgba" "$out/indirect.asan.rgba"
exit "$window_status"
