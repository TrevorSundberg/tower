#!/usr/bin/env bash
# From the repository root after receiving the arm64 objects for this revision.
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo "Requires arm64 macOS with a window session" >&2; exit 2; }
out=$(cd "${1:?usage: check_window.sh object-directory}" && pwd)
example="$PWD/scaffolding/examples/native_metal"
libs=$(cd "${2:?supply the extracted macos-arm64-metal shader package}" && pwd)
[[ $(cat "$libs/revision") == "$(git rev-parse HEAD)" ]] || { echo "Metal library/source revision mismatch" >&2; exit 1; }
(cd "$libs" && shasum -a 256 -c SHA256SUMS)
(cd "$out" && shasum -a 256 -c SHA256SUMS)
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { echo "Window object/source revision mismatch" >&2; exit 1; }
{
    sw_vers
    sysctl hw.model hw.ncpu
    system_profiler SPDisplaysDataType
} | tee "$out/display.txt"
make -j2 -C "$out" -f "$example/Makefile" native 2>&1 | tee "$out/window-link.log"
usage_status=0
"$out/check_pixels" </dev/null || usage_status=$?
if (( usage_status != 2 )); then
    echo "Expected check_pixels without a scene to exit 2, got $usage_status" >&2
    exit 1
fi
window_status=0
run_window() {
    local name=$1 assets=$2 app=${3:-$1}
    # Use only the drawable captured by this invocation, including on a retry.
    rm -f "$out/$name.rgba"
    local result=0
    (cd "$assets" && MTL_DEBUG_LAYER=1 "$out/$app.window" "$out/$name.rgba") 2>&1 | tee "$out/$name.log" || result=$?
    echo "$name window exit $result" | tee -a "$out/$name.log"
    if (( result != 0 )); then window_status=$result; fi
    [[ -s "$out/$name.rgba" ]] || { echo "Missing $name drawable capture" >&2; return 1; }
}
for scene in indirect sdk_control vertex_color perspective timed indexed_direct indexed_indirect; do
    run_window "$scene" "$libs/window"
    if [[ $scene == indirect || $scene == timed ]]; then
        grep -A1 -x 'Metal vertex count' "$out/$scene.log" | grep -qx '3'
        (cd "$out" && echo "e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d  $scene.rgba" | shasum -a 256 -c -)
    elif [[ $scene == sdk_control ]]; then
        (cd "$out" && echo 'f486795f658381f4cbe7b399ba9592b5a3a953a4c56619b5b5948ea422e44f90  sdk_control.rgba' | shasum -a 256 -c -)
    elif [[ $scene == indexed_* ]]; then
        # Both indexed frames must equal the stock bound-color frame.
        "$out/check_pixels" vertex_color < "$out/$scene.rgba" | tee -a "$out/$scene.log"
    else
        "$out/check_pixels" "$scene" < "$out/$scene.rgba" | tee -a "$out/$scene.log"
    fi
    shasum -a 256 "$out/$scene.rgba" | tee -a "$out/$scene.log"
done
run_window perspective_scaled "$libs/window/three_quarter" perspective
"$out/check_pixels" perspective --three-quarter < "$out/perspective_scaled.rgba" | tee -a "$out/perspective_scaled.log"
shasum -a 256 "$out/perspective_scaled.rgba" | tee -a "$out/perspective_scaled.log"
for name in indirect sdk_control; do
    grep '^Metal adapter=' "$out/$name.log" > "$out/$name-session.txt"
    grep -E '^Metal display=[1-9][0-9]* ' "$out/$name.log" >> "$out/$name-session.txt"
done
diff -u "$out/indirect-session.txt" "$out/sdk_control-session.txt"
make -j2 -C "$out" -f "$example/Makefile" checked 2>&1 | tee "$out/window-asan-link.log"
run_window indirect.asan "$libs/window"
cmp "$out/indirect.rgba" "$out/indirect.asan.rgba"
exit "$window_status"
