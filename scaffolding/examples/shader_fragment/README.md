# Compile the window shaders with towerc

Build the development driver with the pinned bootstrap on Linux x64 using
`bash playground/scripts/build-native.sh`. Keep `towerc` beside its
`share/tower` resource tree. The host needs LLVM 19 and the SPIRV-Tools
executables `spirv-as` and `spirv-val` on PATH.

From this directory, run the ordinary driver on either editable source.

```sh
TC=../../../build/native/towerc
"$TC" triangle.tower --target vulkan1.1 --shader-stage vertex --entry vertex -o triangle.spv
"$TC" color.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color.spv
```

Select one exported function from the checked program, including imports.
Omitting the stage selects compute. All three stages emit a Vulkan 1.1
module with entry point `main`. The frontend, assembler, validation and
dependency tracking are shared. Use `--depfile FILE` for Ninja.

* Vertex takes an i16 index and a pointer to a record of four consecutive
  i16 fields named x, y, z and w. The position-only entry returns void and writes each
  field. The wrapper reads VertexIndex, sign-extends each low 16-bit
  result, converts it to f32 and writes Position. The subset supports
  initialized scalar locals, reads, literals, add, subtract, multiply,
  AND and XOR. It rejects reads from the output and general pointer arithmetic.
* The coordinate-based fragment entry takes one, two or three positional u32 arguments and returns a u32. The first
  receives the integer part of FragCoord.x and the optional second argument
  receives the integer part of FragCoord.y, increasing down from the top row.
  A third receives the draw-time packed word described below.
  The low three bytes of the result are R, G and B.
  Location 0 receives normalized RGB and opaque alpha. The subset supports
  initialized u32 locals, literals, reads, wrapping multiply, add, subtract
  and XOR. A body may return one expression or choose between returning paths as
  described below.
* Compute takes a u32 and returns a u32. Each invocation transforms a word
  in the storage buffer at set 0 binding 0. See the compute example for
  its dispatch contract.

The Linux x64 window package includes this driver, the two sources and the
reviewed rendering window at cf554cf2. From the package run
`./rebuild_shader vertex`, `./rebuild_shader fragment` and
`./open_fragment --frames 120`. Use a Vulkan 1.3 desktop and a BGRA8 or
RGBA8 UNORM drawable. Change the x and y multipliers in triangle.tower
from 4 and 2 to 2 and 1 to cover the upper-left half. In color.tower
change `x * 65793` to `x * 197121` and `bands + 3351057` to
`bands - 6706500` to change the colors. Rebuild the edited stage and
reopen the window. A rejected body leaves the installed files in place.


### One flat unsigned word on Vulkan

A vertex entry can export one additional word by returning `u32` after
writing all four Position fields. Its matching fragment entry takes one
`u32*` parameter and reads the word with `*flat`. Parameter names are local.
The checked subset admits pointer copies that resolve to this input.
Stores, pointer arithmetic, multiple words and signed pointees fall outside
this interface. A vertex `convert(u32, i16_expression)` sign-extends the
low 16 bits of the evaluated expression. This preserves wrapping i16
arithmetic and gives 4294967295 for −1.

| Tower entry | SPIR-V entry point interface |
| --- | --- |
| `fn vertex(index: i16, position: ClipPosition*): u32` | BuiltIn VertexIndex input, BuiltIn Position vec4 output, scalar unsigned 32-bit output at Location 0 with Flat |
| `fn pixel(flat: u32*): u32` | Scalar unsigned 32-bit input at Location 0 with Flat, vec4 color output at Location 0 |

Both stage variables use component zero. Input and output locations are
separate namespaces in the fragment stage. Each module compiles and
validates independently. The Vulkan pipeline owner pairs the entries.
The flat draw window pins both binaries and uses an empty graphics layout.
For arbitrary modules supplied with `--shaders`, enable Khronos validation
at pipeline creation to check producer and consumer compatibility.
[Linux build, CPU oracle and device run](../vulkan_generated_draw/README.md#flat-vertex-to-fragment-draw)


For `--target webgpu-spirv` the same entries translate offline to a WGSL
flat u32 at location zero. The WebGPU vertex uses signed i32 extraction
before reinterpreting the widened result as u32. Pipeline creation checks
both stages. [WebGPU generated indirect draw and pixel oracle](../shader_indirect/README.md)

The [bound vertex color framebuffer](../shader_vertex_color/README.md) pairs
the same flat fragment with independent vertex-buffer position and color inputs.
Its [Vulkan f32 variant](../shader_vertex_color/README.md#one-interpolated-f32-on-vulkan)
pairs a scalar vertex return with a smooth fragment input and checks hardware interpolation.

### Locating an unsupported local

The [driver check](../shader_compute/check_driver.tower) uses
[five fragment entries](locals.tower) to check diagnostics. For example,
this command rejects the declaration of `pixel` at line 10, column 5.

```sh
"$TC" locals.tower --target vulkan1.1 --shader-stage fragment --entry stored -o color.spv
```

That entry stores an entire `f32_3` in a local. Write the scalar
components directly to `color.r`, `color.g` and `color.b`, or use initialized
scalar locals. In `projected`, extracting `tint().x` also needs a temporary
for the returned vector. The diagnostic points at the call to `tint`.
Failed exports leave the previous shader in place.

### Try the two-coordinate fragment

Use a writable extraction of the Linux window shader kit. From the repository
root, set `KIT` to its absolute path. The following commands select the newly
built compiler for the kit's ordinary source-to-window rebuild.

```sh
bash playground/scripts/build-native.sh
export TOWERC="$PWD/build/native/towerc"
export PATH="$KIT/bin:$PATH"
EX="$PWD/scaffolding/examples/shader_fragment"
cp "$EX/color_xy.tower" "$KIT/color.tower"
"$KIT/rebuild_shader" fragment
spirv-dis "$KIT/color.spv"
"$KIT/open_fragment" --frames 360
sed -i 's/y \* 197379/y * 459523/' "$KIT/color.tower"
"$KIT/rebuild_shader" fragment
"$KIT/open_fragment" --frames 360
```

The disassembly contains a single FragCoord load, extracts of lanes 0 and 1,
and an unsigned conversion for each. Resize the window to 511 by 293. The
y-only edit keeps the top row intact and changes the lower corners.
To produce tightly packed RGB bytes for the current edit, link that exact
file into the Tower CPU oracle. Run these commands in the same shell on a Linux x64 build host.

```sh
work=$(mktemp -d)
guest="${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}/guest-host-library.o"
"$TOWERC" "$KIT/color.tower" --library -o "$work/pixel.o"
"$TOWERC" "$EX/cpu_rgb_xy.tower" --library -o "$work/oracle.o"
"$TOWERC" --link-executable "$work/pixel.o" "$work/oracle.o" "$guest" -o "$work/rgb"
"$work/rgb" 511 293 > "$work/window.cpu.rgb"
S="$PWD/scaffolding"
"$TOWERC" "$EX/check_fragment_xy.tower" --library --bedrock "$S/bedrock.tower" \
  --foundation "$S/foundation.tower" -o "$work/check.o"
"$TOWERC" --link-executable "$work/check.o" "$guest" -o "$work/check"
(cd "$work" && ./check "$TOWERC" "$EX/color_xy.tower" "$EX/fragment_signatures.tower" 1)
```

### Draw the diagonal

Use the same Linux kit, driver and CPU oracle as above. From the repository
root, the following commands rebuild the full triangle and the editable shader.

```sh
export TOWERC="$PWD/build/native/towerc" PATH="$KIT/bin:$PATH"
EX="$PWD/scaffolding/examples/shader_fragment"
cp "$EX/color_diagonal.tower" "$KIT/color.tower"
"$KIT/rebuild_shader" vertex
"$KIT/rebuild_shader" fragment
"$KIT/open_fragment" --frames 360
sed -i 's/if x < y/if x >= y/' "$KIT/color.tower"
"$KIT/rebuild_shader" fragment
"$KIT/open_fragment" --frames 360
```

The fragment subset accepts a returning `if` after optional initialized
locals. Its predicate is an ordered u32 comparison (`<`, `<=`, `>`, `>=`)
of supported word expressions, or a local bool initialized from such a
comparison or its value. Each arm can initialize locals and must return a u32.
Write either an explicit `else` or the false path immediately after the `if`.
Either arm can contain another returning selection. An explicit returning
`if/else` must end its enclosing block. The emitter
evaluates the condition first and executes only the selected arm. Calls,
assignments, loops, unsupported predicates and missing
returns produce diagnostics. The vertex and compute subsets are unchanged.

For the original example, RGB8 at (1,0) is (160,97,32), at (0,1) it
is (33,32,176), and at (1,1) it is (160,96,32). The edit moves equality
to the first arm and changes (1,1) to (32,32,176). To exercise explicit
`else`, copy `color_unsigned.tower` over the kit's color.tower and rebuild.
At (0,1), its u32 subtraction wraps to 4294967295, which compares greater
than 2147483648. Its image matches the original at both tested extents.

To run the CLI rejection checks, use the `check` executable built above in
a scratch directory. It seeds a real shader and depfile, tries nine invalid
signatures and four invalid bodies, then compares both files byte for byte.
The final optional file exercises a nested path with no return.

```sh
for jobs in 1 4; do
  (cd "$work" && ./check "$TOWERC" "$EX/color_diagonal.tower" \
    "$EX/fragment_signatures.tower" "$jobs" "$EX/fragment_control_rejections.tower" \
    "$EX/fragment_missing_return.tower") || exit 1
done
```

### Draw three regions with nested returns

Copy `color_regions.tower` to the kit's `color.tower` and run the two
`rebuild_shader` commands above. Run `"$KIT/open_fragment" --frames 360`.
With top-left coordinates, x < y is blue (20,100,180), x > y is orange
(225,84,40), and x == y is ivory (255,255,224). Equality is the remaining
path after the two ordered comparisons. Change 2643169 to 5941784 and
rebuild the fragment to turn the orange region green (24,170,90).

Run the same rejection checks with `color_regions_both_arms.tower` as the
positive input to exercise inner merges on both edges of the outer selection.
Its output matches the original three-region image.

To check paired, tightly packed RGB captures, build the independent Tower
checker with the same host runtime as the CPU oracle and run it at each size.

```sh
"$TOWERC" "$EX/check_region_rgb.tower" --library --bedrock "$S/bedrock.tower" \
  --foundation "$S/foundation.tower" -o "$work/regions.o"
"$TOWERC" --link-executable "$work/regions.o" "$guest" -o "$work/regions"
"$work/regions" 720 450 original-720x450.window.rgb edited-720x450.window.rgb
"$work/regions" 511 293 original-511x293.window.rgb edited-511x293.window.rgb
```

### Supply the region color at draw time

Select the exported `fn pixel(x: u32, y: u32, color: u32): u32` in
`color_regions_push.tower`. The third positional scalar opts into one
fragment-visible push-constant block containing one u32 at byte offset
zero. The caller declares a four-byte range with VK_SHADER_STAGE_FRAGMENT_BIT
and supplies the four bytes before drawing. The result uses R in bits 0–7,
G in 8–15, B in 16–23 and opaque output alpha.

With the updated compiler, the paired window patch and the kit variables
defined above, run the following on Linux x64.

```sh
cp "$EX/color_regions_push.tower" "$KIT/"
"$KIT/rebuild_shader" push-fragment
"$KIT/open_fragment" --push-colors 2643169 5941784 --frames 300
```

The caller chooses the layout explicitly. Omit the flag for the earlier
coordinate-only examples. With the flag, the window switches words every
90 successful presents and reuses the pipeline until the extent or format
changes. The orange and green captures must agree on every blue pixel and
every ivory diagonal pixel.

### Use the same draw-time color in WebGPU

The Linux driver accepts `--target webgpu-spirv --shader-stage fragment`
for offline translation. It maps the optional third u32 to a fragment-visible
uniform at group 0 binding 0. The sole member is at byte offset zero and the
minimum binding size is four. With `--target vulkan1.1` the same function
uses its original push-constant ABI. The WebGPU vertex profile shares the
checked clip-position lowering. WebGPU requires an explicit shader stage.
Its [compute example](../shader_compute/webgpu/README.md) uses a storage buffer.

The packaged page, exact compiler and translation commands, and buffer
lifetime are in the [standalone sample](webgpu/README.md). The Linux X11
hardware check takes the served URL, an output directory, CPU oracle directory
and compiled Tower coordinate checker. Reproduction paths and pinned inputs
are in rendering packet 11d4c2fc.

```sh
node webgpu_check.mjs "$URL" "$OUT" "$ORACLES" "$CHECKER"
```

A successful run reports one pipeline and exhaustive orange/green RGB
matches at 720×450, 511×293 and the fullscreen viewport. The wrong-binding
probe expects a GPUValidationError. Append `--defaults` and omit the ICD
override to probe browser-default GPU selection in a fresh profile.

A 511×293 CSS canvas produced 511×293, 767×440 and 1022×586 WebGPU
textures at Chromium scale factors 1, 1.5 and 2. Every GPU texel
matched the Tower CPU shader through fullscreen and restore. During a
live change to 1.5×, the canvas top landed at physical row 262.5. A browser
screenshot cropped at either adjacent row differed from the CPU image.
Launching at the same scale placed the top on row 262 and gave an exact
screenshot. The journal records the [scale settings, crop counts and
fullscreen checks](../../../docs/temporal-opcode-research-journal.md#webgpu-canvas-pixels-at-fractional-display-scales).

This example extends the rendering team's draw-tower-rgba8/v1 evidence.
The original 2×2 control uses Tower base a580e70a, fixture sources at
3dd5f11f, and Draw reference 36f61b4b312e41846742985bab4884f99f2c62ed.
Its two 8-byte RGBA rows begin at caller offsets 4 and 16, with pitch 12,
a 20-byte writable span and 0xa5 guards. The CPU oracle rejects pitch 7
and span 19 before writing. The Vulkan control waits for its fence before
reading. The retained Quadro run returned (17,34,51,255) in every texel
with intact guards. The browser example compares tightly cropped RGB from
the compositor after queue completion. The fractional-scale diagnostic also reads back the complete WebGPU texture.
This run did not exercise noncoherent native memory or device loss.

The window verifies each file's supplied byte count and SHA-256 before
creating its module. The launcher computes those values from the chosen
files. Both modules remain live across resize. The existing dynamic
rendering pipeline uses the acquired attachment format, full-extent
viewport and scissor. The frame callback binds the pipeline and draws
three vertices. The existing submit, fence, present and swapchain
retirement paths own frame completion. After draining, the window
destroys its pipeline, layout and modules before closing the device.
