#!/usr/bin/env bash
set -euo pipefail
# Usage: check-linux.sh CHECKOUT UNPACKED_SOURCE_KIT NEW_OUTPUT_DIRECTORY
checkout=$(cd "${1:?Tower checkout}" && pwd)
kit=$(cd "${2:?Unpacked source kit}" && pwd)
out=${3:?New evidence directory}
mkdir "$out"
out=$(cd "$out" && pwd)
controls=$(cd "$(dirname "$0")" && pwd)
base=74f4ad57b6a61a3f90db5d6cdce71d7d7bf5b215
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
git -C "$checkout" archive "$base" scaffolding bootstrap/linux-x64 | tar -x -C "$scratch"
s="$scratch/scaffolding"
p="$s/benchmarks/intgine/physics"
mkdir -p "$p"
cp "$kit"/*.tower "$controls/linux_springs.tower" "$p/"
compile() {
    "$scratch/bootstrap/linux-x64/towerc" "$p/$1.tower" --jobs 1 --target x86_64-pc-linux-gnu --cc clang-19 \
        --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit exe -o "$out/$2"
}
compile generate generate
compile oracle oracle
"$out/generate" > "$out/input.bin"
"$out/oracle" < "$out/input.bin" > "$out/tower.bin"
(cd "$out" && sha256sum -c "$kit/expected.sha256")
unset INTGINE_SPRING_SERIAL INTGINE_SPRING_OBSERVE INTGINE_SPRING_SAMPLES
for mode in dynamic static; do
    if [[ "$mode" == static ]]; then (cd "$p" && git apply "$kit/static.patch"); fi
    compile linux_springs "$mode"
    INTGINE_SPRING_SERIAL=1 "$out/$mode" < "$out/input.bin" > "$out/$mode-1.bin"
    "$out/$mode" < "$out/input.bin" > "$out/$mode-4.bin"
    for width in 1 4; do cmp "$out/tower.bin" "$out/$mode-$width.bin"; done
done
(cd "$p" && git apply "$controls/stale_tail.patch")
compile linux_springs stale
INTGINE_SPRING_SERIAL=1 "$out/stale" < "$out/input.bin" > "$out/stale-1.bin"
cmp "$out/tower.bin" "$out/stale-1.bin"
"$out/stale" < "$out/input.bin" > "$out/stale-4.bin"
status=0
(cd "$out" && cmp tower.bin stale-4.bin) > "$out/first-difference.txt" || status=$?
if [[ "$status" != 1 ]]; then
    echo "Expected four-lane stale-tail mismatch, cmp exit $status" >&2
    exit 1
fi
cat "$out/first-difference.txt"
(cd "$p" && git apply -R "$controls/stale_tail.patch")
compile linux_springs restored
"$out/restored" < "$out/input.bin" > "$out/restored-4.bin"
cmp "$out/tower.bin" "$out/restored-4.bin"
(cd "$out" && sha256sum *.bin)
