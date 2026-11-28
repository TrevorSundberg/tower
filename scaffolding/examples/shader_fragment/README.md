# A Tower expression in a Vulkan window

Extract the Linux x86-64 package and run `./open_fragment`. It opens a
resizable window with vertical bands. Close it normally or pass
`--frames 120` for a bounded run. The original `./open` shows the castle.
Both use the included SDL 3.2.24 and your desktop Vulkan 1.3 driver.
The fragment path requires an RGBA8 or BGRA8 UNORM drawable. See
`DEPENDENCIES.txt` for the platform libraries.

To change the bands, edit `color.tower`. For example, change
`x * 65793` to `x * 197121` and `bands + 3351057` to
`bands - 6706500`. Install SPIRV-Tools for its `spirv-as` and `spirv-val`
commands, then run the following from the extracted directory.

```sh
./rebuild_fragment
./open_fragment
```

The package supplies the standalone Tower frontend and its grammar resources.
The source entry is an ordinary exported `pixel(x: u32): u32`. The emitter
selects a single checked definition by name and follows its Foundation
bindings. It accepts initialized scalar locals, reads, literals, multiply,
add, subtract, XOR and one return. Word arithmetic wraps at 32 bits.
Unsupported operations, statements and signatures fail with a diagnostic.
A failed rebuild leaves the last validated shader on disk. For inspection,
run the same steps with named outputs.

```sh
./emit_compute resources color.tower pixel 4 fragment >color.spvasm
spirv-as --target-env vulkan1.1 color.spvasm -o check.spv
spirv-val --target-env vulkan1.1 check.spv
spirv-dis check.spv
cmp check.spv color.spv
```

The fragment entry receives the integer part of the single-sample,
upper-left-origin `FragCoord.x` pixel center. It has no vertex varyings,
descriptors or push constants. Bits 0–7, 8–15 and 16–23 are red, green
and blue. The wrapper forces alpha to 255 and unpacks to normalized
floats at fragment output location 0. Vulkan handles the channel ordering
of the color attachment. The default source gives RGB (34, 34, 187) at
x=0. The edit gives (143, 170, 17). All rows use the same expression.

The fullscreen vertex stage is the counted-draw fixture's
`library/graphics/vulkan/counted_shaders/triangle.vert`. Its qualified
1,092-byte module places three vertices using VertexIndex. The window
reads aligned words, checks their digest and creates both modules on the
presentation device. It keeps both across extent changes. A graphics
pipeline uses the actual attachment format and a full-extent static viewport
and scissor. Inside the existing dynamic rendering pass on the acquired
image the callback binds that pipeline and issues a three-vertex draw.
The existing queue submission, fence wait and present own frame completion.
Resize drains the old swapchain and rebuilds the pipeline when compatibility
or extent changes. Final teardown drains the swapchain, destroys the pipeline,
layout and modules, then closes the device.

The review packet contains canonical Foundation, both source versions,
ordinary native CPU RGB oracles, full X11 captures, Vulkan call captures
and the compiler and application build commands. Its `source.bundle`
applies over Linux desktop commit `cbc98942`. The imported word compiler
comes from compute pilot `a1476cd1` over `d779b775`.
