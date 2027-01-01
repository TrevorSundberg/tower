# Compute a WebGPU indirect draw count in Tower

Select **WebGPU indirect draw** in the playground's Project pane to open the
flat vertex color example. **Uniform color** on that page opens the original
example. The normal playground build copies this page, its browser module,
the five Tower shaders and their offline-generated WGSL, and the eight input
and reference packets. The deployment manifest covers each file. The module
and its fetches resolve against the sample directory under the site's prefix.

To run from a checkout, serve this directory on loopback.

```sh
python3 -m http.server 8080 --bind 127.0.0.1
```

Open http://127.0.0.1:8080/. **Count 0** clears the canvas to RGBA8
`11 22 33 ff`. **Count 3** draws a right triangle with three fragment
colors from the earlier checked Tower raster sample. The size selector
changes the canvas backing extent. Each button waits for completion and
checks the four indirect words and both guards. **Test missing INDIRECT usage**
displays the browser's validation error. Either count button runs a fresh valid
encoder afterward.

**Flat vertex color** opens `?flat`. Select first vertex 0 or 4 with **Count
3** to draw the same triangle in two different colors. **Count 0** clears
the canvas at either first vertex.

## Rendering contract v1

The browser owns one device, queue, canvas context, compute pipeline, render
pipeline, input buffer and persistent draw buffer. The original color mode
also owns a fragment uniform. Each frame
borrows them through completion. The draw buffer uses STORAGE, INDIRECT,
COPY_SRC and COPY_DST. Its 284 little-endian bytes have this layout.

| Byte offset | Data |
| ---: | --- |
| 0–255 | Prefix guard, every byte a5 |
| 256 | u32 vertexCount, seeded from immutable inputs and written by compute |
| 260 | u32 instanceCount = 1 |
| 264 | u32 firstVertex = 0, or 4 in flat mode |
| 268 | u32 firstInstance = 0 |
| 272–283 | Suffix guard, every byte 5a |

Tower generates the initial packet, expected packets and seed words. The
default mode also loads its Tower-generated color uniform. Flat mode
copies one additional seed word to byte 264 before compute. Its render pass
sets the pipeline and calls `drawIndirect` with zero graphics bind groups. At startup the browser checks the storage
alignment and uploads the initial data. For each frame one command encoder
copies a four-byte seed to byte 256. Compute group 0 binding 0 exposes
exactly those four bytes. A single 1×1×1 workgroup runs `vertex_count`.
The following render pass calls `drawIndirect` on the same buffer at byte
256 with a cleared, stored, opaque rgba8unorm canvas attachment. In encoder
order, copies after the render pass preserve the entire draw buffer and the
current canvas texture for inspection. The page submits once and awaits
queue completion. There are no host writes or maps between the two passes.

The staging map covers `[0, 512 + stride * height)`. The packet starts at
zero and pixels at 512, with `stride = ceil(width * 4 / 256) * 256`.
Active texels are four bytes each in R,G,B,A order. The caller copies mapped
bytes before unmapping and destroying staging. Canvas resize keeps the pipelines, bind groups and persistent buffers. Closing drains
the active frame and queue, unconfigures the canvas, destroys the buffers
and destroys the device. The refusal uses a separate STORAGE-only buffer and
finishes its encoder under a validation scope. Its command buffer never
enters the queue. The page's initial frame has already submitted by then.

The CPU oracle samples pixel centers against the exclusive diagonal from
upper right to lower left. Inside the triangle it calls the same Tower
fragment function natively. Outside it emits the clear color. Counts zero
and three have independent literal packet references. The browser harness
compares every active RGBA byte, separately, in the mapped texture copy and
in a decoded, unscaled compositor PNG.

In flat mode the checked vertex writes Position and returns its signed i16
index minus one converted to u32. Its scalar output and the fragment's
scalar input are both `@location(0) @interpolate(flat)`. The independent
Tower fixture uses the first triangle-list vertex, computes the fragment
word with u32 arithmetic and applies the same coverage rule. The expected
covered RGBA bytes are `f5 91 36 ff` at firstVertex 0 and `c1 f6 c6 ff` at
4. Both disabled packets retain their firstVertex and clear every pixel.

## Rebuild and check

From the checkout root build the ordinary Linux x64 driver with its adjacent
resources, using the checked-in bootstrap. LLVM 19 and SPIRV-Tools are
required. Host 11 used Ninja, LLVM 19.1.7, SPIRV-Tools
2023.1 and the supplied naga-wasi-cli 0.1.0 archive with SHA-256
`ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c`.

Build in the repo root, then enter the sample directory for the remaining commands. The rebuild script shows the full
commands for each stage and native fixture. If the Linux startup objects are in
an extracted SDK, set `TOWER_SYSROOT` to its root before running the script. SPIR-V validation and WGSL
translation run offline. The page only fetches local generated WGSL and data.

```sh
bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 -DCMAKE_SKIP_RPATH=ON
export TOWERC="$PWD/build/native/tower"
cd scaffolding/examples/shader_indirect
export NAGA=/absolute/path/to/package/bin/naga.mjs
bash rebuild /tmp/tower-indirect-check
for f in shaders/*.spv shaders/*.wgsl data/*.bin; do cmp "$f" "/tmp/tower-indirect-check/$f" || exit 1; done
```

For the recorder, use the source checkout and install its pinned dependencies
with `npm ci --prefix playground --ignore-scripts` from the repository root.
Use Node 24, a headed Chromium executable, X11 and Python with Pillow/XCB.
Run the server above in the example directory and use fresh output directories.

```sh
export CHROMIUM=/absolute/path/to/chromium
env -u VK_DRIVER_FILES -u VK_ICD_FILENAMES node check.mjs http://127.0.0.1:8080/ defaults /tmp/tower-indirect-check/fixture defaults
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json node check.mjs http://127.0.0.1:8080/ hardware /tmp/tower-indirect-check/fixture hardware
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json node check.mjs 'http://127.0.0.1:8080/?flat' flat-hardware /tmp/tower-indirect-check/fixture hardware
```

The default probe returns nonzero when the browser supplies no adapter.
The hardware run requires a discrete Vulkan adapter. It records the actual
shader strings passed to module creation, device/driver, raw map ranges,
frame command order, guard and pixel comparisons, screenshots and cleanup.
It checks counts 0,3 then 3,0 at both 720×450 and 511×293. In flat mode
the second pair uses firstVertex 4. The recorder saves the actual WGSL,
matches module and pipeline identities, requires a validation rejection
when the position-only vertex is paired with the flat fragment, and checks
every GPU packet and compositor screenshot against the native Tower oracle. After validating the
hardware output it times a direct-draw control on the same device. The
control substitutes a known direct count for the indirect call and retains
the compute, transfers, map and checks. The native fixture is single-threaded.

## Ancestry and scope

The source branch starts at Tower `8dc7929c369b08ee64365da95f6e90e29da3d3eb`.
The shader-capable driver is an explicit build input from the sibling rendering
history. The vertex comes from `48c5485b63c36812f9cdad4bc99e5a3289a6d7c5`,
with its two extents halved to expose the triangle edge. The fragment and its
generated modules match that revision byte for byte. Both retained histories
share Tower base `a580e70af42e67d5309c4121737fa9e21652a9dd`.

The earlier RGBA8 contract used a 2×2 clear to 17/34/51/255, CPU pitch 12,
four-byte destination offset and guards. Its CPU row-copy and short-span/
short-pitch controls are recoverable at `3dd5f11fabb4b08cce2a12f2ef8109a277b35380`.
The supplied Tower evidence identifies Draw's C oracle at
`36f61b4b312e41846742985bab4884f99f2c62ed`. This example exercises the
browser WebGPU contract. The native Vulkan sibling has its own [flat draw qualification](../vulkan_generated_draw/README.md#flat-vertex-to-fragment-draw).
Other WebGPU implementations, device loss and physical monitor scanout remain open.

## Selecting a flat stage location

Import `library.graphics.flat_location` and put `[flat_location(15)]` on
each exported stage function. The attribute constructor takes a `u32`.
The vertex result and fragment input use the selected location. Omitting
the attribute selects zero. The selected device must support the location.
The fragment color attachment stays at location 0.

| Tower export | Device interface |
| --- | --- |
| [vertex(index: i16, instance: u32, position: ClipPosition*): u32](shaders/location_vertex.tower) | No vertex streams. The two device indices include the draw bases. The four i16 position fields are x, y, z and w. The return is the flat u32 output. |
| [pixel(flat: u32*): u32](shaders/location_fragment.tower) | Reads the flat u32 and returns packed RGB. The checked fragment backend supplies opaque alpha. |

From the repository root, build the Linux driver and compile both modules.
The Vulkan 1.1 driver invokes SPIRV-Tools. Both device entries are `main`.

```sh
bash playground/scripts/build_linux_x64.sh build/location_driver
s=scaffolding/examples/shader_indirect/shaders
build/location_driver/tower "$s/location_vertex.tower" --target vulkan1.1 \
    --shader-stage vertex --entry vertex -o location_vertex.spv
build/location_driver/tower "$s/location_fragment.tower" --target vulkan1.1 \
    --shader-stage fragment --entry pixel -o location_fragment.spv
spirv-dis location_vertex.spv
spirv-dis location_fragment.spv
```

For a Vulkan project asset, pin each module's byte count and SHA-256 on
its `VkGpuEntry` and set `varying: VkGpuVarying.FlatWord, varying_location: 15`
on both entries. The project checks these declarations before creating the
pipeline and checks the pinned bytes when loading the modules. In a WebGPU
shader manifest select `entry: "vertex", deviceEntry: "vs"` and
`entry: "pixel", deviceEntry: "fs"`. Use the normal Playground shader
compiler with the location library available in its module namespace.
The project compares the selected entries' checked interfaces before
creating the render pipeline. Packaged stages obtain their interfaces from
the verified deployment receipt.

The [qualification record](../../../docs/temporal-opcode-research-journal.md#explicit-locations-on-the-checked-flat-u32-stage-interface)
identifies the tested modules, adapter, readbacks and development toolchain.

The [qualified Linux driver, browser reactor, and stage binaries](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-shader-tools-b1d8f215.tar.gz) reproduce this pair at compiler revision `b1d8f215`. The archive includes the authored Tower modules, generated device code, invocation and SHA-256 inventory.
