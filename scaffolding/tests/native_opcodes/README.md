# Retained LLVM execution

The compiler profile `tower.temporal.opcodes.v1` requests the checked top-level
entry. It works with top-level statements and ordinary stdin. The driver
runs its usual optimization pipeline, inlines remaining direct calls and
emits `tower_native_record_v1(session)`. An optimized scalar site supplies a
native repair function with the same integer widths, arithmetic flags,
comparison predicate or address calculation. A load reads its selected byte
versions through aligned scratch. A store publishes its own version even
when the stored bits equal an earlier value. Branches and platform calls have
explicit control and effect operations.

In the serial recorder, an integer comparison used only by the following
conditional branch can share the branch's visit. The visit tracks both
producers when both operands vary. For a live left operand and a literal
integer or null pointer on the right, the compiled comparison keeps that
literal and the visit tracks just the left producer. A missing producer
alone cannot establish that the right operand is constant. The compiler
tests cover the eligibility rules. The serial preview checks that editing
a tracked operand can change the selected edge and invalidate the preview.

From the repository root, build the documented native compiler and run the
differential checks. Put LLVM 19 tools on PATH. An unpacked SDK can set
`TOWER_LLVM_ROOT` and `TOWER_SYSROOT`.

```sh
bash playground/scripts/build_linux_x64.sh build/opcode-compiler
bash scaffolding/tests/native_opcodes/run.sh build/opcode-compiler/tower build/opcode-check
```

Each fixture produces plain and instrumented LLVM, both guest objects, a
Linux executable and a trace.

The `compiler_join` fixture uses the compiler's enum index as a guest.
Changing one name can add a loop visit and move a store. The check
discards a candidate, repeats an accepted input and undoes edits. It
compares each publication with ordinary output and with the live guest
operations and their producers in an independent recording.

Run a longer series on the same linked fixture with the commands below.
Use the first command after the Linux check. The other two build and
exercise the Wasm version with the WASI SDK set up as described below.

```sh
build/opcode-check/compiler_join extension compiler-sweep
bash scaffolding/tests/native_opcodes/run.sh build/opcode-compiler/tower build/opcode-wasm wasm32-unknown-unknown
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/compiler_join.wasm extension compiler-sweep
```

Each process changes the second name from `loc_1001` through the series
`loc_1000` to `loc_1999`. Timings separate initial recording, repair
including publication, and ordinary execution. A mismatched result or
live history stops the sweep. Refusals and fallbacks fail the run. This
measures a compiler routine with fixed-width names. Whole compiler and
length-changing input tests have separate coverage.

### Compiler splices on the serial LLVM host

For a retained run of the compiler itself, see the
[Linux x64 frontend experiment](retained_frontend.md). It passes source
edits through the shared isolated recorder, including an edit to an
imported function called through an alias. Its optional verifier checks
both an ordinary compiler and a fresh recording. This larger manual
experiment runs separately from the short compiler splices below.

The optional `tower.temporal.isolated.v1` profile runs a self-contained
guest with the interpreter's heap addresses. The serial host owns the
bytes of each allocation during recording and repair. Guest code can
compute with those pointers, including taking their integer values.
They cannot be lent to a native interval. Use `tower.temporal.opcodes.v1`
for a guest that borrows native memory. Neither profile changes the
ordinary object used as the output oracle.

The single-lane isolated profile records the Linux x64 and Tower Wasm32
`clock_gettime(i32, ptr)` import. Each call consumes its selector and
destination and an ordered observation independent of stdin. On success
it produces the status and two signed 64-bit fields in guest memory. On
failure the previous memory producers survive. This boundary covers the
status and timestamp only. It does not expose libc's thread-local errno.

With `tw_native_record_next` and `tw_native_splice`, the platform supplies a
sample for a newly observed ordinal or a changed selector. An unchanged
ordinal and selector keep their accepted sample. To provide explicit clock
inputs, use `tw_native_record_clocks` and `tw_native_splice_clocks` with a
`ClockSource`. The serial host calls the source synchronously in the new
execution order, starting at ordinal zero. The callback fills host storage.
Neither its context nor that storage survives the call. The accepted trace
retains only the observed data. Use this interface even with a zero-length
stdin edit when just the clock changes. Discarding the candidate leaves the
previous observations intact.

The isolated heap fixture reads into an allocation and calls the
compiler's arena allocator on a second one. Each edit checks the
allocation addresses and sizes, the output on both streams and the
repaired history against an independent recording. Shrinking an
allocation preserves its writers. Growing it beyond capacity moves
the bytes. Freeing adjacent blocks allows a larger allocation to reuse
the first address with a new lifetime.

The guest also prints the capacity and its parity. Changing 17 to 255
adds a digit to the first print. The second print reuses its original
bytes at the new offset. The test checks both source spans, occurrence
order and the number of calls to the scalar formatter.

With eight input bytes and capacity 16, editing byte seven dispatches
the read, the full arena copy, the last-byte load and store, and stdout.
The two overlapping moves use only the first seven bytes. Editing byte
one dispatches the read, all three moves and stdout. With capacity 17
the first resize also copies the edited byte. Changing 17 to 18 tests
allocator convergence because both sizes round to the same extent.
The checks follow the source writers of the moves through to stdout,
compare the new history to a fresh recording, and exercise undo and
cancellation. The harness also checks an overlapping transfer wider
than a memory line and insertion and deletion of an allocation in a gap.

The runner also links the same enum guest with the serial host. Other
guests check source NULs, import UTF-8 validation, integer magnitudes,
name equality and a checked conversion that can trap. Each session
starts with one recording. The release runs the timed serial
checks after the parallel build and browser jobs exit so their wall-clock
limits include no competing build jobs. In the timed Wasm checks, Node
compiles the guest up front. This keeps one-time compilation out of
the comparison between each repair and a fresh recording. Both use
the same instance with normal execution tiering. For the release timing
setup, add `--no-wasm-lazy-compilation --no-wasm-async-compilation`
after `node` in the longer sweeps below.

```sh
build/opcode-check/compiler_join.serial compiler-sweep
build/opcode-check/source_scan source-sweep
build/opcode-check/import_scan source-sweep
build/opcode-check/source_scan table-sweep
build/opcode-check/import_scan table-sweep
build/opcode-check/source_scan growth-sweep
build/opcode-check/import_scan growth-sweep
build/opcode-check/literal_scan literal-sweep
build/opcode-check/name_scan name-sweep
build/opcode-check/driver_arguments driver-sweep
build/opcode-check/isolated_heap heap-sweep
build/opcode-check/clock_samples clock-sweep
build/opcode-check/serial_trap trap-sweep
build/opcode-check/callback callback-sweep
build/opcode-check/recursive recursive-sweep
build/opcode-check/recursive_slots slots-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/compiler_join.serial.wasm compiler-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/source_scan.wasm source-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/import_scan.wasm source-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/source_scan.wasm table-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/import_scan.wasm table-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/source_scan.wasm growth-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/import_scan.wasm growth-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/literal_scan.wasm literal-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/name_scan.wasm name-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/driver_arguments.wasm driver-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/isolated_heap.wasm heap-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/clock_samples.wasm clock-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/serial_trap.wasm trap-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/callback.wasm callback-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/recursive.wasm recursive-sweep
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/recursive_slots.wasm slots-sweep
```

The enum sweep changes the length word and name in one splice, using
the accepted field width on each edit. The source sweeps insert binary
and multibyte sequences at every byte boundary, repeat the revision and
delete the inserted bytes. Some candidates are discarded before retry.
The table sweep replaces one of 1,000 bytes with NUL or invalid UTF-8,
repeats the edit and undoes it. The growth sweep starts with one byte,
extends the read to increasing sizes up to 1,024 bytes, repeats each
revision and deletes the extension. Both use the same clean-run checks,
including byte producers and the peak of each broad repair. The release
runs eight table rounds and every growth size in the existing scan jobs.
The literal sweep checks the magnitude accumulated before an invalid
digit or overflow. The name sweep moves the second operand without
dispatching another read of its length or spelling.

The [driver guest](driver_arguments.tower) feeds one argument per line from
a single read into Tower's `driver_parse` and releases its allocations with
`driver_dispose`. The default target is fixed on both hosts. The sweep
changes the output path, target, job count, units and link arguments. It
checks one-byte substitutions (`-lm` to `-lx` and back), an extra byte
after `-lpthread`, errors, cancellation and undo. The output path change
must run eight guest operations and retain the other four writes.

During compiled Temporal lowering, a standard `strcmp` call used only for
equality or inequality with zero becomes a byte loop. The loop reads
both strings through the first difference or terminator. Other users
can observe platform-specific return values and keep the foreign call.
This fixture covers argument parsing. Running the full compiler also
requires modeling external calls such as `LLVMGetDefaultTargetTriple`.

The [clock sweep](serial_clocks.tower) checks a platform sample and a
change of selector, then varies the observations in a two-call guest.
The second call fails, exposing an equal stamp from the first call. Both
loads must change producers and neither print may run. Changing the first
stamp's nanoseconds must then rerun exactly one print. The sweep also
removes and restores calls, cancels proposed revisions and compares with
an ordinary guest and a fresh recording given the same observations.

The [callback sweep](serial_callbacks.tower) changes the selected function
inside a loop. Switching `Laa` to `Raa` leaves stdout equal to `aa`. Both
the store and the returned value must acquire the new producers, and the
old stderr write must disappear. Changing the inactive byte to get `Rba`
dispatches only the input read. The sweep also adds a second call, changes
its target and removes it. This covers indirect calls for which LLVM supplies
a closed list of defined targets in `!callees` metadata.

For a single-lane isolated recording, the compiler also follows callbacks
inside a recorded callee. Without a closed list it tests the actual pointer
against each address-taken internal definition with a matching signature,
calling convention and pointer type. Even the last candidate needs a test.
An unmatched target retains the uninstrumented-call diagnostic. Reaching
it on a valid edit remains an acceptance failure. An ordinary caller keeps
the original function. A callback passed as data uses its literal address
while a call uses the entry site of its recording copy. The
[nested callback test](../backend_recorded_load_tests.tower) checks both
uses, both miss edges and the ordinary caller.

The [recursive guest](recursive.tower) keeps a value live across a
direct call. Its [stack variant](recursive_slots.tower) also passes
the address of a caller local. Both start with empty input. The first
insertion reaches calls absent from the initial recording. Each
invocation needs its own argument producers, return and local bytes.
The checks follow those links, change depth, cancel a preview, trap
inside a child and recover on the next edit. A change to the inactive
byte at depth zero executes only the read. An identical edit executes
zero operations. The isolated serial host derives each constant-sized
local's address and lifetime from the allocation and call occurrences.

Two calls to the same recursive function can visit the same instructions
different numbers of times. In an isolated serial history the call stores
the distance to its own return. A changed branch can match visits before
its recorded join without consuming the caller's later work. A candidate
still has to match the inputs the operation reads. When none qualifies,
the operation runs. The four-byte case in [recursive.tower](recursive.tower)
changes the first call's depth while keeping the second call independent.
It checks that the cost in guest operations stays the same for second
depths of 0, 5 and 12, even when the output moves.

The isolated serial host keeps active guest stack slots in a separate
ordered table. A return retires the callee's slots together. A marked
slot can start or end between two older live slots. The `local_resize`
checks keep 4,096 heap allocations live across those transitions. They
also check collisions with globals and constants, a caller local, a
low-address host root and an equal-valued store with a new producer.

Large isolated recordings with calls or stack slots can grow beyond the
first million contiguous visits in 256-row blocks. Each block stores high
value and producer bits only when needed. The next repair reserves the
contiguous part separately. `local_resize` checks a forward link into the
first block, full-width values, operand identity and the recording limit.

The same guest uses a second recursive function when six bytes arrive.
Five byte arguments rotate across the three inline operand fields.
The seventh argument starts as a literal and becomes a computed value
inside the recursion. The check follows each argument back to its producer,
including forwards between frames. It shortens the input, restores it,
then changes to the first function and traps inside it. The trap must
end the history without retaining edges from the wider call. Run
`recursive-sweep` for the full sequence on either target.

The [trap sweep](serial_traps.tower) starts one session on each side of
the conversion guard. Only accepted revisions change `tw_native_trap`.
It returns a pointer to the module's immutable message and offset for
a terminal literal trap, or null for a normal return. The test checks
the expected error, the earlier stderr byte, the absence of stdout and
the full history against a fresh recording. Ordinary execution would
terminate the harness on those inputs, so its timings cover successful
conversions and short reads only.

The two-byte guest also distinguishes a changed input from a changed
read. Inserting `b` before `aa` must dispatch exactly the same guest work
as replacing the first byte with `b`. Both deliver `ba`. Inserting another
`a` delivers `aa`, so the serial host can publish the new input without
inspecting any visits. The test cancels each preview, accepts the splice,
then checks the input, read count, byte producers, writes and trap against
a fresh recording. Deleting a leading byte brings an unread byte into
view. A short read or EOF makes the next append observable.

The same serial checks link the ordinary bulk parser and parity guests.
Replace, delete and insert a byte at each position, undo each change,
edit past the read, clear stdin, repeat a diagnostic and correct it.
The checks compare each accepted result with a fresh recording, including
the terminal operation and message. Each edit previews the complete
input, discards it, then commits the corresponding byte splice. While
that preview is pending, `tw_native_preview_trap` and
`tw_native_preview_write` expose the candidate diagnostic and ordered
effects for that ticket. The old result stays readable. The test checks
the occurrence, stream, position, source and bytes against the same
fresh recording used to check the splice. Discard and acceptance both
expire the ticket. Release any borrowed preview bytes before either.
After building the two targets above, run the linked guests directly.

```sh
build/opcode-check/bulk_expression.serial bulk_expression.serial
build/opcode-check/parity.serial parity.serial
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/bulk_expression.serial.wasm bulk_expression.serial
node scaffolding/tests/native_opcodes/wasm_host.mjs build/opcode-wasm/parity.serial.wasm parity.serial
```

The older sparse host still refuses an edit that reaches a trap. Its
guard test checks the diagnostic and protects the old output. That
refusal remains an acceptance failure for the sparse host.

The Playground in this tree links the generic v2 host. The serial and
[generic checks](../native_generic/check.tower) share the inputs, exact
splice boundaries and expected diagnostics in [literal_edits.tower](literal_edits.tower).
Run the generic suite on each target with `scaffolding/tests/native_generic/run.sh`.
The `bulk_expression.diagnostics.trace` and `parity.diagnostics.trace`
files cover 79 and 16 publications respectively. Each edit also runs
through the other transport as a discarded preview. Check the previous
revision after undo, including its trap if present. Appending an unread
byte and removing it again must dispatch no guest work.

The [Tower checks](compiler_splices.tower) compare output, occurrence order,
control, producers, a semantic digest and retained bytes at every revision.
The digest identifies private pointers by allocation order and offset.
Observable output must match byte for byte. A separate ordinary guest
and a separate instrumented recording supply the two references.

`ops` counts guest dispatches and `inspected` counts validation work.
`peak_history` is the largest accepted history. For repairs executing at
least 90% of the fresh operations, the test checks time through acceptance
against fresh recording and counts the extra bytes owned by the draft
and its working storage before trimming. This measures buffer capacity,
excluding allocator internals and the test's oracle sessions. Each
violation fails the run. These tests exercise individual compiler routines.
They leave whole-compiler acceptance open.

The serial frame fixture also inserts one record before, within and
after a 96-iteration loop. Two identical XOR operands cancel and let
the following iterations reuse their results. A second input changes
the carried value, so the affected writes must execute. Each undo
removes the inserted iteration. Both directions compare the guest's
stdout and stderr and the live history against fresh execution.

With `TOWER_NATIVE_BUILD` set to the directory containing this compiler
and its two service libraries, the runner saves objects and LLVM files
under `native-opcode-inputs` after a successful run. Each target has
its own lock and archive. The runner checks the archive digest and the
contents of the compiler, its libraries, the configured project, the
installed Tower sources and the repository's `scaffolding` tree before
reuse. Unset `TOWER_NATIVE_BUILD` to compile every fixture again.

Every invocation builds both profiles of `live_heap` and `borrowed_span`,
verifies the retained IR, regenerates the fresh oracle and runtime objects,
links the programs and runs all cases. Traces and test results are never
read from the archive.

The native check itself builds `configured/project.tower`. Its `plain.tower`
and `retained.tower` imports configure the same `guest.tower` dependency with
different `RecordOpcodes` module properties. The entry reads
`TOWER_FIXTURE` and emits both objects, raw LLVM and optimized LLVM. Reversing
the two imports produces the same object bytes. The retained profile is
therefore selected by Tower source while the standalone compiler invocation
below remains useful for inspecting the profile-file ABI.

```sh
build/opcode-compiler/tower scaffolding/tests/whole_program_bulk_expression_fixture.tower \
  --target x86_64-pc-linux-gnu --emit object \
  --execution-profile scaffolding/tests/native_opcodes/execution.profile \
  --optimized-ir build/opcode-check/expression.ll -o build/opcode-check/expression.o
build/opcode-check/bulk_expression parser 41 83 1
```

The two numbers in the check command identify the add and subtract sites in
the frozen instrumented module. Swapping them must fail. Runtime scheduling
uses the shared occurrence history's reverse edges and byte lanes. Each trace
joins a dispatched row to a module site through its `detail` field. Recorder
rows have kind-specific details such as an input offset. Each emitted step's
second argument is its site. Its typed thunk or adjacent original instruction
defines the operation. Surviving checked ranges appear on the step as
`!tower.temporal.source`. LLVM may combine several source expressions into a
single instruction and drop the source range. The parity and formatter
expressions produce one mask in these modules.

The host owns the native session and serializes cold entries into a module
with mutable globals. Keep the module live until every candidate and the
session close. A candidate owns provisional values, dispatch receipts,
write bytes and stream-relative change ranges. Accept verifies the latest
ticket before publication. Close superseded candidates to release their
scratch. The accepted graph retains its rows for the session lifetime.

The optional `native_opcode_serial.tower` entry validates edits serially.
`serial_receipt.tower` links it to the same retained guests
and checks borrowed heap regions, discarded previews, retries, equal-valued
writers and changing input lengths. The runner executes five shared
serial fixtures on Linux and WebAssembly. They include reading earlier
heap bytes through two later writes, rejecting a closed chain and passing
64-bit values through a 32-bit guest. The `local_resize` check also tests
temporary storage against released allocations, adjacent ranges and
live loans. A sixth test, `borrowed_span.tower`,
checks every byte of a released 193-byte loan on both targets. It also
checks growth to 4,097 bytes followed by release, including bytes the
first guest never read. The runner links that same check and guest
against the concurrent interval host on both targets. Its
`interval_receipt.tower` entry also checks historical reads before
applying sparse edits, after masking a change in a later recording,
during a preview and after a failed recording.

The `serial_frames` check compares the accepted trace with an independent
recording of the same input on Linux x64 and WebAssembly. It removes
runs of 96, 256 and 128 frames. Occurrence counts, dependency counts
and output must agree. The repaired history must fit within 9/8 of
the fresh history plus 4 KiB. The comparison counts reserved space,
including unused visits, extended operands and memory dependencies.

The serial host keeps one 32-bit occurrence ID and a 64-bit byte mask
when a line has just one writer. Unset bits denote incoming bytes. A
second writer that leaves any of the old writer's bytes in place needs
the dense table. Replacing the entire written range changes the ID even
when it changes no values. Loads, plan construction and preview edits
all resolve producers from the same representation. The `serial_preview`
test compares every possible nonempty contiguous range with a dense
model, including disjoint stores and promotion.

At publication the serial host can release private page maps. It keeps
the initial bytes of each registered global in registration order and
the load dependencies in the trace. A later edit can expose an initial
byte by retiring a store. Small globals share a temporary writer column
and a byte column. Larger ones populate lines on demand. Native loans,
surviving external heap regions, active preview plans and worker lanes
keep their maps. `serial_preview` overwrites physical storage after
registration and checks both layouts through cancellation and publication.

During single-lane isolated repair, a freed heap address can return to
the allocator. Its next occupant reuses the scratch line for the same
allocation base and line address. The first access resets the bytes,
validity masks and writers for the new lifetime. Earlier load edges
remain in the trace. The `isolated_heap` check reuses one address across
twelve allocations, forces an index resize and keeps a second allocation
live on the same line. Native intervals retain distinct generations.

The same guest has a second session with 16 pairs of live allocations.
Swapping the 16- and 32-byte requests changes all 32 allocations and
their releases. Once they coalesce, both the allocation at the original
address and the next one past the gap must stay reusable. The test
checks the producer of each byte written to stdout and stderr, even
when the previous occupant left the same value. After cancellation,
deletion, reinsertion and undo, each payload edit runs four operations
and leaves the allocator untouched.

The EOF-to-one-byte edit also checks the peak cost of growing site
bindings. When a module fits one block, repair can switch to direct
indexing one growth earlier. Count the old table until all entries
have moved. If the block allocation fails, continue growing the sparse
table. `local_resize` checks the overlap and the surviving producers.

Single-lane repairs can use a 16-byte visit with a full result word,
two 16-bit producer references, a site, a control distance and a forward
gap to the next occurrence at that site. A wide site, producer, select
descriptor or gap moves the links to a full-width row. A large prefix
can start with ordinary rows, and either layout can grow into overflow
blocks. `source_scan` and `import_scan` check promotion across the block
boundary. Their sweeps also compare decoded links with fresh recordings
after insertion, deletion and undo. History accounting includes reserved
capacity in both layouts and the session's global input bytes.

The serial recorder can combine a single-use byte address with its
load or store. A store keeps the value, base and optional index as
separate dependencies. The original address site describes the offset
and the memory operation retains its original site number. The compiler
checks both forms in the entry table, including shared addresses and
atomic or volatile writes that must stay separate. `serial_preview`
changes the byte at a fixed or indexed destination, checks the receiving
load and the published byte, then moves the address with the same value.
A changed address requires ordinary validation. `local_resize` also
rejects a store offset followed by a load.

The serial recorder keeps the byte writers of every load through
acceptance. Standalone compiler comparisons inspect these pairs after
heap projection as well. In a chain, a successful projection releases
the pairs for that interval. Its receipt keeps the dependency count
and reports the smaller allocation. A failed projection preserves the
pairs for retry. Previews use the prepared plan and ordinary validation
resolves each loaded byte again. The `serial_preview` fixture checks
the count against the recorded operands before and after a correction.

The `local_resize` checks exercise how the planner skips decoding an
operation whose inputs cannot change. They follow a read through three
selects with equal values. The read supplies an unused alternative,
then a condition, then a chosen arm. The checks also distinguish a
single unchanged byte writer from a load whose two bytes come from
different sources, in both orders.

On Linux three additional serial checks record native workers.
`worker_parallel` checks independent jobs, `worker_posts` checks two
signal consumptions and `edited_pool` reuses two workers for three pairs
of jobs. Each compares accepted outputs with fresh execution, including
after a discard and retry. Removing the jobs must fail without publishing
an edit. An identical input must dispatch no guest operations.

`bulk_hash` and `bulk_hash_unoptimized` use the same stdin program and
ordinary execution oracle. An empty read takes an early return. When a
later edit first reaches the loop, the unoptimized guest can open stack
lifetimes absent from the cold recording. The check discards and retries
that edit, repeats the transition back to EOF and verifies the indexed
lifetimes and both old and new output coordinates. A repeated input
must leave the execution and output receipts empty.

The suite also exercises select, branch retirement, heap moves and both
output streams. Unsupported instructions and paths still reject the
candidate. Inspect the guest IR and occurrence trace for the particular
target and optimization setting.

## Wasm32 cross-target check

The same checked CLI request can emit a wasm32 object. With LLVM 19, Node
and a WASI SDK libc archive the following command links each instrumented
guest, its ordinary oracle and the Tower session into one executable module.

```sh
WASI_LIBC=/path/to/wasi-sysroot/lib/wasm32-wasip1/libc.a \
  bash scaffolding/tests/native_opcodes/run.sh build/opcode-compiler/tower build/opcode-wasm wasm32-unknown-unknown
```

The Node host supplies argv, clocks and diagnostics. The compiled Wasm code
records and repairs its own occurrences. The production Playground worker
calls `tw_llvm_compile_options` through `llvm-host.mjs` and runs the linked
guest using its ordinary host imports. The retained session and candidate
receipts are exposed through `playground/src/native-opcode-guest.mjs`.

The Linux fixtures `worker_select` and `worker_phi` run a real worker.
The tests place its recorded instructions
inside a coordinator calculation while preserving the order on each
thread. Edits enter and leave that calculation. The checks compare
accepted bytes with fresh execution and verify the order of effects,
including both completion signals.

The Linux cases `worker_result` and `worker_quotient` put the independent
coordinator instructions inside the worker's calculation. They cover
a signed result and Intgine's fixed-point quotient and remainder. Each
case discards a preview, enters the other path, restores and re-enters
it, then edits the coordinator input. Every accepted revision must agree
with fresh execution and preserve effect order.

The runner links each guest with one of two test drivers. Both targets
use `extension_receipt.tower` for extensions and `check.tower` for display
and replay. The latter imports the Linux worker cases from
`worker_receipt.tower`. Keeping those cases out of the extension driver
lets both programs fit the compiler's memory budget. Both use
`edit_checks.tower` for byte and effect comparisons and
`replay_checks.tower` for the site and filter checks.

The Linux case `worker_loop_exit` shortens an alternating sum by one
iteration while the coordinator computes a separate result. It checks
the activity of the original loop test after the edit, undo and repeated
exit, as well as the output bytes and effect order on both lanes.

The Linux case `worker_parallel` runs the same loop on two workers with
different inputs. A third path bypasses the loop. In one schedule the
second worker computes a sum before the first worker's loop and uses it
afterward. In the other it computes the sum between the first worker's
exit test and result. Both schedules compare both outputs and effect
order with fresh execution across discard, retry, undo and further edits.
The Linux case `worker_posts` runs a separate calculation on the
coordinator while two workers post to one signal. It verifies the
original post order, which post each wait consumes, both workers'
outputs and the coordinator result across edits and a rejected trap.

The Linux case `worker_return` inserts a coordinator calculation
between a worker's branch and its result. The worker can return a
constant, take an early return, or finish a calculation shared by
two paths. The test records each of the latter two paths first. It
checks which original result is live, compares the output with fresh
execution after edits in both directions, then verifies that a rejected
edit leaves the previous bytes and revision available for recovery.

The Linux case `worker_nested_return` adds a checked calculation before
the inner return. The worker can return its checked input directly or
jump to a common result. Both forms keep the enclosing test active
when the first scalar consumes the value. The fixture records each
side first and repeats the same discard, undo and recovery checks.

The `literal_exit` fixture searches the same byte array with two
different keys. An edit takes the second search past its previous
match to a missing-value marker. The first search may already have
produced that marker. The test covers both cases, changes the original
match during the longer search, and checks the restored byte against
a fresh execution. It also checks discard and retry on each target.

The `path_length` fixture walks predecessor links and reverses the
result. Changing the start removes one step from a five-link or
seven-link route. Both paths through the last reversal use the same
count. The test checks the active and saved inputs on each edit,
compares bytes against a fresh walk and exercises discard and retry.
Inputs of eight, nine and ten bytes require zero, one and two heap
buffers. For each release the test checks the selected buffer, the
allocation that opened its lifetime, and the matching lifetime end.
One buffer is selected by a conditional and the other by a jump.
