#!/usr/bin/env bash
# Linux preparation for the independent offscreen check. Run from the repo root.
set -euo pipefail
out=$(realpath -m "${1:?usage: prepare_indexed.sh OUTPUT TRANSLATOR}")
translate=$(realpath "${2:?missing compiled Tower SPIRV-Cross translator}")
src=scaffolding/examples/shader_compute/indexed
tests=scaffolding/tests/metal_frame
tc=bootstrap/linux-x64/towerc
sdk=${SPIRV_SDK:-/usr}
mkdir -p "$out"
stage=$(mktemp -d "$out/compiler.XXXXXX")
trap 'rm -rf "$stage"' EXIT
read -r digest archive < distributions/handoffs/metal.sha256
printf '%s  %s\n' "$digest" "$archive" | sha256sum -c -
tar xzf "$archive" -C "$stage"
driver=$stage/tower-linux-x64/towerc
(cd "$(dirname "$driver")" && sha256sum --quiet -c SHA256SUMS)
# The archived shader compiler reads its own language version. Its unpacked
# inputs disappear with the stage, so track their verified supplier in Make.
language=$stage/tower-linux-x64/share/tower
supplier="distributions/handoffs/metal.sha256 $archive"
pin_maps=("$driver" "$supplier")
while IFS= read -r -d '' module; do
    pin_maps+=("$module" "$supplier")
done < <(find "$language" -type f -name '*.tower' -print0)
common=(--foundation scaffolding/foundation.tower --jobs 1)
catalog=(--providers scaffolding/library/graphics/providers/catalog.tower)
mac=("${common[@]}" --target arm64-apple-macos11 --emit object)
"$tc" "${common[@]}" --test scaffolding/library/graphics/metal/frame_encoding_test.tower
mkdir -p "$out/controls"
"$tc" "$src/cpu.tower" "${common[@]}" --library -o "$stage/cpu.o"
"$tc" --jobs 1 --link-executable "$stage/cpu.o" --sysroot "${SYSROOT:-/}" -o "$stage/cpu"
for packet in a b; do
    "$stage/cpu" "$packet" expected > "$out/controls/$packet.bin"
    cmp "$out/controls/$packet.bin" "$tests/indexed_controls/$packet.bin"
done
for p in 3_23 1_7; do
    group=${p%_*} binding=${p#*_}
    dir=$out/$p
    mkdir -p "$dir"
    "$driver" "$src/static/select.tower" --foundation "$language/foundation.tower" --jobs 1 "${catalog[@]}" --emit shader --symbol selected_words \
        --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$sdk" --shader-stage compute --shader-asset words \
        --indexed-storage "$group:$binding" --depfile "$dir/shader.d" -o "$dir/words.spv"
    if [[ -n ${3:-} ]]; then
        # Track the verified compiler's persistent supplier and the selected SDK.
        "$3" "$dir/shader.d" "${pin_maps[@]}" \
            "$sdk/bin/" '$(or $(SPIRV_SDK),/usr)/bin/' "$PWD/" ''
    fi
    "$sdk/bin/spirv-val" --target-env vulkan1.1 "$dir/words.spv"
    "$sdk/bin/spirv-dis" "$dir/words.spv" -o "$dir/words.spvasm"
    resource=$(awk '$3 == "OpVariable" && $5 == "StorageBuffer" {print $1}' "$dir/words.spvasm")
    [[ $resource =~ ^%[[:alnum:]_]+$ ]] || { echo "Expected one storage buffer for $p" >&2; exit 1; }
    for decoration in "DescriptorSet $group" "Binding $binding"; do
        grep -F "OpDecorate $resource $decoration" "$dir/words.spvasm" | grep -E " $decoration$"
    done
    for field in 'target=x86_64-pc-linux-gnu' 'api=vulkan' 'format=spirv' 'module=words' \
        'stage=compute' 'entry=scatter_words' 'deviceEntry=main' 'addressing=indexed' 'workgroup=1,1,1' \
        "layout=storage-rw-u32,group$group,binding$binding,stride4" "sha256=$(sha256sum "$dir/words.spv" | cut -d' ' -f1)"; do
        grep -Fx "$field" "$dir/words.spv.manifest"
    done
    LD_LIBRARY_PATH="${CROSS_LIBDIR:-/usr/lib/x86_64-linux-gnu}:${LD_LIBRARY_PATH:-}" \
        "$translate" "$dir/words.spv" compute main "$dir/words.metal"
    grep -Fx '[[host_name("main")]]' "$dir/words.metal"
    # Inspect the one mutable device reference emitted by the pinned translator.
    # Metal's flat index comes from the argument, independently of the logical coordinates.
    argument=$(sed -nE 's/^kernel void tower_stage\(device [[:alnum:]_]+\& [[:alnum:]_]+ \[\[buffer\(([0-9]+)\)\]\]\)$/\1/p' "$dir/words.metal")
    [[ $argument =~ ^[0-9]+$ && $argument -lt 31 ]] || { echo "Unexpected MSL buffer signature for $p" >&2; exit 1; }
    manifest=$(sha256sum "$dir/words.spv.manifest" | cut -d' ' -f1)
    cat > "$dir/indexed_package.tower" <<PACKAGE
import tower;
import library.graphics.metal.frame_objects;

fn indexed_words(): MetalIndexedPackage {
    return {
        manifest_pin: "$manifest", asset: "words", entry: "main", group: $group, binding: $binding, argument: $argument,
        minimum_bytes: convert(u64, sizeof(u32[4]))
    };
}
PACKAGE
    cp "$tests/indexed_capture.tower" "$dir/"
    "$tc" "$dir/indexed_capture.tower" "${mac[@]}" "${catalog[@]}" --api metal --library \
        --optimized-ir "$dir/provider.ll" --depfile "$dir/provider.d" -o "$dir/provider.o"
    for packet in a b; do
        guest=$dir/$packet
        mkdir -p "$guest"
        cp "$src/words.tower" "$guest/"
        sed "s/pipeline, 3, 23, storage/pipeline, $group, $binding, storage/" "$src/main.tower" > "$guest/main.tower"
        if [[ $packet == b ]]; then sed -i 's/4294967280/305419896/' "$guest/main.tower"; fi
        "$tc" "$guest/main.tower" "${mac[@]}" --optimized-ir "$guest/words.ll" --depfile "$guest/words.d" -o "$guest/words.o"
    done
done
cmp "$src/main.tower" "$out/3_23/a/main.tower"
git rev-parse HEAD > "$out/revision"
(cd "$out" && sha256sum revision controls/{a,b}.bin */{words.metal,words.spv,words.spv.manifest,words.spvasm,indexed_package.tower,provider.o,provider.ll} \
    */{a,b}/{main.tower,words.tower,words.o,words.ll} > SHA256SUMS)
