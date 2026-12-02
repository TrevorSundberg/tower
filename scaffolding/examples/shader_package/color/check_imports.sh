#!/usr/bin/env bash
# Exercise both ordinary application builds with private, editable shader inputs.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$here/../../.." && pwd)
packet=$(realpath "${1:?supply the extracted PR 96 evidence directory}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/source" "$work/build"
cp "$here"/{app,native,stages,columns}.tower "$work/source/"
build() {
    make -j1 -C "$work/build" -f "$here/Makefile" src="$src" here="$work/source/" "$@"
}

for variant in original edited; do
    reference=$packet/references/pr21-reference.wasm
    if [[ $variant == edited ]]; then
        cp "$packet/fixtures/columns.tower" "$work/source/"
        reference=$packet/references/edited-reference.wasm
    fi
    build native_color color.wasm
    build -q native_color color.wasm
    mkdir "$work/$variant"
    cp "$work/build/"{color.wasm,native_color} "$work/$variant/"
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

cp "$work/build/"{color.d,native_color.d} "$work/edited/"
sed -i 's/RgbaFragmentShader, fragment_bytes/PositionVertexShader, fragment_bytes/' "$work/source/stages.tower"
for target in native_color color.wasm; do
    if build "$target" >"$work/refused" 2>&1; then
        echo "$target accepted a fragment declaration for a vertex request" >&2
        exit 1
    fi
    cat "$work/refused"
    if [[ $target == native_color ]]; then
        grep -Fq 'Vulkan vertex shader entry columns:' "$work/refused"
    else
        grep -Fq 'Cannot lower the requested entry under the requested WebGPU shader profile' "$work/refused"
    fi
    cmp "$work/build/$target" "$work/edited/$target"
done
for dep in native_color.d color.d; do cmp "$work/build/$dep" "$work/edited/$dep"; done

cp "$here/"{columns,stages}.tower "$work/source/"
build native_color color.wasm
build -q native_color color.wasm
for target in native_color color.wasm; do cmp "$work/build/$target" "$work/original/$target"; done
