#!/usr/bin/env bash
# Build the shader package on the SDK host, after the Linux object handoff.
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo 'Metal library packaging requires arm64 macOS and the Xcode macosx Metal toolchain' >&2; exit 2; }
xcrun --sdk macosx --find metal
xcrun --sdk macosx --find metallib
xcrun --sdk macosx metal --version
out=$(cd "${1:?usage: package_libraries.sh metal-package-directory}" && pwd)
revision=$(git rev-parse HEAD)
for dir in "$out" "$out/window"; do
    [[ $(cat "$dir/revision") == "$revision" ]] || { echo "Metal input revision mismatch in $dir" >&2; exit 1; }
    (cd "$dir" && shasum -a 256 -c SHA256SUMS)
done
shasum -a 256 -c "$out/inputs.sha256"
(cd "$out/words" && shasum -a 256 -c SHA256SUMS)
cmp "$out/draw.metal" "$out/window/draw.metal"
cmp "$out/window/vertex.metal" "$out/window/three_quarter/vertex.metal"
stage=$(mktemp -d "$out/metal-build.XXXXXX")
trap 'rm -rf "$stage"' EXIT
pkg="$stage/libraries"
mkdir -p "$pkg/fixture" "$pkg/window/three_quarter"
minimum=11.0
{
    echo "Application target arm64-apple-macos11, Metal, minimum macOS $minimum"
    echo "GPU requires MSL 2.1 compute, indirect draws, shared buffers and UNORM render targets. Perspective requires MSL 2.2."
    xcodebuild -version
    xcrun --sdk macosx --show-sdk-version
    xcrun --sdk macosx --show-sdk-path
    xcrun --sdk macosx --find metal
    xcrun --sdk macosx metal --version
    xcrun --sdk macosx --find metallib
} > "$pkg/target.txt"
cp "$out/revision" "$pkg/"
compile() {
    local source=$1 module=$2 version=$3
    {
        echo "$module.metallib from $(basename "$source") with -mmacosx-version-min=$minimum -std=macos-metal$version"
        shasum -a 256 "$source"
    } >> "$pkg/target.txt"
    xcrun --sdk macosx metal "-mmacosx-version-min=$minimum" "-std=macos-metal$version" -c "$source" -o "$stage/library.air"
    xcrun --sdk macosx metallib "$stage/library.air" -o "$pkg/$module.metallib"
    test -s "$pkg/$module.metallib"
}
compile scaffolding/tests/metal_frame/draw.metal fixture/draw 2.1
compile "$out/window/draw.metal" window/draw 2.1
compile "$out/window/vertex.metal" window/vertex 2.2
compile "$out/window/fragment.metal" window/fragment 2.2
compile "$out/window/three_quarter/fragment.metal" window/three_quarter/fragment 2.2
cp "$pkg/window/vertex.metallib" "$pkg/window/three_quarter/"
for dir in fixture window window/three_quarter; do
    (cd "$pkg/$dir" && shasum -a 256 *.metallib > SHA256SUMS && shasum -a 256 -c SHA256SUMS)
done
for variant in stock edited restored; do
    dir="words/$variant"
    mkdir -p "$pkg/$dir/webgpu"
    compile "$out/$dir/mix_word.metal" "$dir/webgpu/mix_word" 2.2
    (cd "$pkg/$dir" && shasum -a 256 webgpu/mix_word.metallib > SHA256SUMS)
    cp -R "$out/$dir/src" "$pkg/$dir/"
done
# Keep the existing editable applications and their exact stage inputs together.
git archive "$revision" scaffolding/examples/{playground_indirect,playground_vertex_color}/main.tower \
    scaffolding/examples/shader_compute/webgpu/word_batch.tower \
    scaffolding/examples/shader_vertex_color/webgpu/perspective/main.tower \
    scaffolding/examples/shader_indirect/shaders/{count,flat_vertex,flat_fragment,triangle,draw_color}.tower \
    scaffolding/examples/shader_vertex_color/{vertex,smooth_vertex,smooth_fragment,literal_factors}.tower | tar -xf - -C "$pkg"
(cd "$pkg" && find . -type f | LC_ALL=C sort | while IFS= read -r path; do shasum -a 256 "$path"; done) > "$stage/SHA256SUMS"
mv "$stage/SHA256SUMS" "$pkg/"
(cd "$pkg" && shasum -a 256 -c SHA256SUMS && tar -czf "$stage/macos-arm64-metal.tar.gz" .)
mv "$stage/macos-arm64-metal.tar.gz" "$out/"
shasum -a 256 "$out/macos-arm64-metal.tar.gz"
