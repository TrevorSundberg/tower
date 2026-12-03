#!/usr/bin/env bash
set -euo pipefail
tile=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$tile/../../.." && pwd)
tc=$src/../bootstrap/linux-x64/towerc
out=$(mktemp -d "${1:-${TMPDIR:-/tmp}}/cpu-tile.XXXXXXXX")
echo "CPU tile evidence in $out"
(cd "$(dirname "$tc")" && sha256sum --strict --quiet -c SHA256SUMS)
cd "$out"
mkdir -p replay project/{tile,grid} checks
cp "$tile"/{cpu_dispatch,exchange}.tower project/tile/
cp "$tile/../grid/packet.tower" project/grid/
cp "$tile/../transforms.tower" project/

native=(--target x86_64-pc-linux-gnu --jobs 1)
"$tc" "$tile/cpu.tower" --library --foundation "$src/foundation.tower" "${native[@]}" -o oracle.o
"$tc" --link-executable oracle.o "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o oracle
./oracle > expected.bin
./oracle adjacent > adjacent.bin
make -C checks -f "$tile/cpu.mk" caller="$tile/cpu_checks.tower"
checks/tile_cpu
build=(make -C replay -f "$tile/cpu.mk" caller="$out/project/tile/cpu_dispatch.tower")
shader=project/tile/exchange.tower
for variant in stock edited restored; do
    reference=expected.bin
    if [[ $variant == edited ]]; then
        sed 's/lane \^ 32/lane ^ 1/' "$tile/exchange.tower" > "$shader"
        reference=adjacent.bin
    elif [[ $variant == restored ]]; then
        cp "$tile/exchange.tower" "$shader"
    fi
    "${build[@]}"
    replay/tile_cpu > "$variant.bin"
    cmp "$reference" "$variant.bin"
done
cmp "$shader" "$tile/exchange.tower"
sha256sum --strict -c <<'SUMS'
e071a58043997d6d6eb295cd11e0fe243f7b0bfdea50245d07a6841f274f1b17  stock.bin
f201f07d900ba7f1edbe77987e323befa8c846df1289139723b9888ccf39f3d3  edited.bin
e071a58043997d6d6eb295cd11e0fe243f7b0bfdea50245d07a6841f274f1b17  restored.bin
SUMS

# All lanes reach the barrier but the store is now too late. Compare the
# payload and each guard separately so the control needs an actual word error.
sed '/tile.words\[lane\] = word;/{h;d;};/tower_workgroup_barrier_v1(tile);/G' "$tile/exchange.tower" > "$shader"
"${build[@]}"
replay/tile_cpu > premature.bin
test "$(wc -c < premature.bin)" -eq "$(wc -c < expected.bin)"
cmp -n 256 expected.bin premature.bin
cmp -i 1792 expected.bin premature.bin
if cmp -n 1536 -i 256 expected.bin premature.bin; then
    echo 'premature barrier unexpectedly matched the oracle' >&2; exit 1
else
    test "$?" -eq 1
fi
sha256sum replay/tile_cpu > previous-program.sha256
for fixture in divergent twice missing; do
    error='exactly one workgroup barrier'
    case $fixture in
        divergent) sed 's/fn divergent(/fn exchange(/' "$tile/divergent.tower" > "$shader"
                   error='straight-line control flow' ;;
        twice) sed 's/fn twice(/fn exchange(/' "$tile/twice.tower" > "$shader" ;;
        missing) sed '/tower_workgroup_barrier_v1(tile);/d' "$tile/exchange.tower" > "$shader" ;;
    esac
    if "${build[@]}" > "$fixture.log" 2>&1; then echo "$fixture unexpectedly linked" >&2; exit 1; fi
    grep -F "$error" "$fixture.log"
    sha256sum --strict -c previous-program.sha256
done
cp "$tile/exchange.tower" "$shader"
"${build[@]}"
replay/tile_cpu > recovered.bin
cmp expected.bin recovered.bin
