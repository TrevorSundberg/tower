#!/usr/bin/env bash
set -euo pipefail
checkout=$(cd "${1:?Tower checkout}" && pwd)
kit=$(cd "${2:?Unpacked source kit}" && pwd)
out=${3:?New evidence directory}
mkdir "$out"
out=$(cd "$out" && pwd)
base=74f4ad57b6a61a3f90db5d6cdce71d7d7bf5b215
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
git -C "$checkout" archive "$base" scaffolding bootstrap/linux-x64 | tar -x -C "$scratch"
s="$scratch/scaffolding"
p="$s/benchmarks/intgine/physics"
mkdir -p "$p"
cp "$kit"/*.tower "$p/"
(cd "$scratch" && git apply "$kit/typed.patch")
status=0
for mode in dynamic static; do
    if [[ "$mode" == static ]]; then (cd "$p" && git apply "$kit/static.patch"); fi
    for triple in x86_64-pc-windows-msvc aarch64-pc-windows-msvc i686-pc-windows-msvc thumbv7-pc-windows-msvc; do
        dir="$out/$mode/$triple"
        mkdir -p "$dir"
        cd "$dir"
        if "$scratch/bootstrap/linux-x64/towerc" "$p/spring_library.tower" --library --jobs 1 --target "$triple" --cc clang-19 \
            --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit object \
            --raw-ir raw.ll --optimized-ir opt.ll -o library.obj > compiler.log 2>&1; then
            llvm-readobj-19 --file-headers library.obj > headers.txt
            llvm-objdump-19 -dr library.obj > library.asm
            opt-19 '-passes=default<O2>' '-pass-remarks=(loop-vectorize|slp-vectorizer)' \
                '-pass-remarks-analysis=(loop-vectorize|slp-vectorizer)' '-pass-remarks-missed=(loop-vectorize|slp-vectorizer)' \
                -disable-output raw.ll 2> vectorization.txt
            sha256sum raw.ll opt.ll library.obj library.asm headers.txt vectorization.txt > SHA256SUMS
            printf '%s %s object-generated\n' "$mode" "$triple"
        else
            rc=$?
            printf '%s %s compile-exit=%s\n' "$mode" "$triple" "$rc"
            cat compiler.log
            status=1
        fi
    done
done
exit "$status"
