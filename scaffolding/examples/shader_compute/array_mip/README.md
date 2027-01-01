# Checked 2D-array compute

`select.tower` imports the attributed function in `reduce.tower` and returns
its bound symbol. The entry parameters are the global invocation X, Y and Z,
a `SampledFloat2DArray*` and a `WriteRgba32Float2DArray*`. Use the 8×8×1
workgroup profile. Bind a one-level 2D-array view of mip L at set/group 0,
binding 740, and the next level of the same image at binding 21. Both views
cover the same array layers. The package requires two texture descriptors.

The sampled view takes integer coordinates and mip zero relative to its
base level. The storage view supplies the destination width and height.
Only in-bounds XY and layers 0 through 3 reach the store. At (x,y,z) the
source reads start at (2x,2y,z) and visit top left, top right, bottom left,
bottom right. Each addition and the final multiplication act on four f32
channels. After the four loads the editable kernel uses the public functions
from `import library.float_vectors as lanes;` on its `f32_4` locals.

```tower
tl = lanes.vec_add(tl, tr);
tl = lanes.vec_add(tl, bl);
tl = lanes.vec_add(tl, br);
tl = lanes.vec_scale(tl, 0.25);
```

The [Linux x64 vector shader kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-float-vectors-8e5ef5d4-linux-x64.tar.gz)
contains the compiler and resources used for this example. Its SHA-256 is
`c5cb35a8076a12140c6ec47461ac4eda7b2b43ca195d000369538667f814d5c7`.
After extraction, run `(cd tower-linux-x64 && sha256sum -c SHA256SUMS)`
and set `TOWERC` to the absolute path of `tower-linux-x64/towerc`.

The current writer packs complete by-value lane copies. Build the compiler
from this checkout for the current checks. The ordered mip emits 3,320 bytes
of SPIR-V and 2,328 bytes of WGSL. The linked kit above reproduces the
earlier 15,612-byte and 6,519-byte modules. [Modules and device checks](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/packed_vector_copies_d570a57e.tar.gz)

The same `reduce.tower` also runs on the processor. [cpu_images.tower](cpu_images.tower)
provides the three image operations and calls that entry for every output texel and
the guard layer. The [test](reduce_test.tower), which every check runs, compares the
complete chain with the independent scalar reference. `check_resident.sh` does the
same before checking Vulkan.

`build.sh` selects Vulkan SPIR-V or browser WGSL with the normal package
driver. Both packages retain the checked entry name, device entry `main`,
workgroup size and declared resource slots in the manifest. The SPIR-V
uses four level-zero `OpImageFetch` operations, three dependent `OpFAdd`
operations, `OpVectorTimesScalar` and an `OpImageWrite`. The arithmetic
results carry `NoContraction`. The WGSL performs the three additions in
successive statements and multiplies by a bit-exact f32 quarter. WGSL
permits reassociation. The red cancellation check qualifies the tested
browser and driver. [WGSL floating-point evaluation](https://www.w3.org/TR/WGSL/#reassociation-fusion)

## Resident Vulkan application

Build the development compiler from this checkout. For the native application,
the selector in `vulkan_reduction.tower` imports `reduce as kernel` and
returns `kernel.reduce`. Its `VulkanArrayComputePackage` accessor borrows
the ELF's aligned, read-only bytes. The first three little-endian u32s are
the common descriptor group, sampled binding and storage binding. The
remaining bytes are the complete validated SPIR-V module. The selector
declares the same local size used for dispatch. Standalone `--emit shader`
and `WordComputeShader` requests still return bare shader code.

Call `prepare_reduction_in_group(device, &pipeline, max_sets, &group)` with
the physical device's `maxBoundDescriptorSets` and an empty
`CountedPipelines`. The function creates the populated descriptor layout at
the checked group, fills lower indices with an empty layout, and destroys
the shader module after pipeline creation. The caller releases the pipeline
handles with `counted_destroy_pipelines`, including after partial setup.
`bind_reduction` writes the two GENERAL views at the sampled and storage
bindings from the same immutable package.

To record outside a render pass, import `vulkan_level` and
`library.graphics.vulkan.gpu_commands as vulkan`. Pass the group returned
by setup with its pipeline, layout and descriptor set.

```tower
record_level_in_group(vulkan.vk_gpu_compute_pass(cmd), pipeline.compute,
    pipeline.layout, group, set, destination_width, destination_height, layer_count);
```

The existing `prepare_reduction` and `record_level` entry points support
callers that use set zero. The recorder binds the pipeline and set,
then dispatches the destination extent rounded up to tiles, with one Z
group per layer. These bindings become current on the borrowed command
buffer. The caller orders upload, transitions and writes between levels,
records any subsequent copies, ends and submits the buffer, waits for
completion and retires the resources. The ordinary application records
its entire chain and readback in one primary and submits it once.

With the compiler and SDK environment below, build the Vulkan application with GNU Make.

```bash
make -C "$out/site" -f "$f/Makefile" TARGET=x86_64-pc-linux-gnu API=vulkan
```

Set `VULKAN_LOADER` if the SDK's loader is outside `$SDK/lib`. Copy the
desired fixture's `initial.bin` into a fresh directory, then run
`MIP_CASE=0 "$out/site/vulkan"` there (case 1 for the layer edit, 2 for
the odd size). The executable writes the full chain to `vulkan.bin`.
For a reproducible arithmetic edit, failure, restore and file-access trace,
run the following with GNU Make, binutils, strace and the validation layer.

```bash
VK_LAYER_PATH="$SDK/share/vulkan/explicit_layer.d" bash "$f/check_resident.sh" "$out/resident-check"
```

## Reproduce

Use the repository's Linux x64 build environment with LLVM 19, a Vulkan
SDK with SPIRV-Tools, SPIRV-Cross, Khronos validation, jq, and the
hardware-capable Chromium setup documented for the grading fixture.
Set `SDK` to the SDK root and select the intended physical ICD. From the
checkout root run the following in Bash.

```bash
set -euo pipefail
S="$PWD/scaffolding"
f="$S/examples/shader_compute/array_mip"
out="$PWD/build/array_mip"
mkdir -p "$out/site"
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/tower"
bash "$f/build.sh" "$out/site"
bash "$f/check.sh" "$out/site"
make -C "$out/site" -f "$f/Makefile" TARGET=x86_64-pc-linux-gnu API=vulkan
"$TOWERC" "$f/oracle.tower" --target x86_64-pc-linux-gnu --jobs 1 \
    --foundation "$S/foundation.tower" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" \
    --sysroot "${TOWER_SYSROOT:-/}" --depfile "$out/site/oracle.d" -o "$out/site/oracle"
make -C "$out/site" -f "$f/Makefile" TARGET=wasm32-unknown-unknown mip.wasm
cp "$f/webgpu.mjs" playground/src/{graphics-imports,host-bytes}.mjs "$out/site/"
touch "$out/site/index.html"
(cd "$out/site" && VK_LAYER_PATH="$SDK/share/vulkan/explicit_layer.d" bash "$f/native.sh")
python3 -m http.server 19762 --directory "$out/site" --bind 127.0.0.1 > "$out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
node "$S/examples/shader_package/grading/browser_check.mjs" http://127.0.0.1:19762/ "$out/webgpu.json"
```

The Vulkan fixture retains the views, descriptor sets, pools, buffers,
pipeline and device through fence completion. It synchronizes upload,
successive dispatches, copy and host access, then maps the full chain.
WebGPU uses the same device and queue through all passes, awaits completion
and maps each padded readback. The comparison strips only row padding.
Both exercise five layers at every level, including the original upload.
The shader itself runs unchanged in all three cases.

| Bounded input | Checked shape | SHA-256 of the entire expected readback |
| --- | --- | --- |
| Stock | 128×128, seven reductions, five layers | `9fd33fffd40f57928fa1a5594c72aab03cdabd61ca2075e32c70e7c470c29e64` |
| Layer 2 increased by 8 | Same | `bbbe4be047161f71e5b4d311e77acf4b404f28862e6ad1ef32f2ab6e2cff1826` |
| Odd | 19×15 to 9×7, five layers | `33f49ad8f4c36a6b66f5a8eba1def01b351099e4ecd3b448cef60103f2b787e1` |

The first red footprint contains [33554432, 1, -33554432, 1].
The first stored red word is `0x3e800000` in all three cases. A pairwise
sum gives zero. The guard layer stays at -12345. The offline checks also
rename and relocate the selected kernel, validate the resulting resource
slots, refuse swapped resource types and colliding bindings, and verify
the last good payload and manifest after each rejection and restoration.

The bounded seed and shader sources are in Tower. Draw shipped the original
program at `06ea8951355614a640dbd156e695d18447255e31`; its independent
v2 oracle at `02855a9ac45ec7558f803bf0efc0958fe8fce374` has a first
64×64×4 output SHA-256 of
`e8d9903390b6473ec7b83de2a458b8dc648f614185007bcc45f852ef91366d44`.
The original v1 seed yields
`84d908ea60d2baf07e14481e2a7470ac9d07fc2ea41b66d32d7ea1db86c1c9b8`.
Full Draw fixture equivalence remains open. Prior Intel D3D12 and NVIDIA
driver-module receipts belong to Draw. [Pinned water-mip journal](https://github.com/TrevorSundberg/tower/blob/1b6c4f4d77/docs/temporal-opcode-research-journal.md#water-mip-reduction-order)

## Resident WebGPU application

`browser.tower` selects `kernel.reduce` and requests a
`WebGpuArrayComputePackage`. In one guest compile, the compiler resolves
the selector, checks its workgroup and the nominal sampled and storage array
parameters, and emits WGSL. The package starts with four little-endian u32
fields for the common group, sampled slot, storage slot and WGSL offset.
The NUL-terminated SHA-256 hex digest follows the header, then the WGSL.
The linked package lives in immutable, four-byte-aligned Wasm data.

At execution, `create_module(device)` passes the WGSL range to the provider
on the caller's device. The browser checks the range against guest memory
before decoding it and verifies its digest before requesting the pipeline.
Standalone shader emission still writes the shader and its resource manifest.
GNU Make needs only the two-import root in `.mip/` to build the application.
Install `mip.wasm`, `webgpu.mjs`, `graphics-imports.mjs` and `host-bytes.mjs`
together. The fixture also reads its input and CPU
expectation files.

For each caller-opened compute pass, `record_selected_level` receives the
pipeline, adjacent view handles and destination extent. It calls the
existing explicit-slot `record_level` entry using the installed layout.
Tower binds the previous and next single-mip array views and dispatches
ceil(width/8) × ceil(height/8) × layers for the destination extent. The caller
ends the pass, finishes and submits the encoder, awaits completion and maps
each level before destroying the texture and readback buffers.

Use the development compiler built above and its installed resources. To
replay an older installed SDK, pair its executable and resources with the
selector and kernel at its source revision. The Linux WebGPU SDK at
`5c16614936eb2f0841c9061409005128377597f0` and the two-plane SDK at
`d9ac76da9f6b4edae38d47bc425ac7731a4a7f62` both reproduced the same
two modules and manifests with their original calls. Extract the matching
source with `git archive REV scaffolding/examples/shader_compute/array_mip`.
Set `--foundation` and `--providers` to the files beneath the installed
`share/tower` directory. The previous array SDK archive SHA-256 is
`3e052d052ad7939990500dd2fd3d1ff8ce5451c089afc304fa1b167700029ca7`.
[Linux WebGPU development kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-array-mip-webgpu-5c166149-linux-x64.tar.gz)

```bash
f="$PWD/scaffolding/examples/shader_compute/array_mip"
mkdir -p build/mip_webgpu
make -C build/mip_webgpu -f "$f/Makefile" TARGET=wasm32-unknown-unknown
```

To repeat the device qualification, extract the sealed a7c95aa1 archive
(`2ecbafa53e9dbc5ab4c9453ad9c4902ecb130408fe5d4151aff56466fd2572fe`)
and verify its `SHA256SUMS`. Set `ref` to the extracted root. The
assignment's verified member directory also supplies the required files.
Install the locked Playground Playwright dependencies and use a Chromium
build with physical WebGPU support. Host 9 used Playwright's Chromium
headless shell with the system NVIDIA ICD.

```bash
bash "$f/check_browser.sh" "$ref" "$PWD/build/mip_webgpu/qualification"
```

The script builds stock, changes the quarter in the imported function to an
eighth, rejects colliding bindings, then restores stock. A rejected build
must preserve the previous Wasm and depfile. Each successful run uses the
ordinary browser GPU import on a borrowed device. The observer compares the
descriptor text at `GPUDevice.createShaderModule` with the guest span, the
Wasm file and the independently emitted WGSL with its pinned digest. The fixture maps every level after queue
completion, writes a tightly packed chain per input, and compares it with
the corresponding CPU file. Each `device.json` records the adapter, driver,
source range, level and fifth-layer hashes, and count of checked copy-padding
bytes. Padding starts at 0xa5. Texture stores address only layers 0–3 of
destination mips. Mip zero is uploaded and the fifth layer remains guarded.

Use the same native toolchain settings with
`bash "$f/check_canonical.sh" "$PWD/build/mip_canonical"` to check the
canonical Foundation kernel from the packed-copy evidence archive. Use a new
output directory. The check compares the executable's SPIR-V section with
standalone emission, changes the imported scale, checks failure preservation
on a binding collision, then restores the original executable.

For the WebIDL application with the same canonical supplier, use the Linux
development kit and physical Chromium configuration above. Put LLVM 19
`clang` and `wasm-ld` on PATH. From the checkout root run

```bash
m=$PWD/scaffolding/examples/shader_compute/array_mip
bash "$m/check_canonical_browser.sh" "$PWD/build/mip_canonical_webidl"
```

The script verifies the 79-member WebIDL packet from `fd1e3a70` and its
two canonical shader references. It rebuilds the quarter CPU chains with
`oracle.tower`, verifies their pinned digests, and reads the eighth uploads
and expectations from the packet. For the quarter, one-eighth edit, 13/9 binding edit and
quarter restoration, the receiver compares the submitted shader with the
Wasm span and direct emission, checks each actual pipeline, binding, mip
view handle and dispatch, and saves all three fully mapped chains. Its
installation directory contains only the Wasm and three JavaScript modules.
The receiver asserts the complete HTTP request list. The standalone shader
and manifest stay on the test runner's side. The discard run
ends the recorded passes and submits copies on a fresh encoder. All mapped
bytes must match the initial uploads. A colliding binding must still fail
and preserve the last accepted Wasm and depfile. The restored Wasm and
depfile must reproduce the quarter build. [Canonical fixture packet](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/canonical_mip_webidl_6e15b176.tar.gz)
