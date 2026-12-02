# Run the shared Playground frames on native Vulkan

The Linux executables link each ordinary Playground script with the same acquired-frame provider. [Indirect](../playground_indirect/main.tower) · [Bound vertex colors](../playground_vertex_color/main.tower) · [Perspective](../shader_vertex_color/webgpu/perspective/main.tower) · [Vulkan frame provider](../../library/graphics/vulkan/gpu_frame.tower) The SDL window owns a Vulkan instance, surface, device, graphics queue, primary command buffer and swapchain. It lends one acquired image per frame to the script. The runner selects physical device index 0 from the configured ICD and prints the selected device, driver and queue families.

## Build and check on Linux x64

Use GNU make, a C linker driver with GNU ld, LLVM 19 tools on PATH, SPIRV-Tools, SDL3 and a Vulkan 1.3 device with dynamic rendering and a graphics/compute queue that can present to the desktop. The surface must support transfer source and either RGBA8 or BGRA8 UNORM. The CPU code uses the checked-in Tower bootstrap and its adjacent runtime. The local shader compiler archive below contains the driver with the vulkan1.1 target.

```bash
set -eu
root=$PWD
out=$root/build/native_gpu_indirect
mkdir -p "$out/shader-compiler"
archive=distributions/f623ce4d-linux-x64.tar.gz
echo "0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5  $archive" | sha256sum -c -
tar -xzf "$archive" -C "$out/shader-compiler"
export SHADER_TOWERC="$out/shader-compiler/towerc"
export PATH="$(llvm-config-19 --bindir):$PATH"
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
make -C "$out" -f "$root/scaffolding/examples/native_gpu_indirect/Makefile" check
```

Set `VK_DRIVER_FILES` to the desired ICD manifest when multiple drivers are present. For an extracted SDK, set `libdir` to its x86-64 library directory and provide its library directories on `LD_LIBRARY_PATH`. `SDL3_LIBRARY`, `VULKAN_LOADER` and `ATOMIC_LIBRARY` can identify separate shared libraries at link time. The check expects an active display. The pinned bootstrap emits the ordinary script as `tower_main`. GNU ld binds the host's `native_gpu_script` callback to that symbol. LLVM combines the unmodified script IR and the provider IR with its O2 pipeline. This selection uses the Linux link recipe.

Run `./window` for indirect, `./bound.window --small` for bound colors and `./perspective.window --small` for perspective from the build directory. The option selects a 64×32 window. Each guest still requests its own extent, entries, streams and draw. A mismatch with the acquired image fails before recording. Each successful run writes tight top-down RGBA to `surface.rgba`.

The host manifest pins the byte length, SHA-256 and interface of each stage. The native modules each export `main`. The provider resolves the guest's asset, entry name and stage before matching the vertex and fragment interfaces. The checked position-only triangle uses the Vulkan coordinate convention. The 908-byte uniform fragment from the shader directory has a real descriptor at native set 0 binding 0. The manifest maps guest binding 1 to it. The bound and perspective stages come from the versioned b4f16158 Linux archive in this checkout. [Indirect shader sources](../shader_indirect/shaders) · [Manifest](window.tower)

| Guest pipeline entries | Vertex stream locations in the stock guest | Fragment input |
| --- | --- | --- |
| draw.flat_vertex / draw.flat_fragment | Generated | Flat u32 |
| draw.uniform_vertex / draw.uniform_fragment | Generated | Fragment position and four-byte uniform |
| draw.bound_vertex / draw.flat_fragment | 0 R16G16_SINT, 1 R32_UINT | Flat u32 |
| vertex.main / fragment.main | 0 R16G16_SINT, 1 R32_SFLOAT | Smooth f32 |

## Frame contract

The host installs one frame on the SDL window thread. The opaque neutral buffer and pass handles retain their existing Vulkan handle representation. The host lends the asset table through script execution and an acquired image and recording command buffer for each frame. The provider owns all per-frame buffers, memory, layouts, pipelines, descriptor pools and readback expectations. Buffer initialization copies the guest bytes during the call and flushes noncoherent uploads. Each bind gets a distinct live descriptor set. The storage descriptor exposes four bytes at offset 256. After dispatch the provider orders the write before both indirect reads and transfer reads.

The script's render pass clears and stores the acquired image and draws using the four u32 words at that byte offset. The draw buffer keeps its prefix and suffix guards. The script explicitly copies the 284-byte packet and registers checks. `gpu_present` records the optional image capture, transitions the acquired image for presentation, submits once and waits for the graphics fence before queueing presentation. It maps completed buffers, invalidates noncoherent ranges and processes the guest's observations in call order before returning. The optional pixel consumer borrows mapped bytes only during that call. The example saves tightly packed RGBA to surface.rgba, swizzling a BGRA surface when needed. The provider releases frame allocations when the guest requests another image or returns. On a subsequent `gpu_begin_frame`, the window owner acquires and waits for the next image before the provider resets and begins its primary command buffer. Swapchain retirement stays with the window owner. A failed submit or completion establishes device retirement before releasing frame resources.

The CLI's failure callback tears down and exits on a failed recording or readback. This lets the existing void recording ABI stop an unchecked guest before it calls a raw primitive with an invalid handle. Driver failures retain their signed VkResult in the diagnostic. The failure control injects -2 at compute pipeline creation on the real device and fails if the frame reaches queue submission.

The stock run must report `vertex_count=3` and match the CPU fixture's 1,296,000 bytes at 720×450. The SHA-256 is `e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`. The failure executable must exit 1 and report `VkResult=-2`.

The vertex declaration supplies the binding slot by array order, the shader location and the byte stride and offset. This profile accepts up to two per-vertex streams with a four-byte attribute, four-byte aligned stride and offset, and an attribute contained within the stride. The provider checks the shader interface, device format capabilities and vertex layout limits. It binds the allocation's typed VkBuffer handle with a base offset of zero. The declaration's attribute offset applies during fetch. The application supplies a valid vertex range for its draw. Native callers can borrow the same command buffer and VkBuffer through `vk_render_command_buffer` and `vk_native_buffer`.

A transfer into a graphics buffer makes its writes visible to vertex input or fragment uniform reads according to the destination usages. Ending a compute pass makes shader writes visible to those graphics usages when a bound storage buffer declares them. Fragment descriptor writes validate the selected pipeline, binding, byte offset alignment, buffer bounds and uniform range limit. Rebinding allocates another set and retains the earlier set and its buffer until the submission retires. One window thread owns the recording scope and one render pass stores the frame.

`make check-bindings` exercises initial and swapped colors, initial and edited perspective, the graphics uniform variant, aliased slots with nonzero offsets and reversed locations, compute-produced color, and a transferred uniform rebound after a draw. It also checks format and buffer usage refusals, a failed graphics descriptor allocation and a refused submission. `make check` adds the flat indirect regression. Both targets use the build directory and Makefile shown above.

On the RTX 3070, the bound guest matched all 2,048 exact CPU pixels in both states. The perspective oracle checks coverage, alpha and all red codes against its rational interpolation rule. Four probes require exact answers. The original values were 29, 60, 34 and 58. The edit from 0.5 to 0.75 yielded 39, 81, 38 and 68. The flat and uniform indirect images each matched all 324,000 CPU pixels. The uniform result hashes to `2006e2dde3b82170c733d17bd4f8e72dbe634cebc7e175b675a070b706b9dfb3`. [CPU pixel checker](../native_metal/check_pixels.tower) · [Indirect CPU fixture](../shader_indirect/fixture.tower)

A repeated vertex bind looks up the active render pass and checks the selected pipeline's slot, usage and first-element range each time. The frame remembers the last buffer owner used by each slot. A changed handle searches this frame's live list. Both paths issue the native bind. `make check-bindings` checks replacement of a valid stream against the pixel oracle and exercises a larger range on the same handle, missing usage, a foreign live buffer, a retired buffer, a mismatched pass and a bind after render end. [Recording measurements and hardware identity](../../../docs/temporal-opcode-research-journal.md#vulkan-vertex-bind-lookup-on-rendering-host-2)

Run `./frame_readbacks.window --small` from the build directory after
`make check-bindings` to execute both frames of the shared Playground readback
fixture in one guest call. The native runner prints `vertex_count=3` on the
first frame and two completed 64×32 captures. Compare the last capture with
`./reference clear 64 32 | cmp - surface.rgba`. The second frame draws zero
vertices and requests no count observation. A failed expectation stops that
native call after queue presentation and before the pixel consumer. The file
then contains the last successful capture, if any.

## Draw from a resident shader

A Vulkan caller can import `library.graphics.vulkan.memory_shader` and call
`vk_gpu_shader_memory(frame, &input)` while the frame is encoding.
`VkGraphicsShaderInput` describes a readable allocation in bytes and selects
`size` bytes starting at `offset`. Supply a nonempty, word-aligned range
containing device-valid Vulkan 1.1 SPIR-V 1.3. The constructor checks the
format, span, header and the vertex or fragment `OpEntryPoint` for device
entry `main`. Supply the producer's checked `PackageGraphicsInterface` for
these bytes. The supported layouts are the package's two-stream perspective
pair at location zero and its zero-stream flat-index pair at the specified
varying location. The pipeline still checks that the two interfaces match.

The raw module creation call consumes the code synchronously. The caller
can reuse or release all input storage immediately. Pass the returned
`GpuShader*` and entry `"main"` to the ordinary pipeline builder in the
same frame. The frame retains each native module for pipeline reuse and
destroys it during its existing retirement or failure cleanup.

With the build environment above, run the focused device check from the checkout.

```bash
make -C "$out" -f "$root/scaffolding/examples/native_gpu_indirect/Makefile" check-resident
```

The target extracts two already generated stages from the versioned archive.
The resident guest reads them from stdin, checks their pinned digests and
uses the perspective guest's regular stream setup and direct draw. It runs
in a directory with no stage files, with its input stream unlinked before
launch. The check compares all 8,192 bytes against the logical-asset draw
and checks all 2,048 pixels with the CPU oracle. It also rejects a WGSL format
tag, an out-of-range span, an unaligned span, a swapped stage and a wrong
device entry after accepting the vertex. It saves the image in
`resident.rgba` and the individual diagnostics in `resident-*.log`.

## Build the perspective stages into the native application

Use the Linux dependencies above and the published shader compiler with
`--symbol` support. From the repository root, in a fresh build directory:

```bash
root=$PWD
out=$root/build/compiled_perspective
mkdir -p "$out/compiler"
tar -xzf distributions/tower-linux-x64-0323b8ae.tar.gz -C "$out/compiler"
(cd "$out/compiler/tower-linux-x64" && sha256sum -c SHA256SUMS)
export SHADER_TOWERC="$out/compiler/tower-linux-x64/towerc"
make -C "$out" -f "$root/scaffolding/examples/native_gpu_indirect/Makefile" \
    SDK=/usr check-compiled-perspective
(cd "$(mktemp -d)" && "$out/compiled_perspective.window" --small </dev/null)
```

Set `SDK` to the SPIRV-Tools installation prefix. Each selector returns a
function reference from its own imported Tower module. The build calls
`--emit shader --target x86_64-pc-linux-gnu --api vulkan --symbol` once per
stage. The embed tool compares the complete compiler receipt with the
expected perspective interface and the digest of the supplied code. On
success it emits an aligned Tower word array and its bounded descriptor.
The native build substitutes the two resident module constructors at the
logical lookups in the shared perspective guest. Its existing stream
declarations, buffers and draw then run on the acquired image. The executable
needs the ordinary SDL3 and Vulkan libraries and writes `surface.rgba` in
its working directory. [Vertex selector](compiled/vertex.tower) ·
[Fragment selector](compiled/fragment.tower) ·
[Package check and descriptor generation](../shader_package/embed_graphics.tower)

To reproduce the edit in a disposable checkout, change `return *input;` to
`return *input * 0.75;` in `examples/shader_vertex_color/smooth_fragment.tower`
under `scaffolding`. Rebuild `compiled_perspective.window` with the same
Makefile and `SDK`. The fragment package, generated fragment input and guest
rebuild. The vertex package keeps its timestamp. Run the executable in a
fresh directory and feed its capture to `"$out/pixels" perspective --three-quarter`.
The four red probes change from 29/60/34/58 to 22/45/26/44. Both stages and
the application use their normal depfiles across these builds.
