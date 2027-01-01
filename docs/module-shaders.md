# Module shaders

Module shaders are shader programs written as ordinary Tower modules whose resources are module
variables. `tower` translates their entries, and the functions, types and module variables that each
entry reaches, into WGSL for WebGPU or GLSL ES 3.00 for WebGL2:

```sh
tower shaders.tower --emit wgsl-module -o shaders.json                # manifest of every entry
tower shaders.tower --emit wgsl-module -o generated.tower             # the same as a Tower module
tower shaders.tower --emit wgsl-module --one-module -o generated.tower    # one WGSL module, all entries
tower shaders.tower --emit wgsl-module --entries-per-module 4 -o generated.tower
tower shaders.tower --emit glsl-module --entry color -o color.glsl    # the text of one entry
```

The same functions also run on the CPU. `library.graphics.shader_modules` defines its intrinsics as
ordinary functions whose bodies follow the WGSL definitions, so helpers can be tested in the interpreter
and compared with their GPU output.

## Relation to shader entries

Tower has a second shader path: the shader entries of `library.graphics.shader`, whose resources are
entry parameters, lowered to the typed shader IR (`backend/shader_ir.tower`) that writes SPIR-V and WGSL
(`--target webgpu-wgsl`, `--emit wgsl`). Module shaders are an interim path beside it, kept apart in
name (`library.graphics.shader_modules`, `backend/module_shader_*.tower`,
`--emit wgsl-module|glsl-module`). They exist because the h264-mp4-encoder's WebGPU encoder (21 compute
passes) and its WebGL2 and WebGPU color converters need what the shader IR does not have yet:

- atomics on storage and workgroup memory (`atomic_load` ... `atomic_exchange`);
- pipeline-overridable constants (WGSL `override`, GLSL `#define`), which replace text spliced into
  shaders at run time;
- `workgroup_uniform_load`, and `storage_barrier`;
- private module variables;
- resources as module variables shared by many entries, with read-only, read-write or atomic access
  inferred for each entry, and one WGSL module for many entries;
- GLSL ES 3.00 output.

The plan is to bring these features into the shader IR, compile the encoder's shaders through it, check
them with the same byte-for-byte comparison against the reference encoder, and then retire module
shaders.

## Entries and resources

Import `library.graphics.shader_modules`, and `library.float_vectors`, `library.vector_lanes` and
`library.vector_bits` for vectors. Attributes declare entries and resources:

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;
import library.graphics.shader_modules;

struct Frame { qp: u32; lambda: f32; scale: vec(i32, 4); }

[uniform(0, 0)] var frame: Frame;              // var<uniform>; dynamic_uniform(g, b) for a dynamic offset
[storage(0, 1)] var words: u32*;               // a runtime-sized array<u32>
[texture(0, 2)] var image: Texture2D;          // texture_2d<f32>, or sampler2D in GLSL
[workgroup] var tile: i32[64];                 // var<workgroup>
[private] var length: u32;                     // var<private>
[override] var COLUMNS: u32;                   // a pipeline constant, or a #define in GLSL
var TABLE: Table = comptime(make_table());     // a module constant

[compute(64, 1, 1)]
fn pass(invocation: ComputeInvocation): void { // global_id, local_id, local_index, workgroup_id, workgroup_count
    var id = invocation.local_index;
    tile[id] = bits(i32, words[id]);
    workgroup_barrier();
    atomic_add(&words[0], 1);                   // makes `words` atomic in this entry
}

[fragment] fn color(input: FragmentInput): vec(f32, 4) { ... }   // input.position; returns color 0
[vertex] fn cover(input: VertexInput): vec(f32, 4) { ... }       // vertex_index, instance_index; returns the position
```

- An entry takes no parameter or one input record, and only the fields it reads become inputs of the
  entry point. Entries need different names.
- Declare an override without an initializer. A module variable that is never written and has a
  constant initializer is folded into its uses.
- For each entry, the backend infers whether the entry reads a storage buffer, writes it or uses it
  atomically, and declares it accordingly. A buffer that an entry only reads is `var<storage, read>`,
  which keeps its loads uniform for barriers.

## Values and code

Shaders use `i32`, `u32`, `f32`, `bool`, `usize` (as `u32`), `vec(T, 2..4)` of these, fixed arrays and
structs of them, passed, returned and copied by value. Pointer parameters to locals become
`ptr<function, T>` (GLSL `inout`). Such a pointer names one value: a function that walks through an
array behind it is refused, but it can take a struct that holds the array. All structured statements
are supported: `if`, `for`, `while`, `match`, `break`, `continue`, `return` and `defer`. Recursion,
function values, `label` and `jump`, traps, prints and allocation are not.

The vector library's operators (`+ - * / %`, the bitwise operators and shifts, with vector or scalar
operands), swizzles (`.xzxz`, and `v.xy = w`), `select_lanes`, `any`, `all`, `convert_lanes`,
`bits_lanes`, `lane`, `set_lane`, the lane-wise comparisons and `append_lane`, `prepend_lane` and
`join_lanes` become native operations. In a generic library call, an `f64` literal such as
`convert_lanes(f32_2, 0.5)` is the nearest `f32`.

The intrinsics are `workgroup_barrier`, `storage_barrier`, `workgroup_uniform_load(&x)`, `atomic_load`,
`atomic_store`, `atomic_add`, `atomic_sub`, `atomic_min`, `atomic_max`, `atomic_and`, `atomic_or`,
`atomic_xor` and `atomic_exchange` on `i32` and `u32` in workgroup or storage memory,
`texture_load(&image, x, y, level)`, and `abs`, `min`, `max`, `clamp`, `dot`, `first_leading_bit`,
`count_one_bits`, `floor`, `fract`, `sin`, `cos`, `sqrt`, `smoothstep` and `mix` on scalars and vectors.
The `f32` functions of `library.float_math`, such as `f32_sqrt` and `f32_nearest`, become the device's own
functions too, and `length()` of `library.vector_math` with them.

All invocations of a workgroup have to reach a barrier or `workgroup_uniform_load` together. No condition
before it may differ between them, for example because it reads `local_id`, workgroup memory or a buffer
that the shader writes. Browsers refuse such a shader, so the compiler does too, and names the condition.
`workgroup_uniform_load` gives all of them the same value of workgroup memory, which a condition may use.

On the GPU nothing traps. Division by zero, out-of-range conversions and `f32`-to-integer conversion
follow WGSL and GLSL. Float literals are exact `f32` values, and float operations keep their order.

The output is compact: names are minified, single-use values are inlined, copies of locals are read
from the original, small functions are inlined at their calls, branches become `select`, `&&` and
`||`, loops become `for` and `while`, and WGSL literals drop their suffixes where the context gives
them a type. In WGSL a struct whose only field is an array is an alias of that array
(`alias B=array<vec4i,4>;`), unless a module variable holds it.

## Output

The JSON manifest has `{"dialect", "modules": [{"entry", "stage", "workgroup", "bindings": [{"name",
"id", "group", "binding", "kind"}], "overrides": [{"name", "id", "type"}], "code"}]}`. The kind of a
binding is `read-only-storage`, `storage`, `uniform`, `dynamic-uniform` or `texture`, as in a WebGPU
bind group layout. `id` is the name in the emitted text, which is minified.

A generated Tower module (`-o NAME.tower`) has `shader_module_count()`, `shader_module_at(i)` and, for
every entry, `shader_ENTRY()` with a `ShaderModuleInfo`, `shader_ENTRY_binding(i)` with a
`ShaderBindingInfo` and `shader_ENTRY_override(i)` with a `ShaderOverrideInfo`, all from
`library.graphics.shader_module_info`. Import several generated modules under different names
(`import generated_a as a;`).

With `--one-module` (WGSL), all entries share one text: structs, helpers, constants and overrides
appear once, and entry points get short names too. A storage or workgroup variable that entries use in
different ways is declared once per way, at the same binding, which WGSL allows as long as no entry
point uses two of them, and a helper that reaches such variables has a copy for each combination that
entries call it with. Create the shader module once and give each pipeline its entry point. The
manifest's `code` is at its top level, and each entry has its `entry_point`.

As a Tower module, `--one-module` describes the entries with tables of small numbers rather than a
function per entry, so that a program carries little more than the text:

```tower
import .generated.shaders as gpu;

var info = gpu.shader_module_at(gpu.ShaderEntryIndex.blocks);   // entry: the entry point; code: shared
var binding = gpu.shader_binding_at(gpu.ShaderEntryIndex.blocks, 0);
var constant = gpu.shader_module_override(gpu.ShaderOverrideIndex.COLUMNS);   // constant.id: its key
var index = gpu.shader_override_index(gpu.ShaderEntryIndex.blocks, 0);         // a ShaderOverrideIndex
```

`ShaderEntryIndex` and `ShaderOverrideIndex` name the entries and the module's pipeline constants;
`shader_module_count()`, `shader_module_override_count()`, `shader_override_at(entry, i)` and
`shader_shared_code()` complete the set. The records carry no Tower names (`name`, and a binding's
`id`, are null): `shader_entry_name(i)` and `shader_override_name(i)` return them, and a program keeps
their text only if it calls them.

Use `--entries-per-module N` to keep the same compact tables while limiting the number of
entry points in each WGSL source. A group contains N consecutive entries in `shader_module_at`
order, except for a possibly shorter final group. Each source includes the declarations and
helpers its entries reach. A helper needed by two groups appears in both. A smaller group
can reduce how much code a graphics driver processes for one pipeline and increase the
total amount of shader text.

`N` is a decimal integer from 1 to 4294967295. This option requires `--emit wgsl-module`
and a `.tower` output. It cannot be combined with `--entry` or `--one-module`.
Use the `code` and `code_length` fields of `shader_module_at(i)` instead of calling
`shader_shared_code()`, which is specific to `--one-module`. Entries sharing a text return
the same code pointer. Use that pointer to reuse the WebGPU shader module on one device.
Use `shader_override_at(i, k)` for the constants of entry i. A constant in the global
table may belong only to a different group.

In WGSL, set each override with the pipeline's `constants`, keyed by its `id`. An entry needs only the
overrides in its own list. WebGPU also accepts other constants declared in the selected WGSL source.
With `--one-module`, every constant in the table is declared in that source.

A GLSL text starts with exactly `#version 300 es\n`. Insert
`#define ID VALUE` for every override after that line (`640u` for `u32`, `-3` for `i32`, a value with a
point or an exponent for `f32`, `true` or `false` for `bool`). A GLSL fragment entry writes `out T o_`,
a texture is `uniform highp sampler2D ID`, and a plain uniform is `uniform T ID`, whose location is
found by its `id`.

### WebGL2 vertex attributes and transform feedback

A GLSL vertex entry returns its clip-space position. It can also read vertex attributes,
write named outputs for transform feedback and set the point diameter in pixels.

```tower
[vertex_attribute] var place: vec(f32, 4);
[vertex_output] var recorded: vec(f32, 4);
[point_size] var diameter: f32;

[vertex] fn points(): vec(f32, 4) {
    recorded = place;
    diameter = 7.0;
    return place;
}
```

In the generated module, look up each binding by its Tower `name` in
`shader_points_binding(i)` for `i < shader_points().binding_count`. Pass the `id` of
`recorded` to WebGL2's `transformFeedbackVaryings` **before** linking. After linking,
use the `id` of `place` with `getAttribLocation`. The generated identifiers can differ
between entries. The two kinds are `ShaderBindingKind.VertexAttribute` and
`ShaderBindingKind.VertexOutput` (`vertex-attribute` and `vertex-output` in JSON).
Both leave `group` and `binding` at zero.

Attributes are read-only. Attributes and outputs take scalars or vectors of
`f32`, `i32` or `u32`. Integer outputs use flat interpolation. Each entry can reach
one `[point_size]` variable of type `f32`. It maps to `gl_PointSize` and needs no binding.
These attributes are specific to GLSL vertex entries, including their helpers.

## Tests

`scaffolding/tests/module_shaders` compiles a compute fixture and a graphics fixture in every output
form, reads the tables that `--one-module` writes for the compute fixture (`compute_one_test.tower`),
runs the intrinsics' CPU bodies in the interpreter, and checks that each entry of `refusals.tower`
stops with its own message (`cmake/TowerModuleShaderTests.cmake`). The native and
installed compilers share `distribution/checks/feedback.tower`. The generated binding
test matches each reflected vertex identifier to its declaration.
