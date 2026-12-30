# Tower language development

Status: staged design, reviewed 2026-11-20 after the expression/import migration.
Only the implementation ledger describes implemented behavior; publication and
validation are recorded separately in the journal. Proposed syntax below is not
accepted source syntax yet.

## Architectural contract

Bedrock describes grammars. Foundation describes executable operations and their
types. Tower supplies the language people use, including compiler authors. New
implementation and functional tests are Tower source; browser transport may use
JavaScript. No new native seed or native implementation is part of this plan.

Parsing, binding, types, generated code, reflection and execution enrich the same
entities. Lowering must produce compilable Foundation with equivalent bindings,
effect order, scope and lifetime. A second semantic AST/IR is not needed. Retain
surface metadata and provenance on those entities for tools and reflection.

## Dependency order and milestones

### Immediate C-level capability sequence (2026-11-21)

The user requested this sequence after struct values and ordinary named bindings
are published with a working bootstrap. Target practical C-level capabilities,
using C89 as the first completeness baseline; this is not a claim of C source or
ABI compatibility. Tower's explicit conversions, defined arithmetic, modules and
staging remain intentional language choices. Keep all new implementation/tests
in Tower and use the shared ECS/dependency/worker architecture.

1. **Floating point.** Implement first-class `f32`/`f64` values, literals, unary
   and binary operations, comparisons, explicit numeric conversions, memory/layout,
   formatting and diagnostics. Specify rounding, signed zero, infinities, NaNs,
   subnormals and conversion boundaries before folding. Strict compile-time and
   portable interpreted execution need deterministic Tower-owned arithmetic;
   native/Wasm lowering must preserve that same profile. Test independent known
   bit patterns, boundary cases, round trips and interpreter/backend agreement.
   Define the supported extended-precision/C `long double` ABI separately rather
   than silently equating every C floating type with f64.
2. **First-class functions and indirect calls.** Typed function values, assignment,
   parameter/result passing, nullability, address-taking and indirect calls on
   the same entities. Define identity, lifetime, target representation and ABI;
   support plain noncapturing functions before closures. Verify recursion,
   callback tables, native foreign callbacks and Wasm table signatures. Exported
   callbacks must not depend on an unexecuted module initializer.
   The noncapturing implementation now uses `function(Result, Parameters...)`;
   see [function values](function-values.md) for supported behavior and remaining
   closure, variadic and external aggregate ABI work. Publication evidence is
   recorded in the ongoing journal.
3. **Unions and bit-fields.** Shared storage/layout, explicit overlap and access
   rules, named fields, target-controlled packing/alignment and diagnostics.
   Distinguish raw C-style storage from later safe tagged variants. Preserve
   compilable Foundation spellings and define union reinterpretation semantics.
4. **Complete C interoperability.** Target-specific aggregate argument/result
   classification, variadic calls/functions and default argument promotions at
   foreign boundaries, callback conventions, data linkage and library coverage.
   Test each supported ABI with existing third-party toolchains; internal struct
   value lowering alone is not evidence of external ABI compatibility.
5. **Completeness audit.** The i8/i16/u16 scalar gap is implemented ahead of the
   function-value milestone; see [byte and short integers](narrow-integers.md)
   for exact layouts, conversions, signed operations and ABI scope. Publication
   and validation evidence remain in the journal. Inventory pointer
   ordering/difference, volatile accesses, static local storage,
   initializer/string/character/numeric spellings, control-flow equivalents and
   standard-library facilities. Give every C89 capability an implemented,
   intentionally different, externally supplied or missing status with a test.
   Do not declare parity from an operator checklist or from self-hosting alone.

Each milestone needs the ordinary interpreter, canonical Foundation round trips,
typed lowering, serial/parallel determinism and a published compatible bootstrap
before compiler-source adoption. New Foundation value types/operations are allowed
where required by these capabilities; parser conveniences remain in Tower rules.

#### Floating-point implementation entry point

Implementation update (2026-11-21, validated for release): scalar f32/f64 now pass
native and browser checks for exact literals, shared strict arithmetic, conversions,
staging, struct/container storage, canonical/optimized Foundation and 1/2/4/8
worker determinism. Native-compiled Wasm language/output fixtures, two successive
browser compiler generations, relocated bootstrap execution and the default clean
successor build pass too. See [the implemented contract](floating-point.md) and
the journal for publication receipts. The following paragraphs preserve the
initial audit and its rationale; they no longer describe absent scalar support.

The first source audit found no executable floating scalar kind: Foundation types,
the interpreter value bits, and LLVM lowering currently handle integers/pointers.
The foreign-name reader recognizes C/C++ float/double spellings for mangling;
that does not establish floating argument/value support.

Begin with Tower-owned binary32/binary64 bit arithmetic used by ordinary runtime
interpretation and staged execution alike. Proposed initial strict profile:
nearest/ties-to-even rounding, gradual underflow, signed zero, infinities, and one
positive quiet NaN for binary arithmetic results. Storage, copying and explicit bit
reinterpretation must preserve the supplied bits. Negation must flip the sign
bit, including zero; lowering it as subtraction from positive zero is insufficient.
Numeric conversion to integers must explicitly check range after truncation.
These are design decisions to implement and test, not current language behavior.

Do not delegate the strict contract to host arithmetic or assume Wasm alone makes
NaN bits deterministic. The [WebAssembly numeric specification](https://webassembly.github.io/spec/core/exec/numerics.html)
permits multiple NaN results under its ordinary profile. The
[SoftFloat interface documentation](https://www.jhauser.us/arithmetic/SoftFloat-3/doc/SoftFloat.html)
is a useful independent reference for rounding and boundary validation; it is not
a dependency or a new C implementation to import. Test the Tower kernel against
independent known bit patterns before wiring shared scalar components, literal
parsing/formatting, interpreter operations and LLVM lowering. Keep scratch local
to each query/worker and include the numeric policy in semantic/cache identity.

#### Standard types defined in Tower: prerequisite before vectors

User priority, updated 2026-11-22: implement the existing types themselves in
Tower before vector/vectorization work. Keep all built-in definitions and shared
operator, conversion and literal policies in `types.tower` until its size warrants
splitting. Writing a compiler switch in Tower is not sufficient. Concrete named
types such as i32 and f32 must define their complete behavior through the protocol,
and pointers, references, arrays, structs, functions and other type families
should be constructed through Tower implementations of a common type protocol.

Foundation imports these standard definitions. Bedrock remains the grammar and
bootstrap layer and must not import the i32/f32/standard-type prelude. Tower
builds richer syntax above Foundation. The compiler's own implementation using
integers does not make integers part of the Bedrock source-language prelude.
Implemented 2026-11-22: Foundation imports `foundation_syntax.tower` (the unchanged
instruction-like grammar) and `types.tower`, which imports dedicated definitions
under `types/` for all thirteen standard scalar names. The compiler no longer
creates those names in `semantic_initialize`. Module-level bindings such as
`var Word: type = integer_type(16, 0);` resolve through ordinary type lookup and
declaration dependencies. Integer modules instantiate shared signed/unsigned
type constructors; `usize` selects the explicit target's address representation.
Bedrock does not import this prelude.

Primitive `integer_type`, `float_type`, `boolean_type`, `empty_type` and
`address_type` applications select the existing execution representations.
`pointer_type` and `array_type` share construction with the surface `T*`/`T[N]`
forms. These are explicit Foundation boundaries, not public numeric type IDs.
Canonical Foundation imports the grammar-only module and spells representations
explicitly, including source type declarations, so changing the definition of
`i32` cannot silently reinterpret an already compiled graph.

Scope of this step: transparent module type bindings, existing type constructors,
source-selected primitive representations, and their normal runtime/compile-time
value operations. Closed integer expressions and arithmetic over bound numeric
type parameters now use ordinary interpreter queries in constructor arguments
and array extents; see [computed type arguments](computed-type-arguments.md).
Ordinary immutable binding captures and helper-call results now work during type
construction. Ordinary type-valued functions, local mutable metatype storage and
immutable local type bindings are implemented; see [type values](type-values.md).
Dynamic representation construction inside those functions, reflected operation
attributes and source-selectable literal-default policies remain work below. Existing
numeric literal defaults remain the execution profile's signed 32-bit / binary64
defaults; redefining a name does not redefine the literal policy. There is no new
constant evaluator. Ordinary `comptime` calls with the source-defined types use
the existing interpreter and dependency graph.

- [ ] Audit every built-in tag/name/layout/operation special case, including
  bool, void, integer/float widths, target-sized integers, pointer/reference
  families, arrays, nominal structs/enums, function values and type values.
- [ ] Define the smallest shared ECS type/operation protocol: construction and
  identity, value representation, target layout/ABI, literal construction,
  checking/conversion/operator behavior, reflection and canonical Foundation.
  Type definitions and implementations remain ordinary Tower source, with
  deterministic staged execution and tracked dependencies.
- [ ] Specify the irreducible foundation execution/representation primitives
  and bootstrap order explicitly. Avoid an infinite dependency between defining
  i32 and executing its definition. Build each successor with its predecessor;
  do not solve the cycle by moving the standard type prelude into Bedrock or by
  treating LLVM types as Tower's semantic authority.
- [ ] Consolidate standard definitions in `types.tower`, imported by Foundation.
  Share generic integer/floating implementations instead of duplicating arithmetic
  for every width. Move every named primitive's operators, conversion and literal
  policies out of compiler special cases and into those source definitions.
  Struct declarations and pointer/array/function syntax invoke these same type
  constructors. Reference policy remains explicit; this does not imply ownership
  or safety semantics that are not implemented today.
  The named scalar module portion is implemented above; a fully reflected common
  operation protocol and general dynamic type construction are still pending.
  Executed functions can select/return existing types through ordinary control
  flow; legacy nominal constructors still retain a separate early-identity path.
- [ ] Migrate checking, literals/default inference, interpreter/staging, formatter
  and LLVM/other target implementations incrementally to the protocol. Keep one
  authoritative graph with compilable Foundation spellings; derived fast paths
  may specialize proven operation contracts without owning a second type model.
- [ ] Validate exact scalar bits/traps, layouts/ABI, Foundation round trips,
  worker determinism and differential execution. Publish a complete compatible
  bootstrap and prove a clean successor before migrating compiler/build sources.
- [ ] Resume fixed vectors through this same type-definition mechanism once the
  existing type migration works; avoid another hardcoded tag per lane count.

This supersedes the earlier suggestion to begin fixed vectors immediately after
function values. It is a planned architecture migration, not implemented behavior.

#### Core vector direction requested 2026-11-21

The owner selected `f32_2`, `f32_3` and `f32_4` for fixed floating-point vectors. [library.float_vectors](../scaffolding/library/float_vectors.tower) provides the by-value math functions. The image APIs use the same four-lane type through [library.fixed_vectors](../scaffolding/library/fixed_vectors.tower).

- [x] Define the three widths as ordinary Tower types. Provide typed by-value addition and scalar multiplication for CPU callers.
- [x] Expose the canonical four-channel `f32_4` directly. Use `f32_4` in the sampled/storage image APIs and the water-mip source.
- [x] Use the same four-lane type in the image API and through both vector-library imports.
- [ ] Bind ordinary vector arithmetic and component access (including coordinate and color aliases and swizzles) through the shared type/checking path. Exercise the same expressions on CPU, Vulkan SPIR-V and WebGPU WGSL.
- [ ] When the compiler supports alternate lane names in both field access and named initialization, alias the compatibility module’s two- and three-lane types to `vec(f32, 2)` and `vec(f32, 3)`. Cover existing `{r, g, b}` and `{x, y, z}` callers with the matched compiler.
- [x] Compile the ordinary four-lane addition and scale helper bodies to packed operations on both image targets. The water-mip kernel uses them. Two- and three-lane helper bodies have native CPU, Vulkan and WebGPU readback coverage. [Checked image vector calls](temporal-opcode-research-journal.md#checked-image-vector-calls-on-host-12)
- [ ] Use shared infix expressions for the four-tap mip average when the frontend publishes their checked representation. Verify the operation order and guard pixels. Rendering assignment `c7608c97` owns this GPU adoption.


Make fixed-size numeric vectors part of the language's core value/type model,
usable in ordinary CPU programs, portable interpretation and GPU code. The user
wants convenient float3/float4-style math and Burst-like SIMD optimization to
share this model, including swizzles on every supported vector family.

Proposed naming: ordinary type aliases `f32_1`, `f32_2`, `f32_3`, `f32_4`, `i32_4`,
`u32_4`, and corresponding boolean masks, backed by a single type-producing
application such as `vec(f32, 4)`. Resolve these through ordinary names/type
objects; do not add reserved type keywords or angle-bracket parsing. Keep the
growable collection `vector(T)` distinct: it owns storage and a runtime length,
whereas these values have a statically known lane count. Exact names, supported
initial widths and whether wider/scalable forms need a separate application
remain open. Start practical work with scalar-compatible one-lane behavior and
2/3/4-lane fixed values alongside floats.

User clarification, 2026-11-21: compute and graphics shader targeting is a design
requirement for these types, including GLSL/HLSL-style source generation,
SPIR-V tooling/optimization, DXIL and direct WGSL. Pending tasks:

- [ ] Specify whether `f32_1` is exactly the `f32` type alias (preferred starting
  proposal), including inference, overload identity, `.x`/`.r`, repeated read
  swizzles, construction, indexing and masks. A true alias cannot have a distinct
  interface from `f32`; either share the interface or deliberately choose a
  distinct wrapper. Keep backend scalar representation independent of that choice.
- [ ] Define target legality for 1/2/3/4 lanes and scalarize one-lane values for
  baseline SPIR-V/WGSL. HLSL permits one-component vectors; base SPIR-V
  `OpTypeVector` requires at least two components. The optional
  `SPV_EXT_long_vector` changes this, so never silently require it for `f32_1`.
  Record explicit SPIR-V version, client environment and capability requirements.
- [ ] Specify scalar/vector arithmetic, masks, conversions and swizzle sequencing
  once on shared ECS types/operations with compilable Foundation spellings and
  portable interpreter behavior. Keep type names ordinary bindings; avoid a new
  hardcoded scalar-tag family solely for each lane count.
- [ ] Define CPU ABI and shader-buffer layouts independently, including 3-lane
  size/alignment/stride, padding, boolean storage and matrix conventions later.
  Never infer GPU buffer compatibility from CPU register allocation or sizeof.
- [ ] Add explicit compute/vertex/fragment entry contracts, stage I/O, resources,
  address spaces, workgroup sizes, barriers, memory semantics and uniformity.
  Reject unsupported recursion, indirect calls and effects for a selected shader
  profile; eligible specialization/devirtualization must be proven before emission.
- [ ] Plan GLSL/HLSL source emitters plus SPIR-V/Vulkan, DXIL/DirectX and direct
  WGSL/WebGPU paths on the same nodes. Integrate upstream validators/optimizers
  incrementally as reference tools, then translate needed machinery into Tower.
  SPIR-V is a target artifact, not a replacement semantic storage format.
- [ ] Test Foundation round trips, worker determinism, lane bits and swizzle
  aliasing, explicit layout fixtures and real compute/graphics shader validation.
  Compare CPU reference execution against eligible GPU kernels under a declared
  numeric profile. Preserve strict folding/runtime agreement; require explicit
  relaxed policies for contraction, reassociation, derivatives and sampling.

References checked for this clarification:
[SPIR-V type instructions](https://registry.khronos.org/SPIR-V/specs/unified1/SPIRV.html#_type_declaration_instructions),
[optional long-vector extension](https://github.com/KhronosGroup/SPIRV-Registry/blob/main/extensions/EXT/SPV_EXT_long_vector.asciidoc),
[HLSL vector types](https://learn.microsoft.com/en-us/windows/win32/direct3dhlsl/dx-graphics-hlsl-vector),
and [WGSL layout](https://www.w3.org/TR/WGSL/#alignment-and-size).
These are planned tasks, not implemented vector or shader support.

One logical vector need not occupy one machine register. Preserve its lane count
and semantics while choosing scalar instructions, SSE/AVX, NEON, Wasm SIMD or
shader vector operations under the selected target. A three-lane value must not
read a fourth element or expose a padding lane. SIMD across loop iterations is
a separate compiler optimization over the same operations: ordinary `for` and
`foreach` code should benefit when alias, access, effect and cost analysis permit.
Do not require handwritten intrinsics, promise automatic vectorization of every
loop, or silently rearrange address-observable array/struct storage. GPU vector
components are also distinct from invocation/subgroup lanes and synchronization.

Proposed shared operation surface: component arithmetic, explicit numeric
conversions, scalar splats, construction/extraction/insertion, comparison masks,
`select`/`any`/`all`, and math such as dot/cross/length/normalize. Specify scalar
broadcast and scalar-versus-mask equality rules before implementation; avoid an
implicit mask-to-bool condition. Bounds, zero-length normalization, integer
overflow, divide-by-zero and masked-lane effects need explicit contracts. Reduction
order and contraction/reassociation must respect the strict floating profile;
relaxed math is a separate explicit profile, including in staging/cache identity.

Swizzles should work on integer, floating and mask vectors on CPU and GPU alike.
Propose `.xyzw` and `.rgba` read/write spellings, reads with repetition, and unique
destination lanes for assignment. Evaluate the destination once and snapshot the
right side before overlapping writes (`v.xy = v.yx`). Diagnose out-of-range lanes
and duplicate writable selectors. Longer vectors still need ordinary indexed
lane operations; four-letter aliases must not become a language-wide lane limit.
Implemented on 2026-12-13 for vector-like structs through named library
functions (see [Vector lanes and swizzles](tower.md#vector-lanes-and-swizzles));
mask vectors and GPU lowering of the library functions remain open.

Attach vector element/count/type identity and operations to the existing ECS
entities; use the same checking, interpreter, formatter and backend inputs.
Provide compilable Foundation type/operation spellings, including shuffle/select,
and reversible canonical round trips. Keep independent checking/lowering in
CompilerWork jobs with private scratch and deterministic publication. Scalar
fallbacks and accelerated variants must satisfy the selected semantics, with
capabilities explicit and no unsupported instructions in a baseline variant.

Separate logical values from target layout/ABI. Record lane size, alignment,
array stride, padding, address spaces and external/shader buffer profiles. A
CPU register's width does not determine a buffer's byte layout; for example,
[WGSL defines different size and alignment for three-component vectors](https://www.w3.org/TR/WGSL/#alignment-and-size).
Support SPIR-V/Vulkan, DXIL/DirectX and direct WGSL/WebGPU emission with legality
checks and documented portable fallbacks, without forcing WGSL through SPIR-V.
CPU reference execution of shader math, including ocean waves and buoyancy,
remains a motivating use case. Context-dependent derivatives/sampling/collectives
retain their separately specified policies.

Use [Burst's vector support](https://docs.unity.cn/Packages/com.unity.burst%401.4/manual/docs/CSharpLanguageSupport_Types.html)
as a usability reference and [LLVM's loop/SLP vectorizers](https://llvm.org/docs/Vectorizers.html)
as initial implementation machinery and comparison points. This direction does
not claim their exact API, hardware mapping or performance. Validate lane bits,
swizzle aliasing, layouts, Foundation round trips, CPU/interpreter/GPU agreement
under eligible profiles, worker determinism and actual generated instructions.
Floating scalar semantics remain the first dependency; this vector track extends
that milestone without dropping first-class functions or the remaining C-level
capability work above. All new implementation/tests stay in Tower.

### Existing broader roadmap

The subsequent instruction is to complete this roadmap, not stop after the first
milestone. The shared compiler infrastructure below is a cross-cutting requirement
for all remaining stages, including parallel execution at large project sizes.

1. **Structured control flow and collection basics.** Implement statement `match`
   with braced arms, a mandatory final `_` arm, literal alternatives and exactly
   one subject evaluation. Add braced `while`. Lower both to existing Foundation
   blocks, locals, comparisons, ifs and loops. Add explicit vector pop/transfer
   operations and generic stack/queue libraries with failure-preserving APIs.
   Exercise ordinary type templates, both interpreters, raw/optimized LLVM and
   canonical Foundation round trips. This is the first implementation slice.
   Scoped C-style `for` is also implemented above Foundation, following the
   [whole-source loop audit](research/tower-loop-audit.md). It does not depend on
   the general borrowed iterator/ownership work in stage 6. Explicit scoped `defer`
   is implemented using existing Foundation blocks at structured exits; this does
   not implement implicit destruction or the future ownership system.
2. **Bindings and dependency queries.** Make a file's canonical module identity
   its namespace. Module aliases and `import {A, B} from "path";` are implemented.
   Per-name renaming remains a proposal. Bare filenames alone are not
   identities: two directories may contain the same basename. The API supplies
   identities and display names. Separate source visibility from foreign-symbol
   `export`; preserve explicit runtime initialization order. Track declaration,
   type, layout, body, specialization and evaluation dependencies separately.
   Unused declarations need not instantiate or execute, but syntax/grammar reads
   and ordered module effects remain dependencies. The 2026-11-20 binding slice implements module ownership, aliases, direct
   import visibility and the compiler import migration. Single-name imports now
   use the same declaration tables. Re-exports and declaration-level dependency
   queries remain pending.
3. **Nominal enums and exact resolution.** `enum State: u32 { Idle, Busy = 4 }`
   should create a distinct reflected type, named members and a specified integer
   representation. `State.Idle` is a value. Reject implicit integer/enum and
   cross-enum conversions. Check discriminant overflow/duplicates, forward member
   dependencies and cycles. Decide separately whether aliases/flags are allowed.
   Preserve enum identity and member metadata in Foundation text; do not ship
   integer aliases or collections of getter functions disguised as nominal enums.
   Add finite-enum exhaustiveness and duplicate/unreachable match diagnostics.
4. **Expressions and exact overloads.** Tower now installs C/C++-style grouping
   through explicit numeric precedence on its shared grammar entities. This
   supersedes the initial layered-first proposal: eligible shift/reduce choices
   are made during table construction, without generated precedence tiers or
   a second runtime expression parser. Ordinary layered rules still work.
   Nested expressions lower into Foundation temporaries in left-to-right effect
   order, with branches for short circuit and conditional evaluation. Future
   overloads must resolve operators/calls by exact argument types, diagnose ambiguity,
   and require explicit conversions. No overload ranking or implicit promotions.
5. **Deterministic staged execution.** `comptime` requests ordinary graph
   interpreter execution after demanded dependencies resolve. It is a stage,
   not a separate expression evaluator. Accept arbitrary Tower values as staged
   arguments and results: aggregates, containers, graphs, functions and function
   pointers as well as types and scalars. Type/integer-only specialization is a
   bootstrap limitation, not the language contract. Give the evaluator explicit semantics,
   target/layout, capabilities, resource limits, dependency recorder and virtual
   inputs. A file read records canonical identity, existence and bytes (including
   failed lookup dependencies); changing byte five invalidates its consumers.
   Reject untracked clock/random/network/process/foreign effects in strict mode.
   Explicit capabilities may acquire network responses, including by opening a
   socket and waiting; record those responses as build inputs with replay and
   invalidation policies. See the arbitrary-value staging contract below.
   Materialize results as Foundation values with relocation-aware owned storage;
   a host address cannot become a constant. Ordinary scalar `var` bindings now
   infer fixed compile-time values through these same queries; the former
   `const Name()` function shorthand is retired. Broader values remain future work.
6. **Ownership, initialization and iterator protocol.** Specify move/borrow/drop
   before implicit container transfers. Owning values should transfer ownership;
   copying requires an explicit clone. Moved-from state, self-move, replacement,
   aliasing and early-exit cleanup need defined behavior. No garbage collector.
   Define one typed iterator protocol (begin/next/borrowed element), then implement
   `foreach` using it for arrays, spans, vectors, queues and maps. Evaluate the
   source once; specify invalidation and mutation rules. Add a common initializer
   protocol, struct field completeness/duplicate checks, and allocation plus
   placement initialization syntax with explicit failure/drop behavior.
   Add ordinary tagged `result(T, E)` and `option(T)` values once aggregate
   construction, return and ownership rules work; these are the error/absence
   contracts for containers, file access and compiler APIs.
7. **Properties, constraints and reflection.** Keep free functions and explicit
   receiver parameters, e.g. `get_length(this: Vector*)`. A property groups those
   functions as metadata; sugar supplies the receiver once. If dot calls are
   added, `value.f(x)` means `f(&value, x)` only when an exact viable receiver
   binding exists. Static constraints describe required signatures/operations on
   type values. Optional runtime interfaces are explicit borrowed object + table
   pairs, with no class hierarchy, GC, or hidden object header. Reflection queries
   shared type/field/function/property/attribute entities. Emit only requested
   runtime descriptors; determinism and stable identity cannot use host addresses.
8. **Code evaluation and attributes.** `eval` consumes text, an explicit grammar,
   scope/module environment, target and capabilities through the compiler API.
   Runtime evaluation uses the portable interpreter; compile-time evaluation
   uses the same pipeline/stage contract. Generated source becomes a tracked
   input with useful provenance. Attributes such as `[Attribute(arguments)]` are
   typed compile-time values attached to the following declaration, not another
   use of provisional grammar `as style` metadata. Attribute evaluation also
   participates in dependency queries and cycle diagnostics.
9. **Adopt throughout the compiler.** Migrate one subsystem at a time, using the
   same Tower imports, containers, enums and expressions as applications. Keep
   before/after behavior, canonical text, deterministic outputs and performance
   measurements. Replace foundational numeric tags only after preserving their
   transitional foreign ABI. Remove superseded helpers when the successor works.
10. **Unified asynchronous completion and jobs.** Provide very low overhead
    coroutines/async execution, native thread joining and compiler/job-group
    joining through a common typed completion protocol. Develop it with the
    shared work graph and ownership/result model below. This is a language and
    runtime goal, not a claim that async/await or thread creation currently works.

## Next slice after expressions: compile-time execution and type queries

Recommendation from the 2026-11-20 source/journal/TODO audit: implement a
dependency-backed `decltype(expression)` query first, then ordinary deterministic
`comptime` execution on the same query infrastructure. The user confirms that
`for`/`foreach` are being implemented separately; iteration and container migration
are outside this slice. Exact overloads remain open, but do not require a complete
overload system to deliver type queries. These are proposed implementation steps,
not features added by this assessment.

The existing `var name = initializer` inference, nominal enums, match/while,
parenthesized type specialization and vector/stack/queue libraries already work.
The former `const Name: T = value;` function shorthand is superseded by ordinary
`var` binding inference; see [value semantics](struct-values-and-bindings.md).
`examples/foreach.tower` demonstrates grammar captures and
local grammar replacement, not executable collection iteration.

### 1. Unevaluated type queries and shared dependency resolution

Proposed `decltype(expr)` returns the existing semantic type entity after name
and expression-type dependencies finish. It must work in annotations and ordinary
parenthesized type arguments. For example, `decltype(values.data[0])` can supply
an element type without reading element zero, even when the vector is empty.
`decltype(make_value())` determines the call's result type without executing the
call. This is distinct from `comptime make_value()`, which explicitly executes it.

Reuse the normal expression checker and resolved type components; introduce an
unevaluated query mode rather than executing an expression and throwing away its
result. Check names, exact operand types, scopes and dependent specializations.
Do not load storage, increment a variable, allocate a runtime object or call a
foreign function just to discover its type. A dependency may itself demand a
staged type constructor; that is a separate evaluation query with its own effects.
An explicit function signature need not demand its body or the returned type's
layout. Inferred/dependent signatures can demand the dependencies that determine
them. Ambiguous expressions such as an unconstrained null need explicit rules.

Use Tower's existing type and place model. Parentheses preserve grouping and
provenance without changing the result type. C++'s lvalue/rvalue reference rules
are not implied by borrowing its `decltype` spelling; Tower has no such reference
type contract today. Resolve surface uses to concrete Foundation types, retaining
source/query metadata on the same entities. General first-class type values later
need their own compilable Foundation representation and identity contract, not
numeric host/entity addresses exposed as language type IDs.

Replace separate recursive declaration/type state with queries for binding,
expression type, function signature/body, specialization, layout and evaluation.
Keep type identity separate from layout so pointer-recursive declarations remain
legal. Record actual dependency chains, including qualified lookup and completed
scope membership; a name miss must depend on the scope/module revision too.
Keep module-wide forward binding, lexical local scope, ordered initialization and
incremental grammar activation. A ready type is not permission to run its initializer.

The initial audit identified serial layout kernels, recursive declaration
inference, a shared mutable semantic context and no running-query suspension.
The current checkout now has real native worker kernels for layout, staged
execution, declaration dependency discovery and member-readiness scans; it has
read/write claims, dynamic suspension/yield, stale dispatch rejection and cycle
paths. The 1,024-entry module inference/decltype chains no longer use recursive
inference. Function signatures and record fields participate in declaration
ordering. Eligible body checking and expression lowering now have worker kernels.
Ordinary statement runs now resume on workers across nested lexical blocks,
if/else branches and Foundation loop bodies. The body query suspends on each
construction receipt; a structural if condition prepares only its header before
its branches resume. Lexical/control cursors, defer state and scratch ownership
survive on the existing ECS work component, and source-window diagnostics remain
independent of worker count. Surface while/for/foreach bodies, ordinary match
arms/fallbacks and deferred blocks use these continuations too. Structural loop
headers and foreach protocols prepare once before body workers resume; match
patterns remain ordered with their bodies. Individual structural expressions,
type interning and within-world editor observation still need further continuation
work. Explicit-world completion/inspection services now run
as independent native unit jobs with the same ECS recipes, joins and budget
policy. This is not yet a fully parallel semantic pipeline.

The graph is still scoped to one compilation (revision `1`, pointer width as its
initial profile). That is not a persistent incremental cache key. Reusable queries
need world/module/declaration identity, revision, query kind and exact arguments
plus target/semantics/effect policy. Cross-instance reuse needs stable identities
and reconstruction, not transported entity pointers. Missing-name dependencies
must include scope membership and its revision.

### 2. A real within-unit parallel consumer

Do not add another coarse file scheduler and call this complete. Existing
`library/compiler_work.tower` schedules independent compilation units plus their
join on real unit entities with recipe/result components. Browser units retain
isolated instances; `compiler/frontend_units.tower` also dispatches native units
through the Tower kernel pool, each with an exclusive compiler world, module
cache and immutable nested worker budget. Each unit compiles its import closure.
It does not schedule declaration queries across those instances. This isolated-unit executor alone does not provide internal parallelism. The
new within-unit kernels do; remaining semantic/parser phases still need migration.

Use the same shared entities/components and derived work graph for queries both
inside one unit and across module dependencies. The coordinator owns graph edits,
reference counts, type interning and structural publication. Pin revision inputs,
preallocate outputs or return worker-owned result buffers, and dispatch cached
typed query batches with explicit read/write ranges. Merge components and
diagnostics in deterministic semantic order, then release dependent work. A frozen
entity view alone does not freeze arbitrary payloads or isolate SemanticContext.
Move scratch, diagnostics and mutable session/cache state to appropriate owners
before concurrent kernels use them. LLVM contexts/modules remain isolated or
serialized; never concurrently mutate a shared LLVM module.

Start with dependency-ready layout batches as the bounded integration consumer;
then move type/body queries and eligible staged evaluations onto that executor.
For multiple units, define one owner for a reusable query result and deduplicate
its demanded computation using complete keys. Preserve per-unit compilation/link
boundaries and module visibility. Isolated workers may transport canonical
Foundation with explicit reconstruction; this is not sharing live entity handles.
Native worker APIs and browser shared-memory deployment, if selected, need
explicit execution/memory contracts. Keep the portable serial interpreter executor.

Flecs motivates cached component queries, sliced work and declared access with
publication at synchronization boundaries. It does not infer Tower's semantic
dependencies or make arbitrary mutable state safe. A language `foreach` remains
ordered by default; parallel compiler batches require separate scheduling/access
proofs. Threading, contiguous storage and SIMD are independently measured goals.

### 3. First executable comptime slice

Scalar syntax implemented in the current checkout (publication validation is
still in progress):

```tower
fn calculate(n: i32): i32 {
    var result = n * 7;
    return result;
}
var answer = comptime(calculate(6));
var other: decltype(calculate(6));
```

`answer` receives a typed Foundation constant `42`. The type query for `other`
resolves `i32` without executing `calculate`. The same ordinary function remains
callable at runtime. Both requests reuse the existing type checker; evaluating
`answer` additionally demands the checked/lowered body and selected callees.
Forward declarations and cross-module calls must work through query dependencies,
not through a special source-order constant pass.

Evaluate ready requests through the ordinary Tower interpreter with explicit
semantics version, target/layout, recorded inputs, capabilities and resource
budgets. Begin with integer/bool arguments/results and a documented pure operation
subset: ordinary locals, arithmetic, branches, loops and eligible direct calls.
Materialize results with the existing typed Foundation literal representation.
Retain provenance and the dependency record on shared entities. Do not run a whole
module's initialization merely to invoke one staged function.

The ordinary interpreter now has an explicit, independently owned invocation
context with arguments, result, target width, error/output buffers and deterministic
fuel. Staged execution enters the selected function without module initialization.
Strict stages track local initialization/liveness, reject unsupported effects and
memory operations, and suspend on an unresolved stage query without consuming
fuel or repeating earlier execution. Result materialization follows a joined
worker batch; the checked Foundation entities remain authoritative.

Remaining work includes general tracked effect capabilities, frozen aggregate and
file-input values, type-producing ordinary functions, demand-driven body checking,
and dependency-aware invalidation. Heap/global/output/foreign capabilities are
currently rejected in strict stages, not silently folded. A registered host
callback alone does not make a function eligible for staging. Full parser/session
and semantic ownership migration remains a primary objective alongside staging.

Cache only completed eligible evaluations under their complete dependencies and
profile. Ordinary fixed scalar bindings use this same interpreter and dependency
graph; mutation and staging are independent facts. No native evaluator, special arithmetic folder,
JIT requirement, public instruction ABI or interpreter-cache metadata is needed.
Floats remain future language work and need a defined strict numeric profile;
using host floating-point or merely executing Wasm cannot establish determinism.

### 4. First-class types and arbitrary staged values

Replace the bounded type-constructor evaluator with ordinary staged Tower code
once type values have an executable Foundation spelling, stable nominal identity,
construction/finalization rules and reflection components. Today
`generic_type_result` recognizes one optional local struct followed by a return;
it does not execute an arbitrary function body. `sem_constant_argument` admits
integer literals/bound template values, not general staged expressions. Reuse
those existing shared entities while retiring these bootstrap restrictions.

This unlocks ordinary code computing type/array parameters, schema-generated
structs, lookup tables and target-derived layouts. Adopt it in a small compiler
subsystem with a before/after behavior and source-size comparison, rather than
assuming every constant helper should disappear. Types must be usable through
ordinary parenthesized application and semantic name lookup. Runtime values cannot
retroactively alter already compiled static layouts.

Extend arguments/results to aggregates, buffers/containers, graphs and functions
under the arbitrary-value contract below. Define owned storage, shared aliases,
cycles, type/function identity and relocations at stage boundaries. Retained or
pinned shared compiler entities need an explicit interpreter-access contract;
casting native entity pointers into guest addresses is not one. Target materialization
must reconstruct compilable Foundation, never persist raw host addresses.

Add tracked file inputs next, including observed absence and changed resolution;
then recorded network acquisition and other capabilities with replay policies.
These features depend on the same query/invalidation and effect-order rules, not
a separate metaprogramming runtime. A successful scalar milestone is a vertical
slice of this model, not the completed arbitrary-value compile-time feature.

### Acceptance gates for this slice

- Type queries: locals, fields, indexed elements, calls, imported aliases,
  forward dependencies and generic instantiations; no execution of increments,
  traps or foreign calls in operands; precise missing-name/type/cycle errors.
- Scheduler: one large unit with independent and dependent declarations, multiple
  imported modules in that unit, and multiple separate units sharing an import
  diamond. Verify actual overlap within the single unit, deduplicated requests,
  legal pointer recursion and rejected by-value/evaluation cycles.
- Staging: ordinary function execution, used-input/body changes invalidating
  consumers, unused-input stability, target/profile separation, ordered effects,
  resource failure, cancellation and rejection of stale results. Add aggregate,
  graph and recorded-I/O cases as those capabilities land.
- Across all slices: compilable Foundation round trips, graph/fast interpreter
  agreement at both pointer widths, raw/optimized LLVM, native/browser execution,
  and identical canonical output/diagnostics at 1/2/4/8 workers with adversarial
  completion order. Measure wall time, work/span, peak memory and scheduler cost;
  a synthetic SIMD kernel does not establish compiler-wide speedups.
- Bootstrap: implement new semantics in predecessor-compatible Tower first,
  validate and publish the complete successor and resources, then adopt new
  syntax in compiler sources. Recheck a clean default build after integration.

References: the [C++ decltype specification](https://eel.is/c++draft/dcl.type.decltype)
defines its operand as unevaluated; only that principle is proposed here.
[Flecs systems](https://www.flecs.dev/flecs/Systems.html#threading) and
[queries](https://www.flecs.dev/flecs/Queries.html#performance-and-caching) inform
batching and query caching. The journal's 2026-11-18 type-function discussion,
2026-11-19 language/worker/pinned-world entries, 2026-11-20 resolved-type-use and
operator entries, and the original TODO dependency/type-value/staging notes
provide the Tower-specific rationale. Historical speculative memory-safety and
identity ideas in the TODO do not supersede the current raw Foundation contract.

## Arbitrary values at compile time

The first end-to-end acceptance case is an imported module defining the
reflection operators, required evaluation and contextual default initialization.
The module may use the same public Foundation queries as the compiler prelude.
Use a second module with different surface spellings to check that the checker
has no dependency on those names. Cover type versus value shadowing, target
width, array extent, field padding, forward references and genuine layout
cycles. An unevaluated side effect, a staged effect rejection and a destination
evaluated once distinguish three different execution contracts.

The [layout and syntax fixtures](../scaffolding/compiler/semantic_layout_test.tower)
capture an expression in an explicitly typed local, store the handle in a
field, and pass it through an imported function and its result. The returned
handle compares equal to the original. Asking for its type leaves the captured
increment unevaluated. See [the compile-time value goals](tower.md#compile-time-value-goals)
for the capture rule, grammar compatibility and snapshot lifetime.

The intended language accepts any Tower value as an input to, intermediate value
of, or result from compile-time execution. This includes types, every scalar kind,
whole structs and tagged values, strings, buffers, arrays and containers, trees,
parse trees, syntax/grammar entities, shared compiler graphs, functions and
function pointers. Type-producing functions and specialization use these same
ordinary values and calls. The template example's type/integer arguments describe
today's bootstrap implementation; they do not restrict the eventual language.
Values need not become compile-time-only: execution stage follows dependencies
and explicit staging, and the same eligible code and values remain usable at runtime.

Known values should also be inferred through ordinary execution. For example,
`var a = 5;` need not carry an explicit constant annotation for eligible later
uses to become known; writes and aliases determine when that knowledge remains
valid. This MUST NOT become a separate pre-LLVM constant-propagation or arithmetic
folding pass. Dependency/effect tracking supplies available inputs to the ordinary
Foundation interpreter, which executes the same value, arithmetic, call and memory
operations used at runtime. Literals participate in that contract too. Fast paths,
memoization and later native execution tiers must preserve those semantics.
Explicit `comptime` requires a result at that stage; inferred execution may leave
runtime work when inputs or authorized effects are unavailable. Knowing the
argument to `print` does not authorize performing its output during compilation.

Constant regex/DFA and grammar data are motivating cases: make as much ordinary
execution known as dependencies allow, and expose the resulting values to native
optimization without requiring users to generate code. Unknown input characters
still select transitions and unknown input lengths still require repetition.
Specialized state code and bounded-loop unrolling need finite code-size/work
policies, effect preservation and measured results; fixed tables alone do not
guarantee that LLVM generates an optimal branch layout. Explicit staged code
generation remains an additional facility on the same Foundation nodes.

A type constructor may consume a parsed configuration struct, a complete buffer
read from a file, a container of schema records, a function that transforms those
records, or a parse tree built by ordinary Tower code. Passing those objects must
not require reducing them to integers, encoding them as source strings or creating
a second metaprogramming representation. Shared syntax and Foundation graphs stay
on the existing entity/component model. Runtime data cannot retroactively change
an already compiled static layout; staged construction records which inputs fixed it.

Functions are ordinary staged values, including functions passed to other
functions or returned from them. Function pointers can be passed and invoked
under their exact signature, target and effect contracts. Represent persistent
code references through stable declaration/specialization identity and target
relocations, not the compiler process's numeric code addresses. Track the selected
function's body and dependencies when it is evaluated. Define captures and their
ownership if function values carry environments; a function value does not imply
a garbage collector, hidden object lifetime or native callback shim.

Arbitrary data graphs require explicit ownership and identity, including shared
subobjects, cycles and pointers into owned storage. A staged argument can borrow a
pinned revision or own its storage; it need not deep-copy an entire compiler world.
Track the fields, buffers, entities and revisions actually read, with ordered
writes and invalidation for mutable inputs. Define equality/identity and cache
keys per value kind; do not hash allocator addresses, uninitialized padding,
incidental container capacity or host traversal order as semantic inputs. Preserve
nominal type/function identities and alias relationships where they are observable.

External data acquisition is allowed through explicit capabilities. Ordinary
Tower code may read files, open a socket, wait for a reply and parse the returned
bytes into any of these values. A network request/response is an input acquisition
dependency, not a pure computation that can be cached without a policy. Record
request identity, ordered response bytes and observable outcomes, with explicit
refresh, pinned snapshot and offline replay behavior. Treat timeout, cancellation
and I/O failure as ordinary result data; asynchronous acquisition uses the shared
completion protocol. Track only the external observations the program uses,
including time or randomness when explicitly provided as inputs. Credentials and
live handles belong to the supplied capability, not emitted program constants.

Strict evaluation has identical defined behavior for the same program, recorded
inputs, semantics version and explicit target. A live server can provide different
inputs to a later build; that changes the dependency identity and invalidates its
consumers. Replaying the recorded inputs must not depend on the host's clock,
socket wake-up order or the availability of the original server. This permits
live network-backed compilation without silently treating arbitrary I/O as pure.

Separate values usable during staged execution from how they cross a stage or
artifact boundary. Owned data and graph edges need canonical Foundation
construction and relocations; function references need target code bindings.
A live socket or host address can be used through its capability while evaluating,
but cannot be copied numerically into a target executable. A value crossing that
boundary needs a defined target representation or an explicit reconstruction
operation. Diagnose unsupported escapes precisely instead of prohibiting whole
value categories from compile-time code. Keep Foundation as the semantic storage
format and preserve the same no-GC, no-exception ownership/result rules.

Acceptance tests must pass aggregate/container/function/graph values through
ordinary staged calls and type construction, exercise mutation and dependency
invalidation, and preserve aliases/cycles through Foundation reconstruction.
Use recorded socket transcripts to test refresh, failure, cancellation and offline
replay without relying on a public service. Compare native/browser interpreters,
worker counts and explicit target profiles; verify that changed used inputs or
function bodies invalidate consumers and unchanged inputs reproduce artifacts.
These are design and validation goals, not implemented general staging today.

### Grammar-directed capture and persistent data

A module can define a grammar for a value that has no evaluation semantics
of its own. The enclosing capture occupies an expression slot. Its operand
can be a statement, a declaration or any visible user-defined nonterminal.
For example, an imported production can require a `RoutingPair` between
parentheses and accept `3 -> 7` there. The same tokens by themselves produce
a parser error in a Tower initializer. Rule selection belongs to the active
grammar revision at the capture site.

Implemented, December 2026: the explicit form `syntax(JSON, {"a": "foo"})`
parses its operand with any visible rule, including Tower's `Statement` and
`Expression`, and works in an inferred local. When the construct parser can
read a complete operand and the source spells `syntax ( Name ,`, the session
parses the operand with a table rooted at that rule. The table inherits the
module grammar's productions and terminal IDs and is cached per grammar
version and rule. The call becomes one `SyntaxOperand` token holding its own
tokens and the operand's tree, so the grammar adds one alternative,
`CoreOperand |= SyntaxOperand`. A construct whose parse builds such a table
is parsed again once the table is cached. Otherwise the table's work entities
would sit among the tree's entities and make handle identities depend on the
worker count. The right side of an assignment and nested operators read
general expressions, so a call there is diagnosed instead of parsed. Placing
the alternative on `TowerExpression` measured 1.24% more compile
instructions for the `structs` example, against 0.24% on `CoreOperand`.

Implemented, December 2026: the contextual form
`var tree: syntax(JSON) = {"a": "foo"};`, where the annotation names the
start rule. The session keeps the last eight tokens it read. After
`var name : syntax ( Rule ) =` it reads the initializer speculatively with
the same rule-rooted table. Text that does not start as the rule, or rule
text not followed by `;`, rewinds and reads as an ordinary initializer, so
existing handles still assign. Rules related to
`TowerExpression` through unit productions keep the expression parse. This
replaces the JSON fixture's `CoreDeclare` replacement, which cost 2.0G
instructions to compile, and adds no measurable cost to the `structs`
example. Still proposed: field values, arguments and returns, whose
expected rule is not written next to the operand. The shorter `syntax({"a": "foo"})`
would require an expected syntax type or a single rule declared by its
enclosing production. Overlapping grammars must give a diagnostic requesting
a rule name whenever the context leaves the choice ambiguous. Adding an
unrelated import must preserve an explicit choice. An imported grammar can
still declare its own capture productions, such as `json_tree({...})`. Importing `library.reflection` exposes `CoreSyntaxCapture`. A module can
add a production whose named `tree` child uses its chosen rule. The checker
returns `syntax(Rule)` for the actual child entity. Two modules can give the
same token sequence different meanings under different capture introducers. Strings, nested delimiters and comments belong to that
grammar. Named rule capture needs no globally active Bedrock escape.

A captured value identifies the actual parser entity within its originating
snapshot. The ECS already maintains the parent, ordered child edges and each
edge's optional capture name. A JSON member's key and value are examples of
named edges. At compile time, a library should traverse those same entities
and query typed compiler components for such facts as a resolved type.
Use the entity library for generic traversal. Import the relevant compiler
component interface for semantic facts, tracking the query in the lazy
dependency graph. Preserve call-site binding, source span and entity identity
across scopes, aliases and repeated queries.

Runtime traversal requires target-owned data for the reachable entities,
edges, token bytes and requested components. Define the snapshot root and
parent visibility explicitly. If parent traversal reaches the file root,
following its children can make the complete file visible. An immutable
snapshot can store a variable number of ordered edges per entity. Two
paths to the same node must resolve to the same identity. A consumer may
link ordinary ECS readers and the component operations it uses. The current
compiler can already emit a property lookup into a standalone executable.
Code that already owns a live entity store can use `library.entities`
and its `entity_parent`, `entity_child_count`, `entity_child_at` and
`entity_child_name` operations. Component reads require the corresponding
component kind and schema. An ordinary module holding `syntax(Rule)` can
read the direct ECS child count with `syntax_info(node).child_count`, including
inside `comptime`. The generated target lookup stores the count for each capture.
Implemented, December 2026: the module can also follow a named ECS edge with
`node.key`, typed by the rule its productions capture there, and read any
handle's source text with `syntax_info(node).text`. During `comptime` the
interpreter finds the member through `entity_member_index` on the parser
entity below a registered capture. For run time the compiler generates one
lookup per property and member name. Its rows are the captures and the entities
that the program's member names reach from them. `syntax(String)` names a
lexer token. Each grammar revision builds immutable token views alongside its
rule views, so checking workers only borrow them. With members, text and
relocation, a staged function copies a capture into an ordinary graph and
returns it. The [JSON snapshot fixture](../scaffolding/tests/syntax_snapshot_member.tower)
keeps nested objects, their edges and token text this way. A repeated
capture's member has a list view `R*`, built with the revision next to the rule
and token views; indexing it reads items in source order. Implemented,
December 2026: `h is syntax(Rule)` tests whether the unit productions from the
handle's entity selected a rule, and an expected `syntax(Rule)` narrows the
handle to that production's entity. Both walk the ECS edge of each unit
production, using the same rule as a capture. Run-time lookups cover the
entities the narrowings reach. Implemented, December 2026: `syntax()` is a
handle to any parser entity. Every syntax type widens to it, and it narrows
back with `is` and an expected `syntax(Rule)`. `h[i]` reads the i-th ordered
ECS child of any handle; children of a handle that is not a list, including
tokens, are `syntax()`. A named edge read on `syntax()` is `syntax()` too and
traps when absent. Each grammar revision owns the empty-named view that
spells the type. A program that indexes non-list handles at run time reaches
every descendant of its captures in the generated lookups. Implemented,
December 2026: an eligible lookup with at least 256 rows reads a sorted table of
fixed-width hexadecimal records in one string literal by binary search,
through one generated digit reader per program, so its node count no longer
grows with the rows. Text lookups keep branches, because each answer must
be its own zero-terminated literal and string literals cannot hold a NUL.
Implemented, December 2026: lookups cover only queries that run-time code can
reach. Module statements, tests and exported or external functions are the
roots, and operands, calls, function values and declarations extend them. A
stage leaves only its result, so a function that only stages call is not
reached. Its queries keep a shared trap per property, or per name for named
properties, with no rows: `Syntax query has no run-time lookup; only
compile-time stages reach it`. Static target data for relocated storage
remains proposed.
Implemented, December 2026: a token entity's terminal names its token in the
grammar that parsed it (Identifier and String are fixed terminals; other
named tokens follow the revision's declaration order from
`SyntaxTokenId.Token`). Each capture row borrows that revision's token
declarations, so narrowing and `is` tests reach tokens in compile-time facts,
staged evaluation and generated run-time lookups alike. `syntax(Token,
operand)` reads one token with the module's lexer, a declared
`var h: syntax(Token) = ...` does the same for tokens outside the expression
grammar, and an implicit capture accepts the token at the end of a Tower
expression's unit productions. Token captures carry no expression type. A negated
spelling such as `h is not syntax(Rule)` was measured: every expression
alternative rebuilds with the Tower grammar on each compile, and the pair
cost 1.5% of the `structs` example's instructions against 0.8% for the
positive test alone.
A compiler client that owns a checked program and a
completed interpreter invocation can borrow the returned parser entity through
`syntax_result_entity` in `compiler.syntax_reflection`. The caller keeps the
program and its root alive while walking the tree. Embedding an independently
traversable snapshot in a standalone target remains future work.

The JSON snapshot fixture compares a directly returned entity with the handles
returned by `comptime(select_member(1))` and by reading a field of a staged
record. All three resolve to the same parser entity. Within one snapshot, use
`==` to compare handles. Capturing identical text at two sites yields distinct
entities. The checker diagnoses explicit representation casts in both directions.

A two-capture fixture produced identical Foundation text on wasm32 and x86-64
at each of 1, 2, 4 and 8 workers under deterministic numeric semantics. Changing
the worker count changed the emitted numeric entity IDs. The observed equality
and source spans agreed. Since December 2026 a handle's 64-bit word holds its
declaration tree's compilation ordinal and the entity's offset from that tree's
root. Each tree parses sequentially, while grammar builds and module parses
between trees create a worker-dependent number of entities. Emitted Foundation
is now byte-identical across worker counts.

The same materialization rules should apply when an ordinary Tower program
runs under `comptime` and returns the root of a large allocation graph. Emit
reachable initialized objects in target storage and relocate references to
them. Preserve sharing, cycles, interior offsets and alignment. Diagnose
expired stack borrows, freed allocations and process-local capabilities at
the escaping reference. Specify write and ownership semantics for promoted
storage. An importer should be able to emit a compact JSON index and let
the original parse tree expire, or return the tree itself for runtime use.

Today a JSON-shaped grammar can lower selected captures to an ordinary
function. For example, a two-key grammar captured the numbers in
`comptime(json_config {"h": 5, "w": 42})` and emitted a struct with width
42 and height 5. Another rule sorted `[42, 5]` into an inline array during
staging. The strict evaluator supports these by-value results, local
borrowing, typed null pointers and symbolic function references. Null pointers
can be returned directly or inside records. A stage can read literal strings,
copy their bytes into local storage and report an evaluated message with
`trap`. Explicit stages can allocate, resize and free temporary storage. A graph
with two shared child edges and a back edge can produce an inline summary.
Stage arithmetic uses the deterministic scalar evaluator under
both numeric modes. Same-target replay should reproduce the same graph
for identical inputs. Target-specific layout can differ across targets.

Implemented relocation, December 2026: an explicit stage's result can hold
addresses of its heap allocations and string literals. Publication follows
typed pointer fields from the result and records each reached allocation once.
Each becomes a generated module array of the allocation's element type and
length, placed after the leading functions and types and before every module
statement. Each initialized leaf gets one store through an element and field
place, such as `vt_1[0].left = &vt_2[0];`. Uninitialized bytes stay
uninitialized. An address becomes an element and field projection of that
array, reinterpreted with `bits` only when the pointer type differs. Each result
leaf reads a generated pointer declaration, so its consumers keep a single
ordinary operand. The interpreter marks the bytes of every typed address store,
and copies keep the mark. Function references and syntax handles in the storage
relocate as ordinary leaves. The [storage fixture](../scaffolding/tests/comptime_storage.tower)
and the [JSON snapshot fixture](../scaffolding/tests/syntax_snapshot_member.tower)
cover shared edges, a cycle, interior and one-past addresses, a reallocated
buffer, literals, callbacks and captured members.

Diagnosed at the stage expression: a local of the finished evaluation, freed
storage, an address in non-pointer data, a pointer field with bytes that were
not stored as an address, an address inside a scalar or padding, storage
after the stage converted an address to an integer, and a result integer
that is a live allocation's or literal's address after such a conversion.
Optional known-value
inference keeps the non-relocatable pointer diagnostic. Relocated storage is
static and writable; the program must not free it. The 4 MiB module storage
limit and the 1,048,576-element array limit apply at the stage expression.

Two checks apply to each non-null pointer stored in an allocation reachable
from a `comptime` result. Neither the allocation's size nor the amount of
temporary storage used during evaluation changes these rules.

1. Store the address in a pointer field or pointer array element. Writing
   `*bits(u8**, bytes) = bytes` into a returned `u8` buffer leaves an address
   in non-pointer data. The cast leaves the buffer's element type unchanged.
2. Point to the start of an object, element or field. An address one byte
   into an `i32` or in record padding fails at `comptime`. A pointer one
   past the allocation is valid for comparison but cannot be dereferenced.

Here `item` still points to the second record's `value` at run time.

```tower
import tower;
struct Link { item: i32*; value: i32; }

fn make_links(): Link* {
    var p = alloc(Link, 2);
    p[1] = { item: null, value: 42 };
    p[0] = { item: &p[1].value, value: 0 };
    return p;
}

var links = comptime(make_links());
print(links.item == &links[1].value); // true
print(*links.item); // 42
```

The [storage checks](../scaffolding/tests/comptime_storage_runs.tower)
exercise the same link after a large temporary allocation. The
[rejection cases](../scaffolding/tests/comptime_aggregate_checks_test.tower)
cover both diagnostics.

Implemented, December 2026: an object of 256 bytes or more is initialized by
a generated `fill(destination, text, count)` function from its snapshot
bytes, 4 KiB per call in a hexadecimal literal decoded inline, and its
initializer keeps only the address, function and type
leaves, which follow as stores. Smaller objects keep one store per scalar.
Uninitialized bytes of a large object become zeros. A 1 MiB byte buffer
compiles in 0.22 s; one store per scalar stopped at 64 KiB.

Implemented, December 2026: a stage that allocated at least 16 KiB has
every relocated object written from tables; smaller stages keep stores.
A bases array holds each object's address, one store per object. A
generated fill function decodes records of object, offset, length and
bytes, and a generated patch function decodes records naming a pointer slot
and its target by object and offset. Each address used to be a store
through a projection chain, and each small object one store per scalar.

Implemented, December 2026: a later required stage reads relocated storage.
When an object's stage publishes, its generated declaration receives an
ECS component with the object's initial target bytes and slots for the
addresses, function values and type values stored in them; uninitialized
bytes and slot bytes are zero. A pointer declaration's component names its
object and byte offset. The first read of a pointer declaration copies that
object and everything its slots reach into the reading invocation's
read-only literal range, then writes the slots in that invocation's terms.
The copies carry byte states, so a stored address survives `copy`. When a
result reaches a copy, relocation names the original declaration and adds no
storage. Writes, `free`, `realloc` and out-of-range access in a copy are
diagnosed at the operation. Optional known-value inference never copies,
because run-time code can change the storage first.

#### Captured bindings and method receivers

A capture requires a fixed binding. A [write through a staged pointer](tower.md#writes-through-a-staged-pointer)
can change the relocated object while the pointer stays fixed. A store
through a pointer returned by a call follows the same rule. For example,
`forward(data)[1] = 42` preserves the binding of `data` when `forward`
returns its pointer argument. The checker still tracks explicit addresses
and writes inside the arguments and index. In `&slot(&original)[0]`, the
inner `&original` exposes the captured variable.

The same rule applies to methods. In the
[staged reads fixture](../scaffolding/tests/comptime_storage_stages.tower),
`Node_copy_cell` receives a copy and allocates a new cell. Changing the
cell leaves the captured record fixed.

```tower
var pair = comptime(roots());
var before = comptime(pair.active.value);
var detached = &pair.active.copy_cell()[0];
*detached += 40;
print(before);            // 2
print(pair.active.value); // 2
print(*detached);         // 42
free(detached);
```

A method taking a pointer to an inline receiver exposes that receiver
even if the caller just saves the result. For example,
[`box.slot()`](../scaffolding/tests/semantic_invalid/staged_method_escape.tower)
passes `&box` to `Box_slot`. The checker reports the call that takes
the implicit address. An existing pointer such as `pair.active.left`
can still be passed to `Node_cell`, and `pair.active.right[0].cell()`
can take the address of a node in relocated storage. The check also
applies when an [array length requires a binding before a generic
function is instantiated](../scaffolding/tests/semantic_invalid/staged_method_specialization.tower).

Generated objects precede every generated store and pointer declaration, so
a body's stage can address storage of a module stage declared after it. The
[staged reads fixture](../scaffolding/tests/comptime_storage_stages.tower)
covers chained stages, cycles, interior addresses, a copied record, string
literals, callbacks and run-time writes after the stages.

Future graph materialization: static target data instead of startup stores,
read-only or explicitly owned promoted storage, relocation
for library objects (which reject top-level variables today), addresses
reached only through integers or untyped bytes, process-local capabilities,
and embedded ECS snapshots with traversable entities and components.

#### Run-time syntax snapshots as materialized graphs

Working today (December 2026, no compiler change): a stage can copy a
capture into an ordinary pointer graph, and relocation makes that graph the
run-time snapshot. The copy reads the parser entities through the same
public operations as any staged query: `syntax()`, `h[i]`,
`syntax_info(h).child_count` and `syntax_info(h).text`.

```tower
struct SnapshotNode { handle: syntax(); text: u8*; children: SnapshotNode*; count: usize; }

fn snapshot_into(node: SnapshotNode*, h: syntax()): void {
    var count = syntax_info(h).child_count;
    node.handle = h;
    node.count = count;
    node.text = null;
    node.children = null;
    if count == 0 { node.text = syntax_info(h).text; return; }
    node.children = alloc(SnapshotNode, count);
    for (var i = 0 .. count) { snapshot_into(&node.children[i], h[i]); }
}

var captured = snapshot_value([1 [2 3] "x"]);
var tree = comptime(snapshot(captured)); // snapshot allocates the root and calls snapshot_into
```

The [staged copy fixture](../scaffolding/tests/syntax_snapshot_graph.tower)
holds this program. Run-time code walks `tree` as ordinary static storage:
eight token leaves and sixteen records. A stored handle keeps its parser
entity, so
`tree.handle == captured` and `tree.children[1].handle == captured[1]` hold
at run time, in both interpreters and in a native executable. The
consumer obtains the snapshot as the stage's result. It is target-owned,
static storage that lives as long as the program, and the parse tree it
was copied from can expire after compilation. Only stages call the walker,
so its queries generate no run-time lookups. The four lookups with
rows answer the fixture's independent run-time child count, index, rule and
name queries. With 4,000 captured numbers the
program's Foundation fell from 2,466,802 to 1,507,196 bytes when this
landed.

Implemented, December 2026: `syntax_info(h).name` is the capture name on the
edge from the entity's parent, and `syntax_info(h).rule` is the rule or named
token that produced it. Both are text, read from the parser entities during a
stage and through branch lookups at run time. The capture's root has no name
inside the capture. Literal tokens and the parser's generated productions for
repetitions and groups, such as `capture(21)` for `$items:Value*`, have no
rule. The fixture's copy keeps both, so run-time code finds `items` by
name and counts six `SnapshotValue` records, three `Number` and one `String`
without a handle.

Implemented, December 2026: `library.syntax_snapshot` provides the copy.
`comptime(syntax_snapshot(h))` returns a `SyntaxSnapshot*` with each record's
handle, name, rule, leaf text, source span and ordered children.
`syntax_snapshot_member` finds a child by capture name, and
`syntax_snapshot_is` and `syntax_snapshot_narrow` follow unit productions
(one child with the same span) as `is` and narrowing do. The fixture now uses
the module, and its run-time narrowing agrees with the parser's.

An importer can also look up the stored record by its original handle.
Pass the copy or any subtree explicitly. `syntax_snapshot_find` checks the
root and then its children in source order, returning a pointer into that
copy or `null`. Each record is visited at most once. Keep the result of a
staged lookup when the selection is fixed. Both comparisons here print
`true`, even though the two numbers have identical text.

```tower
import tower;
import library.syntax_snapshot;
parse Item = Number | '[' $items:Item* ']';

var input = syntax(Item, [7 7]);
var tree = comptime(syntax_snapshot(input));
var second = comptime(input.items[1]);
var saved = comptime(syntax_snapshot_find(tree, second));

print(syntax_snapshot_find(tree, second) == saved);
print(saved == &syntax_snapshot_member(tree, "items").children[1]);
```

The [executable check](../scaffolding/tests/syntax_snapshot_graph.tower)
also distinguishes a rule from its token at the same span. A missing node
propagates through find, member and narrow as `null` and through the rule
test as `false`. A null or empty name never selects an unnamed edge or
rule. The records still expose those empty labels for inspection.

Proposed, in order:

1. Emit relocated storage as static target data instead of startup stores
   and fills, which a large snapshot needs.
2. Later, an ECS-shaped layout (entities, ordered edges and component
   columns) when other graphs, not only syntax, need the same materialized
   form.

Contextual spellings such as `var tree: SyntaxSnapshot = captured;` are not
proposed until the explicit stage form has users.

Working, December 2026: a module captures the rules of a DSL it imports.
With `import tests.syntax_recipe_dsl;`, the importer writes
`syntax(Recipe, recipe bread { 500 g 300 ml 2 tsp })`, a declared
`var soup: syntax(Recipe) = recipe soup { 1 l };` and
`var eggs: syntax(Quantity) = 12 eggs;`. It reads them at run time and
during a stage, through functions of the DSL module and through
`syntax_info`, as the [imported DSL fixture](../scaffolding/tests/syntax_recipe_dsl.tower)
and the snapshot execution test check. Statements, declarations, blocks and
loop conditions capture as written; see the journal entry on captured
operands.

Gap, not planned: `syntax_info(h).text[0]` does not parse, because a
syntax property is an expression and not a location; `(syntax_info(h).text)[0]`
does. A location alternative would cost every compile its share of the
grammar tables for a spelling that parentheses already provide.

## Coroutines, threads and job-group completion

The desired surface is one understandable way to wait for work and obtain its
typed result, whether that work suspends as a coroutine, completes on a native
thread, or consists of many dependency-scheduled component batches. An operation
such as `join(completion)` and optional `await completion` sugar are design
sketches, not accepted syntax. Completion types should use ordinary Tower type
construction, such as a future `task(T, E)`, rather than a parallel type system.
Keep free functions and explicit operands; a hidden receiver is not required.

Separate the completion protocol from execution policy. A coroutine suspension
does not imply creating a thread. A batch job should use a bounded worker pool;
a group join should not allocate an OS thread per task. A single result may be
joined once by its owner, or shared through an explicitly borrowed/shared handle
whose lifetime and result access are defined. Do not equate shared handles with
unrestricted mutable payload access. Decide consuming versus repeatable joins,
single versus multiple waiters, and result ownership before fixing an ABI.

Use explicit state and ordinary `result(T, E)` values, including a defined
cancellation outcome. There are no exceptions, garbage collector or implicit
unwinding runtime. State-machine storage can live in caller-owned frames, arenas
or explicit allocations when lifetimes allow; do not require a heap allocation
for every suspension, waiter or batch. Captures and borrowed component views must
remain valid until children finish or are safely drained. Define structured task
groups and explicit detachment before allowing background work to outlive scope.
Cancellation requests are distinct from completion and reclamation. Native
threads cannot be killed while retaining shared-world references or locks.

The coordinator records dependency edges, completion state and waiters in compact
derived indexes over the same shared entities. Batch notifications and group
joins should avoid repeated full scans, per-node event dispatch and one allocation
per edge. Joining from a worker must not consume the last worker needed by its
dependencies: suspend, park or help execute eligible work through a specified
policy. Detect dependency cycles; distinguish them from external pending inputs.
Keep deterministic result/diagnostic publication independent of completion order.

Coroutine lowering should produce ordinary Foundation state, branches, calls and
explicit lifetime/effect operations on the existing nodes. Canonical Foundation
must remain compilable and preserve suspended state semantics; no new public
bytecode, independent coroutine IR or native shim is permitted. Native, browser
and portable interpreted executors share these contracts. Strict compile-time
execution must use deterministic scheduling/effect rules and tracked capabilities;
an OS wake-up order, clock or arbitrary async I/O cannot affect constant values.

Burst-style jobs use the same completion/dependency handles but execute compact
typed query batches with declared reads/writes, pinned inputs and owned outputs.
Suspension/joins belong at valid lifetime/publication boundaries, not implicitly
inside every element of a vectorizable kernel. Keep alias/access facts available
to LLVM; prove them before emitting noalias or vectorization promises. Thread
distribution and SIMD remain separately measured capabilities.

Performance acceptance must measure ready/completed joins, suspend/resume,
fan-out/fan-in, cancellation/drain, allocations, peak memory, wake-up contention
and starvation across 1/2/4/8 workers and native/browser/interpreted paths. Compare
small jobs against a direct loop so scheduling overhead cannot hide behind large
tasks. Record throughput and tail latency, inspect actual vectorized IR/assembly,
and preserve outputs across worker counts and adversarial completion orders. Set
concrete budgets from these baselines; "lightning fast" is a goal to demonstrate,
not an unmeasured guarantee.

## Resolution and evaluation details

### Shared data-oriented compiler core

Use Flecs-style component queries and Burst-style compiled batches throughout
parsing, binding, type/layout resolution, specialization, compile-time evaluation,
optimization and emission. These are architectural influences, not dependencies
on Unity, managed runtimes, C++ ECS implementations, or a second compiler IR.
Result propagation is ordinary typed data/control flow on the same nodes; it does
not require dispatching an ECS event for each error.

Published inputs/components are immutable for an explicit revision. Tasks declare
their read and write sets and own scratch allocations. Matching-node lists,
reverse dependency edges and batches are derived indexes. Repeated passes should
cache queries and traverse compact typed data where measurements justify it;
avoid rediscovering the same component through per-node generic lookup in a hot
loop. Preserve entity identity if storage is packed or split into hot/cold fields.
Do not scatter the same authoritative metadata into per-backend copies.

Separate parallel computation from structural publication. A worker produces
owned changes for its task; commit them at deterministic boundaries and invalidate
the relevant query caches. Disjoint existing payload ranges may admit direct
writes once alias/read-write contracts prove isolation. Global structural edits,
entity lifetime/refcounts, allocators and mutable caches must not be raced.
Stable output/diagnostic order uses semantic source/task keys, never completion
order or host addresses. Cancellation discards unpublished work and releases its
owned storage. Externally visible effects retain their ordered execution contract.

The current EntityStore uses ordinary counters/refcounts and mutable per-type
instance arrays; query cursors are invalidated by structural changes. Its stable
payload addresses and type index are useful starting points, not a thread-safety
claim. The compiler also still has a singleton store boundary and mutable session
caches. Audit/replace those boundaries before enabling concurrent in-process
writers. Foundation atomics, memory ordering and platform worker contracts need
Tower semantics/lowering and tests; adding a native shim is not an option.

The executor must support serial interpretation, native worker pools and browser
workers through one task/dependency contract. Browser workers may begin with
isolated compilation contexts and canonical Foundation transport; shared Wasm
memory requires an explicit compatible deployment profile. Compiling a dependency
twice is not a cache strategy. Share immutable source/content identities and
bounded versioned results; deduplicate demanded work. A local queue or a parallel
map helper alone does not complete this infrastructure.

Validate with generated large module/declaration workloads and incremental edits:
throughput, peak memory, graph/index allocation, cache hit/miss reasons, work/span,
and scaling at 1/2/4/8 workers. Compare canonical Foundation, artifact bytes,
diagnostics, compile-time effects and cancellation cleanup across schedules.
Remove prototype fixed limits only with scalable storage and diagnostic/resource
budgets, not by changing a magic bound and claiming large-project support.

A query key includes entity identity, query kind, explicit arguments, target and
semantics profile. Record reads as edges; use unseen/evaluating/ready/failed states
and report the actual cycle chain. Separate type identity from layout: pointers
to recursively declared types may resolve without demanding their pointee's
layout; by-value layout cycles fail. Type aliases and compile-time calls cannot
silently break cycles by inventing placeholder results. Invalidation propagates
to consumers, and results publish only after their dependencies finish.

Compilation stages preserve effect order. Demand-driven pure resolution is not
permission to reorder or discard module initialization, capability reads, or
observable compile-time effects. Keep tracked source imports in the project tree;
later declaration-level use tracking may reduce reflection/emission without
hiding source dependencies that were actually read.

The prelude and imported modules use the same type, layout, byte
initialization and staged evaluation queries. The language acceptance tests
include a caller's increment captured in a local, forwarded through a field
and a function, and queried for layout. Preserve distinct tests for type
identity, target layout, operand side effects and diagnostic locations.
Compiled syntax retains its snapshot identity. Cross-snapshot transport and
explicit quotation are outside the current interface.

## Operators, pointers and syntax decisions

Tower now implements postfix call/index/member, unary, multiplicative, additive,
shift, comparison, equality, bitwise and short-circuit operators above Foundation,
including null coalescing, conditional, assignment and comma expressions. Binary
arithmetic groups left; unary, conditional and assignment group right. This
supersedes the earlier proposal to omit comma and keep assignment statement-only.
See tower.md for the complete implemented operator contract. Braces are mandatory
for control-flow bodies and create lexical scopes (already true in Foundation).

Associativity describes grouping, not permission to reorder evaluation.
Commutativity/algebraic reassociation are separate, proved optimization properties,
subject to overflow, floating-point and effects contracts. Overloading an operator
must not change its precedence. Short-circuit operators need control-flow lowering,
not an ordinary eager two-argument function.

Use only `.` for field/property access. Repeated pointer dereference can be
unambiguous for a typed member path, but it does not establish non-nullness,
lifetime, alignment or permission to mutate. Do not automatically take addresses
of arbitrary rvalues or silently dereference assignment/call operands: those
choices change aliasing and can create dangling references. Implement automatic
receiver borrowing only after place/lifetime rules exist. Explicit Foundation
address/load operations remain available. No `->` is necessary.

## Errors are values; no exceptions and no GC

The user's follow-up makes both constraints absolute: Tower introduces neither
garbage collection nor exception throwing/unwinding. Recoverable failures use
ordinary return values. A runtime trap diagnoses an execution failure; it is not
a catchable language exception or a replacement for a result-returning API.

Propose one first-party type constructor, `result(T, E)`, with success and error
variants, and `option(T)` for absence. The concrete value owns only its active
payload, has explicit target layout and a Foundation spelling, and supports exact
type checking and reflection. Do not depend on niche packing for semantics; that
can be a representation optimization once ABI contracts permit it. Small error
enums/records carry data without requiring allocation or exception machinery.

Start with ordinary constructors and exhaustive match. Proposed later sugar
`var file = try open(path);` checks the returned tag, yields the success payload,
or returns the error through the enclosing function's compatible result type.
It lowers to normal branches and returns. No implicit conversion of error types,
hidden throw path, or implicit runtime handler stack. Explicit conversion functions
can adapt errors. Early return runs the same specified drops as an explicit return;
do not implement sugar before that rule is sound. This is propagation, not handling.
Callers may instead match to recover, add context, or choose a fallback.

Initially require explicit error handling/propagation; a deliberately discarded
result must be explicit. Keep the surface small: one result representation,
match, and one propagation spelling. No special template/overload framework is
required to make errors work. The current scalar/pointer container APIs return
bool and leave output parameters unchanged on failure; those remain usable until
aggregate returns and tagged payload ownership support this design.

## Validation gates

Every feature needs positive and diagnostic Tower fixtures, scoped-name and
effect-order cases, Foundation serialization/reparse, graph/fast interpreter
agreement and raw/optimized LLVM agreement. Exercise both pointer widths and
browser/native builds where available. Test invalidation, cancellation and
determinism for compile-time work; failure preservation and ownership for
containers. Benchmark representative compiler workloads before migrating them.

## Research and existing findings

- The journal's 2026-11-16 replacement work explicitly lacks binding hygiene:
  text replacement with fixed temporary names cannot safely implement match or
  foreach. Generate bound Foundation entities and collision-free serialized
  local names instead.
- The 2026-11-17 operand-composition work already defines left-to-right effects,
  resumable graph evaluation and assignment-address capture. Preserve it.
- The 2026-11-18 template work supports concrete type/integer specialization,
  not arbitrary staged execution. The 2026-11-20 module scopes supersede the initially flat import bindings;
  import caching is still not declaration-level incremental resolution.
- [C# operator specification](https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/language-specification/expressions#1242-operator-precedence-and-associativity)
  informs the familiar grouping table. Tower's effect and integer contracts remain
  its own.
- [Rust match reference](https://doc.rust-lang.org/reference/expressions/match-expr.html)
  informs the braced arm notation and first matching arm behavior. Tower's initial
  statement form is deliberately smaller than Rust pattern matching.
- [Flecs queries](https://www.flecs.dev/flecs/Queries.html) and
  [systems](https://www.flecs.dev/flecs/Systems.html) inform cached matching and
  component access declarations. Their implementation is not being copied into
  Tower's owned native boundary.
- [Unity Burst](https://docs.unity3d.com/Packages/com.unity.burst@1.8/manual/index.html)
  informs specializing/compiling compact work batches. Batch layout, parallel
  scheduling and SIMD are distinct decisions and each needs measured evidence.

## Implementation ledger

- Before this work: Tower named-value functions, Foundation lexical block scopes,
  explicit module dependency loading and first-party type specialization exist.
- First slice implemented: structured literal match/while, generic stack/queue,
  vector pop and explicit ownership transfer. See [current syntax](tower.md).
  Backend/interpreter/round-trip and publication results are recorded in the journal.
  Nominal enums with explicit integer representation, automatic discriminants,
  enum-member match patterns and canonical Foundation identity are implemented.
  The shared Tower work graph now schedules compiler type layouts with iterative
  dependency discovery and cycle paths; it also supports demanded work, failure
  propagation, revision/profile tickets and cancellation. It is coordinator-owned;
  concurrent entity mutation remains unfinished. The compiler-unit executor now
  uses real browser/Node workers with isolated compiler worlds and the same Tower
  dependency coordinator. Component read/write ranges and structural exclusivity
  are available in that shared scheduler. Native Tower worker pools and pinned layout/evaluation publication now exist.
  Declaration discovery/readiness (including signature parameters), eligible
  function body checking, expression lowering, LR transition/kernel closures,
  FIRST/nullable frontiers, LALR dependency-link construction and lookahead
  frontiers/action ranges run through the shared pool API. Link workers use
  immutable closures/state bases and private ordered publication records; the
  coordinator merges them into the same derived graph after joining. Canonical
  generated entities are staged privately and published after worker joins;
  exclusive leases permit body workers to attach components to their own source
  entities while typed query indexes stay pinned. Ordinary indexed value access,
  local inference, decltype, stage registration and defer use this path. Bodies
  requiring generic/type construction now use resumable statement runs across
  nested lexical blocks, if/else branches and Foundation loops, suspending on
  source-keyed preparation receipts and resuming on workers. Structural if headers
  prepare separately from their branches. Surface while/for/foreach bodies,
  ordinary match arms/fallbacks and deferred blocks now share these continuations.
  Generated loop/iteration/match blocks receive leases before resumed mutation.
  Body admission itself now scans syntax and derives boundary/lease indexes on
  workers through BodyDiscovery receipts on the same function entities. Checking
  depends on discovery, with source-ordered failures and private traversal scratch.
  Foreach generic protocol signatures now register declaration queries across
  independent bodies; each body suspends on the ordinary parameter/return receipts.
  Protocol roles preserve diagnostic order. Lookup/deduction now has role-specific
  worker queries on the foreach entity, consuming its published source type;
  canonical inferred types/signatures publish after join. Prepared if/while/match/
  foreach construction, for scope creation and prepared for body entry run on
  body workers with retained lexical continuations. State layout preparation,
  extended structural match patterns and individual structural expressions retain
  coordinator work. Eligible editor
  declaration/body observations now use private worker buffers and publish after
  joins; captured lexical scopes live until the editor query is disposed.
  Already-instantiated generic bodies now use body workers when their immutable
  bindings and existing layouts are ready;
  conservative admission retains first consumers of pending layouts on the
  coordinator. Body queries record the actual completed layout/signature reads,
  instead of depending on every layout in the compilation.
  Generic function signatures now retain a body root without copying its
  descendants. Execution demand schedules those copies on workers through the
  shared query graph; body checking depends on their published receipts. Clone
  and checking state share the existing body-work component. Stages own copied
  names and queue provenance references for coordinator transfer before unpinning.
  Clone waves refill idle slots within a source window and reserve the remaining
  node budget across private stages. A demanded template's immutable body count
  is cached on its template component; signature-only uses leave it unmeasured.
  Type constructors now have separate syntax-consumer and canonical-instance
  receipts. Their bodies use the shared generic clone executor; aliases suspend
  on type dependencies, and nominal identity publishes before fields/layout.
  Eligible operator expressions, ordinary/prepared generic calls and scalar
  comptime expressions in inferred declarations and decltype annotations are
  checked on workers after declaration/signature and layout dependencies publish.
  Prepared consumers yield for worker readmission with explicit signature reads;
  worker-created evaluations publish into the same interpreter query graph.
  Explicit initializers, if/while conditions, ordinary for initializer/condition/
  update expressions, match subjects and foreach sources use these receipts too.
  Lexical continuations consume checked results once, preserving effect order.
  Explicit module initializers use independent expression queries within runs
  bounded by executable statements; effects and diagnostic selection retain
  source order. Their workers read the allocated module frame and own their
  expression stages.
  Built-in function signatures, nested function types and eligible indirect
  invocations use private stages; callable locations participate in leases and
  generic preparation before their arguments.
  Eligible generic argument deduction also runs on workers with private type
  constraints and alias diagnostics; the coordinator interns results and creates
  signatures. Role-aware declaration admission now includes value indexing and
  ordinary builtins. Array spellings now have dependency queries: workers check
  eligible element types and integer extents, then the coordinator interns the
  canonical identity. Independent array fields share a bounded ready frontier;
  nested arrays suspend on their element receipts. Consumers reuse those types,
  with storage layout and recursive-layout diagnostics remaining separate.
  Constructor argument interning/registration remains coordinator publication;
  prepared aliases and field checking use the query graph. Retained failures and
  alias cycles propagate through the same receipts.
  General interpreted extent expressions remain a separate staging extension;
  current extents accept literal or bound integer values.
  Field-layout readiness projects pointers, arrays and published call results.
  It also projects equal-typed conditional arms and prepared builtin allocation/
  conversion types; ordinary checking retains validation and lazy effects.
  Computed field bases without that projection retain coordinator checking.
  Call continuations preserve enclosing evaluation depth
  so skipped nested stages remain lazy during deduction.
  Aggregate signature preparation, inferred binding scan/order/substitution and
  inferred expression cloning also use worker jobs. One joined immutability proof
  precedes inferred clone/preparation queries; ordinary interpreter jobs produce
  the values. Alias references and changed storage indexes publish after joins.
  Return/discard operands and Foundation assignment target/value phases now use
  expression queries; their statement construction, flow and deferred exits resume
  on body workers after the checked value publishes. Local names bind on body
  workers before declaration queries; frame allocation is a final declaration
  continuation after layout readiness. Ordinary declaration completion resumes
  on body workers after initializer readiness; for-header intermediate projection
  remains coordinated. Independent enum member checks also run on workers.
  Evaluation preparation has persistent components and activates only through
  demanded roots or interpreter-discovered dependencies. Repeated pumps retain
  completed work; inferred clones still snapshot before runtime lowering.
  Interpreter evaluation refills worker slots within bounded ready windows and
  publishes in query order after joining, preserving lazy dependency discovery.
  Demanded preparation workers also initialize the private interpreter invocation;
  the coordinator only resumes ready jobs. Structural declaration call indexes
  are discovered by workers in operand order and retained across suspensions;
  alias-root changes rebuild the index before coordinated interning resumes.
  Declaration and generic-argument admission also run as worker continuations:
  they derive lease indexes and registration requirements privately, then yield
  for coordinated registration and leased checking. Rejected composite admission
  discards partial lease indexes before the next phase.
  Shared entities now use stable component pages, exact-signature archetype rows,
  published component columns and view-owned multi-component query plans.
  These index stable payload pointers; they do not relocate component data.
  A shared-memory
  WASI transport passes Node and isolated Chromium overlap/cancellation tests.
  Browser packaging now includes the shared reactor and nested worker; static
  hosting gains isolation headers through a service worker, with a portable
  fallback when isolation is unavailable. Local desktop loading/reload/fallback
  tests pass; the action-range checkpoint is published and hosted desktop/mobile
  verification passes. Later parser phases receive their own release checks.
  Native CLI `--unit` project recipes now use the unit services. Frontend and LLVM
  jobs share one bounded pool and graph; each backend depends on its own frontend
  receipt, permitting verified cross-unit frontend/backend overlap. Independent
  units still own separate import closures. Shared import/query deduplication,
  structural semantic phases, remaining ownership boundaries and measured SIMD
  remain open.
  Tower expressions, numeric grammar precedence, compound assignments and lazy
  logical/null operators are implemented by the 2026-11-20 expression migration.
  The checked-in Linux x64 development bootstrap supports the expression/import
  changes; this is not a portable release or evidence of browser publication.
  Scalar `comptime(expr)` and unevaluated `decltype(expr)` now have working
  implementations and focused tests; general compile-time values/effects and
  fully threaded dependency-driven checking remain in progress. Selective
  imports, exact overloads, automatic moves, properties, interfaces and general
  attributes remain pending. Scoped `for` is implemented upstream.
  Generic calls can infer omitted type arguments from exact typed operands and
  nominal specialization metadata, including straight-return aliases. See
  [generic call inference](generic-call-inference.md) for constraints and bootstrap
  compatibility; this does not add implicit conversions or overload ranking.
  Typed `foreach` now supports finite borrowed views through statically resolved
  nominal protocols, including vector/stack/queue. See
  [borrowed iteration](borrowed-iteration.md). It reuses scoped cleanup and
  Foundation nodes; checked borrowing and implicit parallel iteration remain out.
  Target-typed `default` and explicit `default(Type)` now provide scalar zeros
  and complete in-place struct/array initialization/reset. See
  [default initialization](default-initialization.md). Existing Foundation
  address/sizeof/fill operations preserve target layout and one destination
  evaluation. This does not implement ownership or
  aggregate staging capabilities. Its compatible bootstrap precedes adoption
  across the compiler, libraries, backend and host code.
  Named-field in-place initialization now supports contextual `{ field: value }`,
  explicit `init(Type)`, nested construction and final `..default` coverage.
  See [named-field initialization](named-field-initialization.md) for sequencing,
  completeness, worker dependencies and the future Stronghold validation boundary.
  Raw declarations still permit uninitialized storage. Aggregate value transfers,
  automatic constructors and a strict definite-initialization policy remain future
  work; publication and bootstrap adoption are recorded in the journal.

## Next parallel/compiler milestones

1. Keep isolated unit builds as a validated executor and reference. Move native
   CLI unit dispatch onto the same Tower coordinator with platform worker APIs;
   it must not depend on a new owned C/C++ callback shim. Function-address/call
   contracts and portable interpreted execution need explicit Foundation support.
2. Replace the singleton store/session boundary with explicit compiler worlds.
   Audit node lifetimes, source references, per-type instance arrays, allocator
   ownership, caches and linker temporary paths. Freeze inputs for a revision;
   use worker-owned output components and deterministic coordinator publication.
   The first lifetime primitive is now implemented: EntityView pins one existing
   store, keeps component query ranges stable, defers zero-reference reclamation
   and rejects structural edits until the last view closes. Layout kernels use
   this boundary. This does not yet replace the singleton compiler store or make
   payload mutation/refcounts concurrent. Live compiler services must bind each
   request to a world/revision, drain work before releasing views and reject stale
   replies; worker/Wasm-instance isolation remains the present service boundary.
   Generic component registries now belong to individual programs and are
   implemented entirely in Tower. Active module graphs also own exclusive parser
   session leases; environments retain one idle cache and reject disposal with
   live requests. Tower CompilerWorld now owns stores and lazy parser/syntax/
   Foundation registries, with direct Tower payload finalizers and guarded
   disposal. Node-anchored semantic, parser-match and provenance accessors now follow a
   borrowed owner context on the entity store, and four interpreter jobs across
   two explicit worlds pass through one pool. The production host still exposes
   a default-world handle. Tower now owns grammar baseline/revision/cache records
   and parser session leases. Module environments now bind to one explicit world;
   module entities, import readers, cached declarations, session formatting and
   execution roots follow that owner. Whole-program independent-world parsing, checking, interpretation and
   canonical package reconstruction pass native validation. Native CLI requests
   own worlds and install grammar directly through Tower. The callable native
   unit executor now dispatches independent frontends in one process, with ECS
   recipes/results and bounded nested workers. Its production overlap, lazy
   evaluation/cycle, cancellation and cleanup tests pass. CLI project recipes,
   legacy IDE transport adapters and backend publication still need integration.
   Explicit completion/inspection constructors now borrow the requested world and
   environment; mixed compile/inspection jobs use the native unit executor, hide
   outputs until successful joins and pass real overlap/ownership/cleanup checks.
   Eligible within-world editor declarations and bodies now use the same staged
   workers, returning type observations and retained completion scopes. Type
   interning/metadata publication and structural continuations remain coordinated.
3. Migrate pure layout, body-analysis and lowering queries individually. Cache
   matching entity/component tuples. Preserve stable sparse payloads where
   address stability matters; introduce dense typed columns only for measured
   hot loops, with stable entity identity and explicit migration/invalidation.
4. Split dependency-ready query ranges into sufficiently large batches. Declare
   read/write ranges, pin the world and preallocate outputs before dispatch.
   Structural commands publish at a barrier. Prove alias contracts before LLVM
   noalias/vectorization attributes; ordinary Foundation raw pointers may alias.
5. Measure end-to-end and kernel speed, memory, determinism and cancellation at
   1/2/4/8 workers. Inspect optimized IR/disassembly for actual SIMD. Threaded
   dispatch, dense storage and vectorization are independent claims. Continue
   the language milestones above on these same shared entities throughout.

Current migration audit (2026-11-22; native checkpoints, browser publication
receipts and exact validation scope are recorded separately in the ongoing journal):

| Area | Authoritative/shared data and present storage | Concurrency work still required |
| --- | --- | --- |
| Entities | Stable payloads, dense per-type pointer indexes, explicit worlds, pinned views, exclusive attachment leases and staged canonical creation | Complete host-world isolation and non-racing reference ownership |
| Syntax/grammar | Shared entities; world-bound module/session/baseline/revision/cache ownership; worker-owned FIRST/nullable frontiers, LR(0) transitions, LR(1) kernel closures, dependency-link construction, wide lookahead frontiers, LALR actions and runtime action/direct-index/goto rows; native CLI unit recipes use isolated worlds | Shared import/query deduplication and runtime sequence specialization; source/effect order, link/seed merging and row interning require ordered publication |
| Semantics/layout | Shared query graph; parallel body/declaration/call admission, layout/signature reads, resumable bodies and expression operands, local binding/storage/completion, assignment target/value phases, enum checking, prepared source type bindings, both array spellings/constructor continuations, shared generic cloning, editor observations, aggregate signatures, expression lowering, deferred-depth validation, iteration protocol deduction and prepared control construction | For-header intermediate projection, iteration storage/layout preparation, extended structural patterns and remaining structural expressions; canonical interning/publication remains coordinated |
| Interpreter/staging | Per-invocation contexts over shared Foundation; ECS binding proofs, clone/lowering dependencies, persistent demanded preparation and worker startup, refilled scalar/aggregate evaluation windows, executed-read capture checks and private execution caches | Phase-boundary integration for early general value execution during type construction, explicit effects/inputs and persistent invalidation; no separate folding evaluator |
| LLVM | Shared Foundation inputs; private LLVM contexts/modules per unit; backend queries stream from their frontend receipts on one bounded native pool; browser builds use the Tower coordinator | Shared-module work and upstream target registration retain ownership boundaries; measure end-to-end scaling and preserve target legality |
| Link/publication | Tower plans/artifacts and production Wasm/ELF/PE/Mach-O byte linkers; explicit input capabilities and request-owned ECS jobs | Preserve target profiles, deterministic joins and transport-independent artifacts; host toolchain linking for external dependency builds remains separate |

Do not replace the sparse payload store everywhere just to resemble an ECS
library. Cached typed queries and measured hot/cold columns should preserve the
same node identities and canonical Foundation. The current worker isolation is
the safety boundary until those explicit-world and publication contracts land.
