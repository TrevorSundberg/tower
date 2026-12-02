# Checked f32 clip coordinates and a flat u32 varying

The vertex reads the two index builtins and writes four f32 coordinates. The
checked field identities determine the destinations. Location 15 carries the
unconverted instance word to the existing fragment. Vulkan uses a positive
viewport and device entry `main`. The browser package uses `vs` and `fs`.
Direct compilation accepts `main` for each separately supplied module and
applies the requested Y flip. Both pipelines have zero vertex buffers.

For indices 0 through 2 and instances 0 through 15, the quotient and remainder
by four are in 0 through 3. Each converts exactly to binary32. Scaling by
one half and adding zero or minus one gives exact half steps in [-1, 1.5].
Z is positive zero, W is one. The Y flip negates the completed coordinate,
including its zero sign. This qualification covers those finite inputs.
Broader rounding, contraction, denormal and exceptional-value behavior
requires a separately qualified numeric profile.

From the checkout, with a matching development compiler, provider resources
and Vulkan SDK installed, produce the raw stages and their manifests with

```bash
src=scaffolding/examples/shader_indirect/shaders
catalog=scaffolding/library/graphics/providers/catalog.tower
for stage in vertex fragment; do
  file=fire_vertex entry=fire_vertex
  if [[ $stage = fragment ]]; then file=location_fragment entry=pixel; fi
  args=(--providers "$catalog" --emit shader --shader-asset "$stage" --entry "$entry" --shader-stage "$stage")
  "$TOWERC" "$src/$file.tower" "${args[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$stage.spv"
  "$TOWERC" "$src/$file.tower" "${args[@]}" --target wasm32-unknown-unknown --webidl -o "$stage.wgsl"
done
```

Build the Linux driver using the checked-in bootstrap and Debian LLVM 19.
The paired browser distribution includes the frozen source recipe. Its
support archives and predecessor compiler come from Tower Pages
`014d037a77fde057e580b0182f11334864c0e1ce`. The build calls the existing
`buildCompiler` with that recipe and checks the resulting generation.

```bash
bash playground/scripts/build_linux_x64.sh build/clip-linux
npm ci --prefix playground
TOWERC="$PWD/build/clip-linux/towerc" SDK=/path/to/vulkan-sdk \
REACTORS=/path/to/unpacked/reactors OUT=/path/to/fresh/output \
CHROMIUM=/path/to/chrome-headless-shell \
scaffolding/examples/shader_indirect/clip/check
```

The check requires Chromium with Dawn Vulkan shader dumps, an NVIDIA or other
hardware Vulkan device supporting dynamic rendering, transform feedback and
the Vulkan memory model, plus matching Vulkan loader and validation layer.
Set `VULKAN_LOADER`, `VK_LAYER_PATH`, `CC` and `SYSROOT` if needed.

Each native case draws the original modules, waits for a fence and reads the
16×16 RGBA8 attachment. A second draw adds only transform-feedback metadata
to the assembled vertex module and captures its outputs before clipping.
Repeating at first vertex 65536 checks i16 equality against the low half.
The independent Tower oracle enumerates rows and columns, indexes six
literal IEEE words and rasterizes at pixel centers. Each 20-byte record
contains X, Y, Z, W, then the flat u32, in instance-major draw order.

Chromium compiles both checked stages with each reactor and reads the whole
texture after queue completion. The check assembles Dawn's actual device
disassembly, renaming its private entry to match the replay pipeline. It
adds the same feedback metadata to capture each device vertex on Vulkan.
The shader instructions come from Dawn in this replay. The browser check
uses the actual WebGPU producer and receiver for the original draw.

| Case | Native words SHA-256 | Flipped words SHA-256 | RGBA8 with configured flip SHA-256 |
| --- | --- | --- | --- |
| Stock | `b86c5a4cefc6cffbfc9d5232346ed762699c1b1d095321261442cd91e9972995` | `fc51d80afea8aba12f0e68dfb19b2843a27e629782e4d64dc58e0784f0d9c3a6` | `510c05d0b270450cecf6d568e7e88bdd38569bb66c48554eb19084c67314ff1e` |
| X uses remainder by two | `95f117bdc41dbabc2f1623dab35722e82c77fd9e2709ddac03fb149476eacdf6` | `c80f344d0572f817fafe39dd83f8ed24d90bf71dbeca02ed59cdf06ecdab6897` | `3df753712ca825133ad68028c6d2c0c43a648b2bba27ff3d90313795f5564762` |

At index 0 and instance 5 the native record is
`bf000000 bf000000 00000000 3f800000 00000005`. The no-flip browser frame
is vertically reflected relative to the configured browser frame. The
negative cases cover mixed clip fields, conditional clip stores, subnormal
literals, variable divisors and both zero-divisor operations. Draw owns the
separate FIRE_UPDATE application qualification.
