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

In the Tower checkout on Linux x64, use the checked-in compiler and LLVM 19.

```sh
out=build/metal-window
mkdir -p "$out"
PATH="/usr/lib/llvm-19/bin:$PATH" make -C "$out" -f "$PWD/scaffolding/examples/native_metal/Makefile" -j2 objects
git rev-parse HEAD > "$out/revision"
(cd "$out" && sha256sum *.o *.asan.ll revision > SHA256SUMS)
```

Transfer the five Tower objects (three applications, pixel checker and runtime),
the two `.asan.ll` inputs for Xcode instrumentation, `revision` and `SHA256SUMS`
from a clean build to the same revision on an arm64 Mac. The workflow does
this between its existing Linux and macOS jobs. Use a logged-in window session
with a Metal device and the Xcode SDK.

```sh
scaffolding/examples/native_metal/check_window.sh build/metal-window
```

To leave a window open, run its executable without a capture path, from the
shader directory. This example presents one frame and pumps AppKit events
until the window closes.

```sh
exe="$PWD/build/metal-window/indirect.window"
(cd scaffolding/examples/native_metal && "$exe")
```

## Native acceptance

| Application | Required output from the captured Metal drawable |
| --- | --- |
| Indirect | Completed count 3 with intact prefix and suffix. All 1,296,000 RGBA bytes at 720×450 hash to `e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`. The ASan run must match the same file. |
| Vertex colors | All 2,048 pixels match the original two-triangle CPU oracle, including alpha. CPU RGBA SHA-256 is `dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c`. |
| Perspective | All 2,048 pixels pass the existing rational perspective/clear oracle and alpha check. The four discriminating probes require red values 29, 60, 34 and 58. The oracle permits the documented adjacent red code for the other covered pixels. |

A nonzero presented time is required for each capture. The captures measure
the drawable before compositor color management. The worker cross-linked all
three executables and replayed the checkers on CPU bytes. A Metal-capable
Mac must supply the native MSL, presentation and pixel results.
