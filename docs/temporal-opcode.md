# Temporal-Opcode Concept

## Direction: general re-execution

Accept every edit, including insertions, deletions and length changes. Apply
the same rule to the compiler and to ordinary programs. Repair starts at
the changed observations and works forward in dynamic occurrence order.
A history can keep pieces of code in place of single operations. Then the
repair restarts at the start of the piece that holds the changed operation,
never earlier. Such a piece has no call, no loop and no effect outside, and
depends on its recorded inputs alone. The inspector may run it again to show
a value inside of it. The owner decided both on 1 January 2027.
Never move backward, restore a checkpoint or snapshot, replay a chronological
suffix, or record the whole program again as a fallback.

1. **Values.** Re-evaluate an operation when its inputs change. Stop value
   propagation when the result is bit-identical. Signed zeros, NaN payloads
   and padding bytes count. Even when the bits match, reconnect readers to
   the current producer so a later edit reaches the right consumers.
2. **Decisions.** When a comparison, branch, loop exit, call target or
   thread operation changes, execute the newly selected region from the
   decision to its immediate post-dominator. Read prior state from the
   recorded producers. Create newly reached occurrences and retire displaced
   ones. Derive schedule state from thread operations and rejoin at the first
   equal state, without saving thread or fiber images.
3. **Joins.** At the first point both paths must reach, compare the region's
   live-ins and every byte written by either path. For a byte only the old
   path wrote, recover the preceding producer. Propagate differences to
   exactly the affected readers and preserve the order and identity of
   observable effects. A trap ends the history at the trapping occurrence.
4. **Shifted suffixes.** Find a matching occurrence in the old suffix using
   its recorded inputs. Reuse contiguous stretches while their inputs match.
   Derive input positions from order. The cost of finding a match must be
   independent of suffix length. A linear search for the next match fails
   this requirement.

[Typed repair blocks](#direction-typed-repair-blocks) are one way to execute
re-evaluated operations. An occurrence no block can take runs through
ordinary execution at that point. A shortcut must give the same history
and effects as re-execution. If its conditions fail, re-execute the affected
work. A failed check never authorizes refusing the edit. See the
[per-edit acceptance criteria](temporal-acceptance-status.md#acceptance-criteria-from-december-21).

## Where whole-program history lives

The recorder stores the execution of a program in ordinary process memory.
A guest object keeps its target layout. Its pointers still address guest
data. The runtime finds history through the session that is executing the
program. Turning on recording enables interpreter hooks or an instrumented
LLVM module. It does not install an operating-system watch on RAM.

| Execution | Guest storage | Owner of the recording |
| --- | --- | --- |
| Graph | Byte offsets in `IMState.memory`, plus interpreter frames and values | `ExecutionGraphTemporal.accepted` points to a `GraphTemporalRun` containing `history`. The machine borrows `opcodes` during recording. |
| Fast | The interpreter byte array plus packed instructions and virtual registers | The same run structure, with an instruction index and register producers from `FMRecording`. |
| Native LLVM | Virtual addresses in a versioned byte model owned by the host; every load, store, copy, allocation and I/O call asks the host | `tw_native_open` allocates a `GenGuest` for a `tower.temporal.opcodes.v2` object. Its `run` owns the rows, the byte model and the saved outputs in the process. The loaded module must outlive the session. |
| Playground LLVM/Wasm | Offsets in the linked module's linear memory | The same compiled session lives inside that memory. The worker holds the returned offset and copies receipts and display bytes out. |

For Graph and Fast, ordinary guest addresses index only the simulated
memory array. In compiled code the recorder and guest share an address
space. Separate allocations provide ownership, not a memory protection
boundary. The recorder is outside the guest instrumentation pass, so
growing a history buffer does not recursively record the recorder.

See the [interpreter state](../scaffolding/compiler/interpreter_types.tower),
[Graph and Fast runs](../scaffolding/compiler/execution_graph_temporal.tower),
[compiled session](../scaffolding/host/native_generic_entry.tower) and
[Wasm link and transport](../playground/src/native-opcode-guest.mjs).
The [generic lowering](../scaffolding/backend/native_generic.tower) serves the
page, the editor and the generic differential and interval checks. The
recorded-shape lowering (`tower.temporal.opcodes.v1` objects) retains
its own differential suite, interval and serial hosts for Intgine
(see [Guest workers in an interval](#guest-workers-in-an-interval)).
Foundation requests still report `tower.temporal.opcodes.v1` execution
ranges for the interpreters.

For a generic Windows x64 guest, request `tower.temporal.opcodes.v2`
with `--target x86_64-pc-windows-msvc` and object output. The profile
selects the generic lowering before the backend checks the target.
The backend accepts all five Temporal profiles on x64 and arm64, for
Linux with the GNU C library, for macOS, and on x64 for both the MSVC
and GNU target triples of Windows. WebAssembly accepts only the
opcode profiles. Generic recording and repair functions bracket
constrained floating-point operations with the same save, rounding
mode and restore as ordinary code. On x64 that is MXCSR, on arm64
FPCR and FPSR. The
[linked instrumenter](../scaffolding/tests/native_generic/linked.tower)
accepts an optional guest target after the input and output bitcode
paths. Its default is x86-64 GNU/Linux. The target must match the
module, including when the instrumenter itself runs on another host.

Graph and Fast publish a revision when the display accepts it. The
[pager](../scaffolding/host/ide_execution.tower) and
[compactor](../scaffolding/compiler/temporal_compaction.tower) select
surviving rows by the same rule. The pager lists rows by public ID and
edges in the public ID order of their consumers. A surviving row keeps
its ID even when compaction changes its internal position.
`graph_previous_id` and `graph_current_id` translate between internal
positions using these IDs. A reclaimed row or a cancelled preview leaves
a gap. Undo can execute the same arm again and give its writes new IDs.

The accepted range and the highest ID issued to a preview are separate.
If publication cannot allocate a span for the accepted tail, the pager
can still derive its IDs from row order. Cancellation advances only the
highest issued ID. Before assigning any new IDs above that gap, the next
candidate binds the accepted tail to its old range in its private copy.
A failed reservation leaves the displayed range and its rows intact.

A public ID is a 64-bit unsigned integer even on Wasm32. Internal row
positions still use the target pointer width. The browser API returns
IDs above the safe integer range as decimal strings and accepts exact
row offsets through the [wide exports](../playground/ABI.md).

The preview receipt describes the candidate. After publication,
`tw_exec_graph_temporal_receipt` reports the accepted revision.

The compiled browser host also keeps the last displayed output during
a preview. Discarding a preview can recreate writes with new occurrence
IDs. The next display reads the accepted table again before matching
changes and returns that table even on a no-op. If the host itself
stops, the worker reports the error and keeps the displayed result.
It cannot repair another edit in a damaged instance. Loading a program
explicitly starts a new session. A guest trap remains an editable result.

`graph_compact` can defer a rebuild when little space would be reclaimed
or trimming the existing buffers suffices. A rebuild retains rows needed
for pending control changes, read lanes and literal initialization.
Copy lanes past the new length and imports outside a moved block retire.
When a write introduces a producer for a later allocation, its first
reader needs the new dependency. If the allocation moves or retires,
`graph_forward_imports` passes the changed bytes to the next allocation
that covers them. The edited history still needs a fresh comparison on
each test input. The compiled LLVM session reuses retired slots by
generation.

### Reader and byte writer links in Graph and Fast

A reader link records the producer and lane, the consumer row,
and the next and previous readers of that producer. The interpreters
start with four u32 fields, 16 bytes per link. Keep machine words
when the packed producer or consumer needs them. On a 64-bit host
the native recorder that uses tagged producers starts with machine
words.

An edit can read the accepted table until it needs its own links.
When copying the table, split the packed producer into two 16-bit
halves if the consumer and link numbers also fit in 16 bits.
This takes 10 bytes per link. Check every field. Unused slots
do not guarantee that a new link will fit. Even in a block with
room to spare, link 65,536 cannot be the next reader of a 16-bit
link.

Each byte writer records a packed source and the preceding writer
of that byte. A fresh recording uses two machine words. A detached
copy on a 64-bit host can use two u32 fields when both fields fit
for every link. Keep the links in the same order. Predecessors
identify slots, so widening preserves each chain.

Check the owner and choose the width before reserving extra
capacity. A temporary allocation at the old width can consume
the grant needed to widen. Build the new table before unlinking
the old reader. Cancellation frees the preview's allocations and
keeps the accepted chains intact. Charge the actual capacity and
width of each live allocation, including the overlap.

When a bulk region's address table is larger than the candidate's,
walk both in address order to count the slots needed for their
union. Count new addresses only if written. On retirement at the
end of a run, apply staged head changes to existing slots before
inserting new addresses. The existing slots still have their
original numbers at that point.

### Heap placement

Graph, Fast and newly compiled unlinked generic LLVM guests place
their first allocation at 4,194,304. The
[heap fixture](../scaffolding/tests/whole_program_generic_heap_fixture.tower)
checks that origin and every subsequent placement against its own
model. It prints offsets so a change in placement is easy to locate.

- The guest heap spans 4 MiB to 256 MiB. A request is
  rounded up to a 16-byte span, with a minimum of 16 bytes. There is no
  gap between spans.
- An allocation takes the start of the lowest free range that holds its
  span. A released span merges with free neighbors. If no free range
  fits and the highest free range ends at the top of the heap, the
  allocation starts at that range and the top moves to the end of its
  span. Otherwise the allocation goes at the top and the top moves past
  it. For example, allocating 32 bytes, releasing them and allocating 48
  bytes gives the first address again.
- An allocation returns null when the request exceeds the 256 MiB heap,
  when its count times its size overflows, or when its span does not fit.
  No engine traps.
- A reallocation within its recorded span stays in place and keeps that
  span. Otherwise it places a new span while the old one is still live.
  It then copies the old span, up to the new size, and releases the old
  one. If there is no room it returns null and keeps the allocation.
  Reallocating null allocates. Reallocating to zero bytes releases the
  allocation and returns null. Releasing null does nothing.
- Released bytes are not cleared. A later allocation can take a freed
  range. A read through a freed pointer then reads that allocation's
  bytes. No engine detects this. Stronghold and the sanitizers are
  responsible for detecting use after free.
- For ordinary loads and stores, LLVM traps with "Temporal access
  outside a live allocation" outside the requested bytes of a live
  allocation. Graph and Fast check the interpreter memory range.
  A stdin read checks its entire requested range even at EOF. In a
  virtual heap this includes alignment bytes and can span allocations
  up to the heap end at that operation. Only delivered bytes acquire
  writers. A null buffer with a zero-byte request consumes no input.
- Runtime string literals are not on the heap, so heap addresses follow
  only from allocations, reallocations and releases. Graph and Fast give
  a literal the next 16-byte span of a 256 KiB pool at the top of the
  stack bytes, just below 4 MiB, the first time it is evaluated. It keeps
  that span for the run. Only the entry stack sits below the pool.
  LLVM keeps literals in its globals, so literal addresses differ between
  the interpreters and LLVM.

An unlinked LLVM guest uses aligned global addresses above 256 MiB
and below 2 GiB. The linker can place the physical data anywhere,
including at 4 MiB. The host reads initial bytes from a separate
backing address. The compiler also relocates pointer constants in
initializers, Phi inputs and operation evaluators. The
[relocation fixture](../scaffolding/tests/native_generic/relocated_globals.tower)
puts a large array across the heap origin in the Wasm checker and
changes the selected interior pointer. Linked sessions still use
the caller's physical addresses. Older objects that register globals
only through `tower_generic_global_v1` keep their previous heap origin
until rebuilt. Global, literal and stack addresses can differ across
engines.

A repair derives the layout at a changed allocation from the allocations
live at that point in the edited run. It stores no allocator snapshot.
When a placement changes, the rows that use the pointer run again, and
so does the row that releases the allocation. A release by a re-executed
row can come before an old release of the same allocation. The old
release then resolves its address again. A change to an allocation's lifetime or
size checks again only the accesses that allocation passed, since the
same bytes belong to other allocations before and after it. The layout
is brought up to date only as far as the next row to run, because a
queued release can still free a span that a later allocation takes.

The generic LLVM host keeps two positions. The heap cursor describes
the free ranges just before the requested occurrence. The first
unapplied heap event gives the next position where a placement may
change. A load between them can use the known placements directly.
A new birth or release in the gap makes its placement the next one
to resolve. Relabeling preserves the boundary and invalidates the
cursor. A heap extent check for a read still visits its event in
order.

When the next event is itself queued, retaining the same span does
not guarantee the same base. Query its placement before evaluating
the result or copying bytes. The event still takes the span in
order. Before replacing a base, queue readers and writers at the
old address during that allocation's lifetime. Such an address can
be independent of the returned pointer. A byte can stay equal and
change owners or become invalid. Check its new owner even for an
equal result. If the owner later shrinks, the access must follow it.

A resize that could not fit kept its source alive without a copy or
a release. When placement still yields null, check whether the source
is still a live base and whether the new owner now allows an in-place
resize. Either change requires the ordinary resize operation.

Graph, Fast and LLVM follow both rules above (`GenHeapExtendTop` in the
[session](../scaffolding/host/native_generic_session.tower)).

Linked recordings (next section) place allocations in the caller's heap.
They still trap with "Temporal address space exhausted" when that heap is
full.

### Linking recordings that share a heap

A host can record a live simulation in intervals using
[`native_generic_intervals.tower`](../scaffolding/host/native_generic_intervals.tower)
as the library entry. It includes the ordinary session exports. One owner
holds each interval. Serialize recording and repair across the chain.

1. Call `tw_native_record_next` with a null predecessor, a fresh owner,
   the input and disjoint live heap regions. The recorder copies each
   region's starting bytes and the guest executes once. A new allocation
   gets a zeroed block of its own. On success the recorder writes the
   run's result into the caller's heap: every byte the run wrote in an
   allocation that survived it. The first accepted revision is 1. A failed
   recording leaves the caller's heap and the predecessor unchanged; close
   the failed owner.
2. Use `tw_native_project_heap` once per accepted revision. Supply separate
   region and edit arrays with independent capacities and output counts.
   On failure ignore both buffers. A short buffer leaves the counts and
   accepted revision intact, so the caller can retry. The first projection
   returns the surviving regions and zero edits.
3. Pass the previous owner and exactly that region list to extend the
   chain. The caller owns the live allocations and must keep them intact
   between calls. A later guest can resize, release or overwrite them.
4. To correct an interval, prepare its input and incoming byte changes
   with `tw_native_heap_image`. Accept or discard the preview. After
   acceptance, project the changes and pass them to the next interval
   in order. Each edit identifies an address, its previous byte and its
   replacement. The previous byte must match what the interval last saw,
   and each address may appear once. An incoming change wakes the readers
   of that byte's starting value. A later store can mask a change. Apply
   only the final interval's outgoing changes to physical storage before
   extending the chain. A discarded preview keeps the last accepted
   projection and reverses its incoming changes.
5. Close old owners from the front. Closing a later interval first leaves
   a gap in the chain. Closing an interval frees the blocks its run
   allocated and did not hand on, and the caller's regions that its run
   released.

The host supports `tw_native_read_heap(session, revision, address, dst, size)`
after projection. The address is a pointer-sized unsigned integer. Read
a nonempty range within a single allocation that was live at the end of
that interval. Supply a private destination of at least `size` bytes and
use the result only on success.

The reader includes projected changes even before the caller forwards
or applies them. Its bytes come from the recorded history, not from
physical storage, so later intervals and the caller's own writes do not
reach it. A pending preview leaves the accepted revision readable: a byte
the preview changed reads as projected. Accepting a new revision requires
another projection.

Projection requires the same surviving allocation identities and extents
when editing a recording. A later recording can grow or free a loan. The
[interval check](../scaffolding/tests/native_generic/intervals.tower)
exercises sparse edits, stale changes, projected reads, masking,
discarded previews, failed recordings, growth and release on Linux and
WebAssembly.

A changed allocation request can keep its instruction and replace its
allocation. Wait for the old readers, reallocations and releases to settle
before recycling that allocation ID. Even a block with no byte accesses
can affect output if the guest prints its address. During discard, the
linked host makes displaced addresses available to the inverse edit in
occurrence order at each allocation site and checks the exact request
size. A block obtained during the preview cannot supply the original
address. The host tags each new physical block with the edit revision
and keeps that tag when a replacement path reuses it. If the preview
reused an accepted block and then trapped before the join, the inverse
can reclaim that block when it reaches the allocation again. Consecutive
matches advance through the list without shifting later entries.

After final acceptance or restoration, the host releases unclaimed
private blocks with no remaining byte history. Caller loans and blocks
already handed to the next interval retain their original ownership.

### Guest workers in an interval

The generic host runs the guest's threads as cooperative fibers in a
deterministic schedule (see [A changed thread schedule](#a-changed-thread-schedule)).
An Intgine tick starts and joins its workers inside the interval through
`work_thread_start`, `work_thread_close` and the signal and gate calls,
so the recording holds every worker's operations in that schedule. A
correction can change a worker's data, its path and the schedule itself.
The repair starts at the first changed decision. The fibers take turns on
the recording thread, so a recorded tick gains nothing from extra cores.

The recorded-shape host (`tower.temporal.opcodes.v1`) keeps its own
serial path for Intgine intervals:

[`native_opcode_serial.tower`](../scaffolding/host/native_opcode_serial.tower)
is an optional host for single-lane guests and guests with a stable worker
schedule. It keeps a record for each dynamic visit to a compiled site and
follows the selected control edges when an input changes. A pure visit
is reusable when its consumed values are unchanged,
including when an equal-valued producer was replaced. `tw_native_metrics`
reports the number of inspected and executed visits for a preview.

When only an earlier interval changes, a short recording can follow
incoming bytes through scalar operations, phi transfers, fixed-address
stores and loads supplied by one matching writer. The recorder saves
the two occurrence IDs of each dependency in one 32-bit word before
projection releases the byte-use list. The two 16-bit IDs restrict this
index to recordings of up to 65,535 visits. Longer traces still accept
edits through ordered validation.

The host merges changed operands before calling a scalar once. For
example, changing `3 + 5` to `4 + 4` still runs the addition. Its result
stays 8, so a later multiply that only depends on the sum stays reusable.
A separate change to the multiply's other input still reaches it. The
host counts every inspected visit separately from executed operations.
It updates the cached operands and publishes the final writer's bytes
only when the proposal is accepted.

Before dispatch the host checks that all affected readers are covered
and reserves space for the writes. A changing address, a decision that
depends on new arithmetic, or an untracked reader sends the edit through
ordered validation. This choice happens before the first guest callback.
See the [incoming edits and cancellation checks](../scaffolding/tests/native_opcodes/serial_preview.tower).

For a stdin-only edit, call `tw_native_splice(session, base, revision,
offset, removed, inserted, size)` after projecting the accepted revision.
Offsets and lengths count bytes. The host validates the ticket and range
before changing the draft. An equal replacement skips guest execution.
Accept or discard as for `tw_native_heap_image`.

The serial host retains one visit ID per read. It walks the old and new
read results in order, summing their byte counts to locate the next
observations. A matching visit can reuse its count when the stream,
destination, demand, delivered bytes and observable end of input agree.
The host still installs the current byte producers. The
[compiler guest checks](../scaffolding/tests/native_opcodes/compiler_splices.tower)
exercise a growing identifier followed by independent reads at shifted
positions. In the shared tail of a splice, a read also identifies the
next stretch of single-lane work. A new read can leave the old one
available. A deletion retires the reads it passed. The host finds the
next candidate by order without searching the remaining suffix. It
checks the consumed operands and bytes before reusing any result,
including a write's return value. Each write keeps its new coordinates
and current byte producers. Serial validation still inspects the selected
path and builds a candidate history.

Large single-lane recordings and repairs can keep a contiguous prefix
and append blocks of 256 visits. The current block stays writable. Its
16-byte rows carry the low value word, the site and control header, two
operand codes and the distance to the next visit. Separate columns hold
high value bits and distant operands. The occurrence ID and prefix
length locate the block and row directly.

An extended row refers to a record of full-width operands in its
revision's tail table. A changed path can move the table position of
every later record, even when the operations in a matched block still
consume the same inputs. The borrowing revision adds one offset per
affected block to the stored index. The block stays immutable and the
new table holds the current producer and control links. Offsets compose
across edits and cancel on undo. A newly encoded row already uses its
own table. The offset never changes a guest address or value.

When an edit shifts a run of matched calls, links between them keep
their relative distances. A later call can use the same block even if
its first operation reads a result from an earlier call. The recorder
still translates links into the edited prefix individually and checks
the intervening operations and memory dependencies before each match.

A move of more than eight bytes keeps its result in a transfer buffer.
The block stores the position of those bytes. A borrowing revision
records how far that position moved alongside its tail table offset.
Only extended operands marked as wide moves use this adjustment.
Short moves keep their inline bytes. If the revision needs part of a
block, the recorder copies each current position into the new rows
and clears the corresponding marks. An undo that cancels the shift
reads the original positions directly.

Every 2,048 complete blocks can share two immutable tables. One indexes
the header and operand codes together. The other indexes the exact 64
result bits, including signed zeros and NaN payloads. Both IDs fit in 16
bits. A block stores each column independently using the width of the
range above its minimum, from zero bits for a constant to 16 for direct
IDs. Reserved IDs name values or shapes stored in that block.

Consecutive shape IDs can cost less as runs. Each group of 32 rows
starts a run, as does any ID other than its predecessor plus one.
A 32-bit mask marks those starts. A byte counts starts in earlier
groups. To read a row, count the set bits through it and add that count
to the earlier total. This locates the start value, stored minus its
position in the group. Adding the requested position recovers the ID
without visiting earlier rows. The recorder uses this layout only when
the masks, counts and aligned start values together beat the packed IDs.

The next-visit distance lives in a separate column. A block of 256 rows
can use a table of up to 127 distinct 16-bit distance codes. The number
of entries determines the index width. One entry needs no indices.
Two use one bit per row, three or four use two bits, five through
sixteen use four bits and the rest use
one byte. Each index fits in one byte, so the recorder can read a row
directly. For example, eight different codes need 128 bytes of indices
and 16 bytes for the table. If a table would cost as much as the direct
512-byte column, keep the direct codes. There are at most 127 entries
in 256 scratch slots, so colliding codes always find an empty slot.
Reserved codes identify separate full-width distances, including one
slot for each pending link. Two unresolved links can both hold zero
and later point to different occurrences. Their slots stay independent.
Deleting even one row can leave a complete window at the end of the
recording. The packing estimate then includes the bytes that a final
window can reclaim by closing its pending links.
If packing costs more or scratch allocation fails, the recorder can
keep plain rows or a borrowed table. A draft that inherits a whole
plain window retries packing with private copies. This can also retry
a window that previously cost more to pack. Storage choices never
decide which visits execute.

The accepted revision owns its blocks until publication. If a draft
changes a borrowed link or return, the recorder copies that block,
including any distant operands. New blocks can share the original
tables. Discard releases the private blocks. Publication releases the
replaced blocks and retired tail. The last block using a table frees it.
Where allocation succeeds, a shortened window expands its remaining
packed blocks to avoid keeping
the entire table for a short prefix. When it fills again, the recorder
can encode the borrowed plain rows together with the new rows. It copies
any distant operands into storage owned by the draft.

A full window can also outgrow a frozen table. For instance, a new
repeated result could require a full-width exception on every row.
For each full window sharing a table, the recorder adds
the bytes in plain blocks and exceptions to an estimate of obsolete
entries. A change to the first use of a shape or result can reorder
IDs for later blocks. The table records two 16-bit counts per block.
Each counts the IDs assigned through the end of that block. A changed
block checks each column against its original sequence of first uses.
If that sequence may have changed, the estimate includes potential
savings from shorter columns starting there. Even one earlier first
use can narrow every later block. Result IDs assigned before that
change keep their numbers. When the smallest ID in a block is fixed,
the largest ID either stays fixed or stays at least as large as the
first mutable ID. This bounds how much the result column can shrink.

The recorder allows one ninth of the retained block and table bytes
for potential savings. Saving one ninth would reduce a history at
9/8 of the fresh size to the fresh size. Unused allowance from earlier
windows can cover later changes. Shared blocks retain their flags, so
the recorder reassesses a prior change even when a later edit borrows
the entire window. If the estimate exceeds the available allowance,
the recorder tries rebuilding the tables in occurrence order. It decodes one
block at a time using raw producer and transfer offsets. It keeps the
replacement only if the total block and table bytes decrease. The
threshold is a storage heuristic. The verifier checks the live-history
limit against a fresh recording. Live bytes include each table once.
The serial repair peak estimates private draft and coordinator workspace
bytes. It excludes storage shared with the accepted revision. Packing
charges its lookup table and each successful dictionary allocation before
cleanup on failure. Other failure paths can still lose transient charges,
and a resize can leave an earlier reservation in the estimate. Measure
process RSS separately. See the
[ownership regression](../scaffolding/tests/native_opcodes/serial_receipt.tower).

The first worker installs a shared recording gate. The coordinator can
keep it for up to 32 ordinary callbacks while every unjoined worker is
waiting on a signal and no post is outstanding. At least one worker must
be waiting. A successful wait consumes its post only after reacquiring
the gate, so a worker that is waking prevents a new group. Worker
callbacks take and release the gate individually. The host releases the
gate before blocking on a signal or joining a worker, on failure and
before closing it. The [grouping checks](../scaffolding/tests/native_opcodes/serial_groups.tower)
use synchronous callbacks to cover wakeup and cancellation.

For a large threaded interval a successor can also reduce the storage
of the predecessor's visits. During recording or ordinary repair, one
host worker reads the completed rows while the coordinator works on
the successor. The host joins the worker before returning. The worker
runs no guest code and adds no synchronization events to the history.
The predecessor must be projected, with no pending revision, preview
plan or stream writes.

For 262,144 through 16,777,215 visits, the host can store each low
value word and a link in eight bytes, sharing repeated upper words,
operand references, site and control information, and the upper bits
of the next-visit distance. A lookup compares every shared field.
Repair can read a single visit directly. The full rows stay in place
if allocation or launch fails or the patterns exceed their budget.
The predecessor's reported history size can fall even if the successor
later discards its edit. This has no effect on the accepted revision.

While recording a new interval, the host keeps 512 recent line indices
in a 1 KiB table on the coordinator's stack. Access uses the existing
worker gate. A hit must name a live row in the selected map with the
same aligned address, allocation start and generation. A full index
still goes through the normal growth check. Rows past index 65,535
remain available through the map. The host clears the table pointer
on success and on failure. Validation and repair use the regular map.

During ordinary validation the host matches each visit to the corresponding
visit of the same site and lane in the previous accepted revision. For a
scalar word with up to two inputs it can compare the operands directly
in the saved record. A load also checks its address and reads the tracked bytes
again. Moving a load to an equal-valued address still executes the load.
If only the writer changes, the host can reuse the result and records
the new writer. Both paths keep the current control and operand links.
The [serial preview fixture](../scaffolding/tests/native_opcodes/serial_preview.tower)
checks these cases with compact and extended operand records.

The [serial lowering](../scaffolding/backend/native_serial_calls.tower)
can fold a constant byte displacement into the following load. It
requires a single-index byte GEP, one reader in the same lane and no
other use of the address. The address site becomes a
`CompiledLoadOffset` entry with the displacement in its width field.
Its number stays available to control flow. The next entry is a load
whose input names the base pointer. Only the load produces a visit.
The recorder, validator and preview planner use the same effective
address. A change to the base forces ordinary validation even when the
new bytes compare equal. This encoding is private to a matching serial
guest and host. The general recording interface keeps both visits.

The host exports `tw_native_open`, `tw_native_record_next`,
`tw_native_heap_image`, `tw_native_accept`, `tw_native_discard` and
`tw_native_project_heap`. It also exposes the existing output iterator and
the problem and metrics queries. A caller records the first guest with a
null predecessor, projects its surviving regions, then records each later
interval with those regions. Corrections are submitted with a strictly
increasing revision. Apply only the final interval's projected edits to the
physical heap before extending the chain.

A serial interval keeps its projected edits so its successor can check
each incoming byte against them. When the successor accepts a preview
or ordered repair that reflects that revision, the host can release the edit list.
The predecessor must still own the same projected revision and have
no pending edit. Staging or discarding a correction leaves the list intact.
A later `tw_native_metrics` query on the predecessor can therefore report
fewer retained history bytes. Its projected heap stays readable.

On Linux the first recording runs the guest on its own workers. Each lane
has its own stack roots, control predecessor and value bindings. The lanes
share byte writers. The coordinator starts and joins leaf workers and owns
stream I/O. Waits and joins enter the history on completion, so a blocked
lane releases the recording lock while other lanes make progress.

The guest must be data-race free. A preview follows each lane serially
between the recorded synchronization operations. It can change the path
and payload within a job. It rejects a changed launch, join, signal
operation or synchronization input. This leaves the accepted interval
available for another edit. The host scans the active compiled trace for
each changed interval. The concurrent recorder has a separate entry.
The surviving allocation identity and extent must remain unchanged across
the chain. For each new temporary the host excludes live ranges and
recorded allocation extents, even if the allocator has since reclaimed
the physical storage. A failed recording invalidates its earlier prefix. The focused
receipt includes growing borrowed storage, release and reuse of original
bytes, masked edits, discarded previews, retries and worker handoffs.

### Static sites and dynamic records

The nearest equivalent of a C++ virtual table is the compiled module's
read-only site table, described in
[the generic ABI](../scaffolding/backend/native_generic_types.tower).
A site number indexes five words: its kind and flags, its value or access
size, its function, the block where a repair resumes, and a word that
depends on the kind, such as a decision's join or a call's callee. Each
hook the guest calls records one row for a visit to a site. A repair
re-enters the instrumented function at the recorded resume block with
the block's live-in values from a transfer buffer. It runs ordinary code
from there and compares the new rows with the old ones until they converge.

One loop instruction has one static site and potentially thousands of
occurrences. A site alone cannot identify the write to change. Graph uses
checked nodes, Fast adds packed program counters, and compiled rows use
module site numbers. The [history types](../scaffolding/compiler/temporal_opcode_types.tower)
are shared. The instructions, occurrence numbers and dispatch counts are
local to each execution.

```text
session
  accepted run
    history
      rows.data[id - 1]          one ordinary occurrence
      edges.data[first + i]      one incoming dependency
      values.data + value_offset retained aggregate bytes
      memory                     byte address to writer and version
      order / positions          execution position <-> stable row ID
    writes or effects            stream, producing occurrence and bytes
  pending repair                 changed values, bindings, work queue and output
```

A [work vector](../scaffolding/library/work_vector_types.tower) embeds
a data pointer, length, capacity and budget reservation. Its data lives in
a separate contiguous allocation. A growing vector can move. Links between
rows use IDs, so moving the allocation preserves them. The ID is one-based
for ordinary rows. Tagged producers can instead name captured initial
global words and input words added after recording. Execution order starts
in ID order. Inserting visits can give a new high ID an earlier position.

### Actual byte layout

These are byte offsets from the beginning of a `TemporalOccurrence`, measured
with Tower `offsetof` and `sizeof` on Linux x86-64 and wasm32. Use the ABI of
the code that owns the history. A 64-bit interpreter can simulate a 32-bit
program and still have 64-bit history pointers.

The history header occupies 2,800 bytes on x64 and 2,216 on wasm32.
These are offsets to embedded vector headers. Read the pointer at the
offset before indexing the separately allocated elements.

| History member | x64 | wasm32 |
| --- | ---: | ---: |
| rows | 600 | 480 |
| values | 920 | 736 |
| order | 1016 | 808 |
| positions | 1096 | 872 |
| edges | 1256 | 1000 |
| memory | 1504 | 1200 |

| Field | x64 | wasm32 | Meaning |
| --- | ---: | ---: | --- |
| value | 0 | 0 | Scalar result bits in a u64 |
| value_offset, value_length | 8, 16 | 8, 12 | Span in the retained value buffer |
| kind, dormant, taken_arm, known_arms | 24–27 | 16–19 | Operation and control flags |
| users | 28 | 20 | Head of a reverse use list |
| node, called | 32, 40 | 24, 28 | Backend-specific references |
| invocation, control, previous_effect | 48, 56, 64 | 32, 36, 40 | Visit, controlling decision and effect order |
| detail, address, extent | 72, 80, 88 | 44, 48, 52 | Operation-specific data |
| first, count | 96, 100 | 56, 60 | Ordinarily the start and length of an operand slice |
| allocation, operation | 104, 112 | 64, 68 | Lifetime and operation-specific binding |
| **Total bytes** | **120** | **72** | Excludes all pointed-to storage |

A `TemporalUse` costs 24 or 16 bytes respectively. It packs
`(producer << 4) | lane` alongside the consumer ID and two 32-bit links.
Lanes 0–7 select bytes and 8 selects the whole word. Following a producer's
one-based use links tells the repair queue which consumers to wake. Zero
ends the list. Packed input words can have separate lists for individual
bytes. An aggregate projection can compare just its field.

### What happens on an overlapping store

Suppose occurrence 40 stores a little-endian word at address P, 41 loads
it, 42 overwrites the second byte and 43 loads the word again.

| Load | P | P+1 | P+2 | P+3 |
| --- | --- | --- | --- | --- |
| 41 | 40 lane 0 | 40 lane 1 | 40 lane 2 | 40 lane 3 |
| 43 | 40 lane 0 | 42 lane 0 | 40 lane 2 | 40 lane 3 |

An edit that changes only lane 1 of store 40 can wake 41. Store 42 shields
43 from that change, assuming its own inputs stay fixed. If 42 moves or
becomes inactive, 43 must find the writer reaching that byte again.
Even an equal replacement value needs the new dependency. A new allocation
at P gets a distinct birth ID so the address alone cannot identify a lifetime.

The [writer map](../scaffolding/compiler/temporal_opcodes.tower) is sorted
by tracked address. A `TemporalByteVersion` takes 24 bytes on x64 or 12
on wasm32. Its packed source names the writer and lane. Mutable histories
keep version links. After compiled recording, fixed writer sequences can
be packed into slices or spans with common writer sequences. The map does
not reserve a record for every address that could exist.

### An edit after the program has returned

In the [parity fixture](../scaffolding/tests/whole_program_parity_fixture.tower),
changing stdin from `3` to `5` changes the loaded ASCII byte from 51 to 53.
The range check succeeds again and the formatted result stays 49 (`1`).
In one optimized trace the native and Wasm guests both dispatched rows
14, 15, 16 and 18. Result 18 converged. Store 20 and the stdout write stayed
reusable. That write was native occurrence 22 and Wasm occurrence 21.
Repeating `5` dispatched zero guest operations. The runtime still validates
the input and the revision.

The [repair queue and edits](../scaffolding/compiler/temporal_opcode_repair.tower)
belong to a pending revision. Readers resolve changed values there first,
then use the accepted recording. Structural changes can require a private
index copy on Graph or Fast, or new continuation records in compiled code.
Accept publishes the candidate. Discard leaves the prior run usable.
Dormant rows can survive for reuse. This gives one accepted execution and
a pending edit, without saving a complete RAM image for every revision.
Graph and Fast use the same opcode history for stdin edits. The Graph
session entry records the checked root once. Subsequent input images
become byte splices against that recording. Neither entry saves interpreter
state or copies guest memory pages at reads.

In the generic LLVM host, a generated read or write passes its current
argument words and the corresponding producer IDs together. On the
first visit the host records both and uses the words directly. When
the operation wakes again, it resolves the current producers, using
the recorded word for an operand that has no producer. Both paths mask
the descriptor to 32 bits and convert the length to the target width.

Every executed read belongs to the input index, including a failed
read that consumed no bytes. A recording limit reached before the
access produces no index entry. The differential check counts these
accesses during the trace walk and verifies that the index contains
the same number of distinct live reads in occurrence order.

For a resize with no outstanding reads from a previous stop, keep the
next old stdin observation by occurrence ID. Compare the position of its read
count with the first ready operation. Resolve earlier decisions and any
change to the request before reserving byte lanes. Derive the cursor
from the preceding live observation. If a decision
removes that read, its retirement advances the input work too. A changed
request can move the next read again, even after a match.

In a single-threaded history, an untouched old read can identify a
shared suffix. Subtract the end of the removed range from the old
cursor and the end of the inserted range from the new cursor. Once
both cursors have reached those ends, equal distances identify the same
remaining bytes and EOF. The file edit needs no further byte comparisons.
The candidate still translates the public transcript's absolute cursors.
Count that work separately from finding the match. A threaded history
also queues its reads in order, but checks them individually because
the schedule can change. If a previous stop left unobserved reads,
compare all affected reads from the earlier of the edit and that stop.

For Base64, `catdogxy` to `catdogxyz` changes the third write from `eHk=`
to `eHl6`. Keeping the write ID lets the display mark just [10, 12).
When 115 consecutive four-byte writes disappear at [568, 1028), one
removal badge can retain all 115 IDs. The stream and the previous display
must both be contiguous for visible removals to merge.

Closing the session releases its buffers. In Wasm the allocator can reuse
the space even if the linear memory stays at its high-water size. The
retained-byte counters sum selected buffer capacities. Process RSS also
includes code, guest memory, temporary repair storage and allocator costs.

### Inserting between adjacent occurrence labels

When two neighbouring labels differ by one, the generic host needs
space for another occurrence. If the heap has no pending placement
change, look back at most 64 links for the head of the list. For a
complete, nonempty prefix, divide the lower half of the space below the
right neighbour evenly among the prefix rows. Do this only if the
remaining half holds at least one normal insertion step. Every label
in the suffix then stays in place. A longer prefix, a pending placement
change or too little space uses the full relabel. Both paths preserve
occurrence order and invalidate the heap cursor.

### Finding a live allocation

The generic host keeps allocation records in address order, including
successive owners of the same base. It remembers one position in that
order. For a new address the preceding base must be at or below it
and the following base, if any, must be strictly above it. Otherwise
the host searches the remaining range. This check uses the current
records even after a split, removal or move.

The position locates the end of the group. It cannot identify which
owner was alive at an earlier operation. A live lookup still checks
birth, release and extent at that operation. A byte with no recorded
writer still reads its initial image, including caller-supplied bytes.

### Finding dependencies at a splice join

Once the [generic host](../scaffolding/host/native_generic_session.tower)
has found a rejoin, the replacement visits precede the displaced visits
in occurrence order. For a long splice with a small memory index, the
host can find changed byte dependencies by querying that index twice.
Before retirement, the last writer before the join belongs to the
displaced interval exactly when that interval wrote the byte. After
retirement the same query identifies replacement writes. A byte written
only by the replacement gets its earlier value from before the splice.
The host checks allocation lifetimes through the recorded allocation,
release and return sites. When a short replacement displaces a long
interval, the [bounded count](#reclaiming-a-displaced-interval) can
justify using the index for just the displaced path. The host then
walks the replacement's dispatches. A larger index uses the occurrence
walk for both paths.

Both endpoints identify a dependency crossing the join. With a short
continuation the host can inspect the surviving operands and collect
their producers inside the displaced interval. The probe spends at most
64 units, one per row link and one per operand. Otherwise the host walks
the displaced producers' reader lists. Both routes rebind the surviving
readers even if the new producer supplies identical bits. The
[join checks](../scaffolding/tests/native_generic/check.tower) cover a
displaced release and writes from both paths across a page boundary.

A serial decision and its join belong to the same activation. Calls
entirely inside that path have returned by the join. For these calls,
the LLVM host inspects return readers and skips reader lists for local
values. It still captures writes and lifetime changes in every frame.
Threaded runs inspect all frames because another thread can remain live.

Rebinding replaces every operand in the reader that names the displaced
producer. If the producer stays live, the host removes every edge to that
reader immediately. During reclamation a live producer can therefore
discard edges by checking only the reader's retirement flag and slot
serial. A retired producer can still have edges to rebound readers.
Propagation checks the actual operands before waking them.

When an ordinary decision displaces a producer, its edge list survives
until publication. Record that producer once if it has any reader across
the join. Transfer one edge for each surviving reader and rewrite all its
matching operands. Leave stale and duplicate edges for reclamation.
For a select, test which operands the displaced producer supplied
before replacing any of them. The new producer may already supply
the chosen arm. A changed condition or selected value wakes the reader.
An inactive arm still receives the new edge. If a thread operation
interrupts the region, expand the lists into explicit pairs
before schedule repair can retire their last crossing readers.

When an existing write changes its destination or length, compare the
final byte on each side of the change. Remove only addresses outside
the new range. Replace each shared byte in place and enter newly
covered bytes even if the previous writer already supplied the same
bits. This keeps readers on the right writer without waking them for
an intermediate value. The [moving writer test](../scaffolding/tests/native_generic/check.tower)
changes both producers after shifting the write and again after undo.

The LLVM host queues row IDs by occurrence label. A heap sift keeps
the moving row's label only until it has found the row's place. The
next queue operation reads the current labels. Relabeling preserves
order and can change the numerical gaps between rows.

If a new reader precedes the minimum of a heap of at least 128
entries, the host can leave the rest of the heap in place. Put the
new minimum at the root and the old minimum in the extra slot at the
end. An immediate pop restores the old heap in one move. If the next
operation inserts a different row or adds a follower to the new
root, move the old minimum up to the child on its path. It still
precedes every other entry except the new root. A duplicate wake needs no change.

When a definition feeds at least 128 waiting readers, a heap entry
can represent later readers in its block of 128 row slots. The heap
still exposes the earliest label. On removal, inspect that block and
promote the earliest remaining follower, including a stale row that
still bounds placement. A second wake sees a follower as pending.
Each scan borrows only the part of a row page inside the block. A
released page has no followers, and a later page in the same block
can still have one. Draining the queue on cancellation clears both
kinds of membership.

A group can leave in one step when its root and every hidden follower
in the block have retired. All their labels must precede the pending
read, the next dirty heap position and both children of the heap root.
Each other queued row follows at least one of those children. Count
every skipped row against the propagation limit. Keep individual pops
when a follower is live or a boundary intervenes.

After the first stale pop, a large queue can also end inside a
retired interval. Its minimum must lie in that interval and the host
must verify that no later row carries either queue mark. Inspect at
most 64 rows past the interval. A longer tail, pending read, splice,
heap work, trap or possible step change keeps ordinary propagation.
Reserve one pop per row slot against the remaining limit. Only finish
this way if publication will detach the retired rows and sweep their
pages. A partial page clears both marks on retired slots. This
prevents promotion of a stale follower on a later edit.

After a run of retired entries the host can remove a retired prefix in
one pass over the queue to find its boundary and a second to filter it.
It stops at the earliest live operation, group representative, pending
read or dirty heap position. Later retired rows still bound heap
placement. The host clears the removed rows' queue flags, counts each
one against the propagation limit and restores heap order in place.
It only scans after enough individual pops to cover a fixed fraction
of the remaining queue. A pending splice scan, heap notifications,
trap or step overflow keeps the ordinary pop loop.

A site's visits are ordered by owning call and then by occurrence.
If the last visit precedes a new call, the last visit's owner also
precedes that call. The host can append the new visit when the tail
has room and both storage charges stay fixed. A return to an earlier
caller still requires comparing the full keys.

### Reclaiming a displaced interval

At a splice join both paths have run, so the host can count the
survivors before choosing compaction. Compaction can reclaim retired
rows directly from their flags. A decision retires the old path before
running the new one. Choosing compaction at that point can waste
memory if the new path grows.

When a trap cuts off the rest of the run, find the first and last
live rows from the cut and count them, skipping rows already retired.
Pass that interval to the same retirement operation. If reclamation
needs a list, the retired rows hold it themselves. Their incoming
links are no longer needed. The first row of a run identifies its
last row, whose incoming field names the next run. A single retired
row needs only the link to the next run.

Both counting cursors and the retirement walk can follow that first
row directly to the end of an intact run. Neither live endpoint can
be inside it. Inserting a row inside any run invalidates this shortcut
until publication. The [retirement tests](../scaffolding/tests/native_generic/check.tower)
insert a live row inside each side in turn and check the work, the
surviving links and the detached count.

When indexes already describe the changed bytes and surviving readers,
the host may need only a count of the displaced rows. Before the first
retirement, subtract the kept prefix and suffix from the live count at
entry to the splice. New rows lie between the prefix and the displaced
interval. Limit the combined probe to 64 links. If either end exceeds
the remaining budget or any row was already retired, count the interval
directly. Retirement checks the endpoints during the walk or verifies
the number of entries removed from the site indexes.

The retirement walk removes site entries within each call frame. It
also clears displaced return links and processes allocation lifetimes
in occurrence order. The heap layout query runs after the walk, so
the host can remove the whole interval from heap order in one step,
including read destinations whose validity depends on heap extent.
The input read index uses the same interval.

A short list of recent byte ranges saves repeated lookups when a
region touches the same address many times. Capture and retirement
share its storage. An entry with no reader or writer bits belongs
to a capture epoch. An entry with either bit belongs to a removal
pass and proves removal only for those sets. Compare the address
and extent in both cases. Invalidate expired entries on counter
wrap. Eviction can only repeat a lookup. The capture still holds
the first value of each byte and the ordered sets still determine
which reads and writes to remove.

When a replacement path releases heap storage, its later operations
already observe the new lifetime. Each insertion goes directly after
the previous one. Before visiting the next queued operation, process
the releases from this path. For a release and cursor in this new
ordered run, wake affected accesses strictly after the last insertion.
Include the very next label, even if another path inserted that reader
earlier in the edit. Other releases retain the original boundary just
after the release itself. Moving an allocation still wakes its users.

For a long splice with a small memory index, the host can remove the
interval from each byte's readers and writers without looking up every
displaced access. A byte becomes inactive only after both sets are
empty. The same [lookup budget](#finding-dependencies-at-a-splice-join)
as capture limits the page scan. Short spans, larger indexes and pending
schedule entries keep the per-access walk. The [splice regression](../scaffolding/tests/native_generic/check.tower)
removes a long run with and without an allocation and its release,
then checks the accepted parent after cancelling each change.

When a splice displaces most of a dense run, each site index can
also supply its own retirement count. An index orders visits by
activation and then by occurrence label. If its first and last visits
belong to the same activation, one label range covers exactly the
displaced visits. Check every site before changing any index. If a
site spans activations or the interval contains an allocation lifetime
change or a return, use the ordinary walk. It preserves wakeup order
and clears displaced return links. Holes, wide values and incomplete
indexes also keep the walk.

During preview a single label interval can mark the removed rows.
Their serials still identify the original sources. Queue admission,
reverse readers, dispatches, output and the semantic trace all honor
the interval. Before another insertion or retirement, set the flags
on its rows while the links still identify both ends. Otherwise the
detached sweep drops empty pages directly. Full survivor pages need
no changes. On a retained partial page, check every initialized slot
by label, including slots on the final page when it has no survivors.
The [interval regression](../scaffolding/tests/native_generic/check.tower)
places a displaced reader there by inserting it between earlier rows.

An insertion between retired rows splits their run. Before unlinking
the runs, walk the affected list again and exclude surviving rows.
An inserted row can itself retire before publication. Skip that nested
run until its own turn in the list, preserving its links. Each unlink
updates both neighbors, even when two runs touch. The total retirement
count determines when to release the work queue and write buffers,
including when a splice skipped the list.

The site index orders visits by the opening call and then by visit
order. Within one ordinary replacement region a visit at the same
stack depth or deeper cannot return to an ancestor of the previous
visit. It can use the next gap directly if the right neighbor belongs
to a call in the old suffix or there is no neighbor. The host verifies
the position before recording the depth in this pass. A shallower
return, a storage change or an uncertain bound takes the ordered
insertion path. Thread scheduling, pending site insertions and splice
searches use that path throughout.

A serial decision rejoins in the activation that made the decision
or at its return. Every call begun inside the displaced path has
finished by then. In a site index all such activations lie between
the first and last displaced occurrence labels. For a large path,
erase that range of call labels together. A call begun earlier can
own rows on both sides of the decision, so erase only its displaced
occurrences. Keep the row walk for return links, readers and memory
effects. A thread switch can leave a call suspended across the join,
so threaded regions keep separate activation bounds.

A serial decision can remove visits by index independently of how it
captured the bytes. If each site has one activation and the interval
has no lifetime changes, earlier holes must already be outside the
indexes and accounted for in retired runs.

With no holes a branch or switch can also displace several activations
of the same site. Require its immediate join in the same frame at the
other end of the interval. Each displaced visit belongs either to the
caller or to a complete call opened inside. Erase the range of child
activation keys, then look up the caller's own visits again because
erasure can move entries. A single range could include an earlier or
later call to the same function. Child returns have no surviving call
link, and private stack allocations leave with their retired births.
Keep the ordinary walk for heap changes or any caller lifetime change.
The [frame tests](../scaffolding/tests/native_generic/check.tower)
retain both neighboring calls and exercise a mismatched join, a caller
allocation and a child release.

For either proof, bound the work by the
number of displaced rows, charging for sites, pages and initialized
byte slots. A pending site insertion, thread event, foreign call site
or physical address loan keeps the ordinary walk.

To count the displaced rows, subtract the live prefix and suffix when
a bounded walk reaches both boundaries. Earlier holes count against the
walk budget and contribute nothing to the live count. When the index
removes a whole decision interval with no earlier hole inside, list the
retired run and use its label bounds for liveness. An insertion outside
the interval preserves its members. After relabeling, read both new
bounds from the endpoints of the intact listed run. Mark the rows
individually before splitting the interval, retiring another run or
returning rows to the free lists. When dropping whole pages, only
partly retained pages need individual marks.

A serial splice can also erase complete calls from a site index when
it rejoins an older activation. For a site with several activations,
both the first and last owning call must lie inside the displaced
interval. The call order then puts every intermediate activation there
too. Each call returns before the join. A heap allocation, release or
resize in those calls still requires a walk. Keep the ordinary walk for
mixed owners, threads, physical address loans and incomplete intervals.

An address lookup can start from one of sixteen previous upper bounds
in the session. Check the slot against the current length and compare
both neighboring bases with the address. A collision, a moved allocation
or a reused slot can only narrow the ordinary binary search by those
comparisons. No allocation address or pointer survives in the hint.

When several heap births leave together, filter the allocation order
in place. Check that each removed birth still names the same allocation.
Preserve the order of every survivor. A release inside the same cut
needs no notification, but an outside release can still observe the
change.

If publication frees exactly a suffix of stack allocation IDs and
there were no earlier holes, every surviving ID stays in place. After
unlinking the dead records, a trim can copy the surviving prefix alone
when it is shorter than the suffix and the savings cover the excess.
Recheck the actual storage charge before finishing.

The join search counts the displaced rows. When indexed capture is
cheaper and the remaining tail is short, the host finds changed bytes
through the index and collects readers from the tail's operands.
Otherwise it follows each displaced row's readers. The replacement
interval can use indexed capture independently, except during schedule
repair. Linked retirement visits the old writers so that removing the
last writer still projects its previous byte to the next interval.

When both memory capture and value lookup need the replacement
occurrences, one walk serves both. Capture each write and lifetime
change before skipping a child frame or a site already visited for
value lookup. The byte comparison includes the state left by the
decision. The value search stops before the decision, or just after
the retained operation at a splice. Finish collecting both sets of
changes before waking readers and transferring dependencies. An empty
byte table permits skipping only the byte scan. Lifetime changes can
still wake readers, and the converse holds when only bytes changed.

The byte reader index follows occurrence order. When capturing a
write, the last reader alone can establish whether any reader lies
at or after the join. A reader exactly at the join sees the byte
before that occurrence writes and must participate in comparison.

The first contiguous run of observed bytes can grow in either direction.
Store it in pages of 128 bytes and consult those bytes on repeat visits.
After a gap, enter additional addresses in the sparse map. Similarly,
keep the initial consecutive words of allocation states together.
Check both stores at the join, even when only one sparse map is empty.
Release large runs after comparison and clear them when a trap or
abandoned proposal ends the path before comparison. A later edit can
reuse one byte page and up to 128 allocation words.

For each group of seven byte addresses the sparse map packs seven
values and their presence bits into one word. Divide the full address
by seven to form the key. Mask a lane to eight bits before narrowing
it, so neither the neighboring values nor the presence bits affect
the comparison. A second map uses two bits per allocation to distinguish
an absent observation from a recorded dead or live allocation.

At publication a single retired interval can leave the list in one
step. Insertions just outside the interval update its neighbors.
An insertion inside it or a second retirement invalidates the interval.
In that case the compactor checks each retirement flag, preserving
live rows between retired ones. Otherwise it reconnects the neighbors
and counts the skipped rows against the physical total. For a large
intact interval with more retired rows than survivors and no wide values,
the host can sweep the survivors directly when both counts account for
every occupied slot. Empty slots from older edits do not contribute to
that count. This avoids releasing rows individually before counting
the occupants of each page. Both compaction paths count survivors in
execution order. Only dense compaction saves that order for relocation.

An unlinked schedule can use the same sweep when it retires at least
2,048 rows and at most twice that many survive. When a schedule adopts
an interrupted region, the host still lists the retired runs because
the size of the replacement is unknown. The host can apply the bound
at schedule end when the preview is settled, or at publication after
further propagation. A rerun only selects the cost estimate. The interval
must still be intact, every occupied slot accounted for and the wide
value arena empty.

For one large detached interval with no wide values, the host can
leave surviving rows at their original addresses. It releases empty
pages, relinks pages freed by earlier edits, transfers surviving output
descriptors and rebuilds reader lists from live operands. The links
between survivors already give the execution order, so the host follows
them without allocating a second list of row identifiers. Partial holes
still count against the history budget. If the excess is too large the
host packs the remaining storage. Before any reader slot is reused, an
allocation whose last access retired loses that upper bound. An earlier
row in the reused slot cannot hide a surviving reader from a later edit.

A row with one operand holds its producer ID in the field that usually
locates the first operand. Longer runs occupy consecutive slots on a
single page. Reader lists count every operand, while page occupancy
counts only the separate runs. Packing storage with stable row IDs
leaves the inline ID alone. Dense compaction remaps it when it
renumbers rows.

For a large run with no wide values, an unlinked splice to the end can
bind operands as it executes and install their reverse reader links
together. Every occupied row must be live when the splice begins.
Free row slots from earlier edits are harmless. During the splice,
the join looks for consumers beyond the new interval.
Rebinding an existing operand still moves its subscription immediately.
Before adopting a schedule or resuming propagation, install the pending
links from the dispatch list, including internal rows. The
[reader tests](../scaffolding/tests/native_generic/check.tower) inspect
the preview before cancellation, then publish and edit a producer again.

A producer can wake many readers before a changed decision retires
most of them. The LLVM host groups queued readers in blocks of 128 row
slots. An earlier reader in the same block must already be in the
priority queue before a later one can wait behind it. Removing a
minimum promotes the earliest waiting reader by its current label.
Physical adjacency alone gives no order. When reversing a batch of
reader links, the host can carry the final run into the next batch if
at least half of the current batch can drain.

A retired group can leave together only when its root and every waiting
reader are retired and precede both heap children, the next input read
and the earliest dirty heap access. The host checks these bounds for
each group and reserves room in the pop budget for a full block.
A live reader or an intervening operation keeps individual pops.

If the first indexed retirement starts at the interrupted read and no
work remains, the preview can rebuild the complete reader index.
Clear the surviving reader heads before releasing any storage. Reuse
a dense directory of edge pages. If any pages have been released,
dispose of the directory so a dense append cannot cross a hole.
Walk live operands in order, skipping the displaced interval.
With no earlier dispatch, all the dispatch IDs precede that interval,
so their runs and counted length remain valid. Publication checks that
the interval did not change. It keeps the pages holding the new index
out of the storage used to transfer writes.

On Wasm32 the larger pages alone sometimes fit all new operands plus a
full operand page for every old survivor. In that case start the index
there and release the small pages in the sweep. Their directory slots
are available for later growth. If no readers survive, release all the
pages, including the reserved prefix.

In an unlinked Wasm32 sweep, the host returns discarded pages from
all five tables in one batch. The first block must have room for the
bin heads. Each later block only needs space for a link. The host
visits low address ranges first so the allocator can merge neighbors
as it goes. It keeps the spare page indices in their original order.
After transferring live writes and disposing displaced write bytes,
it releases the batch before resizing directories or rebuilding
reader lists. An early error also releases the batch.

During preview, an old write still needs its source location. Look up
occurrence serials on the linked rows, which include displaced writes
until publication. A free slot may still hold an old serial. Invalidate
the last lookup when starting, accepting or discarding a candidate.
Retiring a return clears its call's link only if it still points to
that return. A new return from the same activation keeps its link.

A long session can create more than 2³² rows across edits even while
each run stays within its limit. Serial zero is invalid. When the next
number would wrap or reach a reserved range, group the serials of all
linked rows by high byte. Reserve zero and choose a run of empty
buckets. If every bucket has an owner, repeat within the least
populated bucket using the next byte. This takes at most four scans
per new range. Include displaced rows until publication prunes their
readers and releases their slots. Compaction keeps each surviving
serial, which can then exceed the latest one. Only a cold recording
uses serials as row slots.

An output ID indexes a page of write descriptors. A preview can add
one write to a full display without copying the accepted descriptors.
Each descriptor owns its bytes, including during a move into the dense
prefix at publication. Once the host has updated the row and display
references, it can free the unused tail pages. Count the directory,
page occupancy and all allocated page slots in the history size.

Each accepted write stores its offset in its own stream and a public
view with its interleaved offset, length, source and occurrence serial.
Compaction can move the physical row while the serial stays fixed.
During execution, output membership identifies the writes whose old
bytes a preview must preserve. Once the ordered merge finishes, that
flag describes candidate membership for surviving writes. A retired
write can still supply its accepted bytes until publication.

Each output descriptor can link to the preceding insertion in dispatch
order. A second change to that write updates its bytes without listing
it twice. At the join, walk the links newest first and insert the
visible writes in label order. An ordered run adds each write at the
front. A write that becomes visible again can belong between two
others. Clear the links on hidden writes as well as on writes merged
into the display. The links use output IDs that remain stable until
publication. The saved bytes have a separate index.

The accepted display retains a count of its nonempty writes. When a
single indexed retirement covers the first and last accepted
writes, it covers the entire display. No visible new write can lie in
that label interval. Count the nonempty deletions and insertions before
reserving the change buffer. At the first old slot, emit all deletions
in accepted order using their original offsets. Each new stream keeps
its prefix until the last deletion. Empty writes still occupy slots.
If either endpoint survives, the ordinary merge checks each write.

For a fully displaced display, keep the position of the old interval
and store only the inserted slots. The accepted list already gives the
output ID and position of every deleted write. A preview looks up slots
before and after this interval in the insertion list, subtracting the
old count for later slots. Change ranges use the merged indices. Live
effects and publication walk only the new slots. Deleting every write
therefore produces zero effects even when the preview still exposes
thousands of old slots. The [display interval test](../scaffolding/tests/native_generic/check.tower)
checks both a bare deletion and insertions on either side, including a
zero-length write and the stream offsets of the following changes.

While each slot contributes exactly one change, its index also locates
the change. A fully nonempty displaced display can fill the reserved
range directly only if the prefix still has one change per slot. An
empty insertion before the first deletion breaks that correspondence
even when there are no change ranges yet. From the first mismatch
onward the preview records an explicit slot index per change.

When every old and new write in a fully displaced display is nonempty,
each slot has exactly one range. An unlinked preview that has rebuilt
the reader index can borrow whole unused edge pages after the last
reader. Skip the small prefix on Wasm32 so every borrowed page has
the same stride. A grouped Wasm32 page holds 512 ranges and an x64
page holds 32. The edge table owns the pages and their addresses
remain stable until settlement. The host clears the borrow before
releasing or repacking the pages.

When those pages are too short, a completed splice can use the retired
write accesses instead. This requires a rebuilt reader index and the
original retirement boundary. Each old write has six unused 64-bit
words before the fields that identify its output. They hold two Wasm32
ranges or one x64 range. For N displaced writes and M inserted writes
the host needs N + M records. When M ≤ N the old writes alone suffice
on Wasm32. On x64 a bounded search can borrow additional retired
accesses without outputs. The vector holds any shortfall. The merged
slot still determines the occurrence and source of a change. Both
publication and discard end the borrow before reclaiming the old rows.
An empty write, an interrupted rebuild or insufficient storage uses
the ordinary range vector.

Publication keeps the existing display
if only the bytes changed. Even an empty write switching streams needs
a new display. When replacing a large buffer, the host can keep the
live order as runs of output IDs and release the preview slots before
allocating the new display.

Output pages remain allocated through the descriptor sweep. Visit only
the initialized part of each physical page. Move each surviving write
to the next dense slot, clear its old descriptor if moved and update
the owning access. Trim the unused pages after the last transfer.
The accepted display can have a different order from the slots in
storage, so refresh its output IDs through the owning accesses.

After assembling a splice, the host trims the candidate input before
executing it if it needs less than half the allocation. The accepted
input gets the same check at publication. Keeping exactly half allows
an insertion and undo to share the space.

On cancellation the [session entry](../scaffolding/host/native_generic_entry.tower)
keeps the accepted revision visible. It moves the original input buffer
to the owner while reclaiming the candidate. The inverse edit takes
that buffer as its new image. It releases any spare capacity left by a
recent growth before comparing the two images through the same splice
logic. Each move clears the old owner. If publication
fails before the inverse begins, closing the owner releases the saved
input. The [display test](../scaffolding/tests/native_generic/check.tower)
checks restoration after cancelling both an empty and a short image.

When an ordered set has one entry, compare its row label directly
with the two bounds. Only an inline entry without a directory can
disappear without releasing storage. A single remaining entry in a
split or pooled allocation follows the full release path. Within a
cut over consecutive addresses, the row labels and both bounds stay
fixed. A repeated row therefore has the same membership even when
adjacent bytes have different values. A different row checks its own
label. Each cut starts with an empty cache.

The ordered indexes can briefly hold entries from both paths. Before
doubling a full directory, look for room in the next eight chunks.
Starting at the gap, move the tail of each full chunk to the front of
its successor. This preserves order and moves the inserted entry at
most one chunk. If there is no room nearby, split the chunk.

Site visits, byte readers and aligned word readers need only the
row ID. When the first block fills, convert its entries to u32 in
place. Read each old word before writing the smaller ID. A 64-bit
host then fits 256 IDs in the space for 128 ordinary entries.
A 32-bit host fits 512 in the space for 256. Writers keep the full
word, including the value written. In a split list the last slot
of each chunk is reserved. It can share the final physical word
with an ID. Moves copy initialized entries and this slot separately.

Charge each list against the storage a fresh recording would use.
Sites insert visits in frame order. A fresh reader list appends
in execution order and splits a full block in half. On a 64-bit
host one block holds 128 through 255 readers, two hold 256 through
383, and so on. The edited list may have a different shape. A
shortened list can still use u32 entries next to a list of the
same length that never filled a block. Share a verified position
across adjacent bytes, and read and move each lane using its own
entry width. Check the width before releasing or moving a list.

An unlinked splice can supply the upper block of a split from another
site. Only the storage moves. The recipient determines the entry
width. The search moves forward through the sites. Each new dispatch
pays for eight entries. Skipping a site costs the same as packing
one block.
If a donor is too large, leave it for a later split and allocate
the new block normally.
Skip the site being extended and any pending index. Pack a donor only
when it can give up a whole block and keep a chunked index. Leave one
slot per block for the insertion that triggers a split. The order of
activations and visits stays fixed, so reaching definitions still name
the same rows. Donated blocks count toward live storage until reused
or freed. The region releases any leftovers on exit.

Those borrowed blocks can leave live entries scattered across pages
that would otherwise merge into large free ranges. On the unlinked
32-bit host, publication of a single indexed interval can move the
surviving blocks if a site donated storage. Before rebuilding the reader
lists, use their discarded pages to hold index entries and the addresses
of their descriptors. The directories stay in place. Stop when there
are no more grouped pages or the blocks reach one word per retired row.
Return the old blocks with the table pages, then restore the entries
and release the temporary pages. No index reader runs during the move.
On failure, closing the session releases the restored blocks. Descriptors
still waiting for restoration have null pointers.

The bootstrap Wasm allocator scans free blocks from low addresses to
high ones. For a large interval on an unlinked 32-bit host, group the
detached index chunks by address and release the high ranges first.
One detached chunk holds the list heads until the last release. Drain
the lists before growing any queue and on exit. Guest allocations in
this mode use virtual addresses. Linked hosts keep their release order.

Guest hooks name their operands directly. A serial splice can therefore
defer site insertion until a reaching definition is needed. While the
old sites are indexed, erase the displaced occurrences. Insert pending
rows in execution order through the cursor, stopping at its successor.
That boundary excludes earlier retirements that still precede the old
path. Flush the pending sites before a lookup and on all exit paths,
including a failed match and a trap.

During a splice the ordered index checks the neighbors of the most
recent insertion before searching from the tail. A split moves the
hint with its entry. During replacement a true append leaves the
preceding chunk one entry short of its split threshold and starts the
next chunk with the new entry.

Increasing keys can also accumulate before an old suffix. When the
bounded search finds no room and an interior chunk must split, keep
the new key at the end of the lower chunk if its position is at or
before the midpoint. The next keys can fill the lower chunk without
shifting the old suffix on every insertion. Past the midpoint, make
the new key the first entry of the upper chunk, leaving the long
prefix in place. Both choices preserve order. Middle insertions in
the final chunk and fresh recordings still split in half.

A middle insertion during repair can coexist with the entries it will
replace. A flat set that would double from 16 to 32 slots can first
grow to 24. Filling those slots resumes the original growth schedule.
The same rule applies at each doubling before the full block.

If the chunks fit within the count for a rebuild by appends, compaction
can shrink just the descriptor array and rename entries in place.
More fragmented sets rebuild in order. A chronological set splits at
each half block after its first split. A site orders entries by frame,
so a caller returning from a nested call can fill an earlier chunk,
even in a fresh recording. For a split site with `n` visits, charge at
least `ceil(n / (GenSiteSplit - 1))` blocks and the directory for that
many blocks. Pack further if the excess requires it. Track full blocks
separately from the total payload. Free space in a flat set cannot pay
for a pooled block's header.

Publication compares the storage of the history with what a recording of
the same rows would hold (`gen_excess`). On 64-bit hosts table pages and
full set blocks come from page groups, which return to the allocator only
when they are empty. Unused slots therefore count as excess. So do the
records of the page groups beyond those that a recording would open,
because many small edits leave many single-page groups. When the excess
passes a tenth of the recording's storage plus 3 KiB, publication moves
pages together, merges site blocks, packs the payload or compacts the run.
It measures again after each step. A released block may leave just an
unused slot, so an estimated saving proves nothing.

A dense compaction can end over that budget too. It keeps a set block in
place while its old group is full, and later sets can empty the rest of
the group. `gen_settle_storage` then moves the pages out of groups with
unused slots. If that is not enough, it gives back the spare capacity of
the sets and moves once more. Each step passes over the storage once. The
budget leaves room for the small differences between the measure and a real
recording, so an accepted history stays within 9/8 of a fresh one plus
4 KiB for any program. After every accepted edit the checker verifies the
three conditions behind that limit (`storage_problem` in
`tests/native_generic/check.tower`). The first record has never run a
trim. For that comparison the checker requires identical set costs,
pooled block counts and live bytes in two fresh runs. The sparse test
adds a free row and leaves two empty edge pages on purpose. It verifies
those holes and accounts separately for the row and edge tables, free
row list and pool slack. The live limit always includes those bytes
and uses the dense fresh run as its reference. The session clears the
recording flag before every valid edit, including a no-op or a proposal
that is later cancelled. The checker counts the fresh blocks before
releasing the comparison run, including on unpooled hosts.

A fixed-width load or store needs its previous address when a producer
moves. The row stores both 32-bit halves of the target address in
`access` and `incoming`. Its site supplies the width, with a zero
extent for a fault. A literal keeps its original address. A dynamic
operand reads its producer before updating the byte indexes. Remove
the old effects before reusing `incoming` for a retired run. The
row flag distinguishes a high address from an access record id during
capture, compaction, location lookup and trace hashing. The trace
still includes the address, width and two zero source fields.

An aligned eight-byte load observes all eight bytes together.
It can use one ordered reader set for that word. The 256 byte
slots of each page still hold all writers and the other readers.
The session scans the immutable guest sites for foreign calls
and eight-byte loads before allocating any pages. It reserves
32 more slots per page for word readers unless the scan rules
out eight-byte loads. This width stays fixed until the session
closes. Allocation, retirement, packing and scan costs all use
that width.

Each byte gets its value from its own
preceding writer or initial contents. A changed byte wakes both
sets of readers through that byte's next writer. A lifetime
change includes every word that overlaps the changed interval,
including partial words at either end.

During one pass over changed bytes with the same starting label,
all lanes of a word use the same grouped reader list. Their ranges
start together and can end at different writers. Remember the
furthest end already visited for that word. Visit only the extension
if the next lane reaches further. Include a reader at the final writer
because a copy can read its own destination before writing. Check each
lane's individual list independently. No dispatch or subscription
change may intervene. Start a new range when changing words or passes.

At a join a word reader can keep a written byte live. Capture only
the written bytes visible at the join and compare their exact
values. When a load moves, remove its subscription using its old
address and register it using the new one, even if the bits are
equal. A faulting load has no subscription. The generic checks
change one byte of a loan, cross a page at the join, transfer
an equal address to a different producer and then change both
producers independently.

An Op, Phi or Param with a single reader can keep the consumer id
and serial in `users` and `access`. Two flags distinguish this case
from a fixed-width address or a blocked synchronization. The serial
rejects a reused slot. Check the current operand before waking or
redirecting the reader. A second consumer promotes the first edge
into the ordinary list. Pruning can fold a singleton back into the
row. During compaction, reconstruct readers from live operands and
count a repeated operand of one consumer only once.

Neighboring byte sets often put an access at the same position.
Before deletion, check the chunk, slot and row in each set. A match
at the end of another set can also prove an insertion position when
the last predecessor is the same. Each set supplies its own payload,
capacity and insertion hint. If a check fails, use the ordinary search.
A final key at or above the requested key proves an inclusive upper
bound. Keep the last chunk as a candidate and, inside the chosen chunk,
keep its last entry. This avoids rereading those keys. An empty set
or a larger requested key returns the end position.

Recording and compaction initialize new rows, access records and edges
in their destination slots. The page owns the address. Growing the
directory leaves the page in place. If the live count cannot be added,
the allocator removes the new directory entry and frees that page
before retrying the same slot number.

### Guest thread schedule rules

The generic profile and the Graph and Fast interpreters run guest threads
under the same deterministic rules (SCHED rules):

1. The program starts with one fiber, its entry, running. Fibers are
   cooperative: a fiber runs until one of its thread operations blocks or
   its entry returns. Nothing else yields, and `work_signal_ticket` is a
   plain increment.
2. `work_thread_start(argument, entry)` creates a thread object, whose
   handle it returns, and a fiber. The parent then calls `entry(argument)`
   as an ordinary call. The new fiber runs first, nested inside the parent,
   which stays suspended inside that call. If the child returns without
   blocking, the parent continues after the call. A start that returns null
   (rule 12) creates neither, and the parent does not call the entry.
3. These operations do not block: opening a signal or gate (each gets a
   fresh handle), closing a signal or gate, post, try, gate leave and
   start. Closing a null handle does nothing, for a thread too. These can
   block: a wait on a signal whose count is 0, entering a gate that has a
   holder, and closing (joining) a thread whose entry has not returned.
4. A post makes the first waiter ready if the signal has waiters;
   otherwise the count grows by one. A wait with a positive count takes one
   and continues; otherwise it blocks. A try with a positive count takes
   one and returns 1; otherwise it returns 0. A try never blocks.
5. Entering a free gate makes the caller its holder; otherwise the caller
   blocks. Leaving clears the holder. If there are waiters, the first
   becomes ready and is made the holder at once.
6. When a thread's entry returns, its fiber is done and its thread object
   is marked done. Every fiber blocked closing it becomes ready, in waiter
   order. Closing a done thread continues at once.
7. Waiters of an object, and the ready queue, are first in, first out.
8. When a fiber blocks, it joins the object's waiters. Every parent
   suspended inside a start's entry call becomes ready. These parents go to
   the front of the ready queue, innermost first, ahead of the fibers
   already ready, whose order is kept. A ready parent continues after its
   entry call.
9. When the running fiber has blocked or ended and no parent continues,
   the first ready fiber continues where it stopped. If no fiber is ready
   while the entry has not returned, the run traps with "Every guest thread
   is waiting: the program deadlocks".
10. The program ends when its entry returns. Fibers that are still ready
    or blocked are abandoned.
11. Handles are fresh addresses outside guest memory. Unlinked sessions
    assign them in creation order starting at `0xc0000000` in steps of
    16 bytes. Linked sessions allocate them in the caller. An unknown handle
    faults with "Invalid guest thread, signal or gate handle".
12. At most 127 started threads can be live at once. A thread is live from
    its start until its entry returns.
    - A start while 127 are live returns null and records it as an ordinary
      result, with no trap. A platform `work_thread_start` does the same
      when `pthread_create` fails
      ([Linux threads](../scaffolding/host/work_linux_threads.tower)).
    - Starts succeed again once a live thread returns, so a program can
      start any number of threads one after another.
    - The interpreters and unlinked LLVM host take the lowest free of
      127 worker stacks of 1 MiB. The entry has its own stack. Graph and
      Fast place worker stacks in `[0x88100000, 0x90000000)`. The entry
      frame at each slot's start tells repair when that slot is live.
      The recorder grows backing storage on demand and releases it when
      the run finishes. Later edits read the recorded byte producers.
    - Frame layout and the main stack limit still differ between engines.
      A common slot size alone does not guarantee identical behavior at
      the last byte of a stack.
    - The [thread limit fixture](../scaffolding/tests/whole_program_generic_thread_limit_fixture.tower)
      attempts 130 starts from a 600,000-byte input frame. Each worker
      keeps a local byte in a 64 KiB array across a wait. Without early
      joins, starts 128 through 130 return null. Edits release up to
      three slots before those starts.

### A changed thread schedule

The generic profile runs guest threads as fibers in one deterministic
schedule. A thread operation whose arguments change can change a
scheduling decision: which fiber runs next, whether a wait blocks, or
which waiter a post wakes. The host then runs the new schedule from that
first changed decision as a schedule region. Its rows go before the old
rows. At each later thread event it compares the new fibers and the
synchronization objects that later old rows name with the old run's state
at its thread events. At the first match it retires the old rows up to
that event and compares values as at the join of a changed branch. The
rest of the old run stays reusable.

The comparison requires equal object counts. Opening a signal or gate
appends an object, and closing it leaves its slot in the schedule. If
the old run had no synchronization operations and repair reaches its
first such open, no later state can match the old count of zero. The
host registers the readers of the repaired prefix, retires the old
continuation and executes the new schedule from the open with the main
fiber. It needs no index of old events in this case. A thread start can
return null, so it still uses the ordinary comparison. A step limit on
the open itself still stops execution before creating the object.

Conversely, suppose the first old row to replace opens a signal or
gate successfully. Every possible old match then has at least one
more object than the kept prefix. Until the new schedule adds an
object, the unlinked host can wait to build the old event index.
For at least 2,048 pending rows with no wide values or earlier
retirements it also records the operands and delays their reverse
reader links. It installs those links before the first possible
comparison.

For an intact old run with a running fiber, the unlinked host can also
defer the index when the first row is an ordinary operation. It counts
the synchronizations in the kept prefix and subtracts them from the
live total before inserting any replacement rows. A new activation has
no old match. In Graph and Fast every enclosing call of an old
operation must have existed at the region boundary, including in
a worker. Skip the search inside a newly created call and resume it
when the fiber returns to an old activation.

In the LLVM host only an old visit in the same activation at or
after the replacement boundary can match. The site index orders
visits by activation and then by occurrence. Test the first and
last keys. If a parent and a child bracket the probe, look up the
first key at or above the boundary in the requested activation.
A later activation there proves absence. Search forward from the
first chunk, doubling the distance until the key is bracketed. A
possible hit still requires the ordinary state comparison.

Both the object count and the fiber count can only grow. A recorded
synchronization can add at most one of each. An old state with either
count below the new one cannot match this or any later new event.
Derive the next state from the old operation and omit the impossible
candidate from the index. If even the remaining synchronizations cannot
close the gap, stop searching and keep the exact pending row count for
the step limit.

While both counts agree, an event at another site or in another
activation cannot match the current probe. It may still be the first
match for a later probe. Keep its fiber key and, if enough Sync events
remain to name all handles, its object key. The latter uses the unused
`incoming` word of a Sync, Join or Return. A Spawn call keeps its
return link. Once the index knows the last uses, it selects the right
key for each event in occurrence order.

At the first possible match, compare the full state when any old
synchronization remains. Otherwise no later event can name an object,
so use the ordinary last-use comparison. An exact match ends the
search immediately. At the first uncertainty build the ordinary
index, counting each derived transition once. The
[schedule checks](../scaffolding/tests/native_generic/check.tower)
shift a close past a post. A dead signal count allows an immediate
join. With a later observer, the next post must still find the
earlier one through either kind of key.

When an open rules out every old match during adoption, the host first
installs readers for the interrupted splice. It can delay links for the
rest of the replacement if the displaced tail occupies one intact
interval of at least 2,048 rows. The live and retired counts must cover
all occupied rows and the wide value arena must be empty. Inserting
new rows can change the old labels. Keep the list of retired runs
until the schedule ends. If the sweep bound holds and no more work can
change the run, use the final labels to identify the retired interval.
Otherwise install the delayed readers and retain the list.

If the schedule ends without such a comparison, one intact retirement
through the tail can let the preview build the reader index once for
all survivors. The replacement precedes the old tail. If the earliest
queued row is in that tail, every queued row has retired. A paused
read after the decision also has no surviving observation there.
A live queued row, a trap, a pending splice or an unsettled heap still
requires the ordinary reader links before propagation resumes.

In the unlinked LLVM host a signal's permit count can change without
changing which fiber runs. At the immediate post-dominator the host
first searches for an exact match, including shifted occurrences. If
only permit counts of signals with no waiters differ, the control-flow
region ends there. The host compares the usual live-ins and written
bytes and sends the old and new counts to the next use of each affected
signal in occurrence order. A successful try can return the same bit
while the counts still differ. Its ordinary readers then stay idle,
and the count change continues to the next signal use.

Equal counts or the last use end that propagation. Changing a handle
or encountering a wait that blocks on either path returns control to
the ordinary scheduler at the affected operation. It derives the edited
prefix from the thread operations and applies outstanding differences
to the old side when comparing candidates. The
[wait fixture](../scaffolding/tests/whole_program_generic_permit_wait_fixture.tower)
changes two counts while a worker waits and changes whether the caller
must wait for that worker's post.

In the [threads fixture](../scaffolding/tests/whole_program_generic_threads_fixture.tower)
every revision rejoins the old schedule. Adding a worker before the
others still reruns most of the program, because each later worker's
weight and first-entry flag depend on how many workers came before it.

The Graph and Fast interpreters run the same schedule and keep no copy
of it. As the LLVM host does, they derive the schedule at a position from
history. Replaying the thread operations before it in order, with their
recorded handles and results, gives every fiber's state and every
synchronization object. A thread starts at its spawn row. Its entry has
returned when a row of another fiber follows its rows, because a running
fiber stops only at its own thread operations or by returning. A fiber
that is not running waits after its last thread operation. Its frames are
rebuilt from history after that row when the schedule first runs it
again. A changed decision whose arm reaches a thread operation starts its
schedule region at the decision. The decision's fiber rebuilds its frames
there, and every other fiber resumes after its last thread operation. A
changed thread operation or callee starts the region at its call. The
interpreter checks whether an arm can reach a thread operation before
running it, including through recursive calls. This check follows the
selected successor up to the checked join. For example, removing an
early return can make a signal after the `if` reachable. Starting the
schedule at the decision lets the interpreter execute the intervening
work once. The old rows stay live while the region runs.

Graph and Fast can rule out a new thread operation at a call site
absent from the old run. A 64-bit mask uses the low six bits of the
call's source offset. Set the bit when recording a call or publishing a
new occurrence. Preserve it across copies and compaction. Never clear
a bit on retirement because other calls can share it. A clear bit
excludes that site. For a set bit, look up the checked call node in
a table of published synchronization sites. An absent node or a
known last visit at or before the boundary excludes a match.
When retiring the last known visit leaves earlier visits, keep the
count and mark the last visit unknown. A missing table or unknown
last visit leaves the ordinary search available.

For a single visit, a different frame rules it out. For any number
of visits, test the recorded result only if one row represents every
remaining visit. Compare operation, result and projected operand
value. Different producers can give the same input. Keep one
exception by row ID. It no longer matters once the join boundary
passes it. For several different results, remember where a run of
equal visits at the end begins. Its representative is the last visit.
A different append leaves the previous last visit as the boundary.
An insertion inside the run with a different result moves the
boundary up to that insertion. Compare occurrence order, even for
new rows inserted before older ones. Only use this proof after
passing the boundary. Keep the preceding disagreement too. If the
last disagreement retires, the earlier one still bounds the run.
A changed operand, a missing representative or a lost boundary can
invalidate the proof. Remap all retained IDs during compaction.

Even if later visits disagree, the current frame can identify
the only eligible old operation. In Graph the prior count must
select a live call in a prefix with no holes, with its own sync
operation immediately following at the same node. Require a live
call at the end of the group so the count matters at every
candidate. In Fast require a unique direct child guard at the
right depth and instruction under the same parent, and a unique
operation there. Check at most 512 child records for this proof.
Use only an old visit beyond the search boundary. Exclude it only
when the scheduler cannot give its recorded result on its old
input. If any check is inconclusive, use the ordinary search and
compare the full state.

Find parent and child groups by increasing guard ID. The distance
in groups cannot exceed the difference in IDs, so a search near
the end can exclude earlier groups. For a fixed early guard,
double the probe from the front until it brackets the key. This
bounds the search even when more unrelated guards follow it.

At a root thread start, the caller and the worker entry share a
source node and have no parent invocation. Count calls to start
separately from worker entries. A failed start has no entry.
Keep the same grouping when inserting, retiring and compacting
calls. When restoring a frame, count only its own calls.

When a decision changes the schedule, derive prior call counts for
the current Graph frame as well as its callers. The next repeated
call must have the same ordinal it would have in a fresh run. A
zero-byte Graph frame has no lifetime record. Derive its base from
the caller's stack end. For a suspended fiber, follow those calls
back to the nearest nonempty frame or the entry.

A newly activated row can represent later visits in the same edit.
Its ID must exceed the prior history's row count, its activation must
be published, and both input producers must still pass the change
checks. Consult the interpreter before changing any counts, handles
or runnable fibers. If the current scheduler cannot give that result
on the old input, exclude the site. A zero thread start can also
mean an invalid entry. Leave that and any uncertain result to the
full search. A possible return value still requires a matching
invocation, live inputs and complete scheduler state.

To compare the calls that each frame made up to the proposed join,
use the existing order by invocation, node and occurrence. Keep the
exclusive end of each group with the same invocation and node.
A forward search over groups finds the first relevant site. Count
calls through the boundary, skipping the remaining visits of that
site. When counts differ, a later live call there rules out the
join. Test the last occurrence first, then probe from both ends if
it is dormant. Use pending toggles in both checks. A completely
dormant group can still require checking every visit. If the group
table cannot be allocated, use singleton ranges of the same order.

At the first possible match, Graph and Fast derive the old schedule in
occurrence order. Before
each eligible old operation, they compare a hash of the scheduler state
and each fiber's position. If the hashes agree, they compare the
derived state directly and stop at the first safe rejoin. The search
keeps pairs of row IDs and hashes for earlier candidates. Only a miss
needs the complete index. Once the search accounts for every published
thread operation, it can leave the following ordinary rows untouched.
Count a published operation awaiting retirement in the prefix without
applying it to the new schedule. Pending creations and operations
already retired in bulk do not count. A second decision in the same
edit can then stop after the final old thread operation. The
[Graph and Fast test](../scaffolding/tests/temporal_opcode_graph_test.tower)
removes one balanced signal pair and inserts another before a long
loop. It verifies the two rejoins, fresh results and the inspection
bound with and without compaction. Later probes use the index in occurrence
order and derive the old state again for each exact comparison. A
failed proof of reader coverage excludes that row from later searches.

A fiber that ran in the region compares its frames with the old frames
rebuilt from history, pairing saved values and decisions. A fiber that
has not run in the region must wait after the same row. A match also
needs the old rows it would retire to reach later rows only through those
pairs and through memory. The region then retires the old rows up to the
match, places its own rows before them, and moves the later readers of
each paired value and the rows under each paired decision to the new
producers. A region without a match retires every old row after its start
when it reaches the end of the program. In the threads fixture and the
[round-robin fixture](../scaffolding/tests/whole_program_thread_rounds_fixture.tower),
an edit that keeps the set of workers can rejoin. Adding or removing a worker
changes the fibers and objects every later state holds, so no old state
matches and the region runs to the end of the program.

The LLVM host can rule out a match before building the schedule index
when a replacement opens a signal or gate. Each object needs a recorded
open or thread start. Closing it retains its slot. If the kept prefix
already accounts for every possible creator in the complete site lists,
the new object count exceeds every old count. Failed starts count toward
the upper bound. A new thread start alone cannot prove a new object
exists because it can hit the thread limit. This test excludes linked
guests and deferred site entries. The replacement still executes under
the ordinary step limit.

The LLVM host can wait for a possible match before building the index.
This requires an unlinked guest, a running fiber and an old suffix
immediately after the common prefix. A decision with a join can use it
when its first operation transfers control to the scheduler. Count only
live rows in the prefix. Subtracting them from the live row count gives
the exact pending count for the step limit, even after retirements. If the
first old row opened a signal or gate, every possible match includes
that slot, even after a close. Wait until the replacement creates
another object.

When the first old event has the same site and activation, compare
the schedule there before visiting later events. Check every object
because its last use is still unknown. Equal states rejoin immediately.
If a signal count differs, a later use can make that difference
observable. If the immediate join cannot account for those later uses,
build the ordinary index using the transition just computed for its
first event. The [first event tests](../scaffolding/tests/native_generic/check.tower)
exercise a close followed by an open at the step limit, a changed count
with and without a later use, and an equal post followed by 2,048 rows.

For a unique join in the entry frame, the LLVM host can derive the
old signal count directly from recorded visits. This requires one
running entry, one signal, no waiters and complete site lists. The
first and last visits of each site must establish which lists lie
entirely between the boundary and the join. The host merges up to two
lists of posts, waits or tries by current label. It checks the handle
and recorded result at every step and counts other intervening joins
for the event position. For example, a failed try followed by a post
leaves one permit even though the two operations occur equally often.

For one post site and one take site, the host can instead use two
counts. During execution it counts a successful take only when
there is a preceding unconsumed post in the pair. The counts must
cover every visit to both sites, including all attempts, and the
entire lists must lie inside the interval. Then no prefix can run
out of permits, even starting at zero. Check overflow before adding
the difference. A missed try, a take that needed an earlier permit,
or a site that also runs after the join defeats this proof. Sync
retirement, a changed result or a trap invalidates the counts.
Replacement visits have their own counts until indexing finishes.

When a later operation explicitly uses that signal, different counts
rule out a match at the unique join. Leave the old cursor in place
for the next probe. At the immediate control-flow join the permit
difference can still propagate to later operations.

When this is the only old visit to that join, no later occurrence
can give a better match. For up to 32 remaining synchronization
operations the host can enumerate later uses from the site lists.
It requires distinct live uses covering the entire remaining count.
This matters when the site spans multiple activations. A caller can
have a later use hidden behind an earlier one in the callee.

For a longer schedule a site in one activation can supply an ordered
stream of uses of one handle. The host compares each new use with
another indexed member. Different handles, a blocked or faulting use,
or incomplete evidence mark the site as ambiguous. The mark survives
retirement and compaction. Sites sharing a bit can lose this shortcut.
The host can enumerate up to 32 later uses of an ambiguous site in
one activation, or inspect a short list in full across activations.
Unaccounted uses, later opens, faults and blocks require the ordinary
search. No location within a movable chunk survives a dispatch.

A synchronization that hits the step limit has no decoded handle.
Until the host can account for every such row it cannot use the
counts or last uses to exclude a reader. When the final undecoded
row retires, invalidate the old last uses. Counts include intervening
insertions, so skipped removals can only keep extra handles in the
search. The existing walk over survivors rebuilds both counts and
last uses and checks how many operations still lack a handle. The
[recovery tests](../scaffolding/tests/native_generic/check.tower)
shorten a stopped run, then remove an earlier post and check that the
surviving try and its reader both change.

Compare the state of every object still used after the join before
propagating a permit difference. The last use of each handle follows
from the ends of its streams. Queue the earliest affected use across
all streams. After it runs, seek the next use by activation and label
only while a permit difference remains. A try can wake its reader
and end propagation at that operation. A new scheduling decision
derives its own state and can retire an outstanding reader.

The [signal tests](../scaffolding/tests/native_generic/check.tower)
exercise insertion, deletion, cancellation, a later exact match,
up to 16,384 unrelated rows or later uses, mixed handles in the
prefix, colliding handle slots and permits interrupted by a second
decision. A hidden caller use, an interior blocking wait, a later
open, a fault and a recording limit check the ordinary search.

Building the schedule index can still require a walk of the old suffix
in both engines. The LLVM host indexes old thread operations and
potential joins in occurrence order. It derives the schedule from
those operations, without saving a copy at the start of the region.
For an unlinked guest, the number of opened objects determines the
handles in order. When every object is still named after an old event,
the lookup key includes their counts, owners, waiters, kinds and
completion states. Other events use the fiber key alone, since a dead
object may differ at a valid join. Linked guests also use the fiber key.
The host merges both candidate lists in old occurrence order, compares
the states exactly and takes the first match. Consulting an earlier
candidate in that index only reconstructs old scheduler state. The
running guest stays at the new event.
The [permit count fixture](../scaffolding/tests/whole_program_generic_schedule_permits_fixture.tower)
exercises repeated visits to the same sites with different signal counts,
including a second signal with an unchanged count.
The [multiple signal fixture](../scaffolding/tests/whole_program_generic_multiple_signals_fixture.tower)
alternates two handles at a single site and keeps using the second
after the first closes. Both Linux and Wasm compare these single-fiber
cases against ordinary platform signals as well as fresh recordings.
Finding a match at a cost independent of suffix length remains open.

An allocation that switches between failure and success, a reallocation
that switches between moving and staying in place, and a free whose target
changes are decisions whose outcome is a value. The allocator layout
replay retires or creates the birth, copy lanes and death each outcome
records, and places every later block from that birth on.

### A trap ends the live history

The trapping occurrence records the message and offset. Only writes
before the trap contribute to output. An edit that introduces a trap
retires the rest of the old run. When another edit changes the decision
that led to the trap, the new path executes from that decision. The
engine records the operations it reaches beyond the old stop.

The control-flow graph keeps the successor of an explicit `trap(...)`
so a branch that avoids the trap can still find its join. In the generic
LLVM guest, `tower_generic_trap_v2` ends the run and returns zero, which
makes the guest return before taking that edge. Graph and Fast set the
recording limit to the trapping row before the next guest operation.

The [trap fixture](../scaffolding/tests/whole_program_generic_trap_tail_fixture.tower)
traps on `!` in the input loop and on `?` in a helper. Editing `L!x`
to `Lax` reaches a 40,000-iteration loop. Restoring the trap removes
those occurrences. The [differential test](../scaffolding/tests/native_generic/check.tower)
compares the result, occurrence counts, semantic trace and retained
bytes with a fresh recording after each edit.

The checker walks both histories in order. It hashes each live row
at its recorded call depth, following frame links when the activation
changes. A cancelled compiler expansion can exceed the Wasm32 address
space when both histories are live. For an expected recording limit
before any output, the checker can run the fresh guest first, verify
its reads and stop, and retain its metrics and one hash per occurrence.
It checks the candidate against that sequence before and after collection.
Only the checker reads the saved hashes. Schedule comparisons still
require both histories.

The same fixture traps on `~` with an input-dependent offset. A change
from `0~` to `1~` keeps the trap live and updates its recorded result.
Graph and Fast use the second operand. The generic LLVM guest passes
the producers of both the message pointer and offset to the trap hook.
The message is read from guest memory through its terminating zero.
The accepted text stays live while a candidate owns its new message.
Changing the message bytes can therefore change the trap even when
the pointer stays equal.
The `AA0~`, `AA1~`, `AB1~`, `CB1~` sequence switches between equal
bytes, edits the new source, then edits the displaced one.

### Resume entries in large functions

Rebuild the host and the instrumented guest together. The generated
site table exports `tower_generic_sites_v4`. The new layout includes
operand recipes for interrupted assignments. A mismatched pair fails
at native link time or at Wasm instantiation.

For a shifted input, the LLVM host keeps the first read if its bytes and
count still match. When the old run observed EOF or read past the new
end, a later observation must change. The host can seek a rejoin from
the next read even when repeated bytes still match at their old positions.
If the old run stopped early, the edit may be entirely unobserved.
The host checks the input observations before dispatching guest work.
An unsuccessful read on another stream observes no stdin bytes. Its
argument dependencies stay live, and a fault can still depend on the
available count. Search the ordered index by each chunk's last key so
a match inside the first chunk needs no probe beyond it.

A failed read records the cursor it saw. An earlier read can widen,
queue the failed read, and change a branch that removes it before
it runs. The branch or schedule join must compare against the
position on the displaced read. Looking back to the earlier read
would see its new end twice and leave the next byte stale. In the
[mixed read fixture](../scaffolding/tests/native_generic/mixed_reads.tower),
changing `FBxyz` to `FAxyz` removes the failed read. The last output
byte must change from `y` to `z` and return to `y` on undo.

For an ordinary length change outside a splice rerun, the unlinked
single-threaded host can queue the first changed observation and keep
the next read's row ID. Earlier decisions can replace those reads.
Before the queue reaches that row or empties, the host looks up its
current label and queues the remaining changed observations in order.
This happens before heap placement and step-limit checks use the queue
head. The [mixed-read test](../scaffolding/tests/native_generic/check.tower)
changes `abxy` to `acxz1`. The first field stays equal, the second
changes and EOF moves. It checks cancellation, publication and undo.

At the start of a splice rerun, find the effective end of the last
successful read in the kept prefix. A previous edit to its request
may have changed that end. The rerun appends reads in occurrence
order. Advance the cursor by the number of bytes each read delivers.
Failed and empty reads leave it unchanged. Relabeling preserves this
order. A rejoin or transfer to the scheduler ends the rerun before
the host shifts any remaining reads.

During a splice rerun the cursor can still be inside the inserted
bytes. Only a continuation past the last old read can match there.
The first old visit to a site in the current activation keeps its
position relative to that read. A failed lookup therefore applies
until the cursor reaches the end of the insertion. From that point
each distinct mapped cursor gets its own search.

Finding a read that ends at the mapped position also locates the next
read in the index. If that next read is at or after the proposed join,
the position still matches. If it occurs earlier and consumes bytes,
the position has already changed. Only an earlier failed or empty read
requires another bounded search for a consuming read before the join.
A mapped cursor can still be inside the file when the old run stopped
reading before that byte. After a miss in the first chunk, compare the
cursor with the last retained read's end, including any position shift.
Old read ends never decrease. If the last one falls short, no number
of intervening empty reads can supply that cursor. The same check
can prove that the cursor stayed put between a read and a later
back edge. If the last chunk starts below the target and ends at or
above it, no earlier read could have reached that position. Search
inside that chunk, counting an advance only if it precedes the candidate.
A byte consumed after the back edge leaves the match valid.
The [read tests](../scaffolding/tests/native_generic/check.tower)
check one chunk probe for an adjacent match, two for a missing cursor
and three for the back edge after a long stretch of empty reads.

After a rejoin moves the remaining reads, their positions refer to the
edited input. A later change in request width can move the cursor again.
The host searches forward from the next retained read in those edited
coordinates. If the read that triggered the search survives the join,
the host checks its current count and destination against the recorded
access. A difference puts the read back in the ordinary work queue.
When a new thread operation takes over, the scheduler can use the
already matched bytes without indexing the old input at edited offsets.

The splice lookup starts at the first eligible chunk of occurrences.
It doubles the distance searched until it brackets the desired input
position, then bisects that interval. The number of probes depends on
the position of the match, independent of how many chunks follow it.

Checking a cursor also looks up its displacement. Shift boundaries
are stored in descending occurrence order. Probe from both ends,
doubling the distance until the first boundary at or before the read
is bracketed. Then bisect that range. This keeps the lookup near
either end short, even when the first read in the final chunk has
another shift after it. The read tests count these comparisons
separately from the outer chunk probes.

Input copying, settling shifts and updating output ranges have separate
costs. This lookup does not cover the thread schedule index.

A corrected memory fault resumes at the faulting effect. The compiler splits the block
before a resumable effect so earlier loads and computations keep their
recorded producers. The host checks the first hook's site, activation
and whether it starts a call or publishes the result of one,
including when the read immediately rejoins. The hook performs the
access once. Calls into guest functions and syncs have a separate
continuation after the call. On a step limit the terminal row has no
effect. It can identify a read site without having observed an input
position. If an earlier region shrinks, enter the interrupted instruction
before its hook. A decision that already ran and chose a
new successor resumes at the terminator instead.

When a limit interrupts [parallel Phis or parameters](../scaffolding/tests/native_generic/resume_group.tower),
the host resolves the remaining assignments before entering the next
block. Each Phi records which predecessor led to this visit. Siblings
use the first Phi's predecessor order and the definitions reaching the
start of the group. This preserves both prior values when two loop
variables swap. Parameters use their callers' recorded operands.
`tower_generic_moves_v1` supplies Phi producer sites and typed literals.

A repair enters an instrumented function through one restore block. The
block loads every value that is live at some resume block of the function
from a fixed slot in the host's transfer buffer, then switches to the
requested block. The host fills only the values live at that block, from
the block's bit mask in `tower_generic_livemasks_v1`, and leaves the other
slots zero. One restore sequence serves all the resume blocks. The
compiler counts both value slots and producer slots. When the product
of the slot count and the number of resume targets exceeds 32,768, it
keeps the slots in memory. Promotion can introduce a phi per slot at
each target even when the live masks are sparse. The threshold leaves
room for ordinary Wasm locals and multiword values. Larger functions
still need stack and local-limit checks on each target.

In the earlier Intgine trial, `update_gameplay_world` had 4,430 resume blocks
and about 330 live values at each. A per-block load sequence made the
instrumented module 305 MB of bitcode, and `llc` ran out of memory. With
the restore block the module is 32.6 MB, and the crude port's recorded
scene and interval game build and pass.

### Foreign calls that take guest memory

Guest memory is virtual in this profile, so a foreign function cannot
dereference a guest pointer. A call that passes or returns a pointer compiles
when the declaration carries a
[`ForeignAccess`](../scaffolding/library/foreign_access.tower) attribute:

```tower
[foreign_access(foreign_counted(1, 2, 1), foreign_counted(0, 2, 1))]
extern fn mirror(dest: u8*, source: u8*, length: usize): void;
[foreign_returning_within(foreign_reads(foreign_text(0)), 0)]
extern fn find(text: u8*, byte: i32): u8*;
```

A range names a pointer parameter and its extent: a fixed byte count, a
count parameter times an element size, or elements through the first
all-zero one. The call becomes one effect row. The host copies the read
range and the write range into host buffers, calls the function through
the module's evaluator with the buffers in place of the guest pointers,
and records the written bytes as the row's effect. The row reads both
ranges, so bytes the function leaves alone keep their values, and a later
edit to any byte in either range or to an argument calls it again. A
returned pointer must be null or lie within the named parameter's range,
and it maps back to the guest address. A parameter named by both ranges
gets one buffer. Ranges of different parameters must not overlap.
For a zero-byte range the function can still distinguish a null pointer
from a non-null pointer. The host preserves that distinction, including
when one parameter names both the read and the write range.

If a terminated range reaches the allocation boundary without a zero,
the call faults before publishing any writes. The readable prefix
stays subscribed to its producers. Inserting a zero in that prefix
can make the same call succeed on the next edit.

Without a contract, a call that passes guest memory or returns a pointer
is a compile-time error. A contract covers at most three arguments, one
read range and one written range, and a scalar or pointer result. The
function must not call back into the guest. The
[foreign fixture](../scaffolding/tests/native_generic/foreign_fixture.tower)
matches fresh recordings and the uninstrumented module on x86_64 and wasm32.

### Proposal for calls that observe the outside world

`ForeignAccess` describes guest memory. It cannot say whether another
call will send a second message or which pixels a device will read.
Keep that knowledge in the module that owns the external interface.
A declaration could name an ordinary Tower function to decide what to
do for this invocation. The following is a proposed contract.

* Give the function the checked arguments, a way to read tracked inputs,
  and the prior observation if this invocation has one. A newly inserted
  call has none. Two adjacent equal calls can mean two separate events.
  Use the same occurrence matching rules as the surrounding program.
* Track the decision's own reads. Include the provider and its version,
  the active capabilities and any external revisions it observes. A
  clock can expose a tick as an input. A revision can prompt a comparison,
  but a changed revision alone says nothing about which bytes changed.
* Reuse an observation only with evidence that it still applies. Otherwise
  obtain a new observation or prepare a description of the effect. Compare
  return bits, mapped pointers, written bytes and terminal behavior.
  Transfer readers even when all results compare equal.
* Keep proposed effects private until acceptance. Publish them in program
  order. Cancellation must leave the accepted world alone. If a reply
  requires an irreversible action, the provider needs a preview protocol
  or the action needs an explicit commit boundary. Retrying an external
  request after losing its reply needs cooperation from the endpoint.

For example, the [device API](../scaffolding/library/graphics/gpu_device.tower)
copies uploads when called. Even an upload made **after** a readback was
requested can supply its bytes at the next submission. Resolve dependencies
in the device's visibility order. Describe an upload by the logical
allocation and its generation, rectangle, format and source rows. For an
RGBA8 upload each row reads four bytes per pixel, excluding stride padding.
Resolve overlaps to the last visible writer of each span. A replacement
allocation at the same address starts a new lifetime.

Suppose two uploads cover the same texel with identical data. Inserting
the second changes which writer supplies that texel. Editing the first
should now leave the reader alone. Editing the second should wake it.
Removing the second exposes the first writer's current bytes. Keep enough
information to do this even when the original device storage is gone.

A clear that defines every byte can cut the need for earlier contents.
Blending, filtered samples and partial coverage can keep them live.
Retain persistent outputs that later frames actually read. A provider
can recycle storage once all its device users have finished. A discarded
value alone gives no such permission. See the [Vulkan synchronization
rules](https://docs.vulkan.org/spec/latest/chapters/synchronization.html)
and [image lifetime rules](https://docs.vulkan.org/spec/latest/chapters/resources.html).
The [upload path](../scaffolding/library/graphics/vulkan/device/uploads.tower)
can submit work while making room for more data. Speculative writes to
an accepted texture must stay outside that path until publication.

A shader with a proven input footprint can use the same relation to
select affected invocations. With dynamic indexing, record the actual
accesses or use general repair. A barrier alone cannot tell which bytes
an invocation read, whether a result converged, or whether replaying one
lane independently preserves the workgroup's behavior.

#### External call decisions

Keep the decision at the provider. A proposed declaration could name
a Tower function for cases where static access information is
insufficient. Its own computation must be deterministic over tracked
observations. Have it return an observation or a description of work
to publish. Running the decision must itself be safe during preview.

| Question for the provider | Required behavior |
| --- | --- |
| What identifies this call? | Match the ordered occurrence, provider version and relevant capabilities. An insertion starts without a previous answer. A shifted match needs the correct producers and observed inputs. |
| What might have changed? | Track argument bits, ranges reached through pointers, resource generations, observed absence, read counts, EOF, errors and explicit external events. Define how a change reaches Temporal, including changes with no argument edit. |
| Is the answer still valid? | Reuse only with a valid observation for this invocation. Otherwise reobserve safely. Validate observations again before publication if the resource can change during preview. |
| Which consumers change? | Compare result bits, pointer mapping, every byte either path wrote, failure and ordered effects. Transfer readers on equality, including a change of resource with identical contents. |
| What if the call is moved or removed? | Reconcile order and retire obsolete subscriptions. Remove a pending effect before it is sent. Undo of an already visible effect requires an explicit supported operation. |
| What can happen during preview? | Keep speculative writes private. Cancel or drain pending work, reject stale completions and release borrows after the last user. Accepted state remains usable. |
| Who publishes and retries? | The coordinator publishes in order. For an irreversible operation, distinguish a new occurrence from a retry of the same accepted request. After a lost reply, use the provider's receipt or retry protocol. Expose an unknown outcome when it cannot be resolved. Never send again on the assumption that the first attempt failed. |

A provider can learn what it read while computing the answer. In the
[checklist experiment](journal/2026-12-31.md#refresh-an-external-read-when-its-answer-stays-equal),
a provider inspected three bytes of `[5,6,6,5]` and four of
`[5,6,8,5]`. Both answers were true. Its new observation had to
include the last byte, since changing that byte to 7 would now make
the answer false. Refresh the dependency even when nobody needs
to recompute from the answer. This trial used a trusted provider
that always read a contiguous prefix. Dynamic sparse reads need
their own exact description.

For example, a file read can observe an exact range and EOF. A missing
file becoming present must wake a reader of that absence. A clock
observation can depend on a specified tick. Presenting a frame consumes
an ordered submission even when its pixels match. An undeclared external
effect needs a model before speculative execution can be supported.

The first provider test should count decisions, actual observations
and publications separately. Exercise a changed resource behind an
unchanged handle, equal bytes from a new owner, duplicate insertions,
a missing resource appearing, cancellation before submission, a late
completion after cancellation, a lost reply and a retry. Compare the
accepted effect log to a fresh run against the same controlled provider
inputs. Never repeat a real irreversible effect to construct an oracle.

## Direction: typed repair blocks

Compile repair from the checked operations of the original function. A static
site identifies the code to execute. A dynamic occurrence identifies a
particular call and loop visit, the producers of its live inputs, and storage
for its results. The original activation may have returned before an edit.

LLVM emits a repair entry for the instrumented module. Large modules can
split the implementation into region functions. Each supported scalar site
has a basic block that reads its operands by address and stores the result
using the original LLVM type. A wrapping `u32` add stores 32 bits. An `f32`
multiply uses the compiled floating-point operation.

Some targets lower strict arithmetic and conversions to calls. The repair
block clones the checked call and binds its one or two data operands.
The operation, widths and signedness stay constant. The raw bits cross
the existing numeric runtime ABI in 64-bit words. This representation
does not determine the type of the guest expression. Ordered effects
such as printing need separate write records. In Graph, only the address
operand of a load needs a pointer-width conversion when recording a value.

A generated block loads its live-ins through slot addresses. Slot zero
points at a caller-owned destination. Before storing the result the block
checks the capacity and reports its exact target size through a `usize*`.
Zero signals rejection. On Wasm32 the capacity and the size each use 32 bits.
The scalar adapter uses one word on the stack for the whole linked run.
Every admitted scalar fits that word, so binding an occurrence takes time
proportional to its operand count regardless of the size of the history.

### Generic retained value storage

A whole aggregate has a target-sized span in the history. An edit compares
the complete result, stages changed bytes in a private buffer and wakes its
whole-value consumers. Publication copies into the existing span after the
coordinator validates the ticket. Closing a candidate frees its overlay.
Graph history copies include the live bytes. The target type of a recorded
SSA site fixes its length throughout the session.

The native recorder can represent an aggregate `select` with a scalar
predicate, previously recorded arms, zero constants and constant data
vectors. Only the selected arm and predicate have active use edges. A
predicate flip rebinds the active edge even when the bytes converge.
Unresolved dynamic operands fail recording. The host boundary test uses
a 12-byte Tower result and a hand-written callback.

Generated LLVM repair blocks retain the pair returned by integer overflow
intrinsics. A scalar `extractvalue` edge names its producer and the byte
range computed from the target layout. An edit that changes the low product
alone leaves the overflow read and its consumers reusable. The coordinator
reserves the destination before binding operands, since growth may move
the provisional buffer. Recycling the candidate retains its capacity and
resets the used length. New loop visits own their provisional bytes until
discard or publication into the session.

LLVM can freeze a pair before extracting a single field, as in the
compiler's buffer growth check. When that extraction is the only user,
the recorder projects the field and freezes its scalar value at the
original freeze site. Extracting the flag in a loop then observes the
same choice on each visit. This transformation leaves shared aggregate
freezes alone. Multiple observations must agree on the chosen value.

The native and Wasm differential tests cover a generated 16-byte product
and flag, an undersized destination, cancellation, inserted iterations,
undo and output attribution. General aggregate loads, stores and phi
transfers, aggregate selects in new paths and broader deferred arms still
need coverage.

### Restart and rejoin in a generated helper

The compiler supplies code for a static repair site. The runtime supplies the
specific call or loop visit, its live typed operands, and the revision being
repaired. Several sites can be labels in one generated function: the digest's
byte-update entry and former loop-exit entry do not require two functions.
Keep a result that can change after return in typed storage owned by the
retained call occurrence. A temporary used only within one ready block can
stay in a register. Neither choice changes the source function's signature.

Restart when an observed input changes. Rejoin an old continuation only in the
matching call and loop interval, with the right reaching producers for the
values and memory ranges it consumes. At EOF, a new read may now supply the
same zero count as the old read. Equality can spare the comparison's users;
it cannot spare moving the dependency to the new read. An edit of that read
must wake the comparison, and an edit of the displaced read alone must not.
If the match cannot be established, continue the new path. Retire displaced
visits and their writes; do not skip pending effects at a matching code label.

Keep the unit of storage independent of the unit of execution. A straight-line
visit could share one header, with a static ordinal for each operation. Each
operation still has its own consumers and write identity. Sharing a header is
not a reason to run the add after `(x & 1)` converges. Likewise a batch of
ready entries can run serially in one helper; running them concurrently also
requires independent memory accesses, lifetimes and observable effects.

See the [research notes and experiment order](temporal-opcode-research-journal.md#replay-experiments-from-self-adjusting-machines-psac-and-dc).

### Choosing and entering a block

Walk each lowered function's control flow and producer-to-consumer edges.
Start with pure operations in one basic block. Follow a producer to its sole
consumer when both run on the same path and all the consumer's other inputs
are ready. At a fork, join, backedge, call, uncertain alias or ordered effect,
keep an independently schedulable entry unless the same facts can be
established there. Known control flow identifies candidate sites. Retained
value, memory, control and effect dependencies identify which visits are ready
after this edit. An uncertain proof leaves the sites separately schedulable.

| Expression | Consequence for generated code |
| --- | --- |
| `(((x + 17) ^ 165) * 33) ^ 90` for wrapping `u32` | Each operation is one-to-one in its changing input, including multiplication by the odd constant. With a single user at each step, a changed `x` reaches all four operations. They can run in one block. |
| `(x & 1) + 10` | Check the mask before advancing. Editing `3` to `5` leaves the mask at `1` and executes zero adds. |
| `(a + b) * (c - d)` | Changing `b` can reach the multiply with its retained right operand. The independent subtraction stays reusable. |

Use one generated repair entry to drain ready occurrences. Branch on the
static site once on entry to a chain. A proven ready successor can be reached
by a direct branch. LLVM can lower the selection to branches or a jump table.
Wasm can express it with structured branches and `br_table`.

The [backend pipeline](../scaffolding/backend/pipeline.tower) still
selects two lowerings. In the [recorded-shape lowering](../scaffolding/backend/native_opcodes.tower),
`native_plan_repair_links` walks SSA uses before inserting recorder
calls. It scans backwards for scalar runs in a basic block. A select
can occur inside a run. Loads, stores, ordinary calls and terminators
end it. A producer can branch to its sole scalar consumer even when
the consumer uses the result twice. For a nonadjacent pair the compiler
also checks for competing users of the producer's inputs. The two
sites must belong to the same generated repair region.

In the [typed fixture](../scaffolding/tests/whole_program_typed_blocks_fixture.tower)
the integer add feeds both operands of `next * next` across an independent
float calculation. After each result, the [host](../scaffolding/host/native_opcode_session.tower)
checks convergence and binds the next ready occurrence in
`tower_native_next_repair_v2`. If the scheduler selects the square after
the add, a direct branch skips the multiway dispatch. The dispatcher
can still run the float first. With wrapping `u32` arithmetic, changing
`next` from 9 to −9 executes the square once. Both squares are 81, so
the integer write stays reusable and stderr gets no new mark. Each
dispatched instruction keeps its own receipt.

The [generic lowering](../scaffolding/backend/native_generic.tower) used by
the linked compiler guest can resume a compiled function and execute the
changed region up to its join. Inside it, `gen_record_op` still emits a
hook for each scalar result. The [session](../scaffolding/host/native_generic_session.tower)
keeps its own row, operands and reader identity for that visit. When an
edit wakes a retained scalar, `gen_eval_op` binds the recorded operands
and calls the typed evaluator for one site.

### Proposed storage for a compiled block

Put the checked operations, layouts and internal use edges in a shared
recipe. A dynamic visit needs its place in occurrence order, owning
activation, input producers, externally visible results and readers.
Give each member a stable logical ordinal so a limit or trap can end the
visit at that exact operation. Keep enough bits to compute the same digest
and stop propagation at convergence. An internal result that is exactly the
bits of an available input can refer to those bits. A value that is needed
beyond the block and cannot be obtained directly needs retained storage. To
show one inside of it, the inspector may run the block again from its
recorded inputs, if it has no call, no loop and no effect outside.

For example, a loop that updates a private accumulator can keep intermediate
arithmetic in registers. A byte range used only within one visit can live
in scratch if the compiler proves that its address and contents cannot
escape, alias an external access or affect a later allocation's observable
address. An unknown pointer, an ordered effect, a live-out write or a
scheduling decision needs an explicit boundary. Keep such operations
individually repairable. Rebind readers even when the new value has the
same bits. Check the result of a potentially converging mask before
executing the add that uses it.

Choose block size using measured dynamic visits, external dependencies
and bytes saved after charging the recipe, bindings and scratch. Use
private scratch for each independent worker. Admit parallel work only
when an earlier operation cannot invalidate it or change its place in
the schedule. The coordinator checks revision and producer identities
and publishes in occurrence order. Never store a scratch address in an
accepted history.

### Proposed invocation boundaries

Let an ordinary Tower helper qualify for independent execution at a
call site. A caller requesting parallel execution would need proof
that the invocations can read their inputs and publish without races.
A useful diagnostic names the two views that might overlap or the
call that can retain a pointer. An ordinary serial call with the same
body still uses the general dependency and effect rules. Keep one
representation of these facts on the shared instructions, before
inlining or unrolling.

For example, the [grammar worker](../scaffolding/compiler/lr_first_work.tower)
already builds a mutable range list for each distinct symbol in its
frontier. Several symbols can wake the same dependent. The coordinator
merges those requests in order after the workers finish. Private list
mutation, storage growth, the shared allocation budget and publication
each need their own analysis. A pointer to a result is safe to write
only while one invocation owns that range and any readers are excluded.

Reusing an invocation after an edit asks a different question. Track
which inputs it observed, including the selector, bounds, allocation
lifetime and bytes reached through aliases. In
[check_word_readers](../scaffolding/tests/native_generic/check.tower)
an eight-byte read moves from offset 0 to 1 over equal data in the
same array. The result converges. Editing byte 0 must now leave the
load asleep, while editing byte 8 must wake it. Undo has the same
obligations. A pointer comparison cannot establish this property.
An independent invocation that reads the entire array may still be
affected by every element.

### Private scratch and independent calls

The [shared optimizer brief](temporal-shared-optimizer.md) describes
which facts to preserve through inlining and loop transformations.

The goal is to leave Temporal on during ordinary use. A useful unit
of work is a call we can prove safe to run independently **and**
sometimes skip entirely. Keep the code and proof once. At each visit,
store the facts that can affect another visit or that an observer of
the history can ask for. Inlining and unrolling can make the work
cheap to run. Neither establishes which history it is safe to omit.

Consider two lists of four bytes. A function checks each list for
a repeated number. Its checklist has a box for each possible byte.

```tower
import tower;

fn has_repeat(numbers: u8*): bool {
    var seen: bool[256] = default;
    for (var i: usize = 0 .. 4) {
        var n = numbers[i];
        if seen[n] { return true; }
        seen[n] = true;
    }
    return false;
}

var a: u8[4] = {1, 2, 3, 4};
var b: u8[4] = {5, 6, 6, 7};

print(has_repeat(&a[0]));
print(has_repeat(&b[0]));
```

The calls return false and true. Change the last number of A from
4 to 2. A now returns true. B depends on a different range, so the
edit can skip the whole second call. Change 4 to 8 instead and A
still returns false. Even its caller can reuse work that depends
only on that answer. If A stops at an earlier repeat, a precise
dependency set ends there. An edit that removes that repeat must
find the newly reached reads. The measured four-byte contract below
is conservative about that last case.

The two original calls together inspect seven input bytes, check
seven boxes and tick six, in addition to initializing the checklists.
A direct helper can use registers, a stack array or worker-owned
storage for those boxes. Its private reads and writes need no
individual storage if the proof below holds. Each call needs fresh
logical initial values even when it reuses the previous buffer.

In the [measured trial](journal/2026-12-31.md#try-an-explicit-boundary-around-private-scratch)
we supplied the boundary by separately compiling the same helper and
declaring a four-byte read. With editable input, the whole guest had
62 recorded occurrences in one version and 13 in the other after the
first edit. These counts include the caller. They are neither memory
access counts nor a speed ratio. Separate compilation changed the
operation stream. It demonstrates a storage opportunity. It does
not prove that automatically hiding an ordinary call is legal.

A [compiler example](journal/2026-12-31.md#a-spelling-comparison-from-the-compiler)
is the spelling suggestion for a misspelled name. It uses three
temporary rows to return one distance. Swapping the last two letters
of one name changed that comparison and left a second pair untouched.
On x64 the guest kept 619,892 bytes after the edit with the body
recorded and 48,268 bytes with a manually declared boundary. Both
implementations still compute the table. The [Foundation trial](journal/2026-12-31.md#find-private-array-uses-in-checked-foundation)
found the initialization and the table's eleven indexed access sites.
It left every index check in place. This separation matters for a
compiler that runs under a step limit or can trap inside the call.

In a [second trial](journal/2026-12-31.md#where-to-stop-inlining-a-spelling-comparison)
we combined both comparisons into a single call. On x64 that saved
another 464 bytes. Across the same edits, cancellations and restores,
the combined helper computed 34 distances. The separate helpers
computed 20. Inlining the work inside one comparison still lets
Temporal skip the other one.

#### What the compiler has to establish

1. Identify the owning invocation, target layout, live input ranges,
   output ranges and any aliases. A length, a selected index, a failed
   lookup or an allocation lifetime can be an input. Infer the relation
   statically when exact. Record dynamic selections when needed.
2. Prove initialization and exclusive temporary writes through the last
   reader, including exits and failure paths. Check pointer escape,
   allocation addresses, budgets, destructor effects and synchronization.
   A [Stronghold access check](../scaffolding/stronghold/access.md) can
   help with ownership. Race freedom alone does not prove replayability.
3. Preserve the logical operation stream. A fused chain may proceed only
   while its operations are ready and affected. Preserve each possible
   convergence point, branch join, step charge, trap, reader change and
   ordered effect. Keep the bits or an exact representation needed for
   the digest. If a private value can become observable, retain it or
   divide the block there. No replay to reconstruct history. Only the
   inspector may run one private call, or one recorded piece without a
   call or a loop, again from its recorded inputs, to show what happened
   inside it (`AGENTS.md`).
4. Keep independent calls separate even when batching them for a worker
   or shader. Validate producer identities and revisions, then publish
   in occurrence order. No escaping scratch, hidden shared stores or
   guessed disjointness. General repair handles every unproved case.

#### Work toward always-on recording

- Teach the shared instruction analysis to describe one existing helper
  using its checked inputs, results and private storage. Report the first
  unproved access when the optimization cannot apply. An ordinary legal
  call must still work. No new language mode is required.
- Test the same helper in isolation and in a changing caller. Edit one
  input in place, switch between equal producers, edit both separately,
  insert and delete a call, cancel, restore and undo. Force an early exit,
  trap and step limit inside it. Compare logical occurrences, digest,
  bytes, terminal behavior and later subscriptions with fresh execution.
- Start with the checklist and an actual compiler helper. Measure the
  same work with recording off, with ordinary recording and with the
  proposed optimization. Include cold and warm executions, history bytes
  written per second, retained bytes, scratch capacity, code size, time,
  allocator payload and process peak. Vary the affected fraction and
  report calls skipped and operations re-executed. Keep the existing
  acceptance bounds. Enable by default only with evidence on real programs.

### Resuming a recorded loop visit

For a rolling hash, a larger repair region can contain the bound test, byte
load, hash calculation, index increment and backedge. On `AB` → `ABC`,
enter the former exit with index 2 and the hash for `AB`. The new read count
makes the test succeed. Process `C`, advance to index 3, test again, and
publish the exit's live hash to the caller. Each visit still has its own
identity. A shrink retires the displaced visits and changes the producer at
the exit. A same-length replacement starts at the changed byte's consumers.
An intermediate that converges can stop the chain inside the region. A loop
may continue directly only while its next visit is ready and the ordering of
memory and effects permits it.

Compare each edited revision with fresh execution, including EOF, undo and an
identical edit. Count actual dispatched occurrences and attribute changed or
removed output bytes to their write and stream. A cancelled candidate leaves
the displayed revision's history usable. Qualify native and Wasm independently
with wrapping arithmetic, float bits, independently consumed struct fields,
control changes and the bulk-read parser.

A backend must attribute a changed or removed output range to its own recorded write. An output diff or another backend’s trace does not identify that occurrence.

## Conceptual examples

The examples below illustrate dependency tracking. Replay needs deterministic
operations and explicit observations of external inputs. Recording is optional
because it costs time and space. An edit that leaves the computation unchanged
can still cost time to validate even when it dispatches zero guest instructions.


## Reads / Loads

```ts
// Initial memory starting at 0: [3, 5, 9]
// Equivalent of (3 + 5) * 9 = 72 with loads
let a = *0;     // read the value 3
let b = *1;     // read the value 5
let c = a + b;  // 3 + 5 = 8
let d = *2;     // read the value 9
let e = c * d;  // 8 * 9 = 72
```

Now if we go back to the start of the program and modify address 2 to be 6 instead of 9, observe that if we saved each result, `a,b,c` remain the same and we only need to redo the calculations for `d,e`:
```ts
// Modified memory starting at 0: [3, 5, 6]
// Equivalent of (3 + 5) * 6 = 48 with loads
let d = *2;     // read the value 6
let e = c * d;  // 8 * 6 = 48
```


## Writes / Stores

In order to faciliate writes to memory, we actually need each byte to have a version. This is similar to Static Single Assignmment (SSA) form where each change to a variable has a unique version. To illustrate why, lets look at this example where the initial memory is slightly different than above but a write makes it the same:

```ts
// Initial memory starting at 0: [3, 5, 2]
// Equivalent of (3 + 5) * 9 = 72 with loads
let a = *0;     // read the value 3
let b = *1;     // read the value 5
let c = a + b;  // 3 + 5 = 8
*2 = 9;         // change address 2 value 2 to 9, memory is [3, 5, 9] same as above
let d = *2;     // read the value 9
let e = c * d;  // 8 * 9 = 72
```

However, when we go back and attempt to change initial memory like before, the result should be the same because of the write/store operation which changed 2 to 9.

```ts
// Initial memory starting at 0: [3, 5, 6]
// Equivalent of (3 + 5) * 9 = 72 with loads
let a = *0;     // read the value 3
let b = *1;     // read the value 5
let c = a + b;  // 3 + 5 = 8
*2 = 9;         // change address 2 value 6 to 9, memory is [3, 5, 9] same as above
let d = *2;     // read the value 9
let e = c * d;  // 8 * 9 = 72, same result
```

Ideally we should know that we do not need to redo ANY calculations, and in fact we can by using SSA style versioning on memory. If we write each memory value with a subscript `_0` meaning version 0, lets visualize this again:

```ts
// Initial memory starting at 0: [3_0, 5_0, 6_0]
// Equivalent of (3 + 5) * 9 = 72 with loads
let a = *0;     // read the value 3_0
let b = *1;     // read the value 5_0
let c = a + b;  // 3 + 5 = 8
*2 = 9;         // change address 2 value 6_0 to 9_1, memory is [3_0, 5_0, 9_1], observe version change
let d = *2;     // read the value 9_1
let e = c * d;  // 8 * 9 = 72, same result
```

The fundamental reason we didn't need to redo any calculations is because there are no dependencies on 6_0! Value `d` is dependent upon `9_1`, not simply just on address 2.


## Dependency Tracking

We are able to achieve everything above through dependency tracking. Though this sounds horribly non-performant and in the future there will be many documented optimizations to make this much quicker, the idea is that once we execute any opcode, we mark what dependencies that opcode has on both memory (for load/store or read/write) as well as dependency upon the value of other opcodes.

In the previous examples we used the `let` with incrementing letter variable names, but note that in SSA form you cannot re-assign any of these values, they are all fundamentally unique and constant upon completion. You could imagine this as if somewhere we're storing the result of each opcode and which values it dependended upon previously. However, SSA form allows us to eliminate a lot of that because we know it's determanistic and each value is unique.

Dependency tracking could look something like:

```ts
// Initial memory starting at 0: [3_0, 5_0, 6_0]
// Equivalent of (3 + 5) * 9 = 72 with loads
a depends on address 0 version 0 value 3 [3_0]
b depends on address 1 version 0 value 5 [5_0]
c depends on a and b value 8
d depends on address 2 version 1 value 9 [9_1]
e depends on c and d value 72
```

## Rewinding & Modification

With proper dependency tracking and saving results of calculations, it becomes clear that we can rewind to any part of our program. In our previous examples we always rewound to the beginning of the program and made a change. Lets look at an example where we rewind to a part in the middle and make a change, observing future effects.

```ts
// Initial memory starting at 0: [3_0, 5_0, 9_0, 1_0]
// Equivalent of (3 + 5) * (9 + 1) = 80 with loads
let a = *0;     // read the value 3_0
let b = *1;     // read the value 5_0
let c = a + b;  // 3 + 5 = 8
let d = *2;     // read the value 9_0
let e = *3;     // read the value 1_0
let f = d + e;  // 9 + 1 = 10
let g = c * f;  // 8 * 10 = 80
```

After the first execution we have the dependency graph:

```ts
// Initial memory starting at 0: [3_0, 5_0, 9_0, 1_0]
// Equivalent of (3 + 5) * (9 + 1) = 80 with loads
a depends on address 0 version 0 value 3 [3_0]
b depends on address 1 version 0 value 5 [5_0]
c depends on a and b value 8
d depends on address 2 version 0 value 9 [9_0]
e depends on address 3 version 0 value 1 [1_0]
f depends on d and e value 10
g depends on c and f value 80
```

Lets rewind to right after `let c` and change address 3 from value 1 to 2. It's as if we are inserting the instruction `*3 = 2;` which modifies `1_0` to be `2_1`. Even though this change comes BEFORE `let d`, we don't need to redo `d` as it has no dependency on the change we made. We only need to redo `e,f,g`:

```ts
// Modified memory starting at 0: [3_0, 5_0, 9_0, 2_0]
// Equivalent of (3 + 5) * (9 + 2) = 88 with loads
let e = *3;     // read the value 2_1
let f = d + e;  // 9 + 2 = 11
let g = c * f;  // 8 * 11 = 88
```

## Independence

As in the above example, the calculation for `d` did not need to be redone. Extrapolating this to larger amounts of code, the basic idea is that if calculations are entirely independent of previous values, they do NOT need to be redone. This is a consequence of having an opcode level dependency graph. If we added another term to the end such as `(3 + 5) * (9 + 1) * (3 + 7)`, even with the change from `(9 + 1)` to `(9 + 2)`, it should be clear that the operations for `(3 + 7)` do not need to be redone, however the final result WOULd need to be recalculated.


## Time Point Merging / Equivalence

Another observation we can make is that even if values had changed in the past, if they end up computing out to the same values, then fundamentally we can avoid reruninning calculations in the future.

If we changed `(3 + 5) * (9 + 1) = 80` and flipped the first arguments to `(5 + 3) * (9 + 1) = 80`, the result is the same. Whilst we need to re-run the calculation for `5 + 3` (especially if it was a non-communative operator like division), since the result is still 8, the `8 * (9 + 1) = 80` operations do not need to re-run. Lets observe the previous example:

```ts
// Initial memory starting at 0: [3_0, 5_0, 9_0, 1_0]
// Equivalent of (3 + 5) * (9 + 1) = 80 with loads
let a = *0;     // read the value 3_0
let b = *1;     // read the value 5_0
let c = a + b;  // 3 + 5 = 8
let d = *2;     // read the value 9_0
let e = *3;     // read the value 1_0
let f = d + e;  // 9 + 1 = 10
let g = c * f;  // 8 * 10 = 80
```

After the first execution we have the dependency graph:

```ts
// Initial memory starting at 0: [3_0, 5_0, 9_0, 1_0]
// Equivalent of (3 + 5) * (9 + 1) = 80 with loads
a depends on address 0 version 0 value 3 [3_0]
b depends on address 1 version 0 value 5 [5_0]
c depends on a and b value 8
d depends on address 2 version 0 value 9 [9_0]
e depends on address 3 version 0 value 1 [1_0]
f depends on d and e value 10
g depends on c and f value 80
```

Now lets rewind back and modify memory so that we flip the first two values 3 and 5, incrementing the version too:


```ts
// Initial memory starting at 0: [5_1, 3_1, 9_0, 1_0]
// Equivalent of (5 + 3) * (9 + 1) = 80 with loads
let a = *0;     // read the value 5_1
let b = *1;     // read the value 3_1
let c = a + b;  // 5 + 3 = 8
```

```ts
// Initial memory starting at 0: [5_1, 3_1, 9_0, 1_0]
// Equivalent of (5 + 3) * (9 + 1) = 80 with loads
a depends on address 0 version 0 value 3 [3_0]
b depends on address 1 version 0 value 5 [5_0]
c depends on a and b value 8 // can stop here
```

With realizing that the value `c` is equivalent in our dependency graph, we can observe that we had to redo calculation for `a,b,c`, but after that point all values remain the same and we can skip to the end.


## Globals and Malloc

As the saying goes `globals are bad`, and in the case of temporal-opode it's just as true because it creates a huge amount of dependencies upon a single value that could possibly change, causing cascading future changes (butterfly effect again).

For the most part, it's possible to imagine a standard library and a world where the core of the language uses almost no globals, or if it does those globals remain constant for the duration of the program avoiding cascading changes.

However one unsolved piece of this puzzle is `malloc`, which is effectively a global allocator. Imagine this example:

```ts
let a = malloc(1); // could be address 0
let b = malloc(1); // could be address 1
```

If we rewound to just after `let a` and inserted another call to `malloc`, unfortunately because of it's global nature it affects the value of `let b`, we may get a different address returned.

```ts
let a = malloc(1); // could be address 0
let x = malloc(1); // could be address 1, affecting the future
let b = malloc(1); // could be address 2
```

I very much like the libc implementation `musl`, which is widely used now in WASM programs to implement the standard library including a malloc style allocator. It has been a goal of mine to allow Tower programmers to implement their own allocators much like native programmers do in C. However when it comes to partitioning memory, we may need a level of indirection here to solve this problem.

We could have a built in fundamental malloc for Tower that always returns predictable addresses:

```ts
let a = malloc(1); // could be address 0
let x = malloc(1); // could be address 2, order preserved
let b = malloc(1); // could be address 1
```

How the user might implement this function themselves has been a puzzle that I've been attempting to wrap my brain around, still unsolved.


## Read Only External Calls (Time, Immutable File IO, etc)

Read only calls such as getting the current time become tricky as they are non-determanistic. File IO and similar calls may also change because the underlying file is not tracked by Tower and changing the bytes of the file could have affected the program "in the past", especially when rewinding and fast forwarding/redoing calculations.

The current approach I am leaning towards is to treat them as if they are constant and do not change, we only resample them when code re-runs that may have called those APIs

This is similar to React. If a React component samples time when it is built, then the value of time remains constant and unless it's passed in as an explicit dependency, it remains frozen until a dependency changes and causes a rebuild.


## Write/Side Effect External Calls (File IO Writes, Networking, etc)

When it comes to external calls that make modifications, such as writing to a file, it may be necessary to effectively provide an "undoable" version of that call, so that if it's determined that we need to redo calculations we have to fundamentally make a write to a file that undoes any write we did before.

In networking, that would absolutely not be possible. My guess is that networking and similar is just not a undoable/redoable operation, and maybe some external calls can be marked in that way.


## Notes

I get a feeling these are similar issues that functional languages have with "monads", but I haven't explored that deeply yet. It's also useful to think about temporal-opcode as if it's a transform that turns the entire codebase into pure functions due to memory versioning.



## Plan for recording a backend built from Clang bitcode

The first backend candidate is the **host implementation** of an LLVM operation that Tower calls while compiling. Build the selected upstream C++ translation unit with the pinned Clang and its original defines, headers and ABI flags, adding `-emit-llvm -c`. A Tower tool can read the resulting module through the LLVM C API, instrument it, verify it and compile it ahead of time into the backend library. Tower can still produce ordinary target objects for users. This requires neither a C++ frontend in Tower nor a JIT. [Clang driver](https://clang.llvm.org/docs/CommandGuide/clang.html) · [LLVM pass registration](https://llvm.org/docs/WritingAnLLVMNewPMPass.html)

1. **Start with one foreign call.** Use a deterministic routine from the pinned LLVM tree with a caller-owned input and output buffer. Keep its public C++ ABI intact. Give an internal clone or wrapper an explicit borrowed history frame. Enumerate the reached code and admissible memory effects from LLVM IR. Share the scalar hook emission in `scaffolding/backend/temporal_scalar.tower` where its contracts apply. Its function list, source positions and hidden frame currently come from Tower lowering. Foreign IR needs its own discovery and stable site IDs. Record the bitcode digest, LLVM version, host triple/data layout, optimization pipeline and hook ABI with the history. A changed identity starts a fresh execution.
2. **Replay a bounded operation.** Start with one callback and one owner. Capture inputs, map accessed bytes to an allocation identity, lifetime and offset, and keep scratch private. On a changed input, invoke the callback again from its entry. Replace the dependencies from the old execution with the reads from the branch actually taken. Publish changed output ranges after success. Test a changed address, an overlapping move, a branch flip, unchanged output, undo and allocation-address reuse against fresh executions. This gives SSA temporaries and control flow a defined way to recompute without retaining every intermediate. Test at the intended optimization level since promotion, inlining and vectorization change the visible accesses.
3. **Define the boundary with native code.** Inventory direct and indirect calls, allocator and arena lifetimes, bulk and vector memory operations, globals, thread-local state, exceptions, atomics, volatile accesses, assembly and I/O. For an opaque callee require a validated effect summary, instrument the callee, or rerun the enclosing operation from fresh owned state. If that state cannot be reconstructed, reject temporal execution before it exposes effects. Keep recorder internals outside the transform. Stage diagnostics and object bytes until commit. Preserve synchronization and the order of externally visible effects. Give each parallel backend job its own context and arena, and publish cross-job reads through ordered ranges. An LLVMContext shared with an unobserved writer lies outside this experiment. [LLVM memory semantics](https://llvm.org/docs/LangRef.html) · [LLVM concurrency guide](https://llvm.org/docs/Atomics.html)
4. **Move into object emission if the first trial pays.** Select one actual callee beneath `LLVMRunPasses` or `LLVMTargetMachineEmitToMemoryBuffer` in `scaffolding/backend/pipeline.tower`. Record the frontend and backend in one logical dependency graph. Instrumented callees can borrow the calling frame; independent jobs can publish owned byte ranges after joining. If an edit converges before the backend, the ordinary dependency rule should leave its invocation count at zero. A local rename can also converge later, after optimization. Measure optimization and object emission separately in that case. Change an expression, loop, external callee and layout to exercise paths on which backend inputs change. Compare return values, diagnostics, object bytes including relocations, and linked guest behavior to fresh compilation under identical target, debug and reflection settings. Exercise failure, cancellation and undo. Measure initial recording, successive repairs, retained and peak bytes, and end-to-end time at one and four workers. Widen the boundary only when correctness holds and the observed edits repay the recording and memory cost.

The first foreign-bitcode trial now runs on Linux x64. A Tower callback and the
instrumented Clang copy of LLVM's UTF-8 routine use the same history. Switching
to another input byte with an equal result changed the recorded dependency and
left the downstream Tower callback idle. An edit that added a load rolled back.
On this small routine, fresh execution was 18 times faster across 65,536 edits.
The follow-up trial let a single owner opt a recorded callback into variable
byte reads while keeping its stores fixed. Switching branches acquired and
dropped the continuation-byte dependency. A later callback failure restored
the published subscriptions and a retry matched fresh execution. All 65,536
two-byte inputs matched the ordinary LLVM routine. Fresh execution took
0.114 ms across the short edit loop and retained repair took 1.117 ms.
The installed and browser packages still need qualification for this mode.
Whole-backend adoption needs an end-to-end compilation measurement.
[Original fixture](../scaffolding/tests/temporal_foreign/README.md) ·
[Variable-read trial](temporal-opcode-research-journal.md#receiver-check-of-changing-reads-across-the-clang-boundary)

A separate trial measured convergence between the real LLVM optimizer and
Linux x64 ELF object emission. A parameter rename changed raw IR, ran the
optimizer and reused the existing object. Rebinding an external call changed
its relocation and required a new object even though its instruction bytes
were identical. Across 14 requests per configuration the per-byte receipt
avoided two of 17 emissions and increased median request time by 0.42–1.09%.
[Measured native trial](temporal-opcode-research-journal.md#receiver-check-and-disposition-of-the-linux-elf-emission-trial)

The object emitter consumes a whole optimized module. In the same trial, the
coordinator kept one immutable copy per unit and compared its length, bytes,
target and code-generation options before publishing a new revision. The
consumer read that revision through the ordinary temporal API. Both versions
avoided the rename and undo emissions. On the large fixture the owned inputs
and revision records took 33,886 bytes at first publication, down from
1,750,716. Five-run wall-time ranges overlapped for all four size and lane
settings. The next test measures whether this boundary saves time on the
interpreter unit when rebuilding and linking `tower` itself.
[Immutable-module measurements](temporal-opcode-research-journal.md#receiver-check-of-immutable-module-publication)
