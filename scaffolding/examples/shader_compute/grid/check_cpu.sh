#!/usr/bin/env bash
# Build the host example and independent oracle with the checked-in Linux pin.
set -euo pipefail
grid=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$grid/../../.." && pwd)
tc=$src/../bootstrap/linux-x64/towerc
out=$(mktemp -d "${1:-${TMPDIR:-/tmp}}/cpu-word-grid.XXXXXXXX")
echo "CPU word-grid evidence in $out"
(cd "$src/../bootstrap/linux-x64" && sha256sum --strict -c --quiet SHA256SUMS)
target=(--jobs 1 --target x86_64-pc-linux-gnu)
source_args=(--foundation "$src/foundation.tower" "${target[@]}")
link_args=(--sysroot "${TOWER_SYSROOT:-/}" "${target[@]}")
build() {
    "$tc" "$1" --library "${source_args[@]}" -o "$2.o"
    "$tc" --link-executable "$2.o" "${link_args[@]}" -o "$2"
}

cd "$out"
mkdir -p edited/grid
cp "$grid"/{packet,cpu,cpu_dispatch}.tower edited/grid/
sed 's/x \* 17/x * 19/' "$grid/../transforms.tower" > edited/transforms.tower
for variant in stock edited; do
    source_dir=$grid
    if [[ $variant == edited ]]; then source_dir=$out/edited/grid; fi
    build "$source_dir/cpu.tower" "$variant-oracle"
    build "$source_dir/cpu_dispatch.tower" "$variant-cpu"
    "./$variant-oracle" input > "$variant-input.bin"
    "./$variant-oracle" expected > "$variant-expected.bin"
    for shape in scalar tiled; do
        "./$variant-cpu" "$shape" > "$variant-$shape.bin"
        cmp "$variant-expected.bin" "$variant-$shape.bin"
    done
done
cmp stock-input.bin edited-input.bin
sha256sum --strict -c <<'SUMS'
a689f37a31cc0ff3b846b14f16a5823df402821c20ec947ce48063d8d93d6578  stock-input.bin
9a044b55e8aa19e2d2f3eabc1100dcbff61734f00f12696b9636084bc9e9d9d5  stock-expected.bin
4b38cfca3c7dd2f4950547e1fe296fbdabe84853b155a55fb8f91b92849b1649  edited-expected.bin
SUMS
"$tc" --test "$src/library/graphics/word_grid.tower" "${source_args[@]}" --test-details
"$tc" --test "$grid/cpu_dispatch_test.tower" "${source_args[@]}" --test-details
"$tc" "$grid/cpu_dispatch_test.tower" --emit exe "${source_args[@]}" --sysroot "${TOWER_SYSROOT:-/}" --cc "${CC:-clang-19}" -o checks
./checks
