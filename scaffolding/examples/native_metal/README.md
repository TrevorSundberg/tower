# Run the common Tower GPU examples in a Metal window

The same Cocoa host runs the [indirect draw](../playground_indirect/main.tower),
[bound vertex colors](../playground_vertex_color/main.tower) and
[perspective interpolation](../shader_vertex_color/webgpu/perspective/main.tower)
applications. Their `main.tower` files are identical to the ones at
`d5b14635`. Each script is compiled directly, then linked with the selected
Metal window provider before LLVM optimization. The host calls the resulting
`tower_main` on the AppKit main thread.

The application supplies its target extent, pipeline entries, streams, buffer
uses, passes and submit. The MSL assets use the same entry names, including
the perspective libraries' host name `main`. The vertex shaders apply the
same Y conversion as their WGSL counterparts. AppKit supplies an NSWindow
and a BGRA8 CAMetalLayer. Passing a capture path enables blits on its drawable.
Tower encodes the copy after the guest's work and before presentation on the
same command buffer. After completion it checks the guest's byte expectations
in registration order and writes tight top-down RGBA, removing row padding
and swapping B/R. The process reports the selected Metal device, registry ID,
matching IOKit driver information where available, and drawable presented time.
[Apple drawable readback](https://developer.apple.com/documentation/metal/reading-pixel-data-from-a-drawable-texture)

## Build and run

In the Tower checkout on Linux x64, use the checked-in compiler, LLVM 19,
SPIRV-Tools and the Debian bookworm amd64 `libspirv-cross-c-shared0`
package `2021.01.15+1.3.239.0-1`. The [Mac workflow](../../../.github/workflows/macos_metal.yml)
shows the package URL, checksum and extraction command. Set `CROSS_LIBDIR`
to its extracted `usr/lib/x86_64-linux-gnu` directory if installed privately.
Linux generates the MSL inputs and arm64 objects. The macOS SDK turns those
inputs into the shader libraries that the qualification applications load.

```sh
out=build/metal-package
export PATH="/usr/lib/llvm-19/bin:$PATH"
scaffolding/tests/metal_frame/package.sh "$out"
```

Transfer the complete `build/metal-package` directory to the same revision
on arm64 macOS. The workflow transfers it as `metal-objects`. The SDK step
checks both input manifests, resolves `metal` and `metallib` with
`xcrun --sdk macosx`, and publishes `macos-arm64-metal-libraries` before
testing presentation. Use a logged-in window session with a Metal device.

```sh
out=build/metal-package
scaffolding/examples/native_metal/package_libraries.sh "$out"
mkdir -p "$out/libraries"
tar -xzf "$out/macos-arm64-metal.tar.gz" -C "$out/libraries"
scaffolding/tests/metal_frame/check_native.sh "$out" "$out/libraries"
scaffolding/examples/native_metal/check_window.sh "$out/window" "$out/libraries"
```

To leave a window open, run its executable without a capture path, from the
shader directory. This example presents one frame and pumps AppKit events
until the window closes.

```sh
(cd build/metal-package/libraries/window && ../../window/indirect.window)
```

## Shader build contract

The [target recipe](shaders.mk) selects a Tower export and stage for each
`towerc --target vulkan1.1` invocation. The compiler assembles and validates
each SPIR-V module. The [Tower build tool](translate.tower) checks its entry
and configures SPIRV-Cross to emit MSL 2.1 for the combined draw library.
The indirect guest opens the logical asset `draw`. The
[SDK packaging step](package_libraries.sh) compiles MSL with
`-mmacosx-version-min=11.0` and the selected language version, then links
each AIR object with `metallib`. The archive records the source revision,
editable Tower files, SDK/tool identity, target requirements and SHA-256 of
each library. The provider checks `draw.metallib` against the selected
directory's `SHA256SUMS` and supplies the verified bytes to
`newLibraryWithData:error:`. Metal checks library compatibility on the
frame's device. [Apple Metal library API](https://developer.apple.com/documentation/metal/mtldevice/makelibrary(data:))

| Tower source and export | Metal stage and entry | Interface |
| --- | --- | --- |
| `count.tower` · `vertex_count` | compute · `vertex_count` | Group 0 storage binding 0 → Metal buffer 0. The build checks local size 1×1×1 against the neutral pipeline default. |
| `flat_vertex.tower` · `vertex` | vertex · `flat_vertex` | Vertex ID → clip position and uint location 0. |
| `flat_fragment.tower` · `pixel` | fragment · `flat_fragment` | Flat uint location 0 → color 0. |
| `triangle.tower` · `vertex` | vertex · `uniform_vertex` | Vertex ID → clip position. |
| `draw_color.tower` · `pixel` | fragment · `uniform_fragment` | Fragment position and four-byte Vulkan push constant → color 0. The recipe maps the push constant to the guest's fragment buffer 1. |
| `shader_vertex_color/vertex.tower` · `vertex` | vertex · `bound_vertex` | Stream attributes 0 and 1 → clip position and uint location 0 for the vertex-color guest that also opens `draw`. |
| `smooth_vertex.tower` · `perspective` | vertex · `vertex.metallib` / `main` | Signed short pair (clip w, y) in buffer 0, float red in buffer 1. Both offsets are zero and both strides are four bytes. |
| `smooth_fragment.tower` · `pixel` | fragment · `fragment.metallib` / `main` | Perspective-interpolated float at location 0 → red at color 0, opaque alpha. |
| `literal_factors.tower` · `three_quarters` | fragment · `three_quarter/fragment.metallib` / `main` | Shader edit control scales the interpolated red by 0.75 before conversion to UNORM. |

The perspective sources live in [shader_vertex_color](../shader_vertex_color).
For its separate libraries the translator selects MSL 2.2 and applies
`[[host_name("main")]]` to the single stage definition. The window provider
opens each compiled library and looks up the name requested by the guest. The
vertex descriptor fetches Metal short2 and float attributes. The generated
vertex accepts the signed pair as int2, emits clip (−3, −y, 0, w), and
passes the float to the fragment with default perspective interpolation.

The first five sources live in [shader_indirect/shaders](../shader_indirect/shaders).
Vertex translation flips clip Y for the Metal viewport. The produced modules
retain their individual SPIR-V, dependency and Metal source files in the build
directory. Re-run the same make command after an edit. A failed prerequisite
stops packaging before the prior library can be copied to the Mac.

## Native acceptance

| Application | Required output from the captured Metal drawable |
| --- | --- |
| Indirect | Completed count 3 with intact prefix and suffix. All 1,296,000 RGBA bytes at 720×450 hash to `e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`. The ASan run must match the same file. |
| Vertex colors | All 2,048 pixels match the original two-triangle CPU oracle, including alpha. CPU RGBA SHA-256 is `dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c`. |
| Perspective | All 2,048 pixels pass the existing rational perspective/clear oracle and alpha check. The four discriminating probes require red values 29, 60, 34 and 58. The oracle permits the documented adjacent red code for the other covered pixels. |

The runner repeats the unchanged perspective executable from the
`three_quarter` asset directory, which has the same vertex shader. Its
fragment edit must pass the scaled rational oracle on all 2,048 pixels and
give exact probe reds 22, 45, 26 and 44. Each run records a fresh capture,
adapter, command completion and presented time.

A positive presented time is required for each capture. The captures measure
the drawable before compositor color management. On macOS 15.8.2 the Apple
Paravirtual device produced matching drawables for all three applications.
Each window failed the presentation gate.
[Native results at 42d84a17](https://github.com/TrevorSundberg/tower/actions/runs/46613424019)

### Single-frame SDK comparison

The native workflow's `check_window.sh` command also runs an SDK clear immediately
after the indirect guest. Each process links the same `cocoa.o`, orders its
window, acquires one 720×450 BGRA8 drawable and registers its presented handler.
The [SDK control](sdk_control.m) takes the device from that drawable's texture,
creates one queue and command buffer, clears to opaque magenta, blits to shared
memory, calls `presentDrawable:`, commits and waits. The control has no Tower
object or shader dependency. Its tight RGBA must hash to
`f486795f658381f4cbe7b399ba9592b5a3a953a4c56619b5b5948ea422e44f90`.

Compare `indirect.log` and `sdk_control.log` from the same invocation. The
runner compares device registry ID and display configuration. Within each log,
the acquisition and callback carry the drawable ID and Core Animation clock
time. The callback also records Metal's own `presentedTime`. A zero value
fails the window even when its command completed and every captured byte
matched. If both frames drop, preserve both logs, RGBA files, link inputs and
`display.txt`. This establishes a drop through the common window setup with
both submission paths. A positive SDK result alongside a Tower drop calls for
isolating the Tower frame on that session. The window command can run on its
own with the checksummed window package for the source revision.
[Apple's presented-time contract](https://developer.apple.com/documentation/metal/mtldrawable/presentedtime)
