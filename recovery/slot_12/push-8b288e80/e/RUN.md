# Run the Linux x64 package

On a Vulkan 1.3 desktop with a compatible UNORM swapchain, extract this packet
and run these commands from its root. The tested host used X11, an NVIDIA
RTX 3090 and driver 565.57.01. The bundled driver uses LLVM 19. For host
and display libraries see linux/HOST-LIBRARIES.txt and DISPLAY-LIBRARIES.txt.

```sh
(cd linux && sha256sum --quiet -c SHA256SUMS)
linux/open_fragment --push-colors 2643169 5941784 --frames 300
```

Resize after seeing the first orange-to-green change. The production window
alternates the two caller-supplied decimal u32s every 90 successful presents.
To use the original single-coordinate shader run `linux/open_fragment`.
For a source edit run `linux/rebuild_shader push-fragment`, then relaunch.
The default legacy module and the opt-in module have separate filenames.
The ordinary driver invocation behind the push rebuild is

```sh
linux/towerc linux/color_regions_push.tower --target vulkan1.1 --entry pixel \
  --shader-stage fragment -o linux/color_regions_push.spv --depfile linux/color_regions_push.d
linux/bin/spirv-val --target-env vulkan1.1 linux/color_regions_push.spv
linux/bin/spirv-dis linux/color_regions_push.spv
```

# Reconstruct and build

Set PACKET to the absolute path to this extracted evidence. Use an isolated
Tower main beginning at public a580e70af42e67d5309c4121737fa9e21652a9dd.
Set KIT_ARCHIVE to the original kit named in inputs/manifest.json, from
the coordinator input receipt. These are incremental git bundles.

```sh
set -eu
test "$(git branch --show-current)" = main
test "$(git rev-parse HEAD)" = a580e70af42e67d5309c4121737fa9e21652a9dd
chain=$PACKET/inputs/reviewed
for b in "$chain"/inputs/rc/rc-source.bundle "$chain"/inputs/xy/source.bundle \
         "$chain"/inputs/conditional/source.bundle "$chain"/source.bundle; do
  git bundle verify "$b"
  git pull --ff-only "$b" main
done
test "$(git rev-parse HEAD)" = fe36feb7f0eb0f36a1d597779a3add3a68449322
git bundle verify "$PACKET/compiler.bundle"
git pull --ff-only "$PACKET/compiler.bundle" main
unset TOWER_BOOTSTRAP_COMPILER
work=$(mktemp -d)
export TOWER_NATIVE_BUILD="$work/native" TOWER_BUILD_JOBS=1
bash playground/scripts/build-native.sh
bash "$PACKET/commands/package.sh" "$PWD" "$work/native" "$KIT_ARCHIVE" "$work/window"
"$work/window/open_fragment" --push-colors 2643169 5941784 --frames 300
```

Use a Linux x64 LLVM 19 development environment with GNU binutils, libc
development files, Vulkan loader, libatomic and SDL's host libraries.
commands/package.sh applies the actual window.patch to the verified kit,
installs the built driver plus resources, builds the checked Tower stage,
rebuilds the window from the kit's editable closure and pinned LLVM runtime,
then checks both stages against bytes extracted from the recorded pipeline.
window-scaffolding.patch is the same two Tower window edits rebased in path
only to the rendering tree's scaffolding/ directory. Apply one patch in its
corresponding tree. The new shader source is in the compiler bundle and
linux/color_regions_push.tower.

The slot's exact shell orchestration in commands/ uses /tmp/push-8b288e80.
The historical parent archive at /tmp/nested-146ab8dc/e provides retained
comparison data and is identified by inputs/manifest.json. The host SDK
URLs and hashes are in inputs/. The SDK is reconstructed in a new directory
by sdk-restore.sh. For the window build on this split-root host also extract
the parent archive's libvulkan1 package into the SDK, link its
/usr/lib/x86_64-linux-gnu/libc.so.6 to /lib/x86_64-linux-gnu/libc.so.6
inside PRoot and supply the GBM library path in build-window.sh.
The packaged verification build used TOWER_NATIVE_BUILD in a clean
documented build and the runtime scripts from the kit.

# Verify captures offline

The package-gpu directory is the final launcher run. Its push.gfxr contains
both shader modules and all command parameters. push.jsonl from
gfxrecon-convert shows the original pointer for pValues. The matching
read_push_words.tower reads the encoded pointed-to bytes after the stock
gfxrecon-compress tool removes compression. package-trace.sh checks those
records against the JSON command indices, layout, stages, pipeline binds,
submissions and presents. draws.txt contains one row per draw giving frame,
pipeline, record index, command buffer, layout, stage mask, offset, length
and actual word. trace.log contains the grouping of consecutive draws.

```sh
cd "$PACKET/package-gpu"
for size in 720x450 511x293; do
  for surface in root window; do
    ./checker "${size%x*}" "${size#*x}" "$size-orange.$surface.rgb" "$size-green.$surface.rgb"
    cmp "$size-orange.cpu.rgb" "$size-orange.$surface.rgb"
    cmp "$size-green.cpu.rgb" "$size-green.$surface.rgb"
  done
done
cmp push-modules/sh8 ../linux/triangle.spv
cmp push-modules/sh9 ../linux/color_regions_push.spv
```

commands/prepare.sh records the native oracle compilation and tight RGB
emission. It links the same pixel source as the Vulkan input. The checker
comes from scaffolding/examples/shader_fragment/check_region_rgb.tower.
Its channel triples and region rules are independent of the shader source.
package-window.sh captures both surfaces at both sizes on one process.
It pauses the process only while reading window/desktop pixels, then
resumes before requesting another color or resizing. The two successful
capture runs have different resize frame numbers. Both have 300 presents.
