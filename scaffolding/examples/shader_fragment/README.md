# Two Tower shaders in a Vulkan window

In the extracted Linux x86-64 package, run `./open_fragment` to draw a
full-screen triangle with vertical color bands. Resize the window, close
it normally or pass `--frames 120` for a bounded run. `./open` still draws
the castle. Both launchers use the packaged SDL 3.2.24 and the desktop's
Vulkan 1.3 driver. The shader example needs a BGRA8 or RGBA8 UNORM
drawable. Platform libraries are listed in DEPENDENCIES.txt.

## Edit the triangle

In `triangle.tower`, change the x multiplier from 4 to 2 and the y
multiplier from 2 to 1. With SPIRV-Tools in PATH, run

```sh
./rebuild_shader vertex
./open_fragment
```

The bands now cover the upper-left half of the window. The lower-right
half shows the black clear color. The fragment binary is the same.
To edit the bands, change `x * 65793` to `x * 197121` and
`bands + 3351057` to `bands - 6706500` in `color.tower`. Run
`./rebuild_shader fragment` and reopen the window. `./rebuild_fragment`
also rebuilds the fragment stage. Each invocation compiles one source,
assembles with `spirv-as`, validates with `spirv-val` and renames the
validated file into place. A rejected edit preserves the installed module.

## Entry contracts

The standalone emitter uses the ordinary Tower frontend and resolves an
exported definition by name in the checked program. The vertex example
exports `vertex(index: i16, position: ClipPosition*): void`. The second
parameter points to a record with four consecutive i16 fields named x, y,
z and w in that order. The record and parameter names can change. Field
stores must resolve through this parameter and the record's checked field
entities. All four fields must be written. Initialized scalar locals,
literals, reads, addition, subtraction, multiplication, bitwise AND and
XOR are supported. Pointer copies may only refer to the output record
or its fields. Reads from the output, arbitrary pointer arithmetic,
calls, branches, loops and general float operations are unsupported.

The bound pipeline draws indices 0, 1 and 2 in one non-indexed instance.
The wrapper reads BuiltIn VertexIndex. Word operations preserve the low
16 bits of the Tower result. At output the wrapper sign-extends each low
half and converts it exactly to f32 to construct BuiltIn Position. This
uses Vulkan's core 32-bit types. The default clip coordinates are
(-1,-1), (3,-1), (-1,3), each at z=0 and w=1. The edit changes the two
positive endpoints to 1. This target subset requires no change to Tower
floating-point evaluation, CPU semantics or bootstrap.

The fragment export `pixel(x: u32): u32` receives the integer part of
single-sample upper-left-origin FragCoord.x. It supports initialized
scalar locals, reads, literals, multiplication, addition, subtraction,
XOR and one return with u32 wrapping arithmetic. Bits 0–7, 8–15 and
16–23 supply RGB. The wrapper forces opaque alpha and unpacks the word
to normalized floats at location 0. The original color at x=0 is
(34,34,187). The suggested color edit gives (143,170,17). Neither
stage uses descriptors, push constants or vertex varyings.

Inspect both selected bodies independently with

```sh
./emit_compute resources triangle.tower vertex 4 vertex > triangle.asm
./emit_compute resources color.tower pixel 4 fragment > color.asm
for stage in triangle color; do
    spirv-as --target-env vulkan1.1 "$stage.asm" -o "$stage.check.spv"
    spirv-val --target-env vulkan1.1 "$stage.check.spv"
    cmp "$stage.spv" "$stage.check.spv"
    spirv-dis "$stage.check.spv"
done
```

The window verifies each file's supplied byte count and SHA-256 before
creating its module. The launcher computes those values from the chosen
files. Both modules remain live across resize. The existing dynamic
rendering pipeline uses the acquired attachment format, full-extent
viewport and scissor. The frame callback binds the pipeline and draws
three vertices. The existing submit, fence, present and swapchain
retirement paths own frame completion. After draining, the window
destroys its pipeline, layout and modules before closing the device.
