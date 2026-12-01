#!/usr/bin/env bash
# From the repository root, on Linux x64 with LLVM 19 on PATH.
set -euo pipefail
out=${1:?usage: package.sh output-directory}
mkdir -p "$out"
kit=bootstrap/linux-x64
testdir=scaffolding/tests/metal_frame
(cd "$kit" && sha256sum -c --quiet SHA256SUMS)
git rev-parse HEAD > "$out/revision"
sha256sum "$kit/towerc" "$kit/share/tower/runtime-macos-arm64.ll" "$testdir/draw.metal" > "$out/inputs.sha256"
triple=arm64-apple-macos11
flags=(--bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower --library --target "$triple" --jobs 1)
"$kit/towerc" "$testdir/native.tower" "${flags[@]}" --emit object --optimized-ir "$out/fixture.ll" \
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
llvm-nm --undefined-only "$out/fixture.o" > "$out/undefined.txt"

# Retain the actual runtime definitions reached by this object.
exports=$(sed -n '/^_tower_metal_/d;s/^_\(tower_.*\)/\1/p' "$out/undefined.txt" | paste -sd , -)
test -n "$exports"
opt -passes=internalize,globaldce -internalize-public-api-list="$exports" \
    "$kit/share/tower/runtime-macos-arm64.ll" -o "$out/runtime.bc"
llc -mtriple="$triple" -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"

# Instrument both the emitted Tower code and the linked runtime for the
# second native run. The normal object/disassembly remains the optimized build.
for module in fixture.ll runtime.bc; do
    name=${module%.*}
    opt -verify-each -passes=forceattrs,asan -force-attribute=sanitize_address \
        "$out/$module" -o "$out/$name.asan.bc"
    llc -mtriple="$triple" -relocation-model=pic -filetype=obj "$out/$name.asan.bc" -o "$out/$name.asan.o"
    llvm-nm --undefined-only "$out/$name.asan.o" > "$out/$name.asan-imports"
    grep -q '__asan_report_' "$out/$name.asan-imports"
done
(cd "$out" && sha256sum fixture{,.asan}.o runtime{,.asan}.o fixture.d inputs.sha256 revision > SHA256SUMS)
