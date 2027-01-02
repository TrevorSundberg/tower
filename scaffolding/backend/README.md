# Tower backend API

The graph backend consumes existing validated Foundation entities through
`sem_get`. LLVM remains upstream. Wasm, static Linux ELF, Windows x64 PE and
macOS x64/ARM64 Mach-O download linking are Tower. Windows/macOS CLI defaults
use the same byte services; Linux hosted and SDK build linkers remain separate
dependencies. The Tower source service in
`source_session.tower` calls the existing frontend and formatter on these same
entities; it does not define another semantic representation. The browser worker
exports live in `host/llvm_worker.tower`. The native LLVM engine/worker adapters
have been retired; browser reactors no longer link CoreProgram adapters.

`backend_source_create(runtime, length)` owns a backend session and reconstructed
Foundation buffer; `backend_source_close` releases both. Call
`backend_source_compile(source, text, length, flags, environment, foundation_error)`
with a pinned module environment and the diagnostic from installing the requested
Foundation grammar (null/empty means success). Source spans need not end in NUL.
The service validates/copies the span, compiles it through `SemanticProgram`, and
releases every temporary shared graph after lowering. Import mode formats the
reconstructed graph and recompiles it before reporting success. Results belong
to the explicit session; independent sessions do not share result buffers.

The worker's entity component holds its transport session for the worker lifetime,
as the IDE does. This does not make concurrent mutation of a session safe. Callers
serialize requests or use separate sessions/worlds. The source API is independent
of the worker exports and CLI. A Tower build tool, `embed_runtime.tower`, emits the
runtime object as Base64 in compilable Tower source included in the actual backend unit,
so browser successor builds reconstruct it without a native embedding wrapper.

## Interpreter program optimization

Fast source execution and `.towerbc` generation use the standard path:
foundation graph → LLVM → upstream scalar passes → foundation graph. What runs
is [bytecode](../../docs/tower-instructions.md), written from that graph.
`backend_optimize_interpreter` uses explicit 32/64-bit VM
layout and `function(sroa,mem2reg),default<O2>,function(lower-switch)`, with
verification and loop/SLP vectorization disabled. LLVM 19/20's `default<O2>`
parser resets vectorization options, so this profile also marks its private
functions `noimplicitfloat` to prevent implicit SIMD. Native target emission
keeps its separate vectorizing pipeline. The pass manager receives no
host target machine. `--no-optimize` and the web
optimization control disable passes while retaining exactly the same bridge.

`backend_import_foundation(backend, output_root)` creates ordinary entities with
the shared FoundationNode components. The caller formats and validates them
with the existing compiler. LLVM phi edges use simultaneous copies; arbitrary
blocks use function-local `label(name)` and `jump(name)` calls. `trap(u8*, u32)`
preserves explicit runtime diagnostics. Scalar min/max, absolute value,
saturating add/subtract and memory intrinsics have Foundation legalizations.
Global initialization uses temporary function storage. Public function signatures
retain their original Foundation types. Unsupported LLVM types, intrinsics,
atomic/volatile operations and dynamic allocas are diagnosed. This is not a
general importer for arbitrary externally supplied LLVM modules.

Reconstruction borrows its source graph and requires an independently owned
output root in the same compiler world. It leases that root and builds through
the shared entity stage; only successful publication replaces the root payload.
Failure discards private entities and temporary associations, preserves the
existing output and source, and is terminal for that Backend. A fresh Backend can
retry. `backend_resource_error` retains Memory/Capacity/Busy without allocating a
diagnostic; `backend_error` supplies static text when needed. Temporary import
vectors use the explicit world budget, while canonical Foundation payload vectors
keep their existing checked vector/destructor ownership. LLVM's own allocations
and legacy null-budget worlds are not covered by that ledger. The focused native
`tower-storage-tests RESOURCE_ROOT backend-import` selector sweeps real allocation
boundaries, root replacement, pins, capacity, first errors and complete teardown.

Original graph execution stays available as the reference/debug path. A `.towerbc`
package holds the Foundation text of a program behind
[a header](../compiler/bytecode_package.tower). Loading one needs no LLVM or
executable memory: the text is checked like every other source. Optimization
profile 0 says that the program is packed as it was checked, 1 that it went through
the scalar LLVM profile, and 2 through LLVM's lowering and back without passes.
Packages of another version or profile are rejected and have to be made again
from their source. Type-bearing programs retain the canonical type
construction operation and use reference profile 0. A reached constructor in
ordinary execution reports the explicit compile-stage capability diagnostic
after its operands; an untaken operation does not fail merely by existing.

## Object generation

Target registration uses one-time platform initialization before backend creation
or disassembly. Native Linux/macOS/Windows callers synchronize through their OS
once primitive; browser backends use one owner per isolated reactor instance.
The Tower runtime binder's `backend-registry` profile emits the required zeroed
control word. This is explicit platform object storage, separate from ordinary
Tower module initialization and uninitialized Foundation variables. Each backend
context/module still has one owner. Link services use separate request worlds.

1. `backend_open_codegen(triple, BackendCodegen)` returns an owned `Backend*`.
   `None` selects LLVM19's unoptimized machine-code pipeline; `Default` keeps
   its default optimized pipeline. Check for null, then check `backend_error`;
   invalid policies and target errors still return disposable results.
   Legacy `backend_open(triple)` deliberately retains `Default`.
   `backend_open_codegen_cpu(triple, codegen, cpu)` selects an explicit
   [native profile](../../docs/compiler-services.md). A null CPU selects
   `generic`. For a multi-unit build call `backend_units_set_cpu` before
   dispatch. The batch retains a static profile name and rejects unknown
   profiles or a mismatch with the target architecture.
2. Query `backend_pointer_bytes` **before semantic compilation**. The explicit
   target must match the Foundation layout. Only little-endian layouts with
   4/8-byte pointers, natural pointer alignment, i32 alignment 4 and i64 alignment
   8 are accepted, as in the previous integration.
3. `backend_lower(backend, root, functions, count, pointer_bytes, library)` borrows
   the shared root and its ordered function index. The caller must supply a
   successful semantic result. The library flag excludes the synthesized entry
   and rejects executable module statements. Lowering verifies the module and
   retains its raw LLVM text by default.
4. `backend_optimize(backend, enabled)` verifies again and by default retains the resulting
   LLVM text. With optimization enabled it runs
   `function(sroa,mem2reg,instcombine<no-verify-fixpoint>,simplifycfg)` and the
   list in `ordinary_passes.tower`, which is LLVM's `default<O2>` without the passes that
   change nothing in Tower's code. It runs them with verification at the lowering/optimization boundaries. Set the Tower
   `BackendVerifyEach` constant in `pipeline.tower` to `1` when debugging passes
   to additionally verify after every pass (including interpreter optimization).
   With optimization disabled it retains unoptimized IR. This does not change
   the machine-code policy fixed at backend creation. Production native,
   per-unit and source-session object requests select `None` for explicit
   unoptimized output and `Default` otherwise, including cross targets.
5. `backend_emit(backend)` produces target object bytes in memory.
6. Read `backend_raw`, `backend_optimized`, `backend_bytes`, `backend_size`,
   `backend_error` and `backend_error_offset`. Call `backend_close` once.

For repeated read-only byte scans on i686 and x86-64, the native optimizer
can accelerate a wrapping u32 recurrence of the form
`(state ^ zero_extended_byte) * odd_constant`. XOR and multiplication by
an odd number permute each low-bit prefix. Its first return to the seed
takes a power of two passes. States with the same low byte keep their
difference through XOR, then multiply that difference by the constant.
This lets Tower compose whole blocks of passes by squaring an affine map.
The transformation requires fixed input and bounds, ordinary loads, simple
zero-based counters and no other effects or explicit loop directives.
It leaves constant counts of at most one pass alone.

The usual path tracks two states that differ in bit seven. On a return
of the low seven bits, bit seven either stays in place or flips. Two
blocks always restore the original low byte. On i686, for large odd
multipliers whose low seven bits are cheap to multiply by, Tower can
track all four choices of bits six and seven using the same byte load.
This path can use a return of the low six bits. Two such blocks restore
the low seven bits, so they can use the same two-state calculation.
Both paths save the prefix for the leftover passes as they scan.

The four-state path skips tracking for fewer than sixteen passes. After
two tracked passes it estimates the return period by assuming each
remaining low bit doubles it. For up to 80 passes, tracking stops if
the pass count falls below five quarters of that estimate. At equality
baseline i686 stops and the SSE2 profile keeps tracking. A jump still
requires an observed return with all states active.

When tracking is off, both i686 profiles finish the remaining passes
without updating saved prefixes. If the length fits in an unsigned
32-bit index, they use that index in a separate loop. Larger lengths
keep the original 64-bit scan.

Below sixteen bytes, the separate loop uses one accumulator. The
baseline x86 target unrolls it twice, leaving at most one trailing
byte. The SSE2 profile emits up to four updates with a shared exit for
full and partial groups. Each load follows a byte count check, so the
last group needs no separate remainder loop. At sixteen bytes and
above, both profiles process pairs and handle a final byte only for
odd lengths. The auxiliary state and the full state agree modulo 256.
For a pair of bytes a and x, let y = (low XOR a) * k. Applying XOR by
x to y changes it by the same amount as applying XOR by x to
(full XOR a) * k. Tower multiplies (full XOR a) by the squared
multiplier in parallel with computing the correction ((y XOR x) - y) * k.
All arithmetic wraps at the width of the state.

For ordinary optimized native floating-point code, x86-64 leaves the loop
width to LLVM when a loop index selects records at least 64 bytes apart.
On x86-64, AArch64 and 32-bit x86 with `--cpu x86-sse2`, a
straight-line row helper may expose adjacent
single-use expressions for three f32 outputs. The backend preserves the
operation order and the three stores. A four-lane load requires three
adjacent plain reads and evidence of a further field at byte offset 16 in
the same uninterrupted read region. Only the first three lanes are used.
Eligible x86-64 packed loops can use an unrolled AVX2 path with a read
prefetch. The generic profile retains a runtime feature check and fallback.

When two parts of an integer share a source and destination offset,
the backend can combine their zero extensions and shifts under a
bitwise OR. For a logical right shift by k, the surviving source bits
start at bit k and their offset is the outer left shift minus k. The
parts must cover the whole source, the result must fit, and one part
must already carry the common shift constant. Fixed vectors require
the same constant in every lane. The remaining OR operand is preserved.
Arithmetic right shifts and out-of-range shifts are excluded.

For ordinary optimized integer code, the backend recognizes saturation
after rounding to the nearest multiple of a power of two with even ties.
It checks the lower mask, halfway bit, retained parity, step and signed
limit on the same source. For fixed vectors every constant must agree
across the lanes. The replacement adds half a step minus one plus the
retained bit, clears the low bits and corrects positive overflow.
On AVX2 targets a simplified scalar remainder with only LLVM's automatic
vectorization metadata can use a single vector per iteration.

For ordinary x86-64 integer loops, the backend can reduce zero-extended
values at the original width. It can also replace an OR of nonzero flags
with an unsigned maximum when every flag compares against the same limit
and only a zero test observes the accumulator. A zero seed preserves the
empty result. Eligible private leaves behind a single forwarding entry
can share an AVX2 variant from 32 elements onward. Short scans prefer
128-bit vectors. The generic entry checks CPU and OS support before using
the wide variant. Long consecutive word stores can start with up to seven
scalar iterations in original order. They retain the original alias and
alignment constraints.

For ordinary x86-64 code, a multi-way merge can carry an index around
a loop through two dependent integer minima or maxima. If that index
addresses a plain load that participates in the next choice, two
conditional moves can delay the next read. The backend exposes branches
for this pair when both calls use the same signed or unsigned 32- or
64-bit operation, the result controls a sentinel exit and the continuing
edge carries it into the leading two-input phi. It follows at most two
levels of small phis and selects. Each comparison and its result use
the same frozen operands. The read stays in place. Initial selection,
mixed operators, operand bundles and indirect incoming edges are excluded.

For ordinary x86-64 code, the backend can pair signed 64-bit quotients
that narrow to 32 bits. It recognizes adjacent input words widened for
addition, subtraction or scaling by a positive constant. Common factors
of two cancel only when the wide product fits. Each lane retains signed
division toward zero. The pass reuses available loads and leaves memory
access merging to LLVM. Exact division, volatile and atomic reads, and
operands loaded too late for the pair retain their scalar paths.

Before vectorization, ordinary x86-64 code that extracts bytes by a
counted logical shift can expose the stores by fully unrolling a short
loop. For a complete 16-, 32- or 64-bit word, the backend can then
replace successive low-to-high byte stores with a single byte-aligned
store of the original word. This requires consecutive byte addresses
on the same base and no intervening memory operations or control flow.
Volatile, atomic and metadata-bearing stores are excluded.
Two byte stores can be cheaper than one halfword store if a loop
reads the buffer a byte at a time. For 16-bit candidates the backend
looks for indexed byte loads from that buffer in the function and
its direct callers. It keeps the byte stores when it finds such a
load. This cost check examines at most 64 uses and parameters in
total per candidate. It does not affect the checks for safe merging.

For small private arrays of 32-bit counters, a checked increment can use a
register accumulator. The backend requires a full zero fill, a dominating
unsigned index check, one ordinary increment and one full copy out. A
read-only table with a single one supplies the increment vector. Reversing
the live lanes before the copy preserves index order. Each ID is still
checked before the update, including in unrolled iterations. A module
uses at most two such constant tables, one per vector width.

Policy belongs to the backend/job; no target machine or LLVM context is shared
between workers. CPU/features, PIC relocation, code model, layout and strict
numeric behavior are unchanged. Each unit batch uses a fresh graph generation
with frozen target/optimization inputs; sessions reset owned outputs on begin.
There is no object cache shared across policies. Interpreter reconstruction
continues using its separate IR-only optimization profiles, with no machine-code
emission. `backend_session_begin_codegen` selects the explicit policy while
legacy `backend_session_begin` retains `Default`.

The opt-in policies follow the same rule: select them after opening and
before lowering. The defaults leave every target's output unchanged.
`backend_set_size_optimization(backend, true)` (`--optimize size`) gives
each defined function `minsize` and `optsize` unless its
`library.optimization` hint asks for speed or for `optsize` alone.
Declaration hints and `library.link_name` symbols are read during lowering
through their witness externs, `tower_optimization_v1` and
`tower_link_name_v1`. `backend_set_static_relocation(backend)`
(`--relocation-model static`) rebuilds a wasm32 target machine with the
static model: static addresses and table indexes become absolute
`R_WASM_MEMORY_ADDR_*` and `R_WASM_TABLE_INDEX_*` relocations instead of
`__memory_base` and `__table_base` offsets. Other targets keep PIC.
`backend_omit_tower_imports(backend)` (`--no-tower-imports`) is for wasm
modules that run with an empty import object. Failed checks and `trap`
lower to `llvm.trap`, `print` is rejected at its statement, and the object
defines weak `tower_trap` and `tower_print` entries that only trap, so
the linked runtime imports nothing from the `tower` module either.

`backend_set_sanitizer(backend, mode)` selects an LLVM attribute for
each native definition. The mode is `BackendSanitizer.Address`,
`BackendSanitizer.Memory` or `BackendSanitizer.Thread`. The ordinary
native LLVM pipeline verifies the marked modules before saving their raw
and optimized text. A compatible Clang consumes the IR with the matching
`-fsanitize` option. The backend itself runs no sanitizer passes and links
no runtime. The [driver example](../../docs/attributes.md#sanitizer-attributes-for-native-llvm-ir)
shows how to compile the resulting IR.

Object-only consumers can call `backend_retain_ir(backend, false)` before
lowering to skip both LLVM text snapshots. It rejects a result that has already
started lowering; verification, optimization and object emission are unchanged.
The two text getters then return null. Default retention preserves existing API
behavior. The native CLI opts out for object/executable output unless IR sidecars
are requested; explicit LLVM output keeps text.

Native `backend_units_create(frontend, count, budget, triple, library, optimize)`
extends a configured or successfully completed FrontendUnits batch. It attaches
backend recipe/result components to the same unit entities and adds dependencies
on their frontend queries under an exclusive graph lease. Attach before frontend
dispatch for streaming: ready LLVM jobs share the frontend pool and total budget,
and start after their own frontend receipt joins. Attaching after completion uses
a backend pool and supports subsequent target batches. Mid-dispatch attachment
is rejected.
Keep the frontend alive and immutable until `backend_units_close`. Each worker
owns its LLVM context, module and target machine; Foundation inputs remain pinned.
`backend_units_step(batch, wait)` refills the ready frontier as workers complete.
Only a successful whole batch exposes borrowed `Backend*` results through
`backend_units_result`; their storage belongs to the batch. Failure diagnostics
select the first unit in source order. Cancellation drains admitted jobs before
unpinning, and a cancelled graph cannot be reused. Linking remains a separate
exclusive stage. Browser LLVM compilation continues to use isolated reactors;
the native callback selection API is not a browser shared-memory LLVM backend.

Call `backend_units_set_checked_indexing(batch, true)` before dispatch to
check fixed-array indices in the entry and each library unit. Each worker
applies this policy before lowering, independently of optimization. The
default is unchecked. The setter rejects changes once dispatch starts.

`backend_units_retain_ir(batch, retain)` configures the same text policy before
dispatch. `backend_units_observer(batch, context, event)` optionally observes
phase entry/exit with a source ordinal and `BackendPhase` from
`observation_types.tower`. Both reject changes after dispatch or completion.
The callback/context remain borrowed through cancellation and the final join;
independent unit callbacks can run concurrently and must not mutate compiler or
LLVM state. Phases are setup, preparation/reachability, declarations, body IR,
verification, raw text, optimization (including its verification), optimized text
and emission. Each unit still exclusively owns one LLVM context/module/machine;
phase observation does not introduce parallelism within a unit.

Perform each stage once on a fresh result. Text and byte views remain borrowed
until close; copy them to retain downloads beyond that lifetime. The Foundation
program must remain alive through lowering and any subsequent metadata/link-plan
queries. Backend indexes contain only temporary LLVM references; they do not
alter entity ownership, operation definitions or Foundation serialization.

Local storage remains entry-block allocas. Raw loads/stores have alignment 1;
pointer arithmetic uses non-inbounds GEP unless the unit selects
`--address-semantics object`, which emits inbounds GEPs and `nsw` offset
scaling under the object contract in [Foundation](../../docs/foundation.md#address-semantics).
`--small-aggregates registers` lets `return_values.tower` return 1, 2, 4
and 8-byte aggregate results of internal functions as integers and runs
argument promotion; see [code generation hints](../../docs/attributes.md#code-generation-hints).
`--slp-vectorization off` sets LLVM's `-vectorize-slp=false` before optimization,
for output that does not depend on the host's C++ library.
Integer overflow wraps; division,
remainder and checked conversions retain explicit Tower traps. External/exported
bool and u8 parameters/results retain zero-extension attributes, including call
sites. Assignment destinations and arguments retain their defined evaluation
order. Existing runtime names and signatures are unchanged.

`backend_disassemble(bytes, length, triple)` owns a separate decoder result.
Read `backend_disassembly_text` and release with `backend_disassembly_close`.
Wasm decoding bounds section/body/LEB reads, skips local declarations, and uses
linking/export/name metadata for function labels. Objects and programs for
processors are the work of `instructions_native.tower`, which a page that only
makes WebAssembly doesn't have. There `object_code.tower` finds the code and the
names in the files of all systems, and Tower reads the instructions of x64 and
arm64 with its own tables (`isa_x64.tower`, `isa_arm64.tower`). LLVM's C decoder
is asked for WebAssembly, for other processors and for what a table doesn't have,
like AVX-512. Where a linker has to
fill in a number, the listing of an object has the name that belongs there, as an
assembler would write it: `call memcpy`, `[rip + stdout@GOTPCREL]`. A linked
program doesn't have these names any more, so `BackendSession` shows the object,
except for WebAssembly. Display remains limited to 2 MiB. The data is platform
output, never Tower program interchange.

## Results in a store

`--store FOLDER` keeps what LLVM takes long to make: the module after the large list of passes, as bitcode, and the
object. When the compiler needs one of them again, it takes it from there. `--timings` says how many came from the
folder and how many are new in it. If other programs start the compiler for you, name the folder in the variable
`TOWER_STORE`. Without one of the two, the compiler writes nothing outside of its outputs.

The output, the messages and the depfile are the same with and without the folder:

- The key of a result is the SHA-256 of everything that LLVM reads for it: the module as bitcode, which has the layout
  of data and the attributes of each function, the target, processor, features, level, relocation and code model of the
  machine, the list of passes, LLVM's version and the digest of its library file.
- Our own steps before, between and after always run, so they need no place in a key.
- Bitcode doesn't say in which order the users of a value stand, and some passes go by that order. So
  [`use_order.tower`](use_order.tower) puts them in the order of the module before each of the two steps, also without
  a store.
- Each file has the key, the length and a sum of its content in front. If one of them is wrong, the file is removed, and
  LLVM does the work again.

Nothing in the folder is needed, and you can delete it at any time. Any number of compilers can use it at once. It
holds at most 1 GiB, and at most a sixteenth of what is free on its disk. What nobody has used for the longest time
goes first. [`host/result_store.tower`](../host/result_store.tower) is the store itself. It knows nothing of LLVM.
[`stored_code.tower`](stored_code.tower) is its only user.

The result of the passes is only kept if nobody wants LLVM's text, because LLVM gives types other names when it reads a
module into a context that knows them. The profiles that record a program remember single instructions over the passes,
so only their objects are kept.

## Objects without LLVM

With `--backend tower`, `rows_object.tower` makes an object from
[Tower's instructions](../../docs/tower-instructions.md). It makes and optimizes
them, gives every function its thread and its name, and leaves the rest to a
writer, which is a `RowsWriter` of `rows_object_parts.tower`. The one for machine
code is `machine_rows_object.tower`, for Linux on x64 and arm64 and for Windows
on x64, at every level ([how it works](../../docs/machine-code-rows.md)). The one for WebAssembly is
`wasm_rows_object.tower`, for every level
([how it works](../../docs/webassembly-rows.md)). `driver_compile_rows` in
`host/driver_compile.tower` chooses between them by the target, and everything
before and behind them is the same. The caller gets the file, or the reason why
there is none with its place in the source. Nothing goes to LLVM instead.

## Linking and backend service

The production static Wasm implementation is Tower code in `wasm_link.tower`.
It consumes platform object/archive records on per-request ECS components and
borrows immutable input bytes until close. `wasm_link_plan` accepts argument/input
byte spans; `backend_link_tower_wasm` adapts ordinary `BackendLink` storage without
files or a native linker. Ordinary Wasm sessions, native CLI Wasm output and
reactor self-build recipes use it by default. Recipes name `tower-wasm-ld`;
the historical `wasm-ld` argument zero is also accepted by the byte service.
Unsupported options fail without fallback.
Two edited browser self-build generations pass with both whole and lazy archives,
including identical successor bytes across two/four compilation workers. The
Mach-O path now uses the same explicit byte-service contract.
See [linker checks](../tests/README.md) for supported
profiles and executable fixtures. Link requests are single use; the BackendLink
adapter creates a fresh world for each invocation. Finish or join readers before
closing input owners; a pinned view prevents structural mutation and disposal.

Linux downloads use the Tower ELF64 byte linker in `elf_link.tower` and
`linker_tower_elf.tower`; the cross reactor no longer links `lldELF`. The current
profile is static little-endian x86-64/AArch64 with ordinary object files,
indexed GNU/BSD archives, COMDAT selection, local/global/weak/common symbols,
checked relocations and static GOT entries. It emits separate read, execute and
write load segments, a non-executable stack, zero-filled BSS and a symbol table.
Input objects and archives are world-owned components. Copy/relocation jobs use
the shared WorkGraph/WorkPool with frozen symbol/layout data and exclusive output
ranges; cancellation drains jobs before releasing the world, and diagnostics
publish in input order. Default requests use one worker; explicit `--threads=N`
uses the same transport where available, with no claimed universal speedup.

This is the freestanding download profile. Native CLI links that need libc or
shared libraries still use their explicit compiler-driver path. ELF TLS, dynamic
linking/PIE, IFUNC, constructors, compressed/debug output, linker scripts,
extended section indexes and unimplemented relocation kinds are not supported.
Unsupported load semantics/options fail explicitly; non-allocated debug sections
are omitted from this executable profile. There is no silent LLD fallback.
The existing Wasm-prefixed byte views, name indexes and ar reader are shared
target-independent utilities, not a second semantic graph or Wasm translation.

`--growable-table` leaves the defined function table's maximum unspecified so
the host can append callback slots. Without it the table retains its fixed size.
Function export-section names override link-symbol spellings, including empty
names; duplicate final names are checked after that override. Link-symbol lookup
and relocations keep their original bindings.

Static wasm32 output may define memory or import it with `--import-memory`
(`env.memory`) or `--import-memory=module,name`. Both paths preserve explicit
initial/maximum limits and optional memory export. Imported memory does not make
the image relocatable: the host must dedicate its assigned static/stack ranges,
and active data segments initialize them on every instantiation.

`--shared-memory` now supports static wasm32 data initialization with defined or
imported shared memory. It requires a maximum and input `atomics`/`bulk-memory`
features, and rejects inputs that disallow `shared-mem`. Live data becomes passive;
a generated start function claims a dedicated aligned flag, initializes once,
publishes completion and wakes waiting instances. Waiters recheck after notification;
each instance then drops its own data copies. The host must initially zero the
flag and dedicate the static memory ranges to this image. Instantiation that may
wait belongs on workers. Stack globals remain instance-local, but their initial
address is identical: the runtime must assign distinct stacks before concurrent
stack-using calls. This feature does not provide a thread runtime.

TLS32 segments use an aligned contiguous layout with `__tls_base`, `__tls_size`,
`__tls_align` and `__wasm_init_tls(i32)`. Initialization clears padding, copies
retained passive templates, fixes TLS pointer initializers and refreshes mutable
TLS GOT globals for the calling instance. The caller owns a disjoint region of
at least `__tls_size` bytes aligned to `__tls_align`. The initial shared-memory
winner initializes the static TLS block; later instances must call
`__wasm_init_tls` with their own region before TLS access. Ordinary data still
initializes once. TLS offset relocations must name defined TLS symbols; shared
ordinary data/code cannot embed an absolute per-thread address. TLS64, dynamic
memory bases and memory64 remain unsupported.

`WasmLink.workers` / `--threads=N` select up to 256 lanes (default one), capped
by the host's actual capacity. Code/data copy and relocation use pinned ECS
inputs, disjoint output ranges and worker-private errors; layout, symbol selection
and publication stay on the coordinator. The reusable Tower WorkPool accepts
typed noncapturing kernels. `job_grain` defaults to 262144 estimated work units
(bytes plus 64 per relocation); small workloads avoid creating threads. Results
and errors join in input order and output bytes do not depend on worker count.
`jobs_run` and `jobs_peak` count admitted batches, not measured CPU overlap.
Isolated browser LLVM workers currently report capacity one; the same kernels
also pass real overlap checks through the existing shared-Wasm worker transport.
The Tower linker also links that transport's actual SDK 34 wasi-libc thread
runtime and the shared portable compiler. Both run through the existing host;
this does not change the isolated LLVM reactor's execution model.
The browser build compiles `linker_tower_wasm.tower` as its own unit, shared by
the LLVM and cross-target reactors and included in editable self-build recipes.

An optional `cancel: function(bool, void*)` callback runs on the coordinator with
`cancel_context` at emission boundaries and between job completions. It must
only inspect its explicit cancellation state: no reentrant linking or owner/input
mutation. Cancellation drains admitted kernels before releasing pinned views
and preserves the previous output. It is cooperative; parsing/layout and a
running individual kernel are not preempted. Close/reset follows the join.

Entity layouts live in `library/entity_types.tower`; separately compiled linker
clients use the typed `entity_api.tower` declarations and link the existing Tower
ECS implementation once. These are the compiler's shared types, with unchanged
layout and lifetime rules. No private replacement entity store is introduced.

`backend_link_create`, `backend_link_add_input`, `backend_link_clear_inputs` and
`backend_link_close` own link-input storage. `backend_link_plan` receives the
target, shared function index, emitted object and target runtime object. It
prepares deterministic arguments and owns copies of generated object,
runtime and allowed-import bytes separately from caller inputs. Reset/close frees
the generated plan; caller inputs persist until cleared or closed. A failed
request exposes no previous output. Clear/reset its error before retrying the
direct byte service. Planning and linking perform no filesystem operations.
`backend_link_arguments` and `backend_link_argument_count` expose that vector.
Linux hosted CLI compiler-driver linking remains a host operation. Process creation,
package discovery and CLI options belong to the host owner; the backend does
not call a shell.

For Wasm, Linux ELF, Windows PE and macOS Mach-O, `backend_link_wasi` selects
Tower byte services. Plans retain generated inputs in memory; neither reactor
links an LLD library. Failed invocations cannot return stale bytes. Inputs retain
deterministic lexical ordering and the existing filename, size and count limits.
Independent requests own separate ECS worlds and immutable input lifetimes.
See [Tower byte link services](../../docs/tower-linkers.md) for the Mach-O API,
supported profile, worker ownership, native execution checks and CLI boundaries.

`BackendSession` composes object generation, linking, disassembly and owned JSON
results for the existing worker protocol. Create with borrowed runtime-object
bytes; set the target and inputs; call `backend_session_begin` to reset results,
validate source length/NULs and obtain the target pointer width. The caller parses
and checks the source, then calls `backend_session_compile` with the resulting
entities or `backend_session_failure` with its diagnostic. Flags retain their
existing meaning: 1 = object output, 2 = library object. Result accessors expose
the response, before/after LLVM, disassembly and downloadable bytes. Reset/close
invalidate all result views. The service contains no DOM, worker, CLI, frontend
or interpreter algorithms. Its WASI clock only measures execution; clock values
never affect compilation decisions or artifacts.

## Windows PE byte linker

`pe_link.tower` owns each request's COFF objects, archives, short imports and jobs
as ECS components. `linker_tower_pe.tower` exposes the transport-independent
`BackendLink` byte service. Windows x64 download planning no longer writes files
or calls `lldCOFF`. Jobs share WorkGraph/WorkPool with ELF and the compiler, pin
immutable inputs, declare disjoint output ranges and drain before releasing them.

The current profile emits deterministic PE32+ console executables, preserving
by-name code/data imports, named exports, NX permissions, ASLR base relocations,
sorted unwind records, common symbols and ANY/SAME_SIZE/associative COMDATs.
It reads GNU and Microsoft indexed archives lazily, including long member names
and Microsoft's second linker member. x64 patches include ADDR64/ADDR32,
ADDR32NB, REL32 through REL32_5, SECTION and SECREL. The special `__chkstk` ABI
remains an ordinary imported jump thunk into kernelbase.dll.

Other architectures, bigobj, weak externals, other COMDAT selection modes,
TLS/CRT constructors, directives, delay imports, ordinal imports, resources and
PDB/debug emission are not this profile; absolute-symbol RVA/PC-relative patches
and absolute exports are also rejected. Required unsupported behavior is
diagnosed, with no LLD fallback. Discardable debug/link-remove inputs are omitted.
Low-level requests are single-use and borrow inputs until close; the byte service
creates a fresh world on retry and never publishes partial or stale output.

## Upstream WASI ABI profile

C/C++ symbol declarations now use the [Tower foreign-name API and grammar](FOREIGN.md).
The pinned C++ names and linker wrap arguments are generated by Tower. Call
signatures and opaque object storage below remain explicit foreign contracts.

The remaining LLVM support C++ bindings are explicitly restricted to revision
`1e57ee22ca274b663eeb279fd86e7010a8441c99`, wasm32-wasip1 and WASI SDK 34/libc++.
The build fragment rejects a different upstream revision. This profile uses
explicit initial sret parameters. MemoryBlock is 12 bytes, aligned to 4;
libc++ error_code is 8 bytes, aligned to 4. LLD ArrayRef/stream/context bindings
and FileOutputBuffer output planning have been removed.

Tower supplies data-only LLVM memory allocation/release through link-time
`--wrap` bindings. Only
read/write data allocation with no near-address hint is supported; executable
memory is rejected. The original native output-buffer subclass is retired.
The three WASI crash hooks are Tower definitions; unrecoverable failure still
terminates the disposable worker. This is a pinned foreign ABI, not portable
C++ struct inference or a new Foundation operation. Revalidate it on SDK/upstream
changes. It is not a general JIT-memory implementation.

## Build integration

The documented native build registers the isolated backend fragment. For a
separate build directory with a validated complete Tower bootstrap:

```sh
cmake -S . -B build/backend-native -G Ninja -DTOWER_NATIVE=ON \
  -DLLVM_DIR="$(llvm-config-19 --cmakedir)" -DCMAKE_BUILD_TYPE=Release \
  -DTOWER_BOOTSTRAP_COMPILER=/absolute/path/to/validated/tower \
  -DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake" \
  -DTOWER_BACKEND_TESTS=ON
cmake --build build/backend-native --target tower tower-backend-tests
build/backend-native/tower-backend-tests
```

Add the same include and bootstrap options to the existing WASI LLVM build.
The `compiler/units/backend_*.tower` roots reuse the authoritative declarations;
CMake selects a short import profile without generating its source-member list.
Native target initialization comes from the installed LLVM configuration lists;
browser modules retain their Wasm-only and Wasm/X86/AArch64 target closures.
The API test implementation and runner are Tower. The browser test build exports
`backend_tests` for invocation through its ordinary Wasm interface.

The checked-in Linux x64 compiler and resources supply the canonical development
bootstrap; no project-owned C/C++ seed remains. See the
[bootstrap distribution](../../docs/bootstrap-distribution.md) for its external
dependency closure and the separate standalone-package requirements. Source
compilation, runtime objects and semantic/layout accessors retain their shared
entity contracts. Linker metadata describes physical files, not a semantic IR.

Backend fixtures include `tests/backend_semantics.tower` and its expected output,
`tests/backend.tower` for direct API/error checks, and the separately compiled
`tests/foreign_fixture.tower`. The foreign C fixture is removed. Its three former
build invocations now mechanically use the Tower compiler; broad scripts and
packaging are otherwise unchanged. Reproducible comparisons, benchmarks and
remaining platform execution limitations are recorded in the project journal.
