#!/usr/bin/env bash
# Use the stock installed WebGPU guest and change only the native caller's extent.
set -euo pipefail
out=$(realpath -m "${1:?usage: check_extent.sh NEW_DIR WEB_CHECK VULKAN_CHECK}")
web=$(realpath -e "${2:?check.sh result}")
vk=$(realpath -e "${3:?check_vulkan.sh result}")
here=$(cd "$(dirname "$0")" && pwd)
examples=$(dirname "$here")
sources=$(realpath "$here/../../..")
mkdir "$out"
mkdir -p "$out"/{extent,build}
ln -s "$web/reference" "$out/reference"
ln -s "$web/install" "$out/install"

# The closed-form CPU scene and scalar CPU mip each use their own fixture
# copy. Keep the application fixture (and both shaders) at stock values.
cp -R "$vk/source" "$out/cpu"
cp "$examples/temporal_halo/scene_planes/"{packet,widths}.tower "$out/cpu/temporal_halo/scene_planes/"
cp "$here/oracle.tower" "$out/cpu/scene_mip/"
sed -i 's/Width: u32 = 13/Width: u32 = 8/;s/Height: u32 = 11/Height: u32 = 19/' "$out/cpu/temporal_halo/fixture.tower"
native=(--jobs 1 --target x86_64-pc-linux-gnu --foundation "$sources/foundation.tower")
for path in temporal_halo/scene_planes/packet scene_mip/oracle; do
    name=${path##*/}
    "$TOWERC" "$out/cpu/$path.tower" --library "${native[@]}" -o "$out/$name.o"
    "$TOWERC" --link-executable "$out/$name.o" "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/$name"
done
for phase in initial expected; do "$out/packet" "$phase" ordinary > "$out/extent/$phase.bin"; done
"$out/oracle" quarter < "$out/extent/expected.bin" > "$out/extent/quarter.bin"
"$out/oracle" upload < "$out/extent/initial.bin" > "$out/extent/upload.bin"
node "$here/check_browser.mjs" "$out" --extent

cp -R "$vk/source" "$out/app"
sed -i 's/maxBoundDescriptorSets, scene.Width, scene.Height/maxBoundDescriptorSets, 8, 19/' "$out/app/scene_mip/vulkan.tower"
make -C "$out/build" -f "$here/Makefile" example="$out/app/scene_mip/" sources="$sources" \
    install-vulkan DESTDIR="$out/native"
cd "$out/native"
cat ../extent/{initial,upload}.bin > initial.bin
bash "$here/check_submission.sh" "$out/native/bin/scene_mip"
cat ../physical/extent-tower-composed-{0,1}.mapped | cmp - vulkan.bin
