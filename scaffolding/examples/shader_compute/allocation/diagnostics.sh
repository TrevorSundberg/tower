#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
: "${TC:?set TC to the qualified towerc}" "${SDK:?set SDK to the Vulkan SDK}"
mkdir "${1:?usage: diagnostics.sh NEW_OUTPUT_DIR}"
cd "$1"
src="$d/allocate.tower"
sed 's/push_bytes: 128/push_bytes: 124/' "$src" >range.tower
sed 's/uniform_binding: 30/uniform_binding: 1/' "$src" >collision.tower
sed 's/storage_offset: 0/storage_offset: 2/' "$src" >unaligned.tower
sed 's/var generation = frame.generation;/frame.generation = 0; var generation = frame.generation;/' "$src" >write.tower
sed 's/reserved: u32\[28\]/reserved: i32[28]/' "$src" >type.tower
sed '/var generation = frame.generation;/a\    if generation == words[GenerationWord] { words[GenerationWord] = generation; }' "$src" >extra.tower
sed 's/if generation != words/if generation == words/' "$src" >inverted.tower
cat >pointers.tower <<'TOWER'
import tower;
export fn allocate_effect_slot(a: u32*, b: u32*): void { b[1] = a[0]; }
TOWER
reject() {
    local source=$1 diagnostic=$2 coord=${3:-0:1} group=${4:-1x1x1}
    if "$TC" "$source" "${opts[@]}" --indexed-storage "$coord" --workgroup-size "$group" -o "output.$profile" >"${source##*/}.$profile.log" 2>&1; then
        echo "unexpected acceptance of $source $coord $group" >&2; exit 1
    fi
    grep -F "$diagnostic" "${source##*/}.$profile.log"
    cmp "good.$profile" "output.$profile"
    cmp "good.$profile.manifest" "output.$profile.manifest"
}
for profile in spv wgsl; do
    opts=(--emit shader --entry allocate_effect_slot --shader-stage compute --shader-asset words --jobs 1
          --providers "$(dirname "$TC")/share/tower/library/graphics/providers/catalog.tower")
    if [[ $profile == spv ]]; then opts+=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK")
    else opts+=(--target wasm32-unknown-unknown --webidl); fi
    "$TC" "$src" "${opts[@]}" --indexed-storage 0:1 -o "output.$profile"
    cp "output.$profile" "good.$profile"; cp "output.$profile.manifest" "good.$profile.manifest"
    reject range.tower 'block size must match'
    reject unaligned.tower 'offset must be word-aligned'
    reject type.tower 'parameter arrays require u32 elements'
    reject write.tower 'read-only parameter block'
    reject pointers.tower 'indexed storage requires exported fn(u32*): void'
    reject "$src" 'coordinates differ' 0:2
    reject "$src" 'single-invocation compute profile' 0:1 8x8x1
    if [[ $profile == wgsl ]]; then reject collision.tower 'uniform and storage bindings overlap'; fi
    for bad in inverted extra; do
        "$TC" "$bad.tower" "${opts[@]}" --indexed-storage 0:1 -o "$bad.$profile"
        if [[ $profile == spv ]]; then
            "$SDK/bin/spirv-val" --target-env vulkan1.1 "$bad.spv"
            "$SDK/bin/spirv-dis" "$bad.spv" -o "$bad.text"
            checks=(--check-prefix=SPV --implicit-check-not=OpStore)
        else cp "$bad.wgsl" "$bad.text"; checks=(--check-prefix=WGSL '--implicit-check-not={{^words_main.* = }}'); fi
        if FileCheck "$d/stores.check" "${checks[@]}" <"$bad.text" >"$bad.$profile.check" 2>&1; then
            echo "store checks missed $bad $profile" >&2; exit 1
        fi
        grep -F 'error:' "$bad.$profile.check"
    done
done
