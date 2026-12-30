#!/usr/bin/env bash
set -euo pipefail
root=$(git rev-parse --show-toplevel)
kit=$(cd "$(dirname "$0")" && pwd)
out=${1:?Pass a new output directory}
mkdir "$out"
out=$(cd "$out" && pwd)
base=74f4ad57b6a61a3f90db5d6cdce71d7d7bf5b215
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
git -C "$root" archive "$base" scaffolding bootstrap/linux-x64 | tar -x -C "$scratch"
export TOWER_ROOT="$scratch" SPRING_SOURCES="$scratch/scaffolding"
p="$SPRING_SOURCES/benchmarks/intgine/physics"
mkdir -p "$p"
cp "$kit"/*.tower "$p/"
for mode in baseline fixed static; do
    case "$mode" in
        fixed) (cd "$scratch" && git apply "$kit/typed.patch") ;;
        static) (cd "$p" && git apply "$kit/static.patch") ;;
    esac
    TOWERC="$scratch/bootstrap/linux-x64/towerc" bash "$kit/build-library.sh" "$out/$mode"
done
for entry in generate oracle; do
    "$scratch/bootstrap/linux-x64/towerc" "$p/$entry.tower" --jobs 1 --target x86_64-pc-linux-gnu --cc clang-19 \
        --bedrock "$SPRING_SOURCES/bedrock.tower" --foundation "$SPRING_SOURCES/foundation.tower" \
        --emit exe -o "$out/$entry"
done
"$out/generate" > "$out/input.bin"
"$out/oracle" < "$out/input.bin" > "$out/oracle.bin"
(cd "$out" && sed 's/tower.bin$/oracle.bin/' "$kit/expected.sha256" | sha256sum -c -)
