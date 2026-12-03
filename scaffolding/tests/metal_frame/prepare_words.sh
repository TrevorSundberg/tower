#!/usr/bin/env bash
# Called by package.sh after building the pinned SPIRV-Cross translator.
set -euo pipefail
out=$(cd "${1:?word object directory}" && pwd)
translate=$(realpath "${2:?compiled SPIRV-Cross translator}")
site=scaffolding/examples/shader_compute
testdir=scaffolding/tests/metal_frame
tc=bootstrap/linux-x64/towerc
triple=arm64-apple-macos11
flags=(--target "$triple" --foundation scaffolding/foundation.tower --jobs 1)
(
    cd "$site/webgpu"
    for input in main.tower word_batch.tower mix_word.shader.json ../transforms.tower ../guarded_words.tower input.bin expected.bin; do
        record=$(sha256sum "$input")
        grep -Fxq -- "$record" SHA256SUMS || { echo "Word fixture checksum mismatch for $input" >&2; exit 1; }
    done
)
sidecar=$site/webgpu/mix_word.shader.json
source_file=$(jq -er 'select(length == 1) | .[0] | select(.stage == "compute") | .source' "$sidecar")
entry=$(jq -er '.[0].entry' "$sidecar")
"$tc" "$testdir/word_capture.tower" "${flags[@]}" --providers scaffolding/library/graphics/providers/catalog.tower --api metal \
    --library --emit llvm-optimized --depfile "$out/provider.d" -o "$out/provider.ll"
"$tc" "$site/guarded_words.tower" --library --jobs 1 -o "$out/oracle.o"
# Bind only the guest import to the fixture's measured named/memory selector.
echo 'function: { source: gpu_shader, target: word_load_shader }' > "$out/word_binding.yaml"
for variant in stock edited restored; do
    dir=$out/$variant
    mkdir -p "$dir/src/webgpu"
    cp "$site/webgpu/main.tower" "$dir/src/webgpu/"
    cp "$sidecar" "$dir/src/webgpu/"
    cp "$site/$source_file" "$dir/src/"
    source=$dir/src/$source_file
    if [[ $variant == edited ]]; then sed 's/x \* 17/x * 19/' "$site/$source_file" > "$source"; fi

    "$tc" "$dir/src/webgpu/main.tower" "${flags[@]}" --emit llvm-optimized --depfile "$dir/guest.d" -o "$dir/guest.ll"
    opt -passes=rewrite-symbols -rewrite-map-file="$out/word_binding.yaml" "$dir/guest.ll" -o "$dir/bound_guest.bc"
    llvm-link "$dir/bound_guest.bc" "$out/provider.ll" -o "$dir/linked.bc"
    opt -verify-each -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=tower_main,tower_metal_fixture \
        "$dir/linked.bc" -o "$dir/words.bc"
    llc -mtriple="$triple" -relocation-model=pic -filetype=obj "$dir/words.bc" -o "$dir/words.o"
    (cd "$out" && opt -S -verify-each -passes=forceattrs -force-attribute=sanitize_address "$variant/words.bc" -o "$variant/words.asan.ll")

    "$tc" "$source" --jobs 1 --target vulkan1.1 --shader-stage compute --entry "$entry" --depfile "$dir/shader.d" -o "$dir/mix_word.spv"
    spirv-val --target-env vulkan1.1 "$dir/mix_word.spv"
    LD_LIBRARY_PATH="${CROSS_LIBDIR:-/usr/lib/x86_64-linux-gnu}:${LD_LIBRARY_PATH:-}" \
        "$translate" "$dir/mix_word.spv" compute main "$dir/mix_word.metal"

    "$tc" "$source" --jobs 1 --library -o "$dir/transform.o"
    "$tc" --jobs 1 --link-executable "$out/oracle.o" "$dir/transform.o" --sysroot "${SYSROOT:-/}" -o "$dir/oracle"
    "$dir/oracle" expected > "$dir/expected.bin"
    "$dir/oracle" input > "$dir/input.bin"
    cmp "$dir/input.bin" "$site/webgpu/input.bin"
    if [[ $variant == edited ]]; then
        # Full packet from native Windows D3D12 run 46716790667.
        (cd "$dir" && echo '000ce322b2ba7f428bf261af3fa0bbedd84c5b636d70e579912f2dc9f69099de  expected.bin' | sha256sum -c -)
    else
        cmp "$dir/expected.bin" "$site/webgpu/expected.bin"
    fi
done
for file in words.o mix_word.spv mix_word.metal expected.bin; do
    cmp "$out/stock/$file" "$out/restored/$file"
    if cmp -s "$out/stock/$file" "$out/edited/$file"; then echo "Word edit did not change $file" >&2; exit 1; fi
done
(cd "$out" && sha256sum {stock,edited,restored}/{words.o,words.asan.ll,mix_word.spv,mix_word.metal,input.bin,expected.bin,src/webgpu/main.tower,src/webgpu/mix_word.shader.json,src/transforms.tower} > SHA256SUMS)
