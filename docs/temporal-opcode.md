# Temporal-Opcode Concept

## Direction: general re-execution

Accept every edit, including insertions, deletions and length changes. Apply
the same rule to the compiler and to ordinary programs. Repair starts at
the changed observations and works forward in dynamic occurrence order.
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
| Native LLVM | Target globals, stack and heap in the process | `tw_native_open` allocates a `NativeGuestSession`. Its `run.history` owns separate buffers in that address space. The loaded module must outlive the session. |
| Playground LLVM/Wasm | Offsets in the linked module's linear memory | The same compiled session lives inside that memory. The worker holds the returned offset and copies receipts and display bytes out. |

For Graph and Fast, ordinary guest addresses index only the simulated
memory array. In compiled code the recorder and guest share an address
space. Separate allocations provide ownership, not a memory protection
boundary. The recorder is outside the guest instrumentation pass, so
growing a history buffer does not recursively record the recorder.

See the [interpreter state](../scaffolding/compiler/interpreter_types.tower),
[Graph and Fast runs](../scaffolding/compiler/execution_graph_temporal.tower),
[compiled session](../scaffolding/host/native_opcode_entry.tower) and
[Wasm link and transport](../playground/src/native-opcode-guest.mjs).

### Linking recordings that share a heap

A host can record a live simulation in intervals using
[`native_opcode_intervals.tower`](../scaffolding/host/native_opcode_intervals.tower)
as the library entry. It includes the ordinary session exports. One owner
holds each interval. Serialize recording and repair across the chain.

1. Call `tw_native_record_next` with a null predecessor, a fresh owner,
   the input and disjoint live heap regions. The guest executes once.
   The first accepted revision is 1.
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
   replacement. A later store can mask a change. Apply only the final
   interval's outgoing changes to physical storage before extending the
   chain. A discarded preview keeps the last accepted projection.
5. Close old owners from the front. Closing a later interval first leaves
   a gap in the history and prevents edits to the earlier owners. A failed
   guest recording may already have changed the loan and also invalidates
   that prefix. A failed projection must be resolved before continuing.

Both interval hosts support `tw_native_read_heap(session, revision, address, dst, size)`
after projection. The address is a pointer-sized unsigned integer. Read
a nonempty range within a single allocation that was live at the end of
that interval. Keep the chain and its backing storage stable for the call.
Supply a private destination of at least `size` bytes and use the result
only on success.

The reader includes projected changes even before the caller forwards
or applies them. For unchanged bytes the recorder looks for the first
later access that saved the incoming value. Only bytes that still belong
to the same live allocation can come from physical storage. A pending
preview leaves the accepted revision readable. Accepting a new revision
requires another projection. Closing a later interval invalidates reads
from the remaining prefix.

Projection requires the same surviving allocation identities and extents
when editing a recording. A later recording can grow or free a loan.
A shrinking reallocation can discard untouched bytes before the concurrent
recorder receives the new address. A read that needs an unavailable byte
fails. The [interval test](../scaffolding/tests/native_opcodes/interval_receipt.tower)
and [allocation test](../scaffolding/tests/native_opcodes/borrowed_span.tower)
exercise projected reads, overwrite, growth and release on Linux and
WebAssembly.

### Serial validation of recorded intervals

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
read-only [entry directory](../scaffolding/backend/native_opcode_entries.tower).
A site number indexes a tag, width, three input fields and a pointer whose
meaning depends on the tag. It can designate code, branch targets or a
table of predecessor and incoming value pairs. A generated scalar repair
takes the site and a short array of addresses. Slot zero points at the
destination. Slots one through three point at the live inputs. The runtime
checks the returned byte count.

The generated `tower_native_replay_v1` takes a site number, selector,
requested size and remaining size. For reads and writes the selector is
the stream. For a conditional it is the predicate. For a phi it identifies
the predecessor site. The helper returns a transfer size, successor site
or packed source site. The runtime resolves that static source to the
appropriate dynamic producer for [each visit](../scaffolding/host/native_opcode_extension.tower),
checks allocation lifetimes and orders the effects. A jump table for a
guest switch still uses the typed repair entry.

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
The separate Graph checkpoint path can save interpreter state and nonzero
4 KiB pages at reads. The opcode path skips those checkpoints.

For Base64, `catdogxy` to `catdogxyz` changes the third write from `eHk=`
to `eHl6`. Keeping the write ID lets the display mark just [10, 12).
When 115 consecutive four-byte writes disappear at [568, 1028), one
removal badge can retain all 115 IDs. The stream and the previous display
must both be contiguous for visible removals to merge.

Closing the session releases its buffers. In Wasm the allocator can reuse
the space even if the linear memory stays at its high-water size. The
retained-byte counters sum selected buffer capacities. Process RSS also
includes code, guest memory, temporary repair storage and allocator costs.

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

The [LLVM lowering](../scaffolding/backend/native_opcodes.tower) walks the
original SSA uses before inserting recorder calls. It scans backwards to
find runs of scalar operations within a basic block. A select may occur
inside a run. Loads, stores, ordinary calls and terminators end it. A scalar
can branch to its sole scalar consumer in the run, even when that consumer
uses the result twice. For a nonadjacent pair the compiler also checks for
competing users of the producer's inputs. It leaves those pairs on the
shared dispatcher.

In the [typed fixture](../scaffolding/tests/whole_program_typed_blocks_fixture.tower)
the integer add feeds both operands of `next * next` across an independent
float calculation. Each step still publishes a typed result and calls the
scheduler to check convergence and bind the next ready occurrence. If the
scheduler selects the square after the add, a direct branch skips the
multiway dispatch. If the float needs work first, the dispatcher handles it.
With wrapping `u32` arithmetic, changing `next` from 9 to −9 executes the
square once. Both results are 81, so the integer write stays reusable and
stderr gets no new mark. Each dispatched instruction keeps its own receipt.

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
