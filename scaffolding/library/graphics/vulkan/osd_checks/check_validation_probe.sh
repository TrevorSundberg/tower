#!/usr/bin/env bash
# Native Linux x86-64. Set TOWER_SDK_ROOT, VK_ICD_FILENAMES and VK_LAYER_PATH.
# Pass a new output directory. stdout, loader stderr and process status stay there.
set -Eeuo pipefail
trap 'echo "Validation probe check failed at line $LINENO in $PWD" >&2' ERR
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../../.." && pwd)
sdk=${TOWER_SDK_ROOT:?path to the Linux x86-64 SDK sysroot}
: "${VK_ICD_FILENAMES:?select the device ICD manifest}" "${VK_LAYER_PATH:?directory containing the Khronos layer manifest}"
out=${1:?pass an unused output directory}
mkdir "$out"
cd "$out"
out=$PWD
mkdir empty implicit runtime
chmod 700 runtime
export XDG_RUNTIME_DIR=$out/runtime XDG_CONFIG_HOME=$out/empty XDG_DATA_HOME=$out/empty
lib=$sdk/usr/lib/x86_64-linux-gnu
export PATH="$sdk/usr/lib/llvm-19/bin:$sdk/usr/bin:$PATH" LD_LIBRARY_PATH="$lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
unset VK_DRIVER_FILES VK_ADD_DRIVER_FILES VK_INSTANCE_LAYERS VK_LOADER_LAYERS_ENABLE VK_LOADER_LAYERS_DISABLE
unset VK_LAYER_ENABLES VK_LAYER_DISABLES VK_LAYER_SETTINGS_PATH TOWER_PROBE_EXTERNAL TOWER_DISABLE_VALIDATION_FIXTURE
"$root/bootstrap/linux-x64/towerc" "$here/validation_probe.tower" --jobs 1 \
    --foundation "$root/scaffolding/foundation.tower" --target x86_64-unknown-linux-gnu \
    --emit exe --sysroot "$sdk" --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" \
    --depfile "$out/probe.d" -o "$out/probe"
export VK_LOADER_DEBUG=layer
run() {
    local name=$1 mode=$2 count=$3 status=$4 rc=0
    TOWER_DEBUG_SUBMIT=$mode ./probe > "$name.stdout" 2> "$name.loader" || rc=$?
    echo "$rc" > "$name.exit"
    if [[ $rc != "$status" ]]; then
        echo "$name exited $rc, expected $status. See $out/$name.stdout and $out/$name.loader" >&2
        return 1
    fi
    grep -Fx "validation_warnings_errors=$count" "$name.stdout"
    grep -Fq 'Insert instance layer "VK_LAYER_KHRONOS_validation"' "$name.loader"
}
run warning warning 1 1
grep -Fx 'Tower 4aa5f564 application warning' warning.stdout
run info info 0 0
grep -Fx 'guest debug submit returned' info.stdout
run control control 0 0

# Load the same installed SO in both processes without force-enable warnings.
# The external owner requests debug utils only. Sync validation defaults off on 1.3.239.
manifest=implicit/vulkan/implicit_layer.d
mkdir -p "$manifest"
sed '/"type": "GLOBAL",/a\        "disable_environment": { "TOWER_DISABLE_VALIDATION_FIXTURE": "1" },' \
    "$VK_LAYER_PATH/VkLayer_khronos_validation.json" > "$manifest/VkLayer_khronos_validation.json"
export XDG_DATA_HOME=$out/implicit VK_LAYER_PATH=$out/empty TOWER_PROBE_EXTERNAL=1
run sync_off overlap 0 0
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
run sync_on overlap 1 1
grep -F 'SYNC-HAZARD-WRITE-AFTER-WRITE' sync_on.stdout
run synchronized barrier 0 0
for name in sync_off sync_on synchronized; do
    grep -Fq 'Inserted device layer "VK_LAYER_KHRONOS_validation"' "$name.loader"
    grep -Fx 'second vkCmdFillBuffer returned' "$name.stdout"
done
