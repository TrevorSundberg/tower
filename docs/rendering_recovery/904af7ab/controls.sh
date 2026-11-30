#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
bad="$W/broken resources"; mkdir -p "$bad"
cp "$L/after" "$L/triangle.spv" "$L/color.spv" "$bad/"
args=(--push-colors 2643169 5941784)
expect() {
    local name=$1 rc=$2 string=$3 got=0; shift 3
    "$@" >"$E/$name.log" 2>&1 || got=$?
    test "$rc" = "$got"
    grep -F "$string" "$E/$name.log"
}
cd /
expect missing-push 1 'Cannot open control SPIR-V' "$bad/after" "${args[@]}" --frames 1
cp "$L/color_regions_push.spv" "$bad/"
printf Z | dd of="$bad/color_regions_push.spv" bs=1 seek=60 conv=notrunc status=none
expect digest-push 1 'Unrecognized control shader digest' "$bad/after" "${args[@]}" --frames 1
expect malformed 2 'Tower Vulkan Window [' "$bad/after" --push-colors 34 xyz
expect overflow 2 'Tower Vulkan Window [' "$bad/after" --push-colors 34 4294967296
expect duplicate 2 'Tower Vulkan Window [' "$bad/after" "${args[@]}" "${args[@]}"
expect incomplete 2 'Tower Vulkan Window [' "$bad/after" --push-colors 34
expect unknown 2 'Tower Vulkan Window [' "$bad/after" --unknown 1
expect no-ordinary-default-shader 2 'Tower Vulkan Window [' "$L/ordinary" "${args[@]}"
expect before-push 2 'Tower Vulkan Window [' "$L/before" "${args[@]}"
expect ordinary 0 presented_frames=3 "$L/ordinary" --frames 3
expect default-broken-push 0 presented_frames=3 "$bad/after" --frames 3
cd "$L"
expect override 0 presented_frames=4 "$bad/after" --shaders triangle.spv 856 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 color_regions_push.spv 876 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70 "${args[@]}" --frames 4
grep -Fx presented_push_color=2643169 "$E/override.log"
cd /
for run in 1 2 3; do
 for exe in before after; do
    /usr/bin/time -f "$exe $run %e %U %S %M" -ao "$E/launch-times.tsv" "$L/$exe" --frames 60 >"$E/time-$exe-$run.log"
    grep -Fx presented_frames=60 "$E/time-$exe-$run.log"
 done
 cmp "$E/time-before-$run.log" "$E/time-after-$run.log"
done
