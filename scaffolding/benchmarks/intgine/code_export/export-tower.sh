#!/usr/bin/env bash
# Run from the pinned Tower source checkout with a new absolute output directory.
set -euo pipefail
fixture=$1
target=$2
out=$3
base=scaffolding/benchmarks/intgine
mkdir -- "$out"
args=()
case "$fixture" in
    ecs)
        source=$base/entity_iteration/entity_iteration.tower
        args=(--jobs 4 --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower)
        ;;
    codec)
        python3 "$base/packet_codec/make-timing.py" "$base/packet_codec" "$out"
        source=$out/check.tower
        ;;
    spring)
        source=$base/standalone/scene_abi.tower
        args=(--library)
        ;;
    *) exit 2 ;;
esac
compiler=bootstrap/linux-x64/towerc
{
    git rev-parse HEAD
    "$compiler" --version
    sha256sum "$compiler" "$source"
    clang-19 --version
    opt-19 --version
    printf '%s\n' "fixture=$fixture" "target=$target" "emit=object (ordinary optimization)"
} > "$out/toolchain.txt"
"$compiler" "$source" "${args[@]}" --target "$target" --cc clang-19 --emit object \
    --raw-ir "$out/raw.ll" --optimized-ir "$out/opt.ll" -o "$out/kernel.o" 2>"$out/compiler.stderr"
llvm-readobj-19 --file-headers "$out/kernel.o" > "$out/header.txt"
llvm-objdump-19 -dr "$out/kernel.o" > "$out/asm.txt"
opt-19 '-passes=default<O2>' '-pass-remarks=(loop-vectorize|slp-vectorizer)' \
    '-pass-remarks-analysis=(loop-vectorize|slp-vectorizer)' \
    '-pass-remarks-missed=(loop-vectorize|slp-vectorizer)' \
    -disable-output "$out/raw.ll" 2>"$out/passes.txt"
grep -Fx "target triple = \"$target\"" "$out/raw.ll" "$out/opt.ll"
