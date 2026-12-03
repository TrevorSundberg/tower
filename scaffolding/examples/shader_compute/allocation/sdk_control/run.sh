#!/usr/bin/env bash
# Compare two freshly produced process logs and outputs. Preserve sanitizer exits.
set -euo pipefail
if [[ $# != 4 ]]; then echo "usage: run.sh ORIGINAL_PACKET_DIR BUILD_DIR DEBIAN_SDK_ROOT NEW_RESULTS_DIR" >&2; exit 2; fi
packet=$(realpath "$1")
build=$(realpath "$2")
debs=$(realpath "$3")
mkdir "$4"
out=$(realpath "$4")
api=$debs/usr/lib/x86_64-linux-gnu
rt=$debs/usr/lib/llvm-19/lib/clang/19/lib/linux
: "${TOWER_LLVM_ROOT:?LLVM 19}" "${VK_ICD_FILENAMES:?pin the hardware ICD}"
export LD_LIBRARY_PATH=$rt:$api:${LD_LIBRARY_PATH:-}
export VK_LAYER_PATH=$debs/usr/share/vulkan/explicit_layer.d
export VK_LAYER_SETTINGS_PATH=$packet/commands
export ASAN_SYMBOLIZER_PATH=$TOWER_LLVM_ROOT/bin/llvm-symbolizer
unset LSAN_OPTIONS VK_INSTANCE_LAYERS VK_LAYER_ENABLES VK_LAYER_DISABLES
export ASAN_OPTIONS=detect_leaks=1
shader=$packet/application/ordinary/image.spv
input=$packet/reference/input.bin
expected=$packet/reference/expected.bin
(cd "$packet" && sha256sum -c SHA256SUMS) >"$out/input-verification"
cmp "$shader" "$packet/api/ordinary/submitted.spv"
sha256sum "$shader" "$input" "$expected" >"$out/inputs.sha256"
nvidia-smi --query-gpu=name,pci.bus_id,uuid,driver_version --format=csv >"$out/device"
# Line-buffer process stdout on a PTY so exit-time LSan cannot discard fence messages.
# Capture both streams in full. script's exit reflects the child's status.
export shader input
for arm in app sdk; do
    executable=$build/$arm
    output=$out/$arm.bin
    export arm executable output
    ldd "$executable" >"$out/$arm.ldd"
    status=0
    script -qec 'stty -onlcr; if [ "$arm" = sdk ]; then exec "$executable" "$shader" "$input" "$output"; else exec "$executable" "$input" "$output"; fi' /dev/null </dev/null >"$out/$arm.log" 2>&1 || status=$?
    echo "$status" >"$out/$arm.exit"
done
for arm in app sdk; do
    cmp "$expected" "$out/$arm.bin"
    grep -Fx 'fence signaled' "$out/$arm.log"
    grep -Fx 'validation_warnings_errors=0' "$out/$arm.log"
    wc -c "$out/$arm.bin"
    sha256sum "$out/$arm.bin"
done
# A correct readback and a process failure are separate results.
app_exit=$(cat "$out/app.exit")
sdk_exit=$(cat "$out/sdk.exit")
echo "app exit=$app_exit sdk exit=$sdk_exit"
(( app_exit == 0 && sdk_exit == 0 ))
