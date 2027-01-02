# Tower IDE ABI, version 3

`scaffolding/host/ide_*.tower` owns the reusable session, query, execution and
artifact services behind ordinary C exports. The current WASI build uses wasm32
integers/pointers. Instantiate with WASI Preview 1 imports and
`env.tw_foreign_call(handle, request)` for foreign execution, then call `_initialize`
exactly once before calling any Tower export. Load `bedrock.tower` through
`tw_set_bedrock`, then `foundation.tower` through `tw_set_bootstrap` before
creating sessions. The provided JavaScript adapter
is `src/tower-host.mjs`, usable from both browser workers and Node tests.

The adapter accepts the preceding `tower_host.call` import as well, so it can
load either generation during deployment. Compiler services remain independent
of this JSON transport. Each host instance owns its IDE state component on the
existing entity registry; session handles own their parse/semantic roots and
interpreter storage. No separate AST, graph registry or semantic IR is created.
Calls into one instance are serialized. Separate worker instances own separate
worlds; shared graph mutation is not claimed thread-safe. Cancellation terminates
the owning worker, and request generations continue to reject stale results.

Syntax inspection, baseline installation and seed formatting use shared Tower
views and diagnostics on every target. `host/syntax_baseline.tower` owns the
legacy entry points' buffers and borrowed module context in a component on their
compiler world. `frontend_world_clear` releases that state after readers and
workers join. The explicit-world session/baseline APIs remain independent of the
IDE transport; no C++ string or vector layouts cross this boundary.

The linker exports only the functions that [exports.txt](exports.txt) names, so that the download has no
code that nobody can reach. A script that calls another one of Tower's `export fn` needs its name there.
`check "wasm/exports that scripts use"` finds a missing name, and one that no script has any more.
Write names as a whole: a name put together from two parts is not found.

Focused fixtures are implemented in `scaffolding/tests/ide.tower`, including
`ide_completion_checks.tower` and the `ide_hover_*_checks.tower` modules. Configure
the WASI build with `-DTOWER_IDE_TESTS=ON`, rebuild, then run `npm run test:ide`
from `playground`, or `node playground/scripts/test-ide.mjs path/to/tower.wasm`.
`npm test` runs these Tower checks before the Node transport tests and fails if
the test export is missing. Reconfigure with `-DTOWER_IDE_TESTS=OFF` before building
release assets. The runner supplies source capabilities through the existing
module and WASI file transports. Tower owns query fixtures, response assertions
and lifetime/execution checks; JavaScript retains editor-offset and async-cache
transport coverage.

| Export | Contract |
| --- | --- |
| `tw_abi_version() -> u32` | Currently `3`; the runtime-loaded bootstrap is required. |
| `tw_alloc(bytes) -> pointer` | Caller-owned input storage; zero indicates failure. |
| `tw_free(pointer)` | Release storage returned by `tw_alloc`. |
| `tw_set_bedrock(pointer, byteLength) -> pointer` | Read bedrock with the immutable native grammar and atomically install its downstream declaration grammar. Same source is idempotent. A changed bedrock requires reloading foundation; existing sessions keep their old modules. Same diagnostic/64 KiB contract as `tw_set_bootstrap`. |
| `tw_bedrock_seed() -> pointer` | Borrowed canonical text produced by the common formatter from the native seed's actual grammar entities. |
| `tw_create_bedrock(pointer, byteLength) -> u32` | Create a module-inspection session pinned to the immutable native reader. Validate the collected downstream grammar at end of input; never replace its own reader while reading. |
| `tw_format(handle) -> pointer` | For a completed, valid source document, return `{source, spans}` using the common formatter on original parse nodes before replacement. Comments and replacement invocations are retained. Reparse with the same baseline must preserve its trees; otherwise return `{error}`. Source maps use `{begin,end,source}` byte offsets. |
| `tw_set_bootstrap(pointer, byteLength) -> pointer` | Parse token/skip/parse declarations over the installed bedrock definitions and atomically install the baseline for new sessions. Identical source is idempotent. Returns a borrowed, NUL-terminated diagnostic: empty means success. Read before another call. Maximum 64 KiB; NUL bytes are rejected. |
| `tw_create_foundation(pointer, byteLength) -> handle` | Inspect foundation using the installed bedrock reader, without importing the previous foundation. Only declarations are allowed. Reset pins this reader and mode. |
| `tw_create(pointer, byteLength) -> handle` | Copies valid UTF-8 source, without NUL bytes, into a new session. Zero indicates failure. No input terminator required. |
| `tw_reset(handle, pointer, byteLength) -> int` | Copies edited source and restarts at revision zero, retaining compiled grammar tables. Returns 1 on success, 0 on error. Invalid input/handle leaves the existing session unchanged. |
| `tw_last_error() -> pointer` | Borrowed, NUL-terminated UTF-8 create/reset diagnostic. Read before another create/reset. |
| `tw_step(handle) -> pointer` | Parse/install exactly one construct and return a JSON snapshot. |
| `tw_inspect(handle) -> pointer` | Return current grammar/highlights without advancing parsing or installing declarations. |
| `tw_complete(source, byteLength, cursor, mode, filePointers, fileLengths, fileCount) -> pointer` | Completion query at a UTF-8 byte boundary. Mode is 0 for ordinary source, 1 for Foundation over Bedrock, 2 for Bedrock over the immutable seed. Other files contribute module declarations, not their locals. Returns borrowed `{from,to,options:[{label,type,detail}]}` or `{error}` JSON until the next completion call. Inputs share an 8 MiB limit; at most 1,024 additional files. |
| `tw_destroy(handle)` | Release a session. An unknown/already destroyed handle is harmless. |
| `tw_self_test() -> int` | Run the Tower node, parser integration and live syntax fixtures. Returns zero on success and traps on an invariant failure. |
| `tw_live_nodes()`, `tw_live_allocations()` | Test counters for Tower-managed allocations (not all libc++ memory). |

Step/inspect results are borrowed UTF-8, NUL-terminated JSON. Copy a result
**before another step/inspect/reset on the same handle**, and before destruction.
Do not free borrowed results. Recreate typed-array views after any WASM call
that might grow memory. A host must pass valid pointer/length pairs; exports
are an application ABI, not a memory-safe boundary inside one WASM instance.

Completion candidates are queried in Tower from shared syntax entities and
semantic built-in definitions. The query owns disposable lists of borrowed node
handles, never a second authoritative symbol graph. Unfinished statement recovery
blanks a source range without shifting existing coordinates and closes at most
255 open braces before using the ordinary parser. Synthetic recovery is query
scratch, not saved source or executable output. Queries visit at most 50,000 nodes
per parsed construct and return at most 128 unique suggestions. Each parser session
is bounded to 1,024 constructs. Comments/strings suppress suggestions using lexical
classification independently of their display style; unstyled skip spans remain
available to tooling but are omitted from presentation snapshots.

The `loadTower(bytes, log, foundationSource, undefined, bedrockSource)` adapter
loads the modules after WASI initialization. Browser workers fetch both `.tower`
files beside the module; Node hosts can read them from `scaffolding`. Omitting
the fifth argument retains the native declaration reader for compatibility with
existing embedding callers; the playground always loads the real bedrock file.
Foundation inherits Bedrock's shared entities, then adds its own definitions.
Whitespace, comments, Identifier and String are shared defaults; Number and the
executable grammar are added by Foundation. Snapshots include inherited definitions,
but source formatting prints only the inspected document, including its statements.
Local overrides replace bindings without mutating imported entities. Existing
sessions pin both modules, including across resets. Invalid installation leaves
the previous baseline intact. The LLVM module also exports both setters, with
`malloc`/`free` for its input buffer; `src/bootstrap.mjs` handles both modules.

At most 32 sessions are open at once. Source is limited to 8 MiB. UTF-8 is
validated at creation, including overlong encodings and surrogates. Grammar
errors return data; they do not throw C++ exceptions. Invalid session step or
inspect calls return `{ "status": "error", "error": "Invalid session handle" }`.

## Responses

Common fields: `status`, `revision`, `offset`, `error`, `errorOffset`, `rules`,
`tokens` and `keywords`. `offset` is the next unread UTF-8 byte offset. `errorOffset`
identifies the offending token or the rejected declaration's beginning, and
is meaningful only with a nonempty `error`. A suggested insertion instead points
at the source gap and includes `errorLength: 0` for a caret rather than a token
underline. Diagnostic text contains no parser state IDs or byte coordinates;
hosts convert the separate UTF-8 offsets to their own line/column presentation.
Grammar context uses rule names and definition file/line/column coordinates.

Step statuses: `declaration`, `statement`, `done`, `error`. `previousRevision`
is the revision used to read the construct. A successful declaration advances
`revision`; its returned grammar snapshot is the newly committed grammar.
A rejected declaration leaves the revision and installed rules unchanged and
stops the session. Repeated steps on that failed session return the error.

Successful constructs include a `nodes` array in preorder. Each node contains:

```json
{
  "id": 123,
  "parent": 0,
  "label": "Variable",
  "role": "Variable",
  "start": 341,
  "end": 345,
  "production": 18
}
```

`parent` indexes this array, or is null for its root. Children appear in source
order. `role` is the named capture, or an empty string. Null `production` means
a token; a number identifies a table-local production. Spans are half-open
UTF-8 byte ranges. Empty productions/capture lists may have zero-length spans.
Labels and roles are copied; snapshots remain usable after the session closes.
Grammar declaration nodes also expose `semantic` (`parse`, `token`, `skip`,
`alternative`, `term` or `template`), describing components on those same nodes.
Canonical grammar serialization uses the default declaration spelling. Source
formatting additionally verifies that the current file's grammar accepts the result
with the same trees; an incompatible edited dialect returns an error. Compiled
parser tables/lexer DFAs are derived caches. Published
module nodes are treated as immutable; edit a new document/version and install
its formatted source rather than mutating a live parser's cached entities.

Inspect uses `snapshot` or `error` status and adds `highlights`:

```json
{ "start": 336, "end": 339, "revision": 5, "kind": "keyword" }
```

Inspect also reports `grammarBuilds` and `grammarCacheHits` since the latest
create/reset, and `cachedGrammars` (at most 64). The cache belongs to the session
and is freed on destroy. It contains successful compiled tables keyed by the
complete structural grammar and ordered token/skip definitions, including
patterns, styles, literals, captures and repetition. A
reset clears definitions, revisions, progress, errors and highlights; cached
future grammars never activate early. Parse trees are rebuilt with current spans.

Built-in display kinds are `keyword`, `rule`, `capture`, `identifier`, `number`,
`string`, `pattern`, `operator`, `comment`, `invalid`. Token declarations may
supply another kind with `as Name`. Ranges are sorted and non-overlapping;
skip rules without a style produce no span. Parsed tokens use the revision under which they
were actually read. The unread suffix is a **lexical preview** under the last
committed revision; no declarations in that suffix are evaluated by inspect.

`rules` is an array of `{ name, definition }` with normalized readable rule
bodies. `keywords` contains all currently reserved word literals, including
the declaration keywords supplied by bedrock (normally `parse`, `token`, `skip`,
`as`, and `replace`). No application keyword
vocabulary is duplicated in JavaScript. `tokens` is an ordered array of
`{ name, pattern, kind, skip }` describing the active lexical rules. Token
declarations return the same `declaration` step status as parse declarations.

## Worker protocol

`src/worker.mjs` receives `{ id, source }` and analyzes the whole document. It returns `{ id, result: { events, end, snapshot, ms } }`
or `{ id, error }`. The worker owns one native session and resets it in place.
`events` contains successful top-level trees; `end` reports done/error. The UI
presents them as ordered children of one Document root; native stepping is an
internal parsing API, not a separate construct-history interface.

The UI schedules edits on the next animation frame, keeping one request in
flight and coalescing pending edits to the latest source. It rejects stale
replies and keeps the worker warm. A timeout or runtime failure terminates the
worker; the next reset/analyze can instantiate a fresh module. Active IME
composition postpones automatic analysis. Old decorations map through edits
until the new highlights arrive; old tree spans cannot be selected while stale.
`src/offsets.mjs` maps UTF-8 bytes to CodeMirror's UTF-16 positions, preserving
non-ASCII strings and comments. This adapter is a candidate for replacement
when Tower owns editing and rendering.

For example, another static page alongside these assets can query Tower directly:

```js
const worker = new Worker('./worker.js', { type: 'module' });
worker.onmessage = ({ data }) => {
  if (data.error) console.error(data.error);
  else {
    console.log(data.result.events);              // declarations and parse trees
    console.log(data.result.snapshot.highlights); // revision-aware source ranges
  }
};
worker.postMessage({
  id: 1,
  source: "parse Statement = Number ';'; 42;",
});
// Later: worker.terminate() releases the worker and its WASM instance.
```

Wait for each reply before sending the next request on one worker.

## Foundation execution (ABI version 3)

`tw_exec_create(source, bytes)` parses, expands and type-checks the entire source,
returning an execution handle. Source inherits the installed Foundation grammar
and may extend it with local declarations.
Source validation/resource failure returns zero and sets `tw_last_error`;
ordinary compilation errors remain on the machine and are returned by step.
There are at most eight machines per instance, independently of parser sessions.

`tw_exec_step(handle, budget)` runs at most `min(budget, 100000)` reference
interpreter tasks (statement/scope work and resumable expression evaluation,
not a stable instruction encoding). Nested calls obey the same budget.
Zero inspects without running. It returns JSON with `status` (`executing`, `done`
or `error`), `error`, UTF-8 `errorOffset`, `output` (only new text), `steps`
and `outputTruncated`. Output is drained on each call and capped at 65,536 bytes
over the entire run. No execution occurs after a compile error. Runtime errors
stop the machine and preserve output already produced. Step counters are JSON
numbers; exact display of counts beyond JavaScript's safe-integer range is not
promised.

`tw_exec_fast(handle)` before the first step makes the program run as bytecode. Steps
are then roughly instructions, and a slice can end a little late.
`tw_exec_fast_stats(handle)` returns JSON with the number of `instructions`, their
`codeBytes` with all constants, and `registerCapacityBytes`, the room for registers.

Synchronous interpreter imports borrow the main stack and heap through
`tw_exec_memory(handle)` and `tw_exec_memory_size(handle)`. Worker stacks
occupy separate guest ranges. For platform I/O outside the main buffer,
`tw_exec_worker_memory(handle, address, length)` returns a pointer to a
single live worker span or zero on failure. Bounded string scans can
limit the borrow to `tw_exec_worker_remaining(handle, address)` bytes.
Validate the full range
before passing 32-bit arguments. Create the view after the call, which
can grow Wasm memory. Finish using it before another mapping or guest
step. Temporal I/O accesses the recorded bytes directly.

### Graph source trace

Call `enableSourceTrace(handle, revision, limit)` on the Tower host before the
first nonzero step. The revision is a caller-supplied uint32 execution ticket.
The optional Wasm export `tw_exec_trace_enable` returns false for invalid
handles, Fast sessions, previous admission, insufficient storage, and limits
outside 1 through 8192. Each session owns its collector. A zero-step inspection
leaves both tables empty. Call `sourceTrace(handle)` between steps or after
completion to copy a cumulative snapshot. Reading or changing the step size
does not consume events. Destroying the handle releases its buffers.

Version 1 provides `revision`, `limit`, `storageBytes` (allocated capacities of the row, call and
lookup tables), `omitted`, `calls` and `rows`. The limit applies
to each of the row and call tables. Known rows can still accumulate at the
limit. Omitted counts include unrecorded invocation and event observations.
Calls have one-based IDs, parent ID (zero at entry), call-site occurrence within
the parent, callee name, source site, mode, owner-supplied history region and
captured-output byte range. An open or failed call has a null output end.
A call that fills a caller buffer can have an empty output range. The call that
writes that buffer records the bytes actually appended to the output stream.

Rows identify a checked entity within its live program world, dynamic invocation,
event and count. Value, address, statement and call observations count distinct
semantic operations. True and false observations refer to the condition and
the selected body. A missing else has no body range. Different lowered nodes
can share one interval. The raw `tw_exec_trace` response borrows JSON storage
until the next response. Its half-open offsets use the compiler module map.
The host returns file-local UTF-8 byte ranges or null, and the editor maps those
bytes to UTF-16. Generated grammar syntax retains its invocation range, captured
syntax retains its source range, and selected lowered predicates and arms can
carry a copied interval. Internal operations with only a byte anchor have no
source interval. A reparsed Foundation program can identify its own text.

Tower clients can open an `IMTrace` with `im_trace_open`, attach it to an
initialized Graph machine before stepping, then detach it and dispose it while
the source world and budget are live. One collector serves one machine at a
time. For checked Graph histories, call `execution_history_trace` before the
first recording, then again before each edit to reset the revision. Keep that
owner at a stable address through history close. The historical callback uses
the scheduler's actual replay flag and region. Skipped callbacks add no rows.
Ordinary playground program executions report full entries for every stdin
edit. A consumer joining retained groups must use the engine's stable region
and revision. Occurrence numbers alone identify calls only within one traversal.

For a retained Graph caller, `ide_source_trace_json` serializes the owner's
`IMTrace` into a caller-owned response buffer. The browser transport's
`locateSourceTrace(trace, map)` resolves that decoded response using the
checked program's module receipt.

`tw_exec_create_foundation(source, bytes)` accepts bare foundation source using
the installed module and reports offsets relative to that text. Both compile
entry points share that baseline; no generated grammar prefix is required.
`tw_exec_foundation(handle)` returns borrowed JSON `{ source, spans, types }`:
canonical foundation text plus UTF-8 `{ begin, end, source }` statement mappings
from canonical ranges to original locations. Failed programs return empty source.
Nested ranges use the most specific containing span for diagnostics. Copy this
result before another execution call. `tw_exec_destroy(handle)` releases the
machine and its owned tree; unknown handles are harmless to destroy.

`tw_exec_prepare_package(handle, profile)` is an optional ABI 3 extension. It
formats the input program as canonical Foundation, reconstructs and checks that
program, prepares it to run, and packs the text as `.towerbc`. Success returns a new, independently
owned execution handle, ready to run from the beginning; it does not consume or
advance the input handle. The caller destroys both handles when finished. Failure
returns zero and sets `tw_last_error`, including when no machine slot is available.
`tw_exec_bytecode_size()` and `tw_exec_bytecode_data()` expose the prepared bytes;
copy them before the next packaging call replaces that borrowed buffer.
The existing `tw_exec_bytecode_options(handle, profile)` returns only the byte
count and discards the reconstructed session. `tw_exec_load_bytecode(data, size)`
checks the header and the program of a package, whoever made it. Hosts supporting older compiler generations
can fall back to those two calls when the new export is absent.

`types` reads the same program-owned type entities used for semantic checking.
Entries contain `{ name, kind, size, alignment, fields }`, with kind `scalar`,
`void` or `struct`. Fields contain `{ name, type, offset, size, alignment }`.
The table includes built-ins and user structs; rejected programs return an empty
table. Offsets describe the [portable value layout](../docs/foundation.md#struct-milestone),
not the interpreter's auxiliary checked-cell storage or a host/native ABI.
This is inspection metadata, not a second program interchange representation or
Tower-language reflection API.

`src/execution-worker.mjs` serializes `{ id, source, foundation, backend }` requests
and retains only the latest pending source revision. Backend is `interpreter`,
`fast` or `llvm`; the UI starts selected backends concurrently. Messages
include `backend` and return `{ id, foundation }`, then `{ id, result }` updates (same step fields), or
`{ id, error }` for host failures. Output updates are batched at approximately
50 ms, with a final update immediately on completion/error. Before running a
compiled program, the worker sends `{ id, ready: true }` and waits for
`{ command: 'execute', id }`. The UI grants this only to the current revision.
`{ command: 'cancel', id }` rejects a pending permission and drops that queued
revision; a newer request also invalidates the old permission. Reactor calls and
source-capability changes remain serialized. The UI rejects obsolete results,
preserves workers still compiling on automatic edits, and owns worker termination
for running programs and explicit cancellation. This
worker is distinct from `src/worker.mjs`; running code cannot stall live parsing.

LLVM work reports `{ id, phase }` and `{ id, llvm: { before, after, wasm } }` before
execution result updates. LLVM results omit interpreter step counts. The UI compares
the two terminal results: captured output, status, trap message/location and truncation.
It reports mismatches or unavailable backends explicitly. LLVM compilation, linking,
module instantiation and execution all stay in this worker. Cancellation is
worker termination rather than a cooperative interrupt or language exception.
Each message may carry `timings`: `load`, `tower`, `instructions`, `llvmLoad`,
`llvm`, `parse`, `before`, `after`, `emit`, `execute`, in milliseconds. Fast execution
also reports `optimize`, `reconstruct` and `package`; package timing includes
canonical reconstruction, preparing the run and packing the text. LLVM's native
clock measures source checking, lowering/unoptimized IR, optimization/optimized IR,
and emission/linking separately. Host timing includes calls and result copying.
Instruction timing is shared-node formatting, not a compact bytecode compilation.
Execution timing includes guest module initialization (LLVM) or cooperative yields
(interpreter); it is elapsed time to finish, not an isolated benchmark.

The interpreter and LLVM consume semantic components attached to retained
TowerNode parse entities. Canonical foundation text is the only Tower program
transport. The old binary graph and debug-instruction exports are removed.
See [foundation direction](../docs/foundation.md).

The separate LLVM reactor exports `tw_llvm_compile(pointer, length)` for UTF-8 foundation source
(maximum 8 MiB, no NUL). Configure its foundation module
first. It parses and checks source using the shared frontend before lowering,
returning
JSON with compilation status/error, source offset, name/error tables and byte
count. On success, `tw_llvm_before()` / `tw_llvm_after()` return LLVM IR strings;
`tw_llvm_bytes()` / `tw_llvm_size()` expose the linked module. Copy borrowed
results before another compilation. `src/llvm-host.mjs` handles allocations and
copies, and hosts the resulting module's `tower.print` / `tower.trap` imports.
Calling exported `tower_main` runs the compiled program. The WASM executable
does not contain the interpreter.

The UI defaults to auto execution after successful full parses containing Core*
statement trees. A single 200 ms quiet period, reset by each edit, precedes analysis
and auto execution; composition defers automatic work. Opening a document or
explicitly executing bypasses the delay. Diagnostics and output remain visible
until replacement results arrive. Parse errors clear with successful analysis;
semantic/runtime errors clear with successful compilation, without waiting for
execution to end. Reused runtime load timings describe the current
request and carry a separate cached flag, not a saved cold-load duration.
Syntax-only documents keep parsing without execution errors. Cancellation marks
the current document revision as handled, so a late parse/re-inspection cannot
restart it; another edit or explicit Execute can. The Auto execute toggle is
persisted independently of source text and can restore manual operation.


## Project compilation

`tw_exec_create_files(sources, lengths, count, pointer_bytes) -> handle` accepts
wasm32 arrays of source pointers and UTF-8 byte lengths (1-1,024 files, 8 MiB
combined). It copies ordinary Tower source, independently parses each file from
the installed Foundation, and checks the resulting shared nodes as one ordered
program. It returns the same execution handle used by the existing step,
foundation-format and destruction functions. No extra IR or storage encoding is
introduced. The JS adapter exposes `compileFiles([{path, text}, ...], options)`.
Paths belong to the host's project manifest. Diagnostic and formatter provenance
indices count file UTF-8 lengths plus one separator byte between files; hosts map
them back to the original path/byte position. Grammar changes remain file-local;
module declarations bind across the ordered compilation unit and effects retain
source order. This additive ABI entry point requires a rebuilt frontend reactor;
ABI version 3's existing exports retain their contracts except the raised limit.

### Dynamic import paths in the editor

After a successful entry parse the analysis worker reads the direct roots with
`frontend_modules_script_count/name`. When there are roots, it calls
`frontend_module_finish` once while the entry graph is live. Tower validates
the graph and retains the union of the sources reachable from its dynamic edges.
`frontend_modules_script_file_count/file` exposes those immutable snapshots
until the environment starts its next graph. The wasm32 transport reads the
published `SyntaxSource` prefix (one reference-count word followed by the name
vector's data pointer and UTF-8 byte length). It copies the names before
another parse or document inspection can replace the receipt.

The file tree marks the intersection with the project's files.

### Whole-program temporal stdin

A worker request with `wholeProgramTemporal: true` uses the ordinary checked
Graph program and a temporal file for stream 0. Send a stable `streamKey` for
the project, source revision and target, a monotonically increasing request
`id`, and the `displayedStreamId` of the last completed receipt shown by this
worker. The persisted project setting is `temporalInput`. Fast retains its own
packed execution and output receipt. Wasm executes the ordinary compiled program.

The host requests Graph opcodes on the checked entry of a fresh execution handle,
begins each input image, and attaches the source collector through
`tw_exec_graph_temporal_trace`. Sliced steps repair the consumers of changed stdin observations. The collector
records the dispatched guest occurrences. Equal inputs produce an empty trace.
`tw_exec_graph_temporal_preview` prepares the write changes and returns the
candidate receipt. `tw_exec_graph_temporal_preview_output` borrows the
candidate's combined output bytes. Copy both before acknowledging the next
displayed result. Accept the displayed candidate, or cancel it to keep the
previously acknowledged history. Source changes require a fresh handle.

The worker sends `stream.mode = "wholeProgramTemporal"`, `newSteps`,
`reusedSteps`, `reusedReads`, the final stdin cursor, and separate counts for
recorder dispatches, rows checked and consumer edges checked. `effects` preserves write order,
stream, display byte offset, length and source span. `effectChanges`
compares writes by ordinal. `outputChanges` reports half-open ranges of
changed stdout bytes in the current display. `outputCalls` lists the
`platform_write` calls to stdout captured by this revision's trace. The trace and ordered
effects also include stderr. Each entry in `stdoutRemovals` gives a half-open
byte range in the previous display. `stdoutRemoval` is the first such entry.
The pane shows each range beside the current output. A removal carries up
to 32 preview bytes. `preview` contains complete UTF-8 characters. If the
range starts or ends within a character or contains invalid UTF-8, the worker
can supply the sampled bytes as space-separated hex in `previewHex`. A
`clipped` preview ends with an ellipsis in the pane.

The original `tw_exec_graph_temporal_enable(handle, revision)` entry now
binds the same checked opcode history as `tw_exec_graph_opcode_enable`.
Both emit version 2. The receipt retains `rewindInputOffset` and
`rewindSource` as null. `tw_exec_graph_temporal_locations(handle, first, count)`
returns up to 4,096 source spans or null entries in accepted execution
order, starting at zero-based guest operation `first`. Dormant and
recorder-only rows are skipped. A trap ends the list. Use dispatch
pages to identify which operations ran again.

### Fast opcode inspection

`tw_exec_fast_opcode_enable(handle, revision)` requests packed Fast
instructions for the checked top-level entry. Call it before the first guest
step. It accepts a source handle or an unstarted, verified Foundation package.
Nobody can record bytecode, so this starts an older interpreter in its place.
The native session entry is `execution_session_fast_opcode_enable`.
Use the same begin, step, preview, accept, cancel and inspection exports as the
Graph opcode request below. The version-2 receipt identifies its `backend`.
A Fast guest row also has a zero-based `pc` in its retained packed-word stream.
Its occurrence ID identifies a particular execution of that PC. Operand and
call IDs belong to that retained history.

At a changed statement guard Fast selects its packed successor and rejoins at
the immediate postdominator in the same invocation. The recorder can retire
and activate straight-line scalar computations, loads, stores, prints and
platform writes. On a first visit it builds their operand edges from packed
instructions. The recorder tracks incoming register definitions by invocation
and execution order when growing a loop. Unsupported control paths return a
diagnostic and preserve the displayed revision. A package's checked source
spans refer to the reconstructed Foundation. Mapping an optimized, inlined
instruction back to the original Tower expression requires provenance from the
optimizer. In whole-program mode the Playground opens the prepared Fast package
with `openGraphInput(handle, revision, {fast:true})`. Its pane uses the write
occurrences and stream byte ranges from that execution. Graph retains a
separate history for the same input. The LLVM/Wasm pane reports a full run.

### Graph opcode inspection

A portable reactor exporting `tw_exec_graph_opcode_enable(handle, revision)`
can bind the checked top-level entry before its first step. The native
equivalent is `temporal_opcode_request` followed by
`execution_session_opcode_enable`. Use the existing Graph input begin, step,
preview, accept and cancel operations. The opcode request emits version 2.
`host.openGraphInput(handle, sourceRevision)` selects this
request and supplies the corresponding trace through the usual host API.
Loads can select a different address. Each selected byte reads the last
version written before that load, including bytes from interned string
literals. Acceptance updates the producer even when the new byte is equal.
A `copy` with a fixed destination and byte count can select a different
source. Every transfer lane reads the byte version preceding the entire
move, including when the ranges overlap. For memory copies, `address` on
a transfer row is the source byte address and `detail` is the destination.
The explicit copy's `operation` is its guest occurrence ID. An internal
reallocation transfer has no guest operation ID in this field. On the
guest `copy` or `fill` operation itself, `detail` is the public ID of the
first active transfer byte, or zero if no bytes were applied. On a
`fill` operation, `address` identifies the producer of the fill byte.
On a Fast register join it identifies the decision. These IDs use the
same wide encoding as row IDs.
Short reads and EOF can change the count and the destination byte versions.
A write can change its buffer address, byte count, and stream between stdout
and stderr. A scalar store can move its byte lanes to another guest address.
Its occurrence ID stays stable and its `detail` gives the selected address.
Later reads can subscribe to different producers even when the byte value is
equal. The candidate owns the changed version links until acknowledgment.
Moving a store across an allocation birth that needs an additional byte
import currently fails the candidate. Changed control paths, copy destinations
or lengths, and changed buffer arguments to a read also retain the last
accepted history and return a diagnostic.
The production execution worker selects this request when an ordinary
`backend: "interpreter"` message supplies `wholeProgramTemporal: true` and
`graphTemporalVersion: 2`. Use the same `streamKey`, increasing `id` and
`displayedStreamId` protocol described above. Answer `ready` with
`{command:"execute",id}`. The completed reply includes `opcodeReceipt`,
`result`, `trace` and `stream`. The worker reply identifies its backend as
`"interpreter"`. Its `opcodeReceipt` carries `backend: "graph"`, `version: 2`, the
initial request ID in `revision`, the candidate ID in `input`, guest
dispatch and reuse counts, and separate recorder counters. For Graph and
Fast, `wholeRecordings` counts root recordings started in this session,
including an initial attempt cancelled before publication. After the first
acknowledgment, edits and cancellations must leave this count unchanged.
The receipt no longer includes the retired `checkpoints` field. The worker uses
the effective version in its retained session key. Omitting `graphTemporalVersion`
selects version 2. On the same worker, a subsequent explicit v2 request with
the same program, target and stream key reuses that history when its
`displayedStreamId` matches. A missing opcode export or an unsupported version
returns an error. The editor sends version 2 explicitly.

A worker client can inspect a prepared or acknowledged result without changing
its acknowledgment state. Request one page with `{command:"inspectGraphOpcodes",id,sourceRevision,displayedStreamId,
table,first,count}`. Here `id` correlates the reply, `sourceRevision` is
`opcodeReceipt.revision`, and `displayedStreamId` identifies the prepared or acknowledged input being inspected.
Use `"rows"`, `"edges"` or `"dispatches"` for `table`. The page limits
below apply. The reply is `{id,opcodePage:{version,sourceRevision,
displayedStreamId,table,first,items}}`. Row source ranges are relative to
their named module. Reading the prior accepted revision leaves any newer
undisplayed candidate pending. A busy worker, stale revision or invalid
range returns an error. Inspecting history is optional.

When the opcode service rejects a candidate after an earlier revision was
acknowledged, the worker sends `error` and
`graphInputRejected:{version:2,sourceRevision,acceptedRevision}`. Keep
that displayed result and its worker. Its dispatch page and the occurrence
rows identified by its receipt's `writes` remain available. A completed
reply for a different input can be inspected without acknowledging it.
Retry the displayed input with its `displayedStreamId` and a new request ID
to receive the same output and writes in a v2 `noop` receipt with zero guest
dispatches. A rejected candidate has no output
or source marks. A first-run failure has no accepted-revision receipt.

Version 2 exposes accepted `occurrences` and `operandEdges`. Page
`tw_exec_graph_opcode_rows(handle, first, count)` (up to 128) and
`tw_exec_graph_opcode_edges(handle, first, count)` (up to 512).
Page offsets start at zero. Occurrence IDs start at one. For a stream
whose issued IDs outgrow a 32-bit row offset, use
`tw_exec_graph_opcode_rows_wide(handle, first, count)`. Only `first`
widens to `u64`. The original row export still accepts a `u32` offset.
Public occurrence IDs and `idRange` use JSON numbers through
`9007199254740991` and decimal strings above it. This includes IDs in
receipts, row references, operand edges and dispatch lists. Guest addresses,
operand tags, edge offsets and instruction positions keep their representation.

Each row includes
its checked span, kind, invocation, control producer, allocation birth,
previous ordered effect, value bits as decimal text and its operand slice.
Kinds follow `TemporalOpcode` in the matching compiler source.
An input lane's `detail` is its stdin offset, `address` the numeric guest
destination, and `operation` the read that supplied it. A delivered
`InputByte` consumes its `StdinObservation`. A `RetainedByte` beyond a
short read consumes the preceding memory producer at that guest address.
The read count identifies which observations are active. An edge's lane
selects a little-endian byte or the whole word (`TemporalWholeWord`).
A row marked `recorder` accounts for validation or internal byte movement.

Graph row pages include `active`. A false value identifies a retained
instruction slot from a retired branch arm. Its operands and value describe
its last activation. Exclude those slots from current-path counts. The
receipt's `created` and `retired` count guest occurrences that entered or
left the path on this edit. Reactivation dispatches the affected arm using
current inputs. The removal includes its old write identity, stream, span,
offset and length. A surviving write can change ordinal while keeping its
identity. Graph can enter a previously unvisited checked conditional arm,
including nested conditionals, scalar addressing, loads, stores, arithmetic,
prints and ordinary direct `platform_write` calls. The guard selects the
arm at dispatch. A nested arm is first lowered when its own guard selects
it. On undo the same slots can become active again. A switch between two
writes of identical bytes reports both the removed and the added effect.
For a call anchor, `detail` is its one-based ordinal at the checked call
site within its parent invocation. Adding an earlier call can change a
later call's ordinal while preserving its stable occurrence ID and reusing
all its guest work. Candidate row pages and the source trace report the
ordinal in the candidate's execution order.

On repair, `newGuestSlots` counts newly allocated guest instruction slots,
`newMemorySlots` counts newly allocated copy byte slots, and
`checkedArmTasks` counts visits to the selected checked code during
lowering. Activation of a previously visited arm adds to `created` while
all three allocation and lowering counters can stay zero. A changed loop
exit, early return, first-time read, unsupported foreign effect or memory
lifetime change in a new arm can reject the candidate. Inspection and
cancellation preserve the displayed revision. Fast retains its independent
changed-control boundary.

For a Graph `copy`, `createdMemoryLanes` and `retiredMemoryLanes` count
byte-version transitions separately from guest dispatches. Each active
`TransferByte` names its copy in `operation`, its source in `address`
and its destination in `detail`. All source versions precede that copy,
including for overlapping buffers. Growth beyond the original range
allocates new stable IDs and inserts their versions into execution order.
Use each row's one-based `order` to compare a producer with its consumer.
The row's ID and page offset survive insertion. An expanded candidate
reports `stagedIndexBytes` for its private dependency index. Cancellation,
an invalid range or an exhausted history budget preserves the displayed
index. New slots remain available for later shrink and regrowth.

#### Graph occurrence identity and execution order

The verified producer for this contract is
`330f803728b8618947695ae57be57fc54f5ab264`. Its serial WASI Graph
reactor has SHA-256
`5f7ffd49cfd22e60396b09c9aa913291921416815118b32213e65d213eeecb25`.
It uses the version-2 row, edge and dispatch pages at both guest pointer widths.

* Join by `id`. In a complete row table, `rows[id-1]` is the occurrence.
  In a page beginning at `first`, its index is `id-1-first`. Resolve each
  producer, invocation, control and previous effect in the **same revision**.
  Slots appended by an undisplayed candidate are private to that ticket
  until acceptance. Discard cached candidate pages when its ticket is cancelled.
* Compare `order` to determine execution position. Earlier instructions
  inserted during repair can have larger IDs. Adding a slot can shift
  existing positions. A retired instruction or copy lane keeps its ID
  and still has an `order` in that revision. Filter on `active` to
  enumerate the selected path. Only active consumers' edges describe
  live dependencies.
* Read `dispatches` to see which guests ran during repair. Reused active
  rows, retiring a write, and a surviving call's change of ordinal do
  not by themselves produce dispatches. A no-op has an empty dispatch
  page, no source marks and no write changes. The recorder can still
  inspect inputs. On cold recording the dispatch page is also empty.
  Use the receipt's `mode` and cold non-recorder rows to distinguish it.
* Before display acknowledgment, pass `sourceRevision`, `inputId`,
  `table`, `first` and `count` to `inspectCandidate` for the prepared
  ticket. Use `inspect` with the acknowledged `displayedStreamId` for
  the prior history.
  Each view supplies its own row positions, operand slices and dispatch
  IDs. Neither read acknowledges a candidate. Starting a new input
  with the displayed candidate's ticket acknowledges it. Cancelling a
  prepared ticket invalidates its preview pages.

The [overlapping-copy fixture](../scaffolding/tests/whole_program_copy_write_order_fixture.tower)
starts at `0abcdefgh` and changes to `5abcdefgh`. In the candidate,
new byte producers 175 and 176 at positions 97 and 98 feed the existing
unaligned load 114 at position 119. Its displayed operands still name
28 and 30. New stderr write 195 precedes surviving stdout write 152
and stderr write 170 in the candidate. Shrinking to zero retires the
five copy lanes and write 195. Cancelling that shrink leaves the
acknowledged expanded output and all three writes inspectable.
The [host ABI regression](tests/graph-input-host.test.mjs) exercises
the same consumer joins at 4- and 8-byte guest widths.

#### Reading a prepared Graph candidate

The verified Graph paging producer is main revision
`dc3fcdc349c4b514bc3a15633a12c9900c9cfc86`. Its production
`tower.wasm` has SHA-256
`b7f1babc6faaf4d39cfdc1b426655d877d14accc74cb8e5ecad337c94d370010`.
This wasm32 reactor supports both 32- and 64-bit guest pointers.

After step returns 2, call `tw_exec_graph_temporal_preview(handle)`. Copy
the version-2 receipt and output. These three read-only exports take the
receipt's `revision` and `input` and a zero-based page offset. All five
arguments are `u32`. The result is a borrowed pointer to NUL-terminated
UTF-8 JSON.

```
tw_exec_graph_opcode_preview_rows(handle, sourceRevision, inputId, first, count) -> u8*
tw_exec_graph_opcode_preview_edges(handle, sourceRevision, inputId, first, count) -> u8*
tw_exec_graph_opcode_preview_dispatches(handle, sourceRevision, inputId, first, count) -> u8*
```

The preview also accepts `tw_exec_graph_opcode_preview_rows_wide(handle,
sourceRevision, inputId, first, count)` with a `u64` first offset. Both
wide exports take an unsigned offset as a JavaScript `BigInt` through the
Wasm binding. The host's `inspect` and `inspectCandidate` accept a
nonnegative safe integer, a `bigint` or a canonical unsigned decimal
string for a row offset through `18446744073709551615`. They reject
rounded numbers. Edge and dispatch page offsets remain 32-bit numbers.

In the optional host transport, after `session.step(inputId,budget)` returns a
result, call `session.inspectCandidate({sourceRevision,inputId,table,first,count})`.
It returns `{version:2,sourceRevision,inputId,table,first,items}`. Its row spans
use the compiled source map. Inspection leaves the displayed ticket live.
The result's `trace` was copied from `tw_exec_trace(handle)` while the same
candidate was prepared. Its repaired source rows come from the candidate's
actual guest dispatch list. A mismatched step ticket fails before dispatch.

Use the pending input ticket. A stale ticket, unprepared candidate,
version-1 handle, zero count or count above the page limit returns a null
pointer. A valid page beyond the table returns the JSON string `[]`.
Rows allow 128 items per page, edges and dispatches allow 512. These
tables describe the values, producers, and operand slices that accepting
this candidate would publish. The accepted-page exports and accepted
output continue to describe the displayed input throughout inspection.
With tracing enabled, `tw_exec_trace(handle)` reads the prepared
candidate's actual source dispatches before acknowledgment. Copy each
JSON string before requesting another. Cancel discards the ticket.
Only the display acknowledgment should trigger acceptance.

In the pinned parser fixture, displayed ticket 5 produced `25\n`. While
ticket 6 was held for display, its preview returned `50\n` and its own
dispatch IDs. The accepted readers still returned ticket 5's receipt,
output and tables. Cancelling ticket 6 made all three preview readers
return null for that ticket. After a refused edit, retrying the displayed
input under ticket 8 returned an empty dispatch page and executed zero
guest opcodes.

On an edit, `tw_exec_graph_opcode_dispatches(handle, first, count)` returns
up to 512 actual guest occurrence IDs per page. On initial recording, the
guest occurrences are the non-recorder rows. On an identical edit the
dispatch list is empty. Each returned JSON string borrows the IDE text
buffer until the next serialization. Copy the receipt and output bytes
before accepting another display revision or destroying its handle.
The version-2 source trace aggregates actual guest dispatches by checked
node, invocation and event. During repair the call table includes ancestors
of dispatched operations. Each call's ordinal reflects the selected
revision's execution order at its call site within its parent invocation.
An ancestor's presence in that table does not produce a source mark.
Each output write includes its occurrence. Changes include the previous
occurrence, source span, stream, length and offset when a previous write
exists. The host groups adjacent stdout removals for display and retains
the constituent effects and their original byte coordinates. `indexBytes`
in an accepted receipt measures the allocated capacity of the opcode index
vectors. This includes both maps kept after compaction to translate
between the preceding and current row positions. A preview reports
the allocations of the run that owns its rows. If a no-op borrows
the accepted rows, cancelling it preserves those maps. Publishing it
releases the maps once the preceding run closes.
A preview that stages a relocated store also reports `stagedVersionBytes`
for the candidate's byte index and version links. The accepted edit reports
`memoryBytesChanged` for guest bytes actually changed during publication.
