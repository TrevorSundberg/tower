#!/usr/bin/env bash
# Exercise Make's normal native entry with a private copy of the two editable files.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$here/../../.." && pwd)
packet=$(realpath "${1:?supply the extracted PR 96 evidence directory}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/source" "$work/build"
cp "$here"/{native,columns}.tower "$work/source/"
build() {
    make -j1 -C "$work/build" -f "$here/Makefile" src="$src" here="$work/source/" "$@"
}

for variant in original edited; do
    reference=$packet/references/pr21-reference.wasm
    if [[ $variant == edited ]]; then
        cp "$packet/fixtures/columns.tower" "$work/source/"
        reference=$packet/references/edited-reference.wasm
    fi
    build native_color
    build -q native_color
    mkdir "$work/$variant"
    (cd "$work/$variant" && "$work/build/native_color")
    node "$here/check_native.mjs" "$reference" "$work/$variant"
    for capture in rgba8unorm rgba8unorm-srgb bgra8unorm-srgb; do
        cmp "$work/$variant/$capture.bin" "$packet/$variant/hardware/$capture.bin"
    done
    # This fixture declares the vertex request first. Both complete SPIR-V
    # modules occupy contiguous, four-byte-aligned ranges in its ELF image.
    cat "$packet/products/$variant/"{vertex,fragment}.spv >"$work/expected"
    objcopy --dump-section ".tower.spirv=$work/actual" "$work/build/native_color" /dev/null
    cmp "$work/expected" "$work/actual"
done

cp "$work/build/native_color" "$work/good"
cp "$work/build/native_color.d" "$work/good.d"
sed -i 's/RgbaFragmentShader, fragment_bytes/PositionVertexShader, fragment_bytes/' "$work/source/native.tower"
if build native_color >"$work/refused" 2>&1; then
    echo 'vertex request unexpectedly accepted the fragment declaration' >&2
    exit 1
fi
cat "$work/refused"
grep -Fq 'Vulkan vertex shader entry columns:' "$work/refused"
cmp "$work/build/native_color" "$work/good"
cmp "$work/build/native_color.d" "$work/good.d"
