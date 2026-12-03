#!/usr/bin/env bash
# Run with a clean Linux SDK, clang/LLD, SPIRV-Tools, SPIRV-Cross, jq,
# the Vulkan validation layer and Dawn's Node WebGPU transport.
set -euo pipefail
example=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$example/../../.." && pwd)
out=$(realpath -m "${1:?usage: check.sh NEW_OUTPUT_DIRECTORY}")
mkdir "$out"
mkdir "$out/installed"
cp "$example"/*.tower "$out"
tc=$(realpath -e "${TC:?set TC to the development compiler}")
res=$(dirname "$tc")/share/tower
sdk=${SDK:-/usr}
cc=( "${CC:-clang}" -fuse-ld=lld )
if [[ -n ${TOWER_SYSROOT:-} ]]; then cc+=("--sysroot=$TOWER_SYSROOT"); fi
provider=(--providers "$res/library/graphics/providers/catalog.tower")
native=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$sdk")
web=(--target wasm32-unknown-unknown --webidl)
shared=(--jobs 1 --entry write_component --emit shader --shader-stage compute --shader-asset component
        --indexed-storage 0:1 --workgroup-size 2x1x1)
stage() {
    local dest=$1 target=$2
    if [[ $target == spv ]]; then
        "$tc" "$out/words.tower" "${shared[@]}" "${provider[@]}" "${native[@]}" -o "$dest/module.spv"
    else
        "$tc" "$out/words.tower" "${shared[@]}" "${provider[@]}" "${web[@]}" -o "$dest/module.wgsl"
    fi
}
"${cc[@]}" -O2 -ffunction-sections -fdata-sections -c "$res/runtime-host-linux-x64.ll" -o "$out/runtime.o"
"${OBJCOPY:-objcopy}" --localize-symbol main "$out/runtime.o"
build=(make -C "$out" -f "$example/Makefile" example="$out/" sources="$src" TOWERC="$tc")
installed() {
    local dest=$1 result=$2
    shift 2
    (cd "$out/installed" && node "$example/webgpu.mjs" app.wasm "$dest/input.bin" "$dest/expected.bin" "$result" "$@")
}
run() {
    local variant=$1 oracle=$2 asset_binding=$3
    local dest="$out/$variant"
    mkdir "$dest"
    stage "$dest" spv
    stage "$dest" wgsl
    "$sdk/bin/spirv-val" --target-env vulkan1.1 "$dest/module.spv"
    "$sdk/bin/spirv-dis" "$dest/module.spv" -o "$dest/module.spvasm"
    "$sdk/bin/spirv-cross" "$dest/module.spv" --reflect >"$dest/reflect.json"
    jq -e --argjson asset "$asset_binding" '. as $m | .entryPoints[0].workgroup_size == [2,1,1] and
        ([.ssbos[] | [.set,.binding,(.readonly // false),$m.types[.type].members[0].type,$m.types[.type].members[0].array_stride]] | sort)
         == [[0,1,false,"uint",4],[1,2,false,"uint",4],[1,$asset,true,"vec4",16]] and
         ([.push_constants[] | $m.types[.type].members[] | [.type,.offset]] == [range(32) | ["uint", .*4]])' "$dest/reflect.json"
    for op in 'BuiltIn LocalInvocationIndex' 'BuiltIn WorkgroupId' 'OpBitcast %uint'; do grep -F "$op" "$dest/module.spvasm"; done
    for ext in wgsl spv; do
        local receipt="$dest/module.$ext.manifest"
        for line in 'layout=storage-rw-u32,group0,binding1,stride4' 'parameter2=storage-rw-u32,group1,binding2,stride4' \
            "resource=storage-read-f32x4,group1,binding${asset_binding},stride16" 'builtins=local-invocation-index,workgroup-id-z' 'workgroup=2,1,1'; do
            grep -Fx "$line" "$receipt"
        done
    done
    grep -Fx 'parameters=push-constant,offset0,bytes128' "$dest/module.spv.manifest"
    grep -Fx 'parameters=uniform,group0,binding30,bytes128' "$dest/module.wgsl.manifest"
    "$tc" "$out/cases.tower" --target x86_64-pc-linux-gnu --library --jobs 1 -o "$dest/cases.o"
    "${cc[@]}" -Wl,--gc-sections "$dest/cases.o" "$out/runtime.o" -o "$dest/cases"
    "$dest/cases" input >"$dest/input.bin"
    "$dest/cases" "$oracle" >"$dest/expected.bin"
    "$dest/cases" guest >"$dest/cpu.bin"
    cmp "$dest/cpu.bin" "$dest/expected.bin"
    "${build[@]}"
    "${build[@]}" -q
    grep -Fq "$out/words.tower" "$out/app.wasm.d"
    cp "$out/app.wasm" "$out/app.wasm.d" "$dest/"
    cp "$out/app.wasm" "$out/installed/"
    "$tc" "$out/vulkan.tower" --jobs 1 "${native[@]}" --library --foundation "$src/foundation.tower" \
        --providers "$src/library/graphics/providers/catalog.tower" -o "$dest/vulkan.o"
    "${OBJCOPY:-objcopy}" --dump-section ".tower.spirv=$dest/selected.spv" "$dest/vulkan.o" /dev/null
    cmp "$dest/selected.spv" "$dest/module.spv"
    "${cc[@]}" -Wl,--gc-sections "$dest/vulkan.o" "$out/runtime.o" \
        "${VULKAN_LOADER:-/usr/lib/x86_64-linux-gnu/libvulkan.so.1}" "${ATOMIC_LIBRARY:-/usr/lib/x86_64-linux-gnu/libatomic.so.1}" -o "$dest/vulkan"
    "$dest/vulkan" "$dest/input.bin" "$dest/vulkan.bin" | tee "$dest/vulkan.log"
    grep -F 'discrete GPU (hardware)' "$dest/vulkan.log" || grep -F 'integrated GPU (hardware)' "$dest/vulkan.log"
    cmp "$dest/expected.bin" "$dest/vulkan.bin"
    INDEXED_FRAME_EXPECT_ASSET_BINDING=$asset_binding installed "$dest" "$dest/webgpu.bin" | tee "$dest/webgpu.log"
    cmp "$dest/webgpu.bin.wgsl" "$dest/module.wgsl"
}
sed -i 's/+ lane].b/+ lane].a/' "$out/words.tower"
run edited edited 3
cp "$example/words.tower" "$out/words.tower"
run ordinary expected 3
bash "$example/check_prefix.sh" "$out/ordinary" "$out/prefix"
if cmp -s "$out/ordinary/expected.bin" "$out/edited/expected.bin"; then echo 'edit did not change expected words' >&2; exit 1; fi
INDEXED_FRAME_EXPECT_ASSET_BINDING=3 installed "$out/ordinary" "$out/ordinary/cancelled.bin" --cancel | tee "$out/ordinary/cancelled.log"
cmp "$out/ordinary/input.bin" "$out/ordinary/cancelled.bin"
sed 's/group: 1, binding: 3/group: 1, binding: 6/' "$example/words.tower" >"$out/words.tower"
run rebound expected 6
cmp "$out/ordinary/expected.bin" "$out/rebound/expected.bin"
for variant in ordinary rebound; do
    dest="$out/$variant"
    "$dest/vulkan" "$dest/input.bin" "$dest/recovered.bin" "$dest/discarded.bin" | tee "$dest/discard.log"
    cmp "$dest/input.bin" "$dest/discarded.bin"
    cmp "$dest/expected.bin" "$dest/recovered.bin"
done
sed -i 's/group: 1, binding: 6/group: 1, binding: 2/' "$out/words.tower"
if "${build[@]}" >"$out/rejected-app.log" 2>&1; then echo 'accepted overlapping application bindings' >&2; exit 1; fi
grep -F 'overlapping compute resource bindings' "$out/rejected-app.log"
for file in app.wasm app.wasm.d; do cmp "$out/$file" "$out/rebound/$file"; done
cp "$out/app.wasm" "$out/installed/"
INDEXED_FRAME_EXPECT_ASSET_BINDING=6 installed "$out/rebound" "$out/rebound/after-refusal.bin" | tee "$out/rebound/after-refusal.log"
cp "$example/words.tower" "$out/words.tower"
run restored expected 3
for file in module.wgsl module.wgsl.manifest module.spv module.spv.manifest app.wasm expected.bin vulkan.bin webgpu.bin; do
    cmp "$out/ordinary/$file" "$out/restored/$file"
done
reject() {
    local reason=$1 diagnostic=$2
    for ext in spv wgsl; do
        local log="$out/$reason-$ext.log"
        if stage "$out/restored" "$ext" >"$log" 2>&1; then echo "unexpected $reason success on $ext" >&2; exit 1; fi
        grep -F "$diagnostic" "$log"
        cmp "$out/restored/module.$ext" "$out/ordinary/module.$ext"
        cmp "$out/restored/module.$ext.manifest" "$out/ordinary/module.$ext.manifest"
    done
}
sed -i '/var sample/i\    var component = \&assets[lane].b;\n    *component = 1.0;' "$out/words.tower"
reject store 'cannot store to read-only float4 storage'
sed 's/group: 1, binding: 3/group: 1, binding: 2/' "$example/words.tower" >"$out/words.tower"
reject binding 'overlapping compute resource bindings'
cp "$example/words.tower" "$out/words.tower"
(cd "$out" && sha256sum -c "$example/receipt.sha256")
