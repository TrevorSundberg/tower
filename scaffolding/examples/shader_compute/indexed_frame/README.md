# Indexed frame and packed asset storage

Use this contract to compile an editable ordinary-layout compute function for
Linux Vulkan or Wasm WebGPU. Its Tower CPU call uses the same signature.
`words.tower` owns the body. `selected.tower` imports that declaration and
attaches the local size to its artifact selector. The emitter uses the checked
parameter types and nominal resource attributes. Names of modules, functions
and parameters are free to change.

| Tower parameter, in order | Vulkan 1.1 | WebGPU |
| --- | --- | --- |
| `Frame*` | Push range at byte 0, 128 bytes | Uniform at group 0 binding 30, 128 bytes |
| First pointer of `WordStoragePair` | Storage buffer, set 0 binding 1, stride 4 | Read/write storage, group 0 binding 1 |
| Second pointer of `WordStoragePair` | Storage buffer, set 1 binding 2, stride 4 | Read/write storage, group 1 binding 2 |
| `float_vectors.f32_4*` with `ReadOnlyFloat4Storage` | NonWritable runtime array of four f32 components, set 1 binding 3, stride 16 | Read-only storage array of vec4<f32>, group 1 binding 3 |
| `IndexedInvocation*` | LocalInvocationIndex and component 2 of WorkgroupId | local_invocation_index and workgroup_id.z |

The two ordinary word buffers use the existing read/write pair declaration
even when a particular body only reads control. Each buffer starts at its
own descriptor base. The frame and invocation fields are read-only in shader
code. Bind the frame and storage for the duration of the submission. Dispatch
(1, 1, 3) groups of (2, 1, 1), wait for the Vulkan fence or WebGPU queue,
and establish host visibility before comparing mapped bytes.

The two lanes at each effect write words 3 and 4 of its 40-word command
record. The test binds exactly 906 words, adds two leading guard words,
eight bytes of padding and two trailing guards, and compares the complete
packet. Each output depends on the lane, effect Z, frame word, control
word and selected component. Changing the shader's `.b` to `.a` selects
a different bit pattern for every lane. The Tower reference reads the
component words from host memory and computes both expected writes per
effect independently. The shader performs an explicit `bits(u32, ...)` load.

To reuse the address of a pixel, keep a pointer into the read-only buffer.
These two lines can replace the `sample` declaration in [words.tower](words.tower).

```tower
var pixel = &assets[effect * 2 + lane];
var sample = bits(u32, pixel.b);
```

### Copying a pixel

Drop `&` to save the value of all four components. In
[`read_copy`](copies.tower), the subscript runs once. The second copy
uses the saved values, so the shader reads each component of the asset
only once.

```tower
var pixel = assets[effect * 2 + lane];
var saved = pixel;
var view = &saved;
var sample = bits(u32, pixel.b) + bits(u32, view.g);
```

The local can use the buffer's `f32_4` type or a shorter `f32_2` or `f32_3`
from the same vector library. Initialize each component exactly once in the block that declares
the local, before reading it. Nested blocks can read those values and
declare their own copies. A write through a pointer follows the same
rules. Writes to the asset buffer remain invalid. The other entries in
[copies.tower](copies.tower) exercise these diagnostics.

### Saving selected components

[`read_swizzle`](copies.tower) computes the same sum. The first letter
selects blue for `pair.x`, the second selects green for `pair.y`.
With `import library.vector_bits;`, read the two words together.

```tower
var pair = assets[effect * 2 + lane].bg;
var components = bits_lanes(lanes.vec(u32, 2), pair);
var sample = components.x + components.y;
```

The subscript runs once. The swizzle takes a copy of the pixel, so it
reads all four components. For a single component, use
`assets[effect * 2 + lane].b` directly. A selector may repeat a component.
The indexed profile follows the vector helper's straight-line reads and
stores with constant selectors. Dynamic selectors and swizzle assignment
remain unsupported. The optional `tower_shader_indexed_vectors_v1`
declaration in `library.graphics.indexed_compute` identifies the two- and
three-component results. The buffer still has a 16-byte element stride.

`bits_lanes` preserves the order and representation of each component.
The indexed profile accepts local `f32` and `u32` vectors of equal width
in either direction. The optional `tower_shader_indexed_words_v1`
declaration identifies the packed two-, three- and four-word types.
These locals add no buffer binding. The driver compares the generated
SPIR-V with the two scalar reads in `read_copy`.

For a single raw word, write `bits(u32, assets[0].b)`. For a pair, use
`bits_lanes(lanes.vec(u32, 2), assets[0].bg)`. The indexed profile cannot
store a run-time `i32`, even inside `bits(u32, bits(i32, assets[0].b))`.
The diagnostic points to the inner `bits`. A numeric conversion such as
`convert(i32, assets[0].b)` has different semantics. Reading the raw
word would change the result of a signed comparison.

The diagnostic names the unsupported intermediate type. For example,
`convert(u32, convert(u64, control[0]))` points at the inner `convert`
and reports `u64`. Here `control[0]` already has type `u32`, so read
it directly. A pointer cast such as `bits(i16*, control)` reports
`i16*`, including the pointer depth. See the last three entries in
[copies.tower](copies.tower).

Run the [driver regression](../README.md) with a current source build.

### Earlier binary and device evidence

The [Linux x86-64 compiler and fixture](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-indexed-frame-1dfde64d-linux-x64.tar.gz)
were built from Tower main `1dfde64d2ecdcfd2ef50270f9dc1335e1954083d`.
Archive SHA-256 is `9459772a914ca0e4a9a2f36d9da251b67521116dd1e2047300517de20f7a37ba`.
The [device evidence packet](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/indexed_frame_1dfde64d.tar.gz)
includes the complete shader reflection, command packets and mapped bytes.

## Build and replay

On Linux x86-64 use LLVM 19, the repository bootstrap, SPIRV-Tools,
SPIRV-Cross, jq, clang/LLD, a Vulkan physical device and validation layer,
Node and Dawn's `webgpu@0.6.2`. From the repository root in Bash:

```bash
set -euo pipefail
out=$(mktemp -d)
d=$PWD/scaffolding/examples/shader_compute/indexed_frame
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TC="$out/compiler/towerc" SDK=${VULKAN_SDK:-/usr}
npm install --prefix "$out/dawn" webgpu@0.6.2
export DAWN_MODULE="$out/dawn/node_modules/webgpu/index.js"
bash "$d/check.sh" "$out/replay"
```

For the WebGPU application alone, build from the same checkout with the
installed development compiler. The output directory can contain just the
Wasm executable and its build depfile. The following run uses the stock
packet files from the replay above.

```bash
mkdir "$out/app"
make -C "$out/app" -f "$d/Makefile" TOWERC="$TC"
node "$d/webgpu.mjs" "$out/app/app.wasm" "$out/replay/ordinary/input.bin" \
    "$out/replay/ordinary/expected.bin" "$out/app/readback.bin"
```

`browser.tower` imports the selected provider. Its `create_pipeline(device)`
creates a shader module from the embedded WGSL and returns the compute pipeline.
The receiver borrows each buffer with `session.borrow(buffer)`. Within
`session.recordComputePass(pass, callback)`, call
`record_component(device, passHandle, pipeline, ...slices)`. Supply four
handle, byte-offset and byte-size triples in frame, control, command, asset
order. Wasm offsets and sizes take JS BigInts. The application uses the same
checked group and binding values as the shader, gets both pipeline layouts,
installs the two groups and dispatches (1,1,3). The receiver opens and ends
the pass, copies the four ranges into staging, submits the encoder once,
waits for the queue and maps the result. Keep the session and buffers alive
through completion. The pass and group lookup handles expire when the
synchronous callback returns or throws. To cancel, discard the encoder.
The replay checks all input bytes with a fresh copy-only submission.

Set `VK_DRIVER_FILES` to the intended ICD. For private SDKs, set
`TOWER_SYSROOT`, `TOWER_LLVM_ROOT`, `CC`, `OBJCOPY`, `VULKAN_LOADER`,
`ATOMIC_LIBRARY`, `VK_LAYER_PATH` and the loader search path as needed.
To emit and inspect just the two modules with the installed compiler:

```bash
args=("$d/words.tower" --jobs 1 --emit shader --shader-stage compute
      --entry write_component --shader-asset component --indexed-storage 0:1
      --providers "$(dirname "$TC")/share/tower/library/graphics/providers/catalog.tower"
      --workgroup-size 2x1x1)
"$TC" "${args[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$out/module.spv"
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/module.spv"
"$SDK/bin/spirv-cross" "$out/module.spv" --reflect
"$TC" "${args[@]}" --target wasm32-unknown-unknown --webidl -o "$out/module.wgsl"
cat "$out/module.wgsl.manifest"
```

The replay verifies reflection, both manifests, and equality of the selected
Wasm and ELF shader spans with the directly emitted modules. It runs the
stock, rebound, restored and component-edited sources on the CPU and both
device backends. In the rebound case, change only the binding in
`asset_layout()` from 3 to 6. For a standalone receiver run set
`INDEXED_FRAME_EXPECT_ASSET_BINDING=6` to check the actual bind group.
The stock receiver expects binding 3.

On Vulkan, import `vulkan_component` and call
`record_component(vk_gpu_compute_pass(cmd), pipeline, layout, &sets, &frame)`
on an already recording primary outside a render pass. Prepare the pipeline
from the selected SPIR-V, and populate the two sets in group order using
`word_layout()` and `asset_layout()`. Include the command window's byte offset
in its storage descriptor. The call binds the pipeline and sets, pushes the
128-byte frame, and records the dispatch. The caller can record commands on
either side, owns the barriers and fence, and keeps the bound resources live
until the submission retires or the unsubmitted buffer is reset.

The optional final argument to the native replay captures the device storage
after a discarded dispatch. It fences the input upload independently, records
and resets the dispatch, maps the storage, then records and submits again with
the same resources. From a replay directory produced by `check.sh`:

```bash
set -eu
for v in ordinary rebound; do
    "$v/vulkan" "$v/input.bin" "$v/recovered.bin" "$v/discarded.bin"
    cmp "$v/input.bin" "$v/discarded.bin"
    cmp "$v/expected.bin" "$v/recovered.bin"
done
```

An asset store through a pointer alias and a duplicate storage coordinate
must each exit nonzero on each target and preserve the last good module
and manifest. The 3,884-byte packet contains a 128-byte frame, 12 bytes of
control, the command window and 96 bytes of asset data. Vulkan returns
3,756 bytes of storage and carries the host push input into the output
packet. WebGPU returns all 3,884 bytes including the bound uniform.

| Variant | SPIR-V SHA-256 | WGSL SHA-256 | Expected packet SHA-256 |
| --- | --- | --- | --- |
| Original and restored | `2c15e1c12e7b9069f8b0159d83232586afd9dbda508ee6db2d8b2fb73474a9ce` | `222787c45a2d8d140b024ddd3f0c61ecaf18f281a7c7f6c3cdc656c98b4f60ab` | `f9318930e2c67cfbe56a181f338e3d2a2d94c43beb065cf15632ae3905f4e84c` |
| Binding 6 | `cfa3578a90117199ca2705e1f79d577c15f23a9d0367f8691cb52f2339d6f354` | `35d21389a99d102d8c2d7abe82ab10fbfb7196255cd1e1447f8411fe19ae247d` | `f9318930e2c67cfbe56a181f338e3d2a2d94c43beb065cf15632ae3905f4e84c` |
| Component edit | `9fbd8234134a4ae0296a10dedd8291482535cd10409a989858a068d7ba33a9ff` | `c446183e4dd00f124864d44c2b8532f8e2bac32cc6ad2fda3e0add4ae821d283` | `90c59aea277ee8ba4f00a83f80a661d1bc038bb3d352c5e84dd1ce14a17f2331` |

Draw completed stock capture in `e958badb`. Application integration, NVIDIA
full-island qualification and publication belong to Draw job
`4e3d21a9-2c4d-58a3-89d7-eb54c3d060b6` on reserved slot 9. The [stock fixture packet](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/particle_setup_d219f3b7.tar.gz)
pins independent Draw inputs and expectations. This fixture qualifies the
Tower ordinary resource combination and selected compiler output on the
RTX 5060 Ti. It uses a small control window and dedicated ordinary buffers.

## Recording an active prefix

`record_component_prefix` returns the Z count it records. On WebGPU append
the requested `u32` to the four existing buffer triples. In JS this final
argument is a Number. On Vulkan pass the requested count and the three
effective descriptor ranges in bytes after the frame pointer, in control,
command, asset order. Resolve a whole-buffer range to the bytes from its
descriptor offset to the buffer end. Vulkan set handles are opaque to the
recorder. Keep the existing frame, pipeline, local size and caller-owned
completion sequence described above.

```tower
var active = record_component_prefix(vk_gpu_compute_pass(cmd), pipeline, layout,
    &sets, &frame, requested, control_bytes, command_bytes, asset_bytes);
```

The example records one dispatch of (1, 1, active), including (1, 1, 0) for
an empty prefix. It lowers an oversized request to the largest complete prefix
within all three valid bindings. Effect Z consumes control word Z, two packed
asset vectors at 2Z and 2Z+1, and writes command words 40Z+3 and 40Z+4. A
180-byte command range includes the last write of the second effect. A
176-byte range admits only the first. Command indices must fit the shader's
u32 arithmetic. Callers must also respect their device's dispatch limits.
The original Tower call and void Wasm export select three groups with the
original bindings. The original Vulkan call requires descriptors covering
all three effects.

`check.sh` includes the prefix matrix. To rerun it against its built stock
application, use a fresh output directory and the build environment above.

```bash
bash "$d/check_prefix.sh" "$out/replay/ordinary" "$out/prefix"
```

The sealed input has distinct words at every inactive destination. Requests
0, 1, 2, 3 and 4 produce the following SHA-256 values for the entire 3,884-byte
packet after fence or queue completion.

| Requested | Recorded Z | Packet SHA-256 |
| --- | ---: | --- |
| 0 | 0 | `9359c3cc31b625f97a181395a51e978895e7a52b9dd99cf2d21b9314c320b9be` |
| 1 | 1 | `e8c9072dab6577479175ea242217b8340b60e96a69ff87ff8b1ef3db116ff148` |
| 2 | 2 | `fce710a8fa7cdfad1bbf90982ee530725fd9350edff6d2e26a4c689fffc09261` |
| 3 or 4 | 3 | `f9318930e2c67cfbe56a181f338e3d2a2d94c43beb065cf15632ae3905f4e84c` |
