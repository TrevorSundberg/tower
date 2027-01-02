# Attributes and staged values

Attributes attach typed metadata to existing declaration entities. They do not
introduce a separate syntax tree or an annotation expression evaluator. Ordinary
Tower functions construct values; the ordinary interpreter evaluates them through
the compile-time dependency graph.

```tower
import tower;

struct Representation { bytes: usize; alignment: usize; }
fn representation(width: usize): Representation {
    return { bytes: width, alignment: width };
}

[representation(4)]
struct Word { value: i32; }
```

Here `Representation` is an ordinary nominal struct. The attribute records its
value on `Word`; it does not itself change `Word`'s layout. A compiler protocol
consumer must explicitly recognize that type and define its behavior. Two
unrelated structs with the same spelling are different attribute types. The
initial implementation accepts one value of each attribute type per declaration.

Module structs, enums, functions, external/exported functions and variables accept
attributes. Attribute expressions must produce structs and satisfy the normal
strict staging rules. Uninstantiated templates and local declaration attributes
are not yet supported. Metadata on a declaration is distinct from metadata on a
referenced type; annotating a variable does not alter its type.
Attributes also leave the ordinary immutability and compile-time-value proofs
available. Fixed annotated bindings keep their declarations for metadata while
executable uses can fold normally. Declaration-only import cycles accept these
bindings under the same staged-value checks as unannotated bindings.

Values may contain nested structs, arrays, numeric/bool/enum fields, null pointers
and typed noncapturing function references. Non-null raw pointers cannot escape
staging. Function values relocate through their bound declarations. Uninitialized
fields, forbidden effects and dependency cycles are diagnosed. There is no runtime
constructor call solely to produce a declaration attribute.

Canonical Foundation stores evaluated metadata using the explicit typed spelling:

```tower
[init(Representation, { bytes: 4, alignment: 4 })]
struct Word { value: i32; }
```

Nested values use the same spelling. Arrays explicitly enumerate indexed members,
for example `init(u8[2], { 0: 3, 1: 7 })`. Every field must be supplied exactly once;
array indexes must be in order. This is the Foundation metadata reconstruction
form, separate from Tower's ordinary `init(Type){ field: value }` expression.
The formatter preserves nominal bindings and function references. Metadata remains
in Foundation text in `.towerbc`; it does not enter the bytecode that runs.
Attributes introduced semantics version 6 of [packages](../playground/README.md).

Compiler consumers use the same `FoundationNode` metadata entities. Lookup by the
bound attribute type is available through `foundation_attribute_get`. Entity
identity is local to a checked graph; source declarations and bindings, rather
than incidental host addresses, establish identity across reconstruction.

## Grammar attributes

Bedrock supplies the same bracket/list syntax with lexical arguments. Foundation
extends the shared `Attribute` rule to ordinary operands. Grammar declarations
continue to validate the narrow values needed by the parser:

```tower
[comment] skip HashComment = /#[^\r\n]*/;
[contextual][pattern] token Pattern = /example/;
[precedence(20, left)] parse Expression |= Expression '+' Expression;
```

Highlight markers include `comment`, `identifier`, `keyword`, `string`, `number`,
`operator`, `pattern`, `type`, `rule` and `capture`. Use `[style("custom")]` for
another style. `[contextual]` applies to tokens, not skips. Precedence is a positive
u32 binding power and `left`, `right` or `nonassoc`; quoted `"L>R"` / `"R<L"` are
also accepted. Ordinary recursive grammar chaining remains available.

When the parser accepts both an identifier and a contextual token of the
same length, `[contextual(Identifier)]` gives the token priority over the
identifier. For example, `library.float_constructors` uses this for `f32_3`
at the start of an expression. A type annotation still accepts the ordinary
name. Longer identifiers such as `f32_3_input` stay intact. Plain
`[contextual]` keeps the usual tie order.

The old `as style`, `when expected` and `@ level direction` forms remain accepted
for compatibility. Duplicate old/new specifications are diagnosed. Attribute
nodes retain source order, spans and canonical grammar formatting.

On a parse declaration, `[expected_before("}", "Add the final arm")]`
can explain a missing rule when the parser encounters a closing brace.
See [grammar-driven diagnostics](parser.md#grammar-driven-diagnostics)
for the conditions and an example.

## Staged aggregate results

Explicit `comptime` also supports struct results outside attributes. Construction,
calls, returns, copying and arithmetic execute through the existing interpreter.
Checked local `copy`/`fill`, including `default`, are supported in strict stages.
Each scalar result field depends on its producer query. Layout is consumed after
publication; padding and interpreter addresses do not become constants. The
producer's private result frame remains alive only until field extraction.

This supplies typed metadata for the standard-type protocol migration. It does
not yet move the built-in type registry into imported standard-type modules or
make arbitrary annotations executable compiler extensions. Those consumers and
the explicit primitive bootstrap contract remain separate implementation work.

## Target provider catalogs

The native driver accepts `--providers catalog.tower` for single-source
Foundation, LLVM, object, executable and compute shader emission. An
application imports its ordinary interface and its entry imports
`selected_provider`. For `--emit shader` the selected marker determines
the device artifact profile. The driver checks the shader source in its
existing shader frontend without importing application device code.
[Shader package invocation](../scaffolding/examples/shader_package/README.md)

The catalog is a separate Tower input. For example,
the following catalog selects between two sibling implementation files.

```tower
import library.provider_constraint;

[provider_for(ProviderLinuxX64Gnu | ProviderWindowsX64Msvc)]
struct desktop {}
[provider_for(ProviderBrowserWebIDL)]
struct canvas {}
```

The marker names `desktop` and `canvas` identify `desktop.tower` and
`canvas.tower` beside the declaring module. Use ASCII identifiers for these
markers. The driver evaluates attributes at the application target's pointer
width, looks up the nominal type through the standard library's
`tower_provider_constraint_v1` declaration, checks its layout and intersects
each mask with the requested ABI. It rejects an empty or unknown mask.
Exactly one declaration must match. When several APIs support the same
target, pass `--api desktop` to narrow the matches by marker name.
An explicit choice still has to support the requested target.

| Catalog bit | Accepted target |
| --- | --- |
| `ProviderLinuxX64Gnu` | `x86_64-linux-gnu`, `x86_64-pc-linux-gnu`, `x86_64-unknown-linux-gnu` |
| `ProviderLinuxArm64Gnu` | `aarch64-linux-gnu`, `aarch64-pc-linux-gnu`, `aarch64-unknown-linux-gnu` |
| `ProviderWindowsX64Msvc` | `x86_64-pc-windows-msvc` |
| `ProviderWindowsX64Gnu` | `x86_64-w64-windows-gnu` |
| `ProviderMacArm64` | `arm64-apple-macos11`, `arm64-apple-darwin`, `aarch64-apple-darwin` |
| `ProviderMacX64` | `x86_64-apple-macos11`, `x86_64-apple-darwin` |
| `ProviderBrowserWebIDL` | `wasm32-unknown-unknown` with `--webidl` |

The compiler binds the selected file before application import resolution.
Only that provider's ordinary imports, definitions and extern declarations
enter the application through this choice. Supply its native libraries or
import libraries with the existing `--link` option. A browser host supplies
the Wasm imports specified by its bridge. The catalog runs no device probe
and supplies no library search paths.

The depfile includes the catalog's imported inputs, the selected application
closure and, for executable output, the normal linker and runtime inputs.
An external build cache must include the compiler, target, catalog path,
`--api`, `--webidl` and the other command arguments in its action key.
Each CLI request checks a fresh catalog. Retained `--unit` compilation,
test discovery, interpreter requests and bytecode packages do not accept
provider selection. The checked-in predecessor can parse catalog attributes.
The [Linux x64 development SDK at 7156c92e](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-linux-x64-7156c92e.tar.gz)
includes the consumer, the graphics catalog and its recording providers.
The archive SHA-256 is `17b1353b94970208bdf9d78a02ab156197a572d92f7abc2d17946e6d57d9441d`.
Run `sha256sum --check SHA256SUMS` in the extracted directory. Its README
gives a recording example and the LLVM 19.1 dependency.

## Static target artifacts

In native application compilation, `[target_artifact(kind, bytes)]` on a
defined, parameterless selector requests an artifact of the declaration it
returns. `bytes` is a reference to an external `fn(usize*): u8*` that the
compiler defines in the application image. The artifact and CPU call can
use the same module-qualified function value. Import `library.target_artifact`
for the nominal protocol. Each accessor has one producer.

`TargetArtifactKind.WordComputeShader` accepts the scalar Vulkan word kernel
on x86-64 Linux GNU. Select the catalog and Vulkan provider with the ordinary
application flags.
The artifact consumer can use the configured provider without importing its
host implementation into the same object. Dependencies include the source
closure, catalog, selected provider and shader tools. The module depfile
tracks source files, including unselected declarations in those files.
[Native application, build and readback](../scaffolding/examples/shader_compute/native_vulkan/README.md)

For separate compilation on the Linux test lane, `--emit shader-object` takes
a library source with one typed `VertexStagePackage` or `FragmentStagePackage`
selector, the target/provider flags, and `-o`. The driver runs the ordinary
selector and shader checks, then roots object lowering at the bound byte
accessor. Link that object with `--link`. A consumer can import the shader
source for CPU calls without a duplicate CPU definition in the stage object.
The [indexed pair](../scaffolding/tests/webgpu/README.md#indexed-tower-vertex-and-flat-rgb-fragment)
demonstrates both application ABIs, depfiles and one-shot compilation.

An indexed Vulkan compute selector can return an exported `fn(u32*): void`.
Import `library.graphics.indexed_word_artifact` and annotate the selector
with `[indexed_word_artifact(storage(), linked_words_bytes)]`. The first
argument is a known `IndexedWordStorage` value. The checked attribute holds
its two u32 coordinates and the bound byte accessor. The indexed emitter
uses those coordinates to decorate the storage buffer. The application
can call the same layout function when it binds the buffer.
[Indexed application and packet checks](../scaffolding/examples/shader_compute/indexed/README.md#run-the-indexed-application-with-resident-vulkan-code-on-linux)

For the color application, `PositionVertexShader` requests a vertex
with a clip position and no varyings. `RgbaFragmentShader` requests a
fragment with integer pixel coordinates and a nominal `FragmentColor*`
output. Use these members of `TargetArtifactKind` with the same
`target_artifact(kind, bytes)` protocol. The Vulkan emitter checks the
selected declaration's signature, body and interface before installing
either product in the application image. Its accessor returns the address
and byte count of a read-only, word-aligned SPIR-V module with device entry
`main`. The image owns both ranges for the process lifetime.

In an ordinary application the two graphics requests alone require only
the device definitions. WebIDL with the WebGPU provider selects the same
declarations and embeds their WGSL bytes in the Wasm image. Both stages
use device entry `main`. A CPU call or runtime function value referring to
either declaration retains its native body. Library builds retain exports.
The indexed and scalar compute requests keep their existing CPU/export rules.

The same indexed selector in a wasm32-unknown-unknown application with
`--webidl --providers` selects the catalog's browser WebGPU provider.
The driver lowers the bound declaration to WGSL and defines the accessor
in the Wasm object. The module constructor borrows the exact UTF-8 range
during its call. No external shader SDK is required for this target.
[WebGPU application and readback](../scaffolding/examples/shader_compute/indexed/README.md#run-the-indexed-application-with-resident-wgsl)

## Code generation hints

`library.optimization` declares `[optimize(hints)]` for functions. The
argument combines `Optimize*` constants with `|`. The LLVM backend maps
them to function attributes; they never change defined behavior.
`OptimizeNoAlias` alone is a promise that the author must keep.

| Constant | LLVM attribute | Meaning |
| --- | --- | --- |
| `OptimizeNoInline` | `noinline` | Keep every call out of line |
| `OptimizeAlwaysInline` | `alwaysinline` | Inline every direct call |
| `OptimizeMinSize` | `minsize`, `optsize` | Smallest code, as clang `-Oz` |
| `OptimizeSize` | `optsize` | Smaller code, as clang `-Os` |
| `OptimizeSpeed` | none | Exempt from `--optimize size` |
| `OptimizeCold` | `cold` | Rarely executed; calls are unlikely |
| `OptimizeNoAlias` | `noalias` on each pointer parameter | Exclusive access to memory modified during the call |

```tower
import tower;
import library.optimization;

[optimize(OptimizeNoInline)] fn encode_stage(x: u32): u32 { return x * 3 + 1; }
[optimize(OptimizeCold | OptimizeNoInline)] fn report_failure(code: u32): u32 { return code ^ 23130; }
[optimize(OptimizeCold)] extern fn abort_encoder(code: u32): void;
```

An extern accepts only `OptimizeCold`. `OptimizeNoInline` with
`OptimizeAlwaysInline`, `OptimizeSpeed` with a size hint and unknown bits
are reported at the declaration. Constant propagation can still remove a
call to a `noinline` function whose result it computes.

`OptimizeNoAlias` corresponds to C's `restrict` on every pointer parameter of
the function. If the call modifies a location accessed through a pointer
parameter, every access to that location must use that parameter or a
pointer derived from it. Read-only inputs may overlap. For example, the two
inputs of `xor_row` below can overlap each other. Neither can overlap
the output bytes. LLVM can then vectorize without runtime overlap checks.

The interpreter ignores this promise. Breaking it in compiled code gives
undefined results. The promise applies to pointer parameters.

```tower
import tower;
import library.optimization;

[optimize(OptimizeNoAlias)] fn xor_row(out: u8*, left: u8*, right: u8*, count: usize): void {
    for (var i: usize = 0 .. count) { out[i] = left[i] ^ right[i]; }
}
```

`tower --optimize size` gives every defined function of the object
`minsize` and `optsize`, as a clang `#pragma clang attribute` for
`minsize` does for a file. A function marked `OptimizeSpeed` keeps the
speed pipeline and one marked `OptimizeSize` keeps `optsize` only. The
list of passes stays the same, as [ordinary_passes.tower](../scaffolding/backend/ordinary_passes.tower)
has it. The default `--optimize speed` adds no attribute.

`tower --small-aggregates registers` passes small aggregates between
internal functions as values. After optimization, a function that returns
an aggregate of 1, 2, 4 or 8 bytes through its result slot returns an
integer instead, and each caller stores that integer into its slot right
after the call. This happens only where nothing can tell the difference:
the function writes every byte of the slot just before each return, or it
cannot capture the slot and every caller passes a private local slot,
whose bytes then also go into the call. Argument promotion then turns
read-only aggregate parameters into scalars. A
one-field handle such as `struct JsValue { handle: u32; }` then needs no
stack frame in its callers. Exported and foreign functions keep the C
ABI, and functions used as values keep their signatures. The default
`memory` keeps the existing output.

`tower --slp-vectorization off` compiles without LLVM's SLP vectorizer,
which merges adjacent scalar operations and stores into vector ones. In
LLVM 19 it can give different code for the same program on different
hosts: it sorts the stores of a block with a comparator that is not a
strict weak ordering when the stored values mix integer division or
remainder with other binary operators, and libstdc++, libc++ and the
Microsoft C++ library sort such stores differently. With the option, the
LLVM IR and objects no longer depend on the C++ library that built the
host's LLVM. LLVM reads the switch for the whole compiler process. The
default `on` keeps the existing output.

## Freestanding functions

Use `--no-builtins` when the target lacks a standard C library. For
example, Clang can replace a zero-terminated byte loop in emitted LLVM
IR with a call to `strlen`. The `"no-builtins"` function attribute
disables this recognition in Tower's LLVM optimizer and remains in the
IR for a later Clang or link-time optimization pass.

This option applies to one ordinary source and its imports. It leaves
explicit calls and target support routines intact. The program can still
need a runtime for operations such as memory copies and allocation.
The default keeps LLVM library recognition enabled.

## Sanitizer attributes for native LLVM IR

Use `--sanitize address`, `--sanitize memory` or `--sanitize thread` to
mark every function defined in a native LLVM module. Compile the resulting
IR with the matching Clang option. For example, to produce an object
with AddressSanitizer checks on a supported native target, run

```sh
tower module.tower --library --emit llvm-optimized --sanitize address -o module.ll
clang -O1 -fsanitize=address -c module.ll -o module.o
```

Pass the same `-fsanitize=address` to Clang at the final link to include
its runtime. Check your target's Clang runtime support before choosing a
mode. Use a single mode per build. MemorySanitizer needs matching
instrumentation in the code that supplies data to the program.

The flag applies to `--emit llvm` and `--emit llvm-optimized` for one
ordinary native source and its imports. Declarations stay unchanged, so
compile their implementations with the same sanitizer separately.
The attributes tell Clang which definitions to instrument. The LLVM text
still needs to pass through Clang for the checks to run. The driver
rejects the flag for object and executable output, Wasm, test runs,
interpreters, Stronghold and temporal profiles.

## Link names

`library.link_name` declares `[link_name("symbol")]` for extern and
exported functions. The object symbol, wasm import name and wasm export
name use the given bytes instead of the Tower name, so names that Tower
reserves can still be foreign symbols:

```tower
import tower;
import library.link_name;

[link_name("free")] extern fn c_free(pointer: void*): void;
[link_name("hme_version")] export fn version(): u32 { return 2; }
```

Calls use the Tower name. The constructor copies 1 to 128 nonzero bytes
into a `u8[128]` field, so the attribute survives canonical Foundation.
A link name on an ordinary function, a duplicate symbol, a Tower runtime
name such as `tower_trap`, Stronghold symbols and temporal execution
profiles are rejected. `--interpret` has no foreign bindings for these
declarations, as for every other extern. The existing
[foreign-name spellings](../scaffolding/backend/FOREIGN.md), such as
``extern fn `c_name(void free(void* p))`(p: void*): void;``, remain an
alternative that also derives C++ names.

On wasm targets an extern is imported from the module `env` unless
`[link_module("module")]` names another, so a WASI call needs no renaming
step after linking:

```tower
import tower;
import library.link_name;

[link_module("wasi_snapshot_preview1")] [link_name("proc_exit")]
extern fn wasi_exit(code: i32): void;
```

The module name holds 1 to 64 nonzero bytes. Other targets have no import
modules and ignore it; on a function with a body it is an error.

A part of Tower's own runtime is a library that defines what every program
calls. `--library --runtime` lets link names be `tower_allocate`,
`tower_trap` and the other reserved ones. The function takes the place of the
compiler's declaration, so the module's own `alloc` calls it too, and it must
have the same types. An exported function without a link name stays inside the
object, because another part of the runtime may contain the same helper. Add
`--no-builtins` if the module defines `memcpy`, `memmove` or `memset`.

## LLVM intrinsics

`library.link_name` also declares `[llvm_intrinsic("name")]` for a Tower
function whose body defines what an LLVM intrinsic computes:

```tower
import tower;
import library.link_name;

[llvm_intrinsic("llvm.fptosi.sat.i32.f32")] fn saturate(value: f32): i32 {
    if value != value { return 0; }
    if value >= 2147483648.0 { return 2147483647; }
    if value < -2147483648.0 { return -2147483647 - 1; }
    return convert(i32, value);
}
```

On a processor without instructions for them, such as x64 without SSE4.1, scalar
`llvm.floor`, `llvm.ceil`, `llvm.trunc` and `llvm.roundeven` on `f32` and `f64` keep
the Tower bodies, inlined. LLVM would call C's math library, which many programs
don't have, and Windows and macOS 11 lack `roundeven` altogether. With `--cpu x86-64-v2`
or `--target-features +sse4.1` each is one instruction. A plain `extern fn floorf`
still needs a provider.

The usual LLVM lowering replaces the body with one call of the named intrinsic,
declared with the function's own parameter and result types, and always
inlines it, so on wasm32 `saturate` is `i32.trunc_sat_f32_s`. Some names,
such as `llvm.sqrt.f32`, are one of [Tower's own instructions](tower-instructions.md).
`compiler/operation_names.tower` lists them. Bytecode and everything else that
comes from these instructions has one for each such call. `--interpret`,
compile-time evaluation and the other emitters run the body, which must give
the same results. The name is the full mangled intrinsic
name of 1 to 64 bytes, and each parameter is one operand; an intrinsic with
an immediate operand, or with a result of another type, needs a wrapper. An
unknown name, or two functions with one name and different types, are
rejected. `library.float_math` defines its square roots, roundings and
saturating conversions this way, so they also run in `--interpret`. A
backtick declaration such as ``extern fn `llvm.sqrt.f32`(value: f32): f32;``
still calls the intrinsic directly, but only in compiled code.
