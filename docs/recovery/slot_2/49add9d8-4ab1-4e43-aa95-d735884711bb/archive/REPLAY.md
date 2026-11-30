# Native Vulkan replay with the supplied shader kit

The rendering review head is cdd191550ddd3edad468f6c10571768b3ccb9859 on
Tower base 56aef33715973a0c058d4f8e71d382bd9721640b. The kit in this packet
is the complete Linux kit from producer 8b288e80. Its documented command is
in inputs/kit-RUN.md. The exact compiler and resources are covered by
kit/SHA256SUMS. The kit's original launcher invokes bin/towerc, SHA-256
9de6c3853aba129927d9cb594e610bf7562d624f2f40fbc6994ba6273e3da2f3.

From a writable extraction on the assigned host:

```sh
set -eu
export P="$PWD"
sha256sum --strict --quiet -c SHA256SUMS
(cd kit && sha256sum --strict --quiet -c SHA256SUMS)
(cd window-source && sha256sum --strict --quiet -c ../closure.sha256)
export DISPLAY=:91 XAUTHORITY=/run/kinmen-desktop/Xauthority SDL_VIDEO_DRIVER=x11
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json
linux/run
cmp linux/frames.bin raw/frames.bin
(cd linux && ./check "$P/inputs/webgpu")
```

The comparison with raw/frames.bin assumes the same attachment format. On
another machine the Tower checker accounts for negotiated channel order and
sRGB encoding. The last native check should print checked_frame=11,
packet_count=3 and matching_pixels=149723. REPORT.md gives all extents,
counts, resource lifetimes and coverage.

## Rebuild the review

Inside a Tower repository containing the base, use fresh source and output
directories. Keep P set to the absolute extracted packet directory. Linux
LLVM 19, GNU cc, libc development files and libatomic are required.

```sh
git bundle verify "$P/source.bundle"
git fetch "$P/source.bundle" refs/heads/rendering/vulkan-window-generated-draw
SRC="$PWD/replay-source" OUT="$PWD/replay-build"
mkdir "$SRC"
git archive "$(cat "$P/REVISION")" | tar xf - -C "$SRC"
unset TOWERC
export KIT="$P/kit" VULKAN_LOADER="$P/linux/lib/libvulkan.so.1"
export LD_LIBRARY_PATH="$P/linux/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$SRC/scaffolding/examples/vulkan_generated_draw/build" "$OUT"
for f in count.spv triangle.spv draw_color.spv tower_vulkan_window fixture check_frames; do cmp "$OUT/$f" "$P/linux/$f"; done
"$OUT/run"
(cd "$OUT" && ./check "$P/inputs/webgpu")
```

The clean build transcript is raw/build.log. It uses --target vulkan1.1
with --shader-stage compute --entry vertex_count, --shader-stage vertex
--entry vertex and --shader-stage fragment --entry pixel. The driver runs
SPIRV-Tools and the build independently validates and disassembles the
outputs. raw/widths contains jobs 1 and 4 results and time records
(wall/user/system seconds and peak RSS KiB). To recover the optional
compiler source, use the original kit's bundle order in inputs/kit-RUN.md,
with inputs/compiler as PACKET and inputs/compiler/inputs/reviewed as
the chain. The binary build above uses the supplied driver directly.

## Reproduce the trace

The accepted trace is raw/live.gfxr. With the Vulkan validation and
GFXReconstruct layers installed or privately unpacked on host 2:

```sh
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT "$P/linux/run"
VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct GFXRECON_CAPTURE_FILE="$PWD/replay.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_MEMORY_TRACKING_MODE=unassisted "$P/linux/run"
gfxrecon-convert replay.gfxr --output replay.jsonl
gfxrecon-extract --dir replay-modules replay.gfxr
cmp replay-modules/sh14 "$P/linux/count.spv"
cmp replay-modules/sh15 "$P/linux/triangle.spv"
cmp replay-modules/sh16 "$P/linux/draw_color.spv"
```

raw/live.log is the corrected validation run. raw/traced.log and raw/live.jsonl
are the separately traced run. The two captures matched raw/frames.bin, SHA-256
6f961402d78eb145e792a8b36f4232cd782b9b7d4c750c056e4340e341dbfd3e. In this
trace the call index, arguments and result agreed with the earlier accepted
trace after host addresses were normalized. raw/call-diff is empty.
raw/frames.tsv, seeds.tsv and barriers.txt are the corresponding summaries.

history/ contains the complete preceding packet, identified by its original
SHA-256, including the earlier alias experiment, failure records and sanitizer
runs. Their source revision was 5aad878a. The corrected kit build reproduced
the window, native oracle and checker executables byte-for-byte. The earlier
LSan allocation report and TSan fault retain their original validation scope.
