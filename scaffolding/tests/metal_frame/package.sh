#!/usr/bin/env bash
# From the repository root, on Linux x64 with LLVM 19 on PATH.
set -euo pipefail
out=${1:?usage: package.sh output-directory}
mkdir -p "$out"
kit=bootstrap/linux-x64
testdir=scaffolding/tests/metal_frame
guest=scaffolding/examples/playground_indirect/main.tower
(cd "$kit" && sha256sum -c --quiet SHA256SUMS)
mkdir -p "$out.shaders"
make -C "$out.shaders" -f "$PWD/scaffolding/examples/native_metal/shaders.mk" -f "$PWD/$testdir/depfile.mk" -j2 shaders package_depfile
depfile="$out.shaders/package_depfile"
cp "$out.shaders/draw.metal" "$out/draw.metal"
git rev-parse HEAD > "$out/revision"
sha256sum "$kit/towerc" "$kit/share/tower/runtime-macos-arm64.ll" "$testdir/draw.metal" \
    "$guest" scaffolding/examples/shader_indirect/shaders/*.tower scaffolding/examples/shader_vertex_color/{vertex,smooth_vertex,smooth_fragment,literal_factors}.tower \
    scaffolding/examples/native_metal/{shaders.mk,translate.mk,translate.tower} > "$out/inputs.sha256"
triple=arm64-apple-macos11
# Tower qualifies colliding private symbols with their lexical source path.
# All compiler processes here start in the application checkout.
root=/proc/self/cwd
flags=(--bedrock "$root/scaffolding/bedrock.tower" --foundation "$root/scaffolding/foundation.tower" --target "$triple" --jobs 1)
"$kit/towerc" "$root/$testdir/native.tower" "${flags[@]}" --library --emit object --optimized-ir "$out/fixture.ll" \
    --depfile "$out/fixture.d" -o "$out/fixture.o"
llvm-objdump --macho --disassemble --no-show-raw-insn "$out/fixture.o" > "$out/fixture.dis"
for call in gpu_draw gpu_draw_indirect gpu_dispatch; do
    listing="$out/$call.dis"
    llvm-objdump --macho --disassemble --no-show-raw-insn --dis-symname "_$call" "$out/fixture.o" > "$listing"
    grep -Eq '[[:space:]](b|bl)[[:space:]]+_objc_msgSend$' "$listing"
    if [[ $(grep -Ec '[[:space:]](b|bl|br|blr)[[:space:]]' "$listing") != 1 ]]; then
        echo "Unexpected recording call or branch in $call" >&2
        exit 1
    fi
done
# Compile the published flat application verbatim. Change only its documented
# flat_color switch in the uniform control, using the same provider and asset.
[[ $(grep -cFx 'var flat_color = true;' "$guest") == 1 ]] || { echo 'Expected one flat_color switch in the indirect example' >&2; exit 1; }
sed 's/^var flat_color = true;$/var flat_color = false;/' "$guest" > "$out/uniform.tower"
"$kit/towerc" "$testdir/indirect_capture.tower" "${flags[@]}" --library --emit llvm-optimized -o "$out/capture.ll"
for scene in flat uniform; do
    source_file=$guest
    if [[ $scene == uniform ]]; then source_file=$out/uniform.tower; fi
    "$kit/towerc" "$source_file" "${flags[@]}" --emit llvm-optimized -o "$out/$scene.guest.ll"
    llvm-link "$out/$scene.guest.ll" "$out/capture.ll" -o "$out/$scene.linked.bc"
    opt -verify-each -passes='default<O2>' "$out/$scene.linked.bc" -o "$out/$scene.bc"
    llc -mtriple="$triple" -relocation-model=pic -filetype=obj "$out/$scene.bc" -o "$out/$scene.o"
done
mkdir -p "$out/words"
"$testdir/prepare_words.sh" "$out/words" "$out.shaders/translate"
"$testdir/prepare_indexed.sh" "$out/indexed" "$out.shaders/translate" "$depfile"
# Distributed Make rules are read from the matching checkout root.
# Indexed shader rules also map tool dependencies while their owners are live.
path_maps=()
for tool in spirv-as spirv-val; do
    executable=$(type -P "$tool")
    path_maps+=("$executable" "\$(or \$(shell command -v $tool),/usr/bin/$tool)")
done
for rule in "$out"/{fixture.d,words/provider.d,words/*/{guest,shader}.d,indexed/*/{provider,a/words,b/words}.d}; do
    "$depfile" "$rule" "${path_maps[@]}" "$PWD/" '' "$root/" ''
done
for module in indexed/{3_23,1_7}/{provider,a/words,b/words}; do
    opt -S -verify-each -passes=forceattrs -force-attribute=sanitize_address "$out/$module.ll" -o "$out/$module.asan.ll"
done
for module in fixture flat uniform words/{stock,edited,restored}/words indexed/{3_23,1_7}/{provider,a/words,b/words}; do llvm-nm --undefined-only "$out/$module.o"; done | sort -u > "$out/undefined.txt"

# Retain the actual runtime definitions reached by this object.
exports=$(sed -n '/^_tower_metal_/d;s/^_\(tower_.*\)/\1/p' "$out/undefined.txt" | paste -sd , -)
test -n "$exports"
opt -passes=internalize,globaldce -internalize-public-api-list="$exports" \
    "$kit/share/tower/runtime-macos-arm64.ll" -o "$out/runtime.bc"
llc -mtriple="$triple" -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"

# Xcode instruments this IR with the toolchain that supplies its ASan runtime.
for module in fixture.ll flat.bc uniform.bc runtime.bc; do
    name=${module%.*}
    opt -S -verify-each -passes=forceattrs -force-attribute=sanitize_address "$out/$module" -o "$out/$name.asan.ll"
done
(cd "$out" && sha256sum {fixture,flat,uniform,runtime}.{o,asan.ll} draw.metal uniform.tower fixture.d inputs.sha256 words/SHA256SUMS indexed/SHA256SUMS indexed/{3_23,1_7}/{provider,a/words,b/words}.asan.ll revision > SHA256SUMS)

# Transfer the unchanged window entry points with their generated SDK inputs.
window="$out.window"
mkdir -p "$window"
make -C "$window" -f "$PWD/scaffolding/examples/native_metal/Makefile" -j2 objects
receipt="$out/window"
mkdir -p "$receipt/three_quarter"
cp "$window"/{indirect,vertex_color,perspective,timed,pixels,runtime}.o "$window"/{indirect,runtime}.asan.ll "$receipt/"
shaders="$out.shaders"
cp "$shaders"/{draw,vertex,fragment}.metal "$receipt/"
cp "$shaders"/three_quarter/{vertex,fragment}.metal "$receipt/three_quarter/"
git rev-parse HEAD > "$receipt/revision"
(cd "$receipt" && sha256sum *.o *.asan.ll {draw,vertex,fragment}.metal three_quarter/{vertex,fragment}.metal revision > SHA256SUMS)
(cd "$out" && sha256sum window/SHA256SUMS >> SHA256SUMS)
