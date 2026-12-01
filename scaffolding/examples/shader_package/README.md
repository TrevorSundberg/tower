# Package a Tower compute shader

The Linux x64 development compiler builds one checked compute entry for an
application triple and graphics provider. The example uses logical module
`count`, Tower export `vertex_count` and device entry `main` throughout.
The function transforms one u32 in group 0, binding 0 per invocation.
Every package contains one raw device artifact and its sibling manifest.

## Build a stage

Run from the repository root with the Linux development toolchain. Build the
host compiler once. Keep its adjacent resources with it.

```sh
bash playground/scripts/build_linux_x64.sh build/shader-compiler
TC="$PWD/build/shader-compiler/towerc"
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

`--shader-tools` names the host SDK root. The Vulkan command expects
`bin/spirv-as` and `bin/spirv-val` there. The compiler uses its browser
WGSL writer directly for WebIDL. Both paths require a `.tower` source.
The depfile records resolved shader and catalog imports, the selected provider,
the compiler and the tools used. Supply the full invocation and the contents
of those dependencies as the action key in a content-addressed build cache.
Ninja tracks recipe changes and uses the depfile for file dependencies.

| Application and provider | Device file and finalization |
| --- | --- |
| Wasm32 WebIDL, `webgpu_browser` | `.wgsl`, profile `tw_llvm_wgsl-v1`. The checked body goes to the same writer as the browser reactor. |
| Desktop, `vulkan` | `.spv`, SPIR-V 1.3. Both SPIRV-Tools commands use `--target-env vulkan1.1`. |
| Windows x64, `d3d12` | `.dxil`, compute shader model 6.0. SPIRV-Cross translates validated Vulkan output with `--hlsl --shader-model 50`. DXC runs `-T cs_6_0 -E main`, then DXV validates the container. The loader checks the DXIL program part and compute profile. The SDK additionally supplies `bin/spirv-cross`, `bin/dxc`, `bin/dxv` and `lib/libdxcompiler.so`. The existing Windows FXC sample has its own SM5 DXBC contract. |
| Apple arm64, `metal` | The Metal path requires a library finalized for the selected Apple SDK and deployment target. The native Metal package uses the Apple SDK to compile the generated MSL and load verified library bytes. The Linux-hosted selector reports the missing Apple finalizer before writing a file. [Mac package recipe](../native_metal/package_libraries.sh) |

The packaged interface currently supports the scalar compute ABI. The existing
`--target vulkan1.1` and `--target webgpu-spirv` commands retain their stage and
entry rules. The provider catalog diagnoses ambiguous desktop selections and
unavailable target/provider combinations. Desktop `webgpu_native` has no
package profile in this slice.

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

The build embeds the manifest SHA-256 in each consumer. At load time it calls
`shader_asset_matches` with its expected `ShaderAsset`, the embedded pin and
the two file ranges. Replacing both the manifest and device file fails the
installed application’s pin. A true result admits those same borrowed device bytes. Keep both
buffers live during verification and the shader bytes live until device
creation consumes them. The consumer executable is the trust root for that installation. Editable browser projects continue to use their compiler and
release-pinned receipts. [Browser shader packages](../../../playground/src/shader-package.mjs)

Run the portable manifest regression from the checkout.

```sh
"$TC" --test scaffolding/library/graphics/shader_package_test.tower \
  --foundation scaffolding/foundation.tower --jobs 1 --test-details
```
