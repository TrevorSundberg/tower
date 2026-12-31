# Package Tower shader stages

The compiler builds each checked shader entry for an application triple and
graphics provider, on Windows, Linux and macOS. The default compute project uses logical module
`count`, Tower export `vertex_count` and device entry `main` throughout.
The function transforms one u32 in group 0, binding 0 per invocation.
Each stage has a raw device artifact and a sibling manifest.

## Build a stage

Run from the repository root. The commands below are for Linux. On another
system, `TC` is the compiler for that system. Keep its adjacent resources
with it.

```sh
bash playground/scripts/build_linux_x64.sh build/shader-compiler
TC="$PWD/build/shader-compiler/tower"
STAGE=scaffolding/examples/shader_indirect/shaders/count.tower
CATALOG=scaffolding/library/graphics/providers/catalog.tower
mkdir -p build/stages/{wasm32-unknown-unknown/webgpu_browser,x86_64-pc-linux-gnu/vulkan}
WEB=build/stages/wasm32-unknown-unknown/webgpu_browser/count.wgsl
VK=build/stages/x86_64-pc-linux-gnu/vulkan/count.spv

"$TC" "$STAGE" --emit shader --target wasm32-unknown-unknown --providers "$CATALOG" --webidl \
  --shader-asset count --shader-stage compute --entry vertex_count --depfile "$WEB.d" -o "$WEB"

"$TC" "$STAGE" --emit shader --target x86_64-pc-linux-gnu --providers "$CATALOG" --api vulkan \
  --shader-tools /usr --shader-asset count --shader-stage compute --entry vertex_count --depfile "$VK.d" -o "$VK"
/usr/bin/spirv-val --target-env vulkan1.1 "$VK"
```

`--shader-tools` names the root of an SDK for the computer that compiles. The
Vulkan command expects `bin/spirv-as` and `bin/spirv-val` there, with `.exe`
on Windows. The compiler uses its browser
WGSL writer directly for WebIDL. Both paths require a `.tower` source.
The depfile records resolved shader and catalog imports, the selected provider,
the compiler and the tools used. Supply the full invocation and the contents
of those dependencies as the action key in a content-addressed build cache.
Ninja tracks recipe changes and uses the depfile for file dependencies.

| Application and provider | Device file and finalization |
| --- | --- |
| Wasm32 WebIDL, `webgpu_browser` | `.wgsl`, profile `tw_llvm_wgsl-v1`. The checked body goes to the same writer as the browser reactor. |
| Desktop, `vulkan` | `.spv`, SPIR-V 1.3. Both SPIRV-Tools commands use `--target-env vulkan1.1`. |
| Windows x64, `d3d12` | `.dxil`, shader model 6.0. SPIRV-Cross translates validated Vulkan output with HLSL model 50 for scalar words and 51 for indexed register spaces. DXC runs `-T cs_6_0 -E main` for compute, `vs_6_0` for vertices and `ps_6_0` for fragments. DXV validates each container. Graphics packages also require `lib/libdxil.so`. The loader checks the DXIL program part and compute profile, plus the single raw UAV range in PSV0 for indexed packages. The SDK additionally supplies `bin/spirv-cross`, `bin/dxc`, `bin/dxv` and `lib/libdxcompiler.so`. On Windows Microsoft's libraries are `bin/dxcompiler.dll` and `bin/dxil.dll`. Microsoft publishes DXC for Windows and for Linux x64 only. The existing Windows FXC sample has its own SM5 DXBC contract. |
| Apple arm64, `metal` | Scalar compute for `arm64-apple-macos11` prepares `.metal` with `--metal-translator` and the SPIRV-Tools SDK. The prepared-source receipt identifies the expected metallib. Requesting `.metallib` on Linux reports the missing Apple SDK finalizer. [Two-host recipe](../shader_compute/static_metal/README.md) |

Vulkan and WebIDL WebGPU also accept `--workgroup-size 8x8x1` for the checked word transform. The indexed and D3D12 compute profiles require a scalar workgroup. Both smooth and flat graphics stages use `workgroup=none`. The existing
`--target vulkan1.1` and `--target webgpu-spirv` commands retain their stage and
entry rules. The provider catalog diagnoses ambiguous desktop selections and
unavailable target/provider combinations. Desktop `webgpu_native` has no
package profile in this slice.

## Check the D3D12 perspective package

Use the SPIRV-Tools 2023.1 assembler and validator, Debian SPIRV-Cross
1.3.239.0 and the Linux DXC v1.8.2505.1 SDK used by the Windows tooling
recipe. Set `SDK` to that SDK root and `TC` to the compiler built with
`playground/scripts/build_linux_x64.sh`. The Linux application build also uses
Clang 19, Debian's x86-64 MinGW-w64 binutils and import libraries. The default
import root is `/usr/x86_64-w64-mingw32`. For an extracted toolchain, add
`-DMINGW_ROOT="$SYSROOT/usr/x86_64-w64-mingw32" -DAPP_SYSROOT="$SYSROOT"`
and put the tools on PATH.

```sh
cmake -S scaffolding/examples/shader_package -B build/perspective-d3d12 -G Ninja \
  -DTOWERC="$TC" -DAPP_TARGET=x86_64-pc-windows-msvc -DPROVIDER=d3d12 \
  -DSCENE=perspective -DSHADER_TOOLS="$SDK"
cmake --build build/perspective-d3d12
cmake --build build/perspective-d3d12 --target check_perspective_dxil
cmake --install build/perspective-d3d12 --prefix "$PWD/build/stages"
```

The default build resolves the imported `perspective` and `pixel` functions
through the target/provider selector. It links their signed DXIL into the
read-only PE sections `.towerVS` and `.towerPS`. A host Tower verifier reads
the linked extents and checks both full compiler receipts, including the
interface and byte digest. The installed `bin/perspective.exe` uses the
bounded spans at its existing pipeline request. The frame owns the resulting
PSO after both shader owners are released.

Copy just `perspective.exe` to an empty directory on Windows. From that
directory run the following in PowerShell (use `warp` for the software adapter).

```powershell
$env:TOWER_D3D12_ADAPTER = 'hardware'
$env:TOWER_D3D12_PERSPECTIVE = 'original'
.\perspective.exe
if ($LASTEXITCODE) { throw "Perspective draw failed ($LASTEXITCODE)" }
Get-FileHash d3d12_sample.rgba
```

The stock result reports fence 1 and 2,048 matched pixels. To test dependency
tracking in a disposable checkout, change `return *input;` to
`return *input * 0.75;` in `scaffolding/examples/shader_vertex_color/smooth_fragment.tower`
and repeat the ordinary build. Run the new PE with
`TOWER_D3D12_PERSPECTIVE=three_quarters`. Restore the helper and repeat with
`original`. Each immediate follow-up build should report no work. The
optional `check_perspective_dxil` target compares the stock stages and receipts
with the PR 12 reference and applies to the stock and restored builds.

The first stream is a signed 16-bit coordinate pair and the second is a
32-bit float. Both advance four bytes per vertex. The vertex export
`perspective` writes clip position and one perspective-interpolated float
at location zero. The fragment export `pixel` writes color target zero.
Both stages are resource-free. To exercise the existing resident frame
fixture, copy the installed `vertex.dxil` and `fragment.dxil` to its working
directory as `vertex.cso` and `fragment.cso`, respectively.
[Resident frame commands](../../library/graphics/d3d12/README.md#perspective-pipelines-from-resident-dxil)

## Install and load a project

The example CMake project uses Ninja, compiles the application separately, and
installs just its selected files. Use an installed Vulkan loader for the Linux
example. Set `VULKAN_LOADER` to its absolute library path and `APP_SYSROOT` to
the application sysroot when building with an extracted Linux SDK.

```sh
PROJECT=scaffolding/examples/shader_package
PREFIX="$PWD/build/shader-install"

cmake -S "$PROJECT" -B build/count-web -G Ninja -DTOWERC="$TC" -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build build/count-web
cmake --install build/count-web
python3 -m http.server 8080 --bind 127.0.0.1 --directory "$PREFIX/wasm32-unknown-unknown/webgpu_browser"
```

Open the loopback origin in a WebGPU browser. The build pins the compiler-generated manifest SHA-256 in the Wasm guest. The guest verifies the
fetched byte ranges before the host requests an adapter. A successful load
reports the created compute pipeline and adapter. For Linux Vulkan use the
same stage declaration and SDK as the direct CLI example.

```sh
cmake -S "$PROJECT" -B build/count-linux -G Ninja -DTOWERC="$TC" -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DAPP_TARGET=x86_64-pc-linux-gnu -DPROVIDER=vulkan -DSHADER_TOOLS=/usr
cmake --build build/count-linux
cmake --install build/count-linux
(cd "$PREFIX/x86_64-pc-linux-gnu/vulkan" && ./load_count)
```

The Linux sample reports the physical device and driver, creates the shader
module and compute pipeline, then destroys them. The sample uses the existing
Vulkan 1.3 device-inspection helper. These examples exercise package loading
and pipeline creation. They issue no draw or dispatch.

For Windows, configure two build directories with the same
`-DAPP_TARGET=x86_64-pc-windows-msvc` and choose `-DPROVIDER=vulkan` or
`-DPROVIDER=d3d12`. Point `SHADER_TOOLS` at the corresponding installed SDK.
Both builds can install into the same prefix. Each installs only the stage
and manifest under its own triple and provider.

For a D3D12 perspective draw, the existing Windows sample loads optimized
FXC DXBC with entry `main`. It pairs the `vs_5_0` vertex with a `ps_5_0`
fragment. The edited draw keeps the vertex and selects the
`three_quarter/fragment.cso` variant. Windows tooling verified both pairs
and restoration on WARP. The compute project above requires DXIL
`cs_6_0`. The [pinned count dispatch](../../library/graphics/d3d12/README.md#pinned-dxil-count-dispatch) exercises this package in the Windows tooling job.
[Artifact hashes and WARP pixel results](https://github.com/TrevorSundberg/tower/blob/5fa8ba3b542bd9e2c5ecef0f242465269ca1c6aa/docs/temporal-opcode-research-journal.md#native-d3d12-perspective-readback-and-shader-package)

To exercise an edit, configure with `-DSTAGE_SOURCE=/absolute/path/to/count.tower`.
Change the multiplier from 3 to 5 and rebuild. The selected artifact and its
digest change. The subsequent invocation of `cmake --build` should be clean.
Restoring the original source reproduces the original device bytes.

## Build and draw a perspective pair

Select `SCENE=perspective` for `smooth_vertex.perspective` and
`smooth_fragment.pixel`. Select `SCENE=three_quarter` to pair the same
vertex with `literal_factors.three_quarters`. Both stages export device
entry `main`. The inputs live in [shader_vertex_color](../shader_vertex_color).
The Vulkan and browser projects use these same Tower files.

```bash
TC="$PWD/build/shader-compiler/tower"
PROJECT=scaffolding/examples/shader_package
PREFIX="$PWD/build/perspective-install"
for scene in perspective three_quarter; do
  for row in 'x86_64-pc-linux-gnu vulkan' 'x86_64-pc-windows-msvc vulkan' 'wasm32-unknown-unknown webgpu_browser'; do
    read -r triple api <<< "$row"
    b="build/project-$triple-$scene"
    cmake -S "$PROJECT" -B "$b" -G Ninja -DTOWERC="$TC" -DAPP_TARGET="$triple" \
      -DPROVIDER="$api" -DSCENE="$scene" -DSHADER_TOOLS=/usr -DCMAKE_INSTALL_PREFIX="$PREFIX"
    cmake --build "$b" && cmake --install "$b" && cmake --build "$b"
  done
  (cd "$PREFIX/x86_64-pc-linux-gnu/vulkan/$scene" && ./draw)
done
python3 -m http.server 8080 --bind 127.0.0.1 --directory "$PREFIX/wasm32-unknown-unknown/webgpu_browser"
```

The Windows Vulkan installation contains the stage pair for an application
to consume. The Linux installation includes a draw executable. Open
`/perspective/` or `/three_quarter/` on the loopback server to display the
64×32 frame. The browser verifies both packaged stages, then runs the
[same Tower application as the Playground](../shader_vertex_color/webgpu/perspective/main.tower)
in `draw.wasm`. Tower sets the vertex streams, encodes the draw and submits
it through the build-selected WebGPU provider. The page supplies the
Playground's WebIDL bindings and displays the completed bitmap.
Linux records two frames and changes the second vertex's red input for the
second draw. The four first-frame probe reds are 29/60/34/58 and 22/45/26/44.
The [Tower pixel checker](../native_metal/check_pixels.tower) checks the
entire first-frame capture with arguments `perspective` or
`perspective --three-quarter` and RGBA bytes on stdin.

Each graphics receipt records the actual Tower entry, device entry, stage,
layout, inter-stage interface, `workgroup=none`, specialization and raw
digest. Both inputs use vertex step mode, offset zero and a four-byte stride.
Buffer 0 supplies `sint16x2` at location 0 and buffer 1 supplies `float32`
at location 1. The vertex writes clip position and one perspective-interpolated
f32 at location 0. The fragment reads it and writes a vec4 at color 0 in an
RGBA8 UNORM attachment. The WebIDL vertex inverts clip Y to match the Vulkan
positive-height viewport. Each consumer binds both trusted receipt pins and
validates the exact borrowed bytes before its first GPU call.

For an incremental check, copy `smooth_fragment.tower` and configure a
`perspective` build using `-DFRAGMENT_SOURCE=/absolute/path/to/the/copy.tower`.
Change `return *input;` to `return *input * 0.75;`. A verbose build runs the
fragment command and updates the application's pin. The vertex file and its
receipt keep their timestamps. The fragment device bytes match the named
three-quarter stage while its receipt still names the export `pixel`.
The following build is clean. `cmake --build "$b" --clean-first` reproduces
the edited files. The Linux sample saves both frames before checking its
configured scene, so the original oracle reports 22 at its first expected
29 probe after this edit. Restoring the source reproduces the original pair.

The Windows resident perspective fixture accepts the SM6 DXIL pair from the
Linux project command. The native Windows FXC recipe also builds its SM5 DXBC
fixtures.
The Linux package command can also emit D3D12 SM6 graphics stages. The
fractional instance fixture uses zero vertex streams and a flat uint at location 15.
[Package and run the DXIL pair](../shader_indirect/clip/d3d12.md).
On macOS the Apple toolchain finalizes MSL into SDK-specific libraries.
The checked artifacts and their pixel receipts are described in the
[Windows qualification](../../../docs/temporal-opcode-research-journal.md#native-d3d12-perspective-readback-and-shader-package)
and the [Metal SDK recipe](../native_metal/README.md#native-acceptance).

See the [installed grid replay](../shader_compute/grid/README.md#replay-the-installed-grid-package) for shape-only rebuilds, the Vulkan manifest gate and the browser dispatch loader.

## Create a WebGPU shader from resident code

Pass the checked package's code allocation, capacity, offset, byte count,
format, stage, device entry and graphics interface in a
`GpuGraphicsShaderInput`. Its Vulkan spelling is `VkGraphicsShaderInput`.
The frame-scoped `browser_gpu_shader_memory` returns a module suitable for the
ordinary `gpu_render_pipeline` call. The producer owns the code and may reuse
its allocation as soon as the constructor returns.

For replacement, zero-initialize a `BrowserPipelineSlot`. A non-null return
from `browser_request_replacement` describes a refusal before a request was
queued. After a successful request, poll `browser_finish_replacement` on
subsequent browser turns. On acceptance, bind `slot.active` in the next draw.
On rejection the UTF-8 diagnostic goes into the caller's buffer and the
previous pipeline remains available. Use one slot per device and call
`browser_dispose_pipeline_slot` before closing the device.

Build the [qualification guest](resident_browser.tower) from the repository root.

```sh
bootstrap/linux-x64/tower scaffolding/examples/shader_package/resident_browser.tower \
  --foundation scaffolding/foundation.tower --target wasm32-unknown-unknown \
  --jobs 1 -o /tmp/resident.wasm
```

Use the original and edited packages described above. With the direct provider
open on an empty asset list, call `tower_main` and copy vertex, original
fragment and edited fragment into the three spans returned by
`resident_reserve(0..2, size)`. Call `resident_tick(true)` once per browser
turn until it returns true. Save all three presentations, call `resident_close`
and await the provider's `finish`. The first image matches the original
perspective reference. The next two match the edited reference, including the
draw after rejection. The [device report](../../../docs/temporal-opcode-research-journal.md#webgpu-replacement-from-resident-tower-shader-code-on-host-11)
identifies the captures, browser transport and observer commands.

### sRGB color attachments on a browser canvas

Pass `GpuRgba8UnormSrgb` or `GpuBgra8UnormSrgb` to `gpu_begin_frame`.
Both take linear RGBA fragment output. The frame texture and its default
view have the requested sRGB format, as does the resident pipeline. On
presentation the provider copies the encoded texels to an opaque canvas
configured with the matching `rgba8unorm` or `bgra8unorm` base. The canvas
is a copy destination, so it needs no alternate view. This preserves the
frame texture while an asynchronous replacement is pending. The existing
`GpuRgba8Unorm` value 1 selects linear storage. Other providers validate
their own supported formats. [WebGPU texture copy compatibility](https://www.w3.org/TR/webgpu/#copy-compatible)

The sample selects the existing position-only `triangle.vertex` and the
two-column `columns.columns` through separate checked function selectors.
The latter takes integer pixel coordinates and a pointer to the library's
nominal `FragmentColor`. Each returning path writes four independent linear
f32 channels. The supported channel expressions are f32 literals and copies
of initialized scalar bindings. Ordered u32 comparisons choose returning
paths. Formats apply transfer and storage order after the fragment runs.

From the repository root, build the Linux development driver and use GNU
Make 4.3 or later in a private directory. Set `SDK` to the SPIRV-Tools
installation prefix and `SYSROOT` to the Linux linker sysroot.

```sh
sample="$PWD/scaffolding/examples/shader_package"
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
tc="$out/compiler/tower"
make -C "$out" -f "$sample/color/Makefile" TOWERC="$tc" CC=clang \
  SYSROOT="${SYSROOT:-/}" SDK="${SDK:-/usr}" all wgsl vulkan
"${SDK:-/usr}/bin/spirv-val" --target-env vulkan1.1 "$out/vertex.spv"
"${SDK:-/usr}/bin/spirv-val" --target-env vulkan1.1 "$out/fragment.spv"
"$tc" --test "$sample/color/columns_test.tower" --foundation scaffolding/foundation.tower --jobs 1
echo '<!doctype html><title>Color check</title><body></body>' > "$out/color.html"
python3 -m http.server 18494 --bind 127.0.0.1 --directory "$out" &
server=$!
trap 'kill "$server"' EXIT
node "$sample/check_resident_color.mjs" http://127.0.0.1:18494/color.html \
  "$out/reference.wasm" "$out/results" "$out/vertex.wgsl" "$out/fragment.wgsl"
```

The default build compiles `color/app.tower` with the WebIDL WebGPU provider.
The browser guest and the Linux Vulkan executable import the same two
artifact requests from `color/stages.tower`. Each accessor supplies the
length and address of its compiled shader. The guest keeps its descriptors
alive across the asynchronous replacement and submits both WGSL spans from
Wasm memory. The optional `wgsl` and `vulkan` targets emit standalone
reference products and manifests. The observer compares the guest spans
and device modules with those reference files. Serve only the Wasm, HTML,
`graphics-imports.mjs` and `host-bytes.mjs` to exercise the runtime.
For an edit trial, change left blue from `0.078125` to `0.1875`, run the
same Make command, and compile a private copy of `color_reference.tower`
with its left-blue fraction changed from `5.0 / 64.0` to `3.0 / 16.0`.
Pass that reference Wasm to the observer. Restore the shader source, rebuild
and repeat with the original reference.

Set `CHROMIUM` to the installed Chromium executable and install the
Playground's locked Playwright dependencies. The observer checks the
device's shader text against each guest span, captures both raw readbacks
and screenshots, and checks the raw integer-output rejection between them.
Stored sRGB logical RGBA must be `89 f8 4f 60` and `0a 78 63 9f`. BGRA
exchanges the first and third stored lanes. The opaque canvas uses alpha
255 for both pixels. The edit changes the left blue code from 20 to 48 in
linear storage and from 79 to 120 in sRGB storage.
[Device results](../../../docs/temporal-opcode-research-journal.md#checked-color-stages-for-the-resident-srgb-sample)

## Build and draw a flat u32 pair

Configure the same project with `-DSCENE=flat`. The default sources are
`shader_indirect/shaders/location_vertex.tower` and `location_fragment.tower`.
Both import the canonical `flat_location` attribute and select location 15.
The vertex reads the vertex and instance indices with zero vertex streams.
The fragment consumes one flat u32 at the vertex output location and writes
RGBA8 at attachment zero. The device entries are `vs` and `fs` on WebGPU and
`main` on Vulkan.

```bash
TC="$PWD/build/shader-compiler/tower"
PROJECT=scaffolding/examples/shader_package
PREFIX="$PWD/build/flat-install"
for row in 'x86_64-pc-linux-gnu vulkan' 'wasm32-unknown-unknown webgpu_browser'; do
  read -r triple api <<< "$row"
  b="build/flat-$triple"
  cmake -S "$PROJECT" -B "$b" -G Ninja -DTOWERC="$TC" -DAPP_TARGET="$triple" \
    -DPROVIDER="$api" -DSCENE=flat -DSHADER_TOOLS=/usr -DCMAKE_INSTALL_PREFIX="$PREFIX"
  cmake --build "$b" && cmake --install "$b"
done
(cd "$PREFIX/x86_64-pc-linux-gnu/vulkan/flat" && ./draw && sha256sum one.rgba three.rgba)
python3 -m http.server 8080 --bind 127.0.0.1 --directory "$PREFIX/wasm32-unknown-unknown/webgpu_browser"
```

Open `/flat/?instances=1` or `/flat/?instances=3`. Each frame contains
520 direct draws in two scissored panels, including first vertices 0 and 4
and first instances 0 and 7. The tight 720×450 RGBA8 hashes are
`b847f63d2374096ad5ab84c2850ce000f44b7c1dab38903fe8163b39cbf9b70c`
and `e87c09d7a448c5b095a9a9c457eb12b7e279186f5fc8751d1869bc917be77d49`.

To exercise location zero, point `VERTEX_SOURCE` and `FRAGMENT_SOURCE` at
editable copies of the two Tower files and change both attributes to
`[flat_location(0)]`. Rebuild and reinstall. The frame hashes stay the same.
Changing only the fragment produces two individually pinned stages with
incompatible locations. Both installed loaders check each stage against
the vertex's checked location before requesting a device.

## Manifest and lifetime

`count.wgsl.manifest` and its Vulkan and D3D12 counterparts use canonical
UTF-8 lines with LF endings. The first line is `tower.shader.v1`. The ordered
fields are `target`, `provider`, `api`, `format`, `profile`, `environment`,
`module`, `entry`, `deviceEntry`, `stage`, `layout`, `workgroup`,
`specialization` and `sha256`. The scalar layout is
`storage-rw-u32,group0,binding0,stride4`, with workgroup `1,1,1` and
specialization `none`. The [indexed compute profile](../shader_compute/indexed/README.md)
uses target-supplied coordinates in the same layout and adds `addressing=indexed`
immediately after it. The lowercase digest covers the raw device bytes.

The build embeds the manifest SHA-256 in each consumer. The compute loader calls
`shader_workgroup_matches` with its expected stage, local dimensions, embedded
pin and the two file ranges. Existing scalar consumers can call `shader_asset_matches`. Replacing both the manifest and device file fails the
installed application’s pin. A true result admits those same borrowed device bytes. Keep both
buffers live during verification and the shader bytes live until device
creation consumes them. The consumer executable is the trust root for that installation. Editable browser projects continue to use their compiler and
release-pinned receipts. [Browser shader packages](../../../playground/src/shader-package.mjs)

Run the portable manifest regression from the checkout.

```sh
"$TC" --test scaffolding/library/graphics/shader_package_test.tower \
  --foundation scaffolding/foundation.tower --jobs 1 --test-details
```

### Native readback of the checked color stages

On x86-64 Linux, build the compiler from this checkout. The native target
compiles `color/native.tower` once. Its shared selectors in `color/stages.tower` return the imported
`triangle.vertex` and `color.columns`. Each uses the generic target-artifact
attribute with its stage and interface. The build selects Linux and the Vulkan
provider. Both accessors and both SPIR-V modules live in the executable.
The Vulkan SDK supplies SPIRV-Tools, the loader and the Khronos validation
layer. Node runs the Tower Wasm pixel reference. Set `SDK` to the absolute
SDK path and `VK_DRIVER_FILES` to the intended ICD manifest.

```sh
unset TOWER_BOOTSTRAP_COMPILER
bash playground/scripts/build_linux_x64.sh build/color-compiler
TOWERC="$PWD/build/color-compiler/tower"
rules="$PWD/scaffolding/examples/shader_package/color/Makefile"
mkdir -p build/color-native
make -C build/color-native -j1 -f "$rules" TOWERC="$TOWERC" SDK="$SDK" \
  VULKAN_LOADER="$SDK/lib/libvulkan.so.1" CC=clang check-native
```

Set `SYSROOT` and `ATOMIC_LIBRARY` when the host uses a separate link
sysroot. `make vulkan` still emits the standalone modules and their
manifests. The native application wraps its accessor results in bounded
`GpuGraphicsShaderInput` values and borrows them through module creation. Each frame borrows the same selected physical device and
graphics queue. Set `VK_DRIVER_FILES` to select the ICD. The runner prints
the actual device, driver and optimal-tiling feature masks.

The host sets `VkGpuFrame.offscreen` and supplies a pixel callback.
`gpu_begin_frame` checks the requested format and image capabilities and
owns a fresh, single-sample color attachment. A completed render pass
followed by `gpu_submit` copies tightly packed rows and waits for a fence
before mapping. The callback borrows the bytes only through return. The
frame releases the image and staging allocation after the callback.
Window callers use their acquired image and `gpu_present` as before.

The runner requests Vulkan formats 37, 43 and 50 and writes their raw
stored bytes to `rgba8unorm.bin`, `rgba8unorm-srgb.bin` and
`bgra8unorm-srgb.bin`. It reports an unavailable format and returns
failure if any required arm is missing. In each frame the provider rejects
an extra vertex stream before the driver creates a replacement pipeline.
The runner binds the accepted zero-stream pipeline for the draw. For a
sealed browser receipt, add its directory as the final argument to
`color/check_native.mjs reference.wasm CAPTURES BROWSER_RECEIPT`. This
also checks the browser's two mapped textures and logical opaque pixels.

To replay the two-target import regression, extract the PR 96 evidence packet
(SHA-256 `9e2ab3c1fe4ef2a12a3101427f21b63792f2724475a69313b46a112cdd58e9eb`).
With the same SDK, loader and validation environment as above, run

```sh
(cd "$PR96" && sha256sum --quiet --strict -c SHA256SUMS)
TOWERC="$TOWERC" SDK="$SDK" CC=clang \
  scaffolding/examples/shader_package/color/check_imports.sh "$PR96"
```

Export `SYSROOT`, `VULKAN_LOADER` and `ATOMIC_LIBRARY` for a private
installation. The check edits only the fragment in a private source tree,
compares each linked pair and all six mapped images with the retained
products, and runs both Tower CPU oracles. A wrong-stage build must fail
for both targets and preserve the edited Wasm, ELF and their depfiles. Restoring
the original sources must reproduce both original applications and leave Make clean.

### Run the perspective stages embedded in a Wasm guest

On Linux x86-64 with GNU Make 4.3+, clang/lld and LLVM 19.1.7, run these
commands from the repository root. The pinned selector-capable SDK keeps its
resources beside the executable. Set `SYSROOT` for an extracted Linux sysroot.

```sh
root=$PWD
mkdir -p build/resident_graphics && cd build/resident_graphics
archive="$root/distributions/tower-linux-x64-0323b8ae.tar.gz"
echo "adbcc68cc67e7994a4b2088005bc707691192b4efbc489cae4b3e24211b64269  $archive" | sha256sum -c -
tar xf "$archive" && (cd tower-linux-x64 && sha256sum -c SHA256SUMS)
make -f "$root/scaffolding/examples/shader_package/static/Makefile" CC=clang
python3 -m http.server 8000 --bind 127.0.0.1 --directory site
```

Open `http://127.0.0.1:8000/` in a WebGPU browser. The build resolves
the [three selectors](static/select.tower) against the ordinary Tower graphics
sources. Each stage depfile includes its imported sources and provider.
The [packager](static/embed.tower) reconstructs the canonical perspective
receipt from the requested export, checked bytes and graphics layout. Only a
complete receipt match produces the typed input module. Its code span excludes
the literal terminator. The [guest](static/app.tower) borrows the three stages
after module initialization and retains their storage across replacement.

The page requests the application Wasm and its WebGPU bridge. The guest
submits four 64×32 RGBA8 frames on one device. It draws the original and
0.75-scale fragment, draws with the edited pipeline again after device
rejection of a truncated fragment, then installs the original and draws
the restored frame. The page displays the final bitmap after queue completion.
The shader products, their receipts and the guest LLVM IR remain in the
private build directory. Serve only its `site` subdirectory.

## Use a caller-owned WebGPU device and bindings

A WebIDL application in the same browser realm can open a resident session
on its existing device with
`await openBorrowedGraphics(device, compiledShaders = [])` from
`graphics-imports.mjs`. Omit the second argument for Tower resident shader
bytes. The session uses `device.queue`. Pass its ordinary `imports` to the
Tower guest as for `openGraphics`.

```js
const session = await openBorrowedGraphics(device);
const uniformHandle = session.borrow(uniformBuffer);
const lutHandle = session.borrow(lutView);
const samplerHandle = session.borrow(linearSampler);
```

`borrow(resource)` takes an existing GPUBuffer, GPUTextureView or GPUSampler
and returns a numeric guest handle. Register each resource once. Pass the
handles as arguments to the Tower guest. For a compiled wasm32 guest the
arguments are Numbers. For a wasm64 pointer use BigInt. The
[HDR fixture](../../tests/webgpu/borrowed_hdr.tower) accepts
`hdr_draw(uniform: GpuBuffer*, lut: BrowserView*, filtering: BrowserSampler*)`.
It chooses the shader bytes, looks up group zero on its accepted pipeline,
builds a typed BrowserGroupEntry array and binds it on the same render pass.
The browser resolves those handles only in the entries array. Ordinary
readback buffers belong to the frame. Filtering and address modes come from
the supplied sampler object.

The caller owns the device, texture backing the view, buffer and sampler.
Keep them valid through the submissions that use them. Binding through WebGPU
validates device and layout compatibility. Reuse the handles across frames in
one session. `finish(success)` immediately closes the session to new guest
calls and invalidates its handles. Await its promise on every exit, including
`finish(false)` after a trap or cancellation. It drains the queue completion
captured at each Tower submit, releases the session's frame resources and
leaves the caller's objects available.

The caller manages the shared device's validation, internal and out-of-memory
scopes. To attribute a recording error, push a scope, invoke the synchronous
guest draw and pop the scope in a `finally` block on the same JavaScript turn.
Await the returned diagnostic before accepting that frame. A borrowed session
opens no session-wide scopes. Resident shader creation uses a nested scope
pushed and popped during the module creation call. Poll the pipeline request
for its result. Device loss, drain failures and failed staging comparisons
propagate from `finish`. The existing `openGraphics(compiledShaders)` entry
continues to acquire, scope and destroy its own device.

## Append a pass to an application's WebGPU encoder

Open a same-realm session with `await openBorrowedGraphics(device, compiledShaders)`.
Prepare shader modules, instantiate the Tower guest with the session imports,
and register its external buffers, texture views and samplers with
`session.borrow(resource)`. Use the same device for every object. The caller
owns its validation scopes and checks WebGPU validation and device loss.

Configure the canvas with a compatible base format and the sRGB format in
`viewFormats`. The caller acquires the current texture, creates the sRGB view,
and ends its producer pass before handing off. From acquisition through submit,
keep the current texture live on the same rendering turn. The guest begins and
ends one render pass synchronously. For the sample export below, `bindings`
contains the index buffer, indirect buffer, LUT view, sampler and history
view handles, in that order.

```js
const texture = context.getCurrentTexture();
const view = texture.createView({format:'rgba8unorm-srgb'});
const encoder = device.createCommandEncoder();
recordProducer(encoder, view);
const recording = session.openRecording(encoder, view);
try {
  guest.append_indexed(recording.handle, ...bindings, compactArenaOne, false);
  recordCallerCopies(encoder, texture);
  device.queue.submit([encoder.finish()]);
} catch (error) {
  // Discard the encoder and any command buffer made from it permanently.
  await recording.abandon();
  throw error;
}
await recording.submitted();
```

In Tower, `webgpu_recording_render(scope, load, store, clear_rgb)` accepts a
`BrowserRecording*` and returns a `GpuRenderPass*`. Bind the pipeline and
groups on that pass. Select the index buffer with
`webgpu_render_index_buffer(pass, buffer, format, offset_bytes, size_bytes)`
and issue each record with
`webgpu_render_draw_indexed_indirect(pass, indirect, offset_bytes)`. Index
format is `BrowserIndexFormat.Uint16` or `Uint32`. The caller supplies INDEX
and INDIRECT usages and valid ranges. Each indirect record occupies 20 bytes.
Call `gpu_end_render(pass)` before returning control to the caller.
[Working guest and binding layout](../../tests/webgpu/caller_indexed.tower)

Opening a recording claims the session's current batch and requires a closed
provider frame. Ending the pass expires its handle. Call exactly one disposition
method. After the actual queue submit, `submitted()` snapshots queue completion.
On irrevocable discard, `abandon()` ends any still-open guest pass. Both methods
expire batch-owned handles synchronously and return a promise for resource
retirement. A new recording can open while an earlier submit drains. Registered
borrows and resident pipeline handles retain their session lifetime. Keep
external resources live through GPU completion. On cancellation start
`session.finish(false)`, dispose the outstanding recording, then await finish.
Finish revokes guest imports immediately and waits for every outstanding
disposition. Acquisition, encoder finish and queue submission belong to the caller.

The fixture builds its vertex from the imported `indexed_vertex` Tower
function. The function takes the full unsigned device index and writes
`x,y,z,w,r,g,b` as f32 fields. Its nominal `flat_location(0)` attribute
maps the last three fields to one flat vec3f. The WebGPU package flips the
finished Vulkan Y coordinate. `caller_indexed.wgsl` supplies the separately
compiled reference fragment and both stages of the independent direct draw.
The guest reads its generated WGSL from a static Wasm byte span.

From the checkout root, with the development compiler's Linux LLVM 19
toolchain and Vulkan SDK installed, build and serve the 3×1 hardware check.

```bash
bash playground/scripts/build_linux_x64.sh build/caller-driver
site="$PWD/build/caller-recording/site"
mkdir -p "$site"/{playground/src,scaffolding/tests/webgpu}
make -C "$site" -f "$PWD/scaffolding/tests/webgpu/Makefile" \
  TOWERC="$PWD/build/caller-driver/tower" CC="${CC:-clang-19}" \
  SYSROOT="${TOWER_SYSROOT:-/}" SDK="${SDK:-/usr}" all
spirv-val --target-env vulkan1.1 "$site/vertex.spv"
spirv-dis "$site/vertex.spv" -o "$site/vertex.spvasm"
cp playground/src/{graphics-imports,host-bytes}.mjs "$site/playground/src/"
cp scaffolding/tests/webgpu/{check_caller_indexed.mjs,caller_indexed.wgsl} "$site/scaffolding/tests/webgpu/"
python3 -m http.server 19762 --bind 127.0.0.1 --directory "$site"
```

Open `http://127.0.0.1:19762/` in a hardware WebGPU browser and run

```js
const {checkCallerIndexed} = await import('/scaffolding/tests/webgpu/check_caller_indexed.mjs');
await checkCallerIndexed('/caller.wasm');
```

At bases 0 and 126641344, expect red, green, blue. Repeating the first
record gives red, red, blue. Adding 65536 to the first base vertex gives
green, green, blue. The compact case requires maxBufferSize ≥ 126641384.
Each run returns the argument bytes, both module identities for guest draws,
pass and pipeline bindings, submit, completion, retirement and pixel bytes.
A separate pipeline request moves the output to location one and must reject.

To exercise the third component, copy `select_vertex.tower` and
`indexed_vertex.tower` from the fixture directory into a private directory.
Change `output.b = 0.0;` to `output.b = 1.0;`. Run the same Make target
in a fresh output directory with `shader_dir=/absolute/path/to/edited/sources`.
Serve its Wasm and WGSL under `/edited/` and run

```js
await checkCallerIndexed('/edited/caller.wasm','/edited/vertex.wgsl',true);
```

Both edited guest draws return magenta, cyan, blue. The frozen fragment
and the arguments are identical to the ordinary run.

## Record into an application's active WebGPU pass

Draw's postCommands is six 32-bit words. The ordinary indirect command starts
at byte 0 and its count at byte 20. Word 3 is signed baseVertex. In compact
arena 1, add 126641344 to each logical offset once. Both slices refer to one
GPUBuffer. The three-pixel example above uses two independent five-word
commands. Its second draw consumes another command. The six-word example
below uses the application's accepted pipeline, parity-specific bindings and
prebuilt bundle.

Instantiate the guest once, before acquiring the current canvas texture.
Use the device that created the application's encoder, pipeline, groups,
buffers and bundles. The caller owns device feature requests and validation
scopes. WebGPU validates device compatibility when it records and finishes
commands. A foreign pipeline produces a GPUValidationError on the caller's
device. The recorder accepts same-realm WebIDL objects.

```js
import {createCallerPassRecorder} from './playground/src/graphics-imports.mjs';

const recorder = createCallerPassRecorder(device);
const env = Object.fromEntries(Object.entries(recorder.imports).map(([key, entry]) => [key, entry.wasm]));
const {instance} = await WebAssembly.instantiateStreaming(fetch('/post.wasm'), {env});
const guest = instance.exports;
guest.tower_main();
```

The caller opens and ends its producer and presentation passes. It chooses
the attachment, label, clear value, store operation and profiling writes.
Here the default clear is transparent black. The caller can use its existing
descriptor including timestampWrites. The recorder only binds registered
objects and issues draw commands on that active pass.

```js
const encoder = device.createCommandEncoder();
recordGpuProducer(encoder, arena, base);
const texture = context.getCurrentTexture();
const view = texture.createView({format:'rgba8unorm-srgb'});
const pass = encoder.beginRenderPass({label:'present',
  colorAttachments:[{view,loadOp:'clear',storeOp:'store'}], ...profileWrites});
try {
  recorder.record(pass,(scope,borrow) => {
    guest.present(scope,...[pipeline,material,histories[parity],index,arena].map(borrow),
      BigInt(base),0n,guest.count_offset_bytes(),borrow(bundles[parity]));
  });
} finally {
  pass.end();
}
// On an exception above the caller discards this encoder. On success:
recordCallerCopies(encoder, texture);
device.queue.submit([encoder.finish()]);
const completed = device.queue.onSubmittedWorkDone();
await completed;
```

- **Pass.** Each synchronous `record(pass, callback)` grants a fresh typed
  `ActiveRenderPass*`. Returning or throwing revokes it and the registration
  function immediately. Await before acquiring the pass or after ending it.
  A nested call on the same recorder fails. The caller can finish its own
  commands after the callback. In the earlier `openRecording(encoder,view)`
  API the guest begins and ends the render pass.
- **External resources.** `borrow(object)` grants a fresh handle valid in that
  callback for a render pipeline, bind group, buffer or render bundle. Use a
  new grant each frame. The application can retain and register the same WebGPU
  objects again. Key cached bundles by their captured groups, index/indirect
  buffers and physical command offset, including frame parity. On resize
  remove the old generation from the cache and create replacements for the
  new histories. A late guest call using an old handle fails even while the
  previous submission drains.
- **Completion.** The application owns every external resource and all
  resources captured by groups or bundles. Keep the generation alive through
  the last queue completion that uses it. On cancellation, return or throw
  from the callback, end the pass, and either permanently discard the encoder
  or track its actual submit. A discard releases that frame's claim immediately.
  Earlier in-flight uses still require their own completion. The recorder
  creates no GPU resources and schedules no queue work.

`post_commands.tower` checks the **device-granted** experimental feature and
the pass method. Its native branch calls
`multiDrawIndexedIndirect(arena,base,1,arena,base+20)`. Its fallback calls
`executeBundles([cached])` on the same pass. The application builds that bundle
with the accepted pipeline, groups, index range and one
`drawIndexedIndirect(arena,base)`. A live command with count zero leaves
transparent clear under MDI and draws under this bundle. The caller maps the
six-word diagnostic copy only after submission completes.
[Tower recording policy](../../tests/webgpu/post_commands.tower) ·
[Typed commands](../../library/graphics/providers/webgpu_active_pass.tower) ·
[Caller, producer, cache and byte checks](../../tests/webgpu/check_post_commands.mjs)

Run the public fixture from the checkout root with the documented Linux x64
bootstrap and LLVM tools on PATH.

```sh
mkdir -p build/post_commands/site/{playground/src,scaffolding/tests/webgpu}
bootstrap/linux-x64/tower scaffolding/tests/webgpu/post_commands.tower --jobs 1 \
  --foundation scaffolding/foundation.tower --target wasm32-unknown-unknown \
  -o build/post_commands/site/post.wasm
cp playground/src/{graphics-imports,host-bytes}.mjs build/post_commands/site/playground/src/
cp scaffolding/tests/webgpu/{caller_indexed.wgsl,post_commands.wgsl,check_post_commands.mjs} build/post_commands/site/scaffolding/tests/webgpu/
node --test playground/tests/{webgpu-active-pass,webgpu-resident-handles,shader-grid}.test.mjs
python3 -m http.server 19872 --bind 127.0.0.1 --directory build/post_commands/site
```

Open the loopback site in a hardware WebGPU browser. For native MDI use a
Chromium build and launch configuration that expose
`chromium-experimental-multi-draw-indirect`. The test always opens a device
without that grant and additionally requests it when advertised.
The result includes granted features, driver identity, direct and guest
command traces, mapped signed words, stored pixels and retirement records.

```js
const {checkPostCommands} = await import('/scaffolding/tests/webgpu/check_post_commands.mjs');
await checkPostCommands('/post.wasm');
```
