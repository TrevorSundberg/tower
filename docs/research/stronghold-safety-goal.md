# Stronghold safety and self-hosting

Active goal, 2026-12-16. The [first roadmap](stronghold-proofs-proposal.md#15-progress-log)
established ingredients. [Scoped rows](../../scaffolding/stronghold/access.md)
are the starting point. Every check below is required, including the
compiler, fast ECS, threading and usability. Work on the first unmet
check. Keep a runnable example and a deliberate mistake beside each
new construct.

## Claim to prove

For every program the selected build policy admits, start with
well-typed inputs, live allocations and the permissions promised by
its documented environment. At every finite prefix under any permitted
schedule, each value has its declared representation, each memory
access stays within a live initialized object with the right type
and permission (construction can initialize fresh storage), and no
two unsynchronized accesses to overlapping storage conflict. Each
step preserves these conditions. Execution can continue, return a
well-typed result, or take a specified checked failure before an
invalid operation. Include deallocation, callback lifetimes and
cleanup on failures. Termination is a separate question.

The theorem concerns the exact typed Foundation consumed by the
build. Report compiler, checker, runtime, host and foreign assumptions
by name. Track the distinction between a tested backend and a proved
translation. A successful restricted build alone cannot certify this
claim. Keep ordinary Tower and its pointer grammar available.

## Evidence for returned addresses

The [apple sale](../../scaffolding/examples/stronghold_apples.tower)
can be [checked as a closed entry](../../scaffolding/examples/proofs/README.md#prove-a-returned-shared-address).
The theorem gives the permission and the live initialized target
at each modeled use of a returned address, including pointer copies.
The [December 31 journal](../journal/2026-12-31.md#stronghold--certify-a-returned-shared-address-through-caller-cleanup)
records the proof boundary, tests and remaining obligations.
The [loop extension](../journal/2026-12-31.md#stronghold--keep-one-live-object-through-a-returned-loan)
covers a chosen execution with [repeated reads](../../scaffolding/examples/proofs/stronghold_returned_loop.tower),
writes on exits and controls for a stale copy on the next visit.
The target must remain live with unchanged bytes at every step from
issue to use. A [separate theorem](../../scaffolding/examples/proofs/README.md#check-every-price-in-the-sale-model)
quantifies over the 32-bit argument to a fixed projected sale on all
four combinations of layout and source form. Only its original call
has observations in that theorem.

The [literal branch rule](../journal/2026-12-31.md#stronghold--choose-the-loan-state-at-a-literal-branch)
now relates a checked choice to the selected scope, including exits,
and to all measured combinations of two six-flag states for one name.
It transfers safety from a checked selected history.

[The early exit proof](../../scaffolding/examples/proofs/README.md#check-every-price-after-an-early-exit)
starts from the caller's code. For a single granted loan the auxiliary
checker proves permission on all finite paths of its lowered operations.
For one fixed caller and every 32-bit price, the evaluator succeeds and
its shared uses are authorized on every prefix. The same executions
have typed byte histories and continuous target lifetimes. Only price
21 has compiler observations in this proof. The universal claim above
is open. The next check is to show that arbitrary admitted
callers preserve the correspondence between runtime slots and the
origins inferred from typed code across calls, copies, writes and exits.

[The immediate read](../../scaffolding/examples/proofs/README.md#prove-a-borrowed-read-for-every-page-count)
now has an opt-in proof from a user's program. The [static rule](../../scaffolding/tests/returned_paths/read_fallthrough.tower)
takes code and pointer width alone. For each accepted projection and
every 32-bit replacement of the root literal, it proves a successful
run, exact output, typed and initialized accesses, a continuous target
lifetime, every prefix's shared permission and balanced stack cleanup.
[The entry theorem](../../scaffolding/tests/returned_paths/checked_read.tower)
also binds the supplied word to observations in four compiler views.
The rule handles one forwarded address and an immediate load. A void
caller can also [copy the number](../../scaffolding/tests/returned_paths/read_saved_result.tower)
through successive scalar bindings, print the final one and either
return explicitly or fall through. The [recognizer](../../scaffolding/tests/returned_paths/read_saved.tower)
checks the source, layout and remaining evaluation budget, allowing
up to 19,996 copies including compiler temporaries. Reading an earlier
copy with the same value still passes the profile and falls outside
this rule. The [immediate](../journal/2026-12-31.md#stronghold--prove-an-immediate-read-for-all-inputs),
[single-local](../journal/2026-12-31.md#stronghold--prove-the-saved-value-reaches-the-print)
and [successive-copy checks](../journal/2026-12-31.md#stronghold--prove-successive-copies-of-a-borrowed-word)
have separate evidence. The [saved-number rule](../journal/2027-01-01.md#stronghold--keep-a-saved-number-across-owner-writes)
follows a number copied from a shared borrow across direct writes
through its owner's pointer. It checks the saved slot and the loan
after every prefix of those writes. The [receipt rule](../journal/2027-01-01.md#stronghold--follow-the-saved-number-between-writes)
allows the next copy to read the latest saved number between writes.
It derives a safe execution for each input from a layout and instruction
check. General data flow, taking another address for the write, writes
across calls and the full admission theorem remain open.

## Guarded byte reads

The [first-byte example](../../scaffolding/examples/stronghold_first_byte.tower)
lends an initialized local byte to a direct private helper. At each call
the [build](../../scaffolding/stronghold/profile.tower) checks the
current origin and checks that the length is zero or one. The
[reader analysis](../../scaffolding/stronghold/byte_reader.tower) follows
the two parameters and their copies through the guard, load and return.
It allows no input read on the empty path and exactly one at offset
zero on the other path. A helper cannot write or retain the address.

The [caller analysis](../journal/2027-01-01.md#stronghold--follow-a-byte-count-through-copies-and-writes)
recognizes a literal, a live copy of a checked local and either ordering
of a typed bitwise AND with 1. The [branch check](../journal/2027-01-01.md#stronghold--check-a-requested-length-in-the-branch-that-uses-it)
can also establish this fact from an unsigned comparison like `n <= 1`.
Use the fact on the selected path, including after an early exit on the
opposite path. A store clears the fact for the actual
destination, including through an alias. A loop needs a fresh derivation
on each iteration. General slices, joins that recover a bound from
assignments and unchecked counts remain outside this rule.

The [January 1 checks](../journal/2027-01-01.md#stronghold--lend-one-byte-to-a-private-reader)
compare a separate model with typed inputs and observations of Foundation.
The model assumes live initialized storage and no interference. Its
caller decoder covers fewer forms than the build. The profile still
trusts the translation and the checker implementation. A new call
gets no independent proof from these examples.

## Borrowing one field

The [local game](../../scaffolding/examples/stronghold_fields.tower)
retains the address of one integer across a call that writes another.
The [build rule](../../scaffolding/stronghold/record_access.tower)
checks flat layouts, completed stores, copies of addresses and private
helper effects. It uses owner and member declaration identity through
the expanded body. A call can invalidate a caller's address even when
the written bits are unchanged. The [journal](../journal/2027-01-01.md#stronghold--keep-a-field-borrow-across-a-call)
records the comparison with Blood, tests and remaining assumptions.

The [field proof exporter](../../scaffolding/tests/proof_lean_fields.tower)
checks that a model of the initialization log retains exactly the
intersection at a branch. `FieldJoin.readable` requires each fact on
the executed arm to imply readiness. `FieldJoin.captured` compares
512 results from the implemented join against the list model over
three keys. Correct enumeration, translation, layout, liveness and
the completeness of inferred writes for arbitrary helpers remain
obligations. Existing scalar and array proof projections refuse this
new kind of record. A successful profile build alone supplies no
kernel certificate for it.

## Borrowing a byte

The [header](../../scaffolding/examples/stronghold_bytes.tower)
borrows one byte while a helper changes the next. The
[checker](../../scaffolding/stronghold/local_bytes.tower) handles
function-local `u8[N]`, [bounded reads](#looking-up-a-byte), saved addresses and private
one-address helpers returning `u8`, a shared `u8*` or `void`. It tracks positions
relative to the formal parameter, including shifts through nested
calls. Every call checks its own backing array, even after a previous
call with a larger one. Any possible write expires independent
addresses of the same byte. Distinct declarations and distinct
positions have separate initialization facts.

`FieldJoin.shiftSafe` proves a successful step in the model stays
within the owner's extent. `FieldJoin.relaySafe` proves a nonzero
result through any finite chain has the same owner and the exact
sum of offsets. The chain starts within the extent. `FieldJoin.shifted`
compares 90 captured calls of the implemented check with the model.
The [replay and limits](../journal/2027-01-01.md#stronghold--borrow-a-byte-across-a-call)
include the remaining trust in the typed graph, translation, summary
construction, frame layout and alias analysis. A successful build
still lacks a kernel-checked proof of all these premises.

## Initialization through a byte helper

In the [sequence number example](../../scaffolding/examples/stronghold_initialize.tower),
`prepare` takes four live bytes. Only byte 1 must have a value on entry.
The call may change bytes 2 and 3, so a saved address of either cannot
span the call and a loan of byte 0 can. On normal return the caller
knows that byte 2 was written. Byte 3 may still need its initial value.

The [profile](../../scaffolding/stronghold/local_bytes.tower) computes
these facts for private, nonrecursive helpers. It includes addresses in
the required extent, checks inputs before crediting outputs and shifts
the offsets at each call. [Control flow](../../scaffolding/stronghold/record_access.tower)
intersects writes at reachable continuations, loop breaks and normal
returns. A read after an infinite loop may still be rejected. There is
no extra runtime representation for the facts.

In the [effect model](../../scaffolding/tests/proof_lean_byte_effects.tower)
`FieldJoin.byteCall` proves bounds and initialization for a queried
byte at any fitting base, assuming the required bytes were initialized.
It covers finite path prefixes, including through loops and nested
calls. [The observer](../../scaffolding/tests/proof_lean_byte_samples.tower)
captures the actual profile's two summaries on source and reloaded
Foundation with 32-bit and 64-bit pointers. `FieldJoin.byteMeasured`
checks their agreement with two independently written effect trees.
The model assumes a live owner, a faithful effect tree, monotone
initialization and valid permissions. The general translation from
typed Foundation, loan validity and concurrent execution still need
proof. Admission runs without the observer or kernel replay. See the
[measurements and limitations](../journal/2027-01-01.md#stronghold--initialize-a-packet-through-private-helpers).

## Sharing a returned byte address

[Two calls to `following`](../../scaffolding/examples/stronghold_view.tower)
move a shared address two bytes into the caller's packet. A copy of that
address reaches byte 4 with `saved[2]`. A write to byte 5 is independent.
An intervening write to byte 4 conflicts even if it leaves the same bits.

The helper has one byte pointer parameter. Every reachable return has to
select the same position relative to it. The caller checks the extent and
the reads and applies possible and definite writes before receiving the
loan. Copies and shifted results preserve the original shared restriction.
A first walk collects the additional positions used through a result.
When there are any, a second walk tracks them from the originating call
through scopes, branches and loops. These are compiler facts. The program
still passes an ordinary pointer. This example needs no lifetime annotations.

In the [return model](../../scaffolding/tests/proof_lean_byte_returns.tower)
`FieldJoin.View.project` relates a chosen path to byte effects and proves
the offset on normal return. Given one live owner identity, `View.access`
proves that one later read selects an in-bounds, initialized byte on that
owner and preserves its value. This requires adequate extent, valid
initialization facts and a list of intervening stores that excludes that
byte. [The observer](../../scaffolding/tests/proof_lean_byte_samples.tower)
records the return, extra positions and effects for both helpers on source
and reloaded Foundation at both widths. `FieldJoin.viewMeasured` checks the
eight records against the model. The proof still assumes faithful projection,
complete tracking of actual stores and valid owner lifetimes. The observer
runs in the proof suite. Admission itself does not replay the proof.

See the [journal](../journal/2027-01-01.md#stronghold--return-a-borrowed-byte-address)
for the checks, conservative rejections and remaining work.

## Reading a bounded prefix

[Read a packet by length](../../scaffolding/examples/stronghold_prefix.tower)
checks an unsigned count in the caller and lends part of a fixed byte
array. The reader may return the last byte after handling zero, sum the
bytes or stop when it finds a delimiter. Neither the caller nor the
reader has to name a lifetime. No length is silently truncated.

The [caller](../../scaffolding/stronghold/profile.tower) combines the
known offset with a maximum from a literal, a copy, an explicit mask
or a comparison. A guard that ends the other path can cover the rest
of its block. The [byte analysis](../../scaffolding/stronghold/local_bytes.tower)
checks the remaining capacity, subtracts definite writes from the
initialization requirement and tracks the interval across copies of
a shared return. An overlapping store before a later use conflicts.
The [loop check](../../scaffolding/stronghold/range_reader.tower) ties
each index to a comparison with this reader's length. A store through
an alias invalidates the target's bound. A new trip needs its own test.
The rule still requires a fixed starting offset, an initialized prefix,
a private reader and a numeric result. A [separate rule](#passing-a-saved-byte-slice)
accepts a local `slice(u8)` passed by value to a guarded reader.
The [subrange rule](#returning-a-subrange) also accepts a helper that
returns part of such a slice. Other returns, writes through the slice
and handoffs to callbacks need further evidence.

In [the model](../../scaffolding/tests/proof_lean_byte_range.tower)
`FieldJoin.ByteRange.guardValid` relates the comparison result to the
upper bound. `index`, `lastSafe`, `returned` and `loopSafe` prove
properties of the corresponding reads, including their address,
initialization and value. They assume a live allocation with a valid
address range, correct origin and count facts and a complete account
of possible stores. The modeled loop walks consecutive offsets.
[The observer](../../scaffolding/tests/proof_lean_byte_samples.tower)
records how `last` and `checksum` use the same address from `payload`
in each of four compilations.
`measured` checks those eight records, including the watched positions,
against the expected interval. The [packet proof](../../scaffolding/tests/proof_lean_packet.tower)
uses the recorded bounds for every length. `Packet.safeTrace` covers
the early exit and both readers. `Packet.outputs` proves the numeric
results and that the running sum fits in a `u32` for this packet.
[The caller projection](../../scaffolding/tests/proof_packet_script.tower)
follows the actual stores, borrow, calls and readback in the continuing
arm. [The replay](../../scaffolding/tests/proof_lean_packet_writes.tower)
checks six writes before the borrow, the independent trailer write
and the overwrite after the last use. `Packet.executed` links that
sequence to the modeled reads and outputs.

[The loop projection](../../scaffolding/tests/proof_packet_loop.tower)
takes the function bound to that same checksum call. It preserves the
order of typed operations, including the accumulator store, the index
update and the exit. [The interpreter](../../scaffolding/tests/proof_lean_packet_loop.tower)
runs them on the reconstructed bytes. `Packet.Callee.checked` proves
that for this packet at both widths and every permitted length the
loop reads exactly the specified bytes in order and returns their sum.
A stride of two skips the zero in the middle while still returning
131 at length three. The read trace distinguishes that program.

The proof still trusts the translation, allocation and lifetime facts
and the models of the other helpers. General control flow, the derivation
of every permission and machine code remain outside it. See the [journal](../journal/2027-01-01.md#stronghold--read-a-bounded-prefix).

### Reading a variable number of bytes per step

A reader may inspect several bytes and still return zero. For
example, a decoder can inspect a lead byte and a continuation
byte before rejecting a character. The return value alone
cannot justify either read.

The [cursor proof](../../scaffolding/tests/proof_lean_byte_cursor.tower)
starts from a shared byte loan and a length within its bound.
At offset `i`, stop if `i` equals the length. Otherwise check
the original owner, the offset within that owner, the actual
address and the remaining length. `ByteCursor.probe` proves the
address and the permission for an individual read from this
information and the bound on its index. It uses no return value.
`step` checks the list of reads and the return independently.
A positive count advances by at most the remaining length.
Zero stops the walk, including when the helper has already read.

`history` and `lengthBound` cover any accepted sequence of
these records starting at zero. The number of calls is at
most the input length. This does not bound the number of
probes in a call. Only actual byte addresses must fit the
target word. In the boundary example, the three bytes of
`¢A` occupy the last three addresses on either target.
Advancing two bytes and then one reaches the end without
forming a wrapped address there.

For [the packet](../../scaffolding/examples/stronghold_prefix.tower),
`ByteCursor.measured` recovers the unit steps from the ordered
reads of the projected checksum body. At both widths and from
both source forms the replay covers each length on the continuing
arm, zero through three. Checking the sum would miss the
skipped middle zero in `65, 0, 66`. Checking just the addresses
would miss exchanging 65 and 66. The proof also compares the
sequence of values with the caller's memory.

Variable advances still require an independent account of the
actual operations and return counts. The `omitted` control shows
that dropping a probe or claiming a larger advance can leave
an internally consistent record. The loan assumes an accurate
live owner, initialization facts and all relevant stores. The
zero-length example still has backing storage. The compiler's
[UTF-8 validator](../../scaffolding/compiler/utf8.tower#L114)
also needs a separate writable scalar and a checked interface
to its callers. The profile continues to reject that unit.
See the [replay results](../journal/2027-01-02.md#stronghold--check-borrowed-reads-at-a-moving-cursor).

### Checking which bytes the UTF-8 validator actually reads

A count of zero does not tell the caller what happened. Given
`C2`, the validator reads the lead byte and the decoder reads
it again before rejecting the truncated input. Given `C2 41`,
both of those reads happen and the decoder also reads `41`.
Both calls clear their output and return zero. The two histories
require different read permissions.

The [walk proof](../../scaffolding/tests/proof_lean_utf8_walk.tower)
starts with the cursor model above. `Utf8Plan.bounded` proves
that for any length and byte supplier the decoder plan selects
only in-range offsets and consumes at most the available bytes.
`Utf8Walk.accounted` requires the caller's lead, the choice to
call, the exact ordered sequence of absolute input offsets and
values, the remaining count and the advance. It compares each
absolute offset **before** converting to a decoder-relative
index. Subtracting first could turn a read before the supplied
suffix into a read of its first byte. ASCII, including the
optional rejection of NUL, takes no decoder call.

For any successful check on a live initialized loan with the
stated bound and store history, `Utf8Walk.safe` proves that
each step has the permissions in `ByteCursor.Authorized`.
A successful walk ends at the input length. A rejected input
ends with a zero advance and has no later step. Only positive
advances continue. The proof accounts for each read even on a
step that rejects the input.

The [exporter](../../scaffolding/tests/proof_lean_utf8.tower)
compiles the [compiler module](../../scaffolding/compiler/utf8.tower)
at both pointer widths and independently compiles its printed
Foundation. The [observer](../../scaffolding/tests/utf8_observations.tower)
runs the ordinary Foundation meaning, using the
[typed frame layout](../../scaffolding/tests/utf8_layout.tower)
to check the call arguments. `measured` pins nine inputs
and NUL policies and requires identical projections in all
four views. `checked` establishes the walk theorem for those
rows. It assumes the projection is faithful. In particular,
the walk reconstructs the address from the supplied loan
and cursor. The physical proof below compares those addresses
with the actual observations.

The [larger sweep and replay](../journal/2027-01-02.md#stronghold--verify-the-ordered-reads-of-the-utf-8-validator)
exercise a separate oracle. A proof for every execution would
also have to derive the trace from Foundation, verify the
physical stores and show that each caller satisfies the loan
and writable destination contracts. The Stronghold profile
still rejects the raw compiler interface.

### What happens to the decoder output on failure

Consider `C2 A2 C2 41 42`. The first call clears the output,
reads two bytes, writes 162 and returns two. The next call
clears the same cell, reads `C2 41` and returns zero. It never
reads `42`. The validator fails, leaving zero in the cell.
A stale 162 or an extra write of zero would produce the same
verdict. Both violate the checked order of actions.

The [effect proof](../../scaffolding/tests/proof_lean_utf8_output.tower)
treats the output as a separate writable scalar.
For any byte supplier, `Utf8Plan.successful` proves that on
success the plan consumes one through four bytes, probes that
exact prefix and constructs a value at most U+10FFFF outside
the surrogate range. `Utf8Plan.committed` proves that the
first action is a clear, followed by the probes and, only on
success, a store of that value.

For any authorized walk and matching actions, `walkCells`
threads the scalar through the steps. Each validator head
gets one list of actions. When ASCII skips the decoder,
including rejection of NUL, the list is empty and the scalar
is unchanged. An invoked decoder that fails leaves zero.
`checkedActions` joins these facts to the read proof for the
nine captured examples at both widths. `cleared` verifies
the transition from any prior value through 162 to zero on
the final example. The actual validator starts with zero.

The logical action lists record *cursor positions* on
writes. The observer also captures a separate physical
record from the same execution.
The [proof replay and controls](../journal/2027-01-02.md#stronghold--check-the-scalar-stores-of-the-utf-8-decoder)
do not establish caller permission, physical store correctness,
or admission of the raw compiler module.

### Which bytes are actually read and written

Two different input addresses can contain the same byte.
In the example above the validator and the decoder both
read `C2` twice. Redirecting the second decoder lead back
to the first one changes neither the byte nor the answer.
`Utf8Walk.Join.samples` checks the role, absolute guest
address, value and initialization mark of every indexed
read, in order. It also checks each decoder's three bound
arguments and matches the declaration, clears and commits
to their observed four bytes and four marks. The
[observer](../../scaffolding/tests/utf8_observations.tower)
collects this evidence during the same execution as the
logical walk.

The [memory lemmas](../../scaffolding/tests/proof_lean_utf8_memory.tower)
relate the separate byte and mark passes to a little-endian
write. For each [matched call](../../scaffolding/tests/proof_lean_utf8_calls.tower)
the cleared cell reads as zero and the final cell reads as
the result of the logical step. Both writes preserve the
whole input, including any consumed prefix. The memory
witness uses the input and guard marks checked before and
after the run, plus the first recorded word. The
[load proof](../../scaffolding/tests/proof_lean_utf8_loads.tower)
establishes that every observed read, including a failed
probe, is initialized and inside the original loan at a
representable address. It gives the same marked value in
any memory realizing that input.

The [frame proof](../../scaffolding/tests/proof_lean_utf8_frame.tower)
ties the scalar slot to its offset in the typed caller.
Entry clears the decoder's marks. Entry and any finite
sequence of writes confined to the decoder frame preserve
the caller's scalar and input, including their marks.
The intentional writes through the output pointer are
separate. Moving the slot and every use of it together can
satisfy a range check. It fails the declaration check.

These results use the independently supplied frame sizes
and declaration offset. They establish the size and
alignment inequalities and rounded stack ends needed for
the proof. Different raw sizes can have the same rounded
end. The theorem does not authenticate the typed graph.
It assumes faithful translation and complete observations.
Being inside the cell establishes an address range. A
caller still has to justify an exclusive, live permission
to write it. The [journal](../journal/2027-01-02.md#stronghold--check-the-decoder-arguments-and-memory)
records the distinction between the replayed tables and
the larger test sweep.

## Looking up a byte

[Decode a byte](../../scaffolding/examples/stronghold_lookup.tower) reads
a fixed array directly. Only its first three cells have values. A comparison
with 3 rules out every uninitialized cell. The same fact would be too weak
for a two-byte array. A bound of 4 would fit this array but permit a read
from an uninitialized cell.

The [profile](../../scaffolding/stronghold/profile.tower) records an
inclusive minimum and a maximum plus one. An upper code of zero gives
no information. A positive code bounds the index from above. The
[byte check](../../scaffolding/stronghold/local_bytes.tower) compares
it with the extent and requires initialization of every possible byte.
An assignment through an alias invalidates the bound on the assigned
word. A previously saved copy can retain its own bound. Taking an address and writing an element still require a fixed offset.

[The index lemmas](../../scaffolding/tests/proof_lean_byte_range.tower)
derive address, initialization, permission and value for a valid
live interval and a sound bound. The [lookup projection](../../scaffolding/tests/proof_lean_local_table.tower)
reads back the code used at admission. It resolves the formal parameter
for the guard and the load independently and accounts for the three
stores in order. `LocalTable.decoded` proves the modeled result for all
inputs in all four observations, including the difference between
reading zero and skipping the load. It assumes a live allocation,
a correct translation and faithful execution of these projected
operations. The use of a particular body shape belongs to the example
proof alone. The compiler rule also admits other guards and masks.
The proof still has to cover their general derivation, alias tracking
and control flow. See the [journal](../journal/2027-01-01.md#stronghold--guard-a-local-byte-lookup).

## Looking up a byte from an offset

The [offset reader](../../scaffolding/examples/stronghold_offset.tower)
takes the address of the third byte and checks an index relative to
that address. The [byte check](../../scaffolding/stronghold/local_bytes.tower)
rejects unknown bounds and tests the largest possible index against
the remaining extent before adding. It checks initialization of each
reachable byte and tracks the whole interval through copies of shared
returns. It emits no new runtime state.

The [projection](../../scaffolding/tests/proof_lean_local_table.tower)
records the owner, offset, admitted position, source and destination
slots at two copies, load base, guard, index and stores. For the four
observations, `OffsetTable.reads` proves safety of every modeled load.
`OffsetTable.relocated` permits renaming this one modeled allocation
and changing its base where the array fits. Separation from other
allocations remains assumed. `OffsetTable.decoded` proves the loaded
byte or absence of a load at every input. The printed output is tested.
These results trust the translation, a live owner and faithful
execution of this memory model. The proof of all program shapes and
lifetimes remains open. See the [checks and limits](../journal/2027-01-01.md#stronghold--read-through-a-checked-byte-offset).

## Adding a constant to a checked index

In [the shifted read](../../scaffolding/examples/stronghold_shift.tower),
`index < 3` establishes a read from bytes 2 through 4 after adding two.
The compiler carries both endpoints through copies. It invalidates both
on assignment, including through another name. A mask resets the lower
endpoint to zero. A length always covers the prefix from the reader's
base. See the [user guide](../../scaffolding/stronghold/README.md#read-from-an-offset).

[ShiftedOffset](../../scaffolding/tests/proof_lean_shift.tower)
models unsigned addition modulo the target word size. `gate` proves
the subtraction check equivalent to a bound on the mathematical sum.
`precise` proves no wrap and both endpoints for either operand order.
`direct` derives a safe load from the whole array using only the
initialized interval. `indirect` proves the numeric position fits
when both shifted endpoints fit the owner.

The [observer](../../scaffolding/tests/proof_lean_local_table.tower)
checks the operand links and records the literal, side, parameter,
admitted endpoints and writes. `safe` checks any valid record with any
argument map. `reads` and `decoded` apply to source and reloaded
Foundation at both widths. These results assume a live owner and
faithful extraction. The inference of every interval, writes through
arbitrary aliases and general control flow still need proofs.
See the [journal](../journal/2027-01-01.md#stronghold--add-a-constant-to-a-checked-byte-index).

## Borrowed bytes between two writes

In [one byte](../../scaffolding/examples/stronghold_neighbors.tower)
and [two bytes](../../scaffolding/examples/stronghold_between.tower)
a private helper returns the address of the second byte in a six-byte
array. The caller copies it and writes on either side of the region
selected by the final subscript. The second byte can be uninitialized.

[The observer](../../scaffolding/tests/proof_shift_watch.tower)
checks the helper and formal, follows each copy to the admitted load,
and records the initial and intervening stores in order. It compares
the computed address and guard with the compiler's protected range.
The view slot changes after Foundation reload. The theorem checks
the source and reload separately at both target widths.

[RangeWatch](../../scaffolding/tests/proof_lean_range_watch.tower)
checks which stores can affect the loan. [ShiftWatch](../../scaffolding/tests/proof_lean_shift_watch.tower)
requires initialization of every possible byte and protects the named
base as well as the shifted positions. `MeasuredShift.safe` derives
exact addition, addressing and a permitted, in-bounds read preserving
the stored byte, whenever the guard takes the load. `decoded` fixes
its optional result. A skipped read differs from loading zero.

[WordFacts](../../scaffolding/tests/proof_lean_word_facts.tower)
separately models saved intervals, guards and invalidation by writes.
`ShiftWatch.liveSlot` starts with a sound slot state. The measured
proof derives the bound directly from the guard. It does not prove
correspondence of the compiler's whole slot state. We still trust
faithful extraction, pointer identity, one live allocation at model
address 16 and the complete write sequence on the continuing path.
See the [replay and limitations](../journal/2027-01-01.md#stronghold--protect-a-copied-address-between-writes).

## Passing a saved byte slice

[The example](../../scaffolding/examples/stronghold_slice.tower)
borrows a three-byte payload, saves the slice and includes a fourth
byte in the original. A read at index 3 skips the load through the copy
and reads 67 through the original. Neither view owns the packet.

[The caller](../../scaffolding/stronghold/byte_slices.tower) recognizes
a registered two-word layout with `data: u8*` and `length: usize`.
It follows typed field addresses and restricts stores to the block that
declares the descriptor. It checks the live array, starting element,
largest possible length, and initialization of the entire exposed range.
A fieldwise copy must read both fields from one unchanged version of
its source into fresh storage. If the largest possible length is
positive, the new binding gets its own range watch.
A saved copy keeps the old watch, including through a branch or a loop.

[The reader](../../scaffolding/stronghold/slice_reader.tower) recovers
the two fields through local copies of the incoming argument. Its
unsigned guard must return a byte constant if the index reaches or
exceeds the length. The fallthrough reads one byte at that same index.
The checker validates each direct call separately. The generated program
uses Tower's existing layout and guard. The range watches stay in the
compiler.

[The proof exporter](../../scaffolding/tests/proof_lean_slice.tower)
records the two admitted calls, the six initial byte writes and the
caller's ordered field stores for both target widths before and after
Foundation reload. `MeasuredSlice.projected` checks the actual copy
routes. Replay starts with empty slots, follows both field copies and
compares the resulting pointer and length with the recorded origins
and watched interval. `MeasuredSlice.measured` proves for each
projected call and every index that the guard skips the load and
returns the sentinel or selects an initialized byte inside that owner.
The model uses one live object at address 16 and no later packet stores.
It trusts correct lowering, extraction and the reader check, including
its validation of the callee's field copies. It does not establish those
premises for arbitrary Stronghold programs. The [journal](../journal/2027-01-02.md#stronghold--pass-a-saved-byte-slice)
distinguishes test coverage from proof coverage.

### Returning a subrange

For the [library helper](../../scaffolding/library/byte_span.tower),
the proof exporter also defines a model called `ReturnedSpan`.
It uses the length captured by the parent descriptor. The end is the
smaller of that length and the requested end. A start at or beyond it
gives a null, zero-length result. Otherwise the new pointer keeps the
owner and lies within its allocation. The guarded read at index `i`
succeeds exactly when `start + i` is below both ends, using mathematical
addition in the specification. A read returns the original initialized
byte if the parent was valid, the captured count fits its bound and the
recorded writes leave the selected interval untouched. A store of the
same value still conflicts. Adjacent stores leave this watch intact.

The [example](../../scaffolding/examples/stronghold_subrange.tower)
borrows three bytes and changes a trailer. The [profile](../../scaffolding/stronghold/profile.tower)
requires a direct private call with a live input descriptor, two
target-width literals or live `usize` operands, and a fresh output in
the same block as the call. The [callee check](../../scaffolding/stronghold/slice_return.tower)
follows the lowered copies, clamp store, test, zero fill, pointer
addition, subtraction and both returns. It checks the bindings and
types of every operation. The helper's spelling grants no permission.

The [caller](../../scaffolding/stronghold/byte_slices.tower) tracks
maximum length separately from the bytes protected against writes.
For example, take a five-byte parent at array offset 1, take a suffix
starting at a variable position, then select its interval `[1, 2)`.
That result has length at most one. It may still read any of array
positions 2 through 5. A write to position 5 before the read conflicts,
even through a saved copy. A suffix starting one byte into this last
result is always empty and needs no protection.

In the [proof export](../../scaffolding/tests/proof_lean_slice.tower),
`ReturnedSpan.initial` establishes coverage for the original bounds.
`narrows` preserves it for each further subrange. The mathematical
interval is zero-based and half-open. The compiler stores the first
position plus one and the inclusive last one-based position.
`watchedSafe` proves that the read skips the load or retrieves the
original initialized byte within the owner and address space. It
assumes a live parent, valid bounds on the captured values, and a
complete history with no writes in the protected interval.

The [returned-slice observer](../../scaffolding/tests/proof_lean_returned_slice.tower)
now follows [the saved payload](../../scaffolding/examples/stronghold_subrange.tower)
from the packet through the call to `span_slice` and the copies into
each reader. It requires one call to the private entry function and
one cut with literal endpoints. The observer takes the watch from the
checked call, then resolves the descriptor fields independently from
the typed caller. `FramedSlice.projected` pins the precise route through
the slots, including a different temporary on Foundation reload.
`recovered` reconstructs the ordered reads with the writes preceding
each one. Keeping both checks matters. Two distinct routes can deliver
identical values. A pointer and count copied from different slots must
fail even if both slots have equal contents.

For each of the four captures, `FramedSlice.evidence` proves safety of
the two direct reads and the guarded reads for **every** index, at
any base where the allocation fits. `replies` establishes the modeled
output `65 0 66 99 68 74`. A write to the trailer before the reads is
valid. Writing zero back to the payload before the final guard still
conflicts, even though index 3 returns 99 without loading.

For any finite chain of cuts, `ReturnedSpan.nestedInvariant` relates
a nonempty result to the original owner and the sum of the actual
offsets. `nestedAddress` proves the resulting address fits. Empty
results need no address. `nestedSafe` establishes a safe read or no
load under the same owner and history assumptions, provided each
endpoint estimate is sound.

[The bounds proof](../../scaffolding/tests/proof_lean_slice_bounds.tower)
derives the estimates for every combination of literal and runtime
endpoints. A variable start can move the protected bytes within the
parent even when the child length is at most one. `childRoom` and
`nestedRoom` show that every nonempty watch has room for the maximum
length at every depth. `storedWord` uses the array cap to prove that
one plus the maximum fits either target word and that the inclusive
interval passes the next cut's width test. When the maximum reaches
zero, `noWatch` shows that all descendants keep the empty encoding.
A zero length on one execution alone does not justify ending the loan.

`observedCuts` compares 20 calls to the compiler's `slice_narrow`
with the model, including maximum word values and a shifted parent.
These are synthetic metadata cases. The caller observation above
covers a single fixed cut.

### Keeping a subrange with a variable start

The [window example](../../scaffolding/examples/stronghold_window.tower)
takes two `usize` parameters. It cuts a window from a five-byte
parent, takes the pair at offsets 1 and 2, saves a copy, then reads
through another cut. The pair may reach the last byte. Its suffix at
offset 2 is always empty. The [example and outputs](../../scaffolding/stronghold/README.md#borrow-a-subrange)
show why the last write is allowed.

`ShiftedPacket.projected` checks the four typed observations against
the expected slot numbers for source and reloaded Foundation at both
widths. The [symbolic replay](../../scaffolding/tests/proof_lean_shifted_replay.tower)
independently reconstructs each read. It requires each copy to use
two adjacent field stores, a fresh destination and one source. Each
descriptor carries its initial position and length plus the sequence
of cuts through which it arrived. Two views with identical watches
can come from different cuts. An empty view still has a history.
The replay recomputes each cut and read watch from the original
descriptor and the distinction between literal and runtime bounds.

`pathSafe` proves that following any such sequence with the actual
arguments preserves the nested loan invariant. For these captures
`evidence` recovers three requests and proves a safe initialized load
or a guarded miss for every start, end and index at any base where
the packet fits. The proof accounts for the writes preceding each
read. `replies` establishes the outputs for the three literal calls.
The driver also exercises a maximum-word argument computed by
complement. Its top-level computation is outside these captures.

### Checking the body of the slice helper

The [exporter](../../scaffolding/tests/proof_lean_byte_samples.tower)
now records the caller, its [frame layout](../../scaffolding/tests/proof_lean_holder_layout.tower)
and the [actual callee](../../scaffolding/tests/proof_lean_helper_rows.tower)
in the same admission. The four cuts share that callee. Source and
reloaded Foundation use different slot IDs. For example, the first
input and output are slots 37 and 36 in source and 33 and 32 after
reload. In all 16 calls the descriptors occupy disjoint, aligned
two-word intervals inside the caller and outside the six-byte array.
The returned data pointer can refer to the same array as its parent.

The [symbolic evaluator](../../scaffolding/tests/proof_lean_helper_run.tower)
works on the exact 101-row body in these observations. It distinguishes
references from copies and a null pointer from an unwritten field.
For example, with a five-byte parent and bounds 3 and 9 the first test
changes the upper bound to 5. Both the second test and the subtraction
must read 5 from the modified parameter, even though a copy still holds
9. The result has length 2. With bounds 5 and 9 the helper initializes
a null pointer and zero length, stores both and returns before any
pointer addition or subtraction.

The [combined theorems](../../scaffolding/tests/proof_lean_helper.tower)
pin the row sequence, check both branch expressions against the
latest writes and identify the unique successful path. `eachCut`
uses the nested loan to justify the arithmetic of every nonempty
step. `reads` composes the helper results and proves that all three
reads match the checked request model for every choice of endpoints
and index. `apart` separately proves storage separation at each call.

This result assumes faithful typed lowering and extraction, a live
owner, a correctly placed caller frame, fresh disjoint callee storage
and the modeled interpretation of the operations. The theorem covers
these observations. A general simulation of Foundation, arbitrary
callers, escaping references and concurrent changes remain open.

### Checking an indexed byte read

The [reader](../../scaffolding/examples/stronghold_window.tower) returns
99 when the index is at least the length. The in-range byte could
also equal 99. Comparing return values alone would miss an accidental
load from an empty slice.

The [proof](../../scaffolding/tests/proof_lean_reader.tower) includes
the operations of the reader bound to all three calls. For each of the
four admissions, `GuardByte.actions` reduces both candidate paths.
Each writes just the two fields in each of two local descriptors
before testing the index. On a miss the reader returns immediately.
On a hit it loads from the actual pointer and index operands and
returns that load's byte. `runAgreement` checks the choice against
the comparison and `unique` rules out the opposite choice.

[Slot checks](../../scaffolding/tests/proof_lean_reader_types.tower)
distinguish a span from its first field even when both have the same
address. They check signatures, scope, types and the layout used for
field accesses. The action proof separately checks the effects.
`GuardByte.linked` connects both checks to the caller's three
requests, the slice helper and the writes preceding each read.
It applies for arbitrary modeled endpoints, with target arithmetic
interpreted on representable inputs. It proves the actual indices
and recorded endpoints fit their target words. A hit names a live
loan's initialized byte with a nonwrapping address. A miss has no
payload access, including the empty suffix after the last write.

The theorem still assumes that the captured operations and slot
identities faithfully describe typed Foundation, the owner stays
live and the call frames are placed and separated as modeled.
Checking the proof term alone cannot authenticate the input.
See the [journal](../journal/2027-01-02.md#stronghold--prove-which-byte-the-guarded-reader-loads)
for the shared-expression regression and the replay results.

### Copying the reader's two words

A span argument holds a pointer and a length. Copying the pointer
can change the length that the next instruction loads. In
`HolderMove.wordControls`, placing the destination one word into
the source changes the pair `(48, 3)` to `(48, 48)` on both targets.
Both addresses are aligned.

The [caller history](../../scaffolding/tests/proof_lean_holder_order.tower)
checks how the reader receives its arguments. For the three calls,
the immediately preceding pair of field stores takes both words
from the same live source and writes a fresh argument. Source and
reloaded Foundation use different slot numbers. The [frame check](../../scaffolding/tests/proof_lean_holder_arguments.tower)
locates them by identity and proves the two intervals fit, are
word aligned and disjoint, and lie beyond the owner's bytes.

[HolderFrame.linked](../../scaffolding/tests/proof_lean_holder_frame.tower)
uses the [ordered word operations](../../scaffolding/tests/proof_lean_holder_words.tower)
at those addresses. For any memory containing the encoded source
pair, the preceding payload stores preserve it. The copy leaves
the source intact. The destination decodes to the promised span.
The reader returns a byte. The model records the address on a hit
and no payload load on a miss. The loan supplies the owner identity
separately from the two words. This applies to all four captures, for every
modeled pair of endpoints and every aligned frame base with room.

[HolderWalk.initialized](../../scaffolding/tests/proof_lean_holder_walk.tower)
discharges the source memory premise across the caller. It starts
with the six payload bytes and an empty initialization mask for
descriptors. The first two stores supply the pointer and length.
The proof then follows all 13 field pairs, four calls to the slice
helper, two payload changes and three reads in their original order.
An unwritten word cannot be loaded even if its bits are zero. Two
different addresses can both hold 99, so the proof tracks the address
as well as the value.

`HolderWalk.initializedUnique` proves that a walk exists and every
walk for the same capture, endpoints, frame base and starting bytes
gives the same three observations, final bytes and initialization
mask. This result concerns the projected caller. It relies on typed
lowering, faithful extraction, a live owner, separate call frames
and little-endian words. Omitted writes must leave the tracked
storage intact. The [journal](../journal/2027-01-02.md#stronghold--copy-borrowed-arguments-in-field-order)
records replay results and the scope of these assumptions.

### Reconstructing the caller from typed rows

In `shifted(0, 3)`, `saved` and `kept` describe the same two bytes.
Reading the pointer from `kept` and the length from `saved` can
give the expected output. Comparing only values would miss the
change in which variable supplied the length.

The [caller export](../../scaffolding/tests/proof_lean_holder_caller.tower)
keeps the parameter and statement rows for both widths, before and
after Foundation reload. The [layout check](../../scaffolding/tests/proof_lean_holder_caller_check.tower)
checks slot identity, alignment, separation and operand types.
The [projection](../../scaffolding/tests/proof_lean_holder_projection.tower)
follows aliases back to their holders. It requires the store to use
the loaded temporary and both halves of the copy to agree on the
source and destination. A second alias for the same holder works.
The [controls](../../scaffolding/tests/proof_lean_holder_caller_controls.tower)
also distinguish a coherent copy from another holder. That copy can
replay while changing the recorded route.

For these four callers, `HolderBridge.runFromRows` recovers the
capture and establishes the unique walk result for arbitrary
endpoints and starting bytes when the frame fits. It uses the
separately supplied entry calls and reader sentinel. It checks the
layout of scalar temporaries without executing every scalar operation.
The extraction from Foundation, ownership and frame assumptions
above still apply. The [journal](../journal/2027-01-02.md#stronghold--resolve-the-caller-from-typed-rows)
separates the kernel results from the interpreter tests.

### Preserving caller storage during a reader call

A borrowed slice takes two words. Suppose the previous call left
`(48, 2)` at the address the reader will use. Writing only a new
pointer must never give it the old length. Writing a fresh
`(0, 0)` makes the two words readable without authorizing a
payload load.

For the [shifted packet](../../scaffolding/examples/stronghold_window.tower),
the [layout check](../../scaffolding/tests/proof_lean_reader_layout.tower)
pairs 36 declarations with typed rows in each source and reloaded
layout at both pointer widths. It checks separation, size, alignment
and which slots the copies use. The view starts at offset zero in
source and two words into the frame after reload. The scratch slot
starts five words in.

The [entry proof](../../scaffolding/tests/proof_lean_reader_entry.tower)
relates the ordered size checks to room below the literal area.
The [reuse proof](../../scaffolding/tests/proof_lean_reader_storage.tower)
shows that stale bytes cannot establish initialization. A
16-byte-aligned caller base gives aligned addresses for both slots.
The [invocation](../../scaffolding/tests/proof_lean_reader_call.tower)
copies from a live caller slot to scratch, then to the view. For
one request with the stated invariants and room,
`HolderReader.transport` establishes the expected address and byte
or the miss result. It preserves every byte and initialization mark
below the old stack top, the live descriptors and payload agreement.

This projection assumes a live owner, faithful translation and
no interfering omitted writes. The single-call result supplies
the preservation step for the caller below. See the
[journal and replay commands](../journal/2027-01-02.md#stronghold--preserve-caller-storage-during-a-reader-call).

### Reusing the reader frame across three calls

In `shifted(0, 3)`, index 1 hits a zero byte. The caller then
changes the trailer from 67 to 68. The next read uses an empty
view and returns 99. The [re-entry controls](../../scaffolding/tests/proof_lean_reader_reentry_controls.tower)
inspect the reader's scratch and view slots *before* it copies the
new arguments. Both still hold the old bits. Neither can be loaded.
After the copies both contain a readable empty descriptor. The
caller's write and the earlier caller descriptor survive.

The [caller walk](../../scaffolding/tests/proof_lean_holder_walk.tower)
passes the storage returned by each read to the rest of the walk.
For each of the four measured layouts, `HolderBridge.runWithReader`
[constructs a walk](../../scaffolding/tests/proof_lean_reader_reentry.tower)
for arbitrary modeled endpoints and seed bytes. The caller's byte
address `f.w * origin` must be a positive multiple of 16.
The origin counts words. Depth must be below 128 and both
rounded frames must fit below the literal area. Use representable
machine words when applying this result to a target.

[`HolderBridge.agreeCalls`](../../scaffolding/tests/proof_lean_reader_agreement.tower)
compares this walk to one that reads directly from the caller's
descriptor. Both exist from the same initial packet and descriptor.
Any two completed walks agree on all three observations at indices
0, 1 and 0. An observation includes the address on a hit, so reading
a byte equal to 99 remains distinct from missing. The final states
agree on every byte and every initialization mark below the caller's
rounded top, including padding. This allows the caller's own writes
and excludes the retired reader frame.

The proof checks the extracted rows and the modeled descriptor
operations. It assumes faithful extraction, the supplied entry
calls and sentinel, little-endian words, corresponding machine
rounding and the ownership assumptions above. The [first comparison](../journal/2027-01-02.md#stronghold--carry-initialized-memory-through-three-borrowed-reads)
started with an empty descriptor mask and used separate packet
initialization evidence. The next check connects the two.

### Checking the initialization mark on every payload hit

A pointer and length may each have a value while the byte they
select has never been written. The [initialization proof](../../scaffolding/tests/proof_lean_holder_initial.tower)
reads the packet's recorded stores. For each field of the live
owner, `HolderInitial.exactMask` establishes that the initial bit
at its physical address is set exactly when that field was
written. Stores for another owner, field zero and fields past
the end earn no marks. The four measured packets have valid
byte stores for all six fields. These input checks matter because
the raw byte writer itself assumes a valid owner and field.

The [caller](../../scaffolding/tests/proof_lean_holder_walk.tower)
carries the marks through writes, descriptor copies and calls.
On a hit `HolderWalk.markedHit` uses the loan's initialized
member and the address computed by the checked index. Both
readers require a complete descriptor before applying the
[guard](../../scaffolding/tests/proof_lean_holder_checked.tower).

| Descriptor and index | Selected byte | Result |
| --- | --- | --- |
| (48, 2), index 0 | Zero with no mark | Failed load |
| (48, 2), index 0 | Initialized zero | Address 48 and value 0 |
| (48, 2), index 1 | 99 with no mark | Failed load |
| (48, 2), index 1 | Initialized 99 | Address 49 and value 99 |
| (48, 2), index 2 or (0, 0), index 0 | No byte selected | No address and value 99 |

[`HolderReader.missing`](../../scaffolding/tests/proof_lean_reader_call.tower)
proves that even after copying a valid descriptor through scratch
and the reader's view, a missing mark below the frame prevents the
hit. The mark check lives in the proof model. The compiled program
uses the existing bounds test. The [Foundation test](../../scaffolding/tests/execution_meaning.tower)
compares the outcomes of the checked memory operations separately.

The guard alone cannot justify a fabricated pointer or wrapping
address addition. For the measured requests, `GuardByte.Access`
and `Safe` relate target-word addition to mathematical addresses
and the machine limit. The theorem still assumes a live owner,
faithful extraction and absence of interfering omitted writes.
The [initialization results](../journal/2027-01-02.md#stronghold--require-initialized-bytes-on-borrowed-reads)
stop at the final read within each call.

### Returning from a borrowed read

Consider the [window example](../../scaffolding/examples/stronghold_window.tower).
After the first call to `read`, the second call may reuse its
stack addresses. The first call's scratch pointer and length can
still have valid marks in memory. The returned frame is outside
the live stack. Entering it again preserves its bits and clears
its marks, including the padding.

[The model](../../scaffolding/tests/proof_lean_reader_activation.tower)
starts after argument evaluation. It distinguishes three outcomes.

| Outcome | Memory | Caller state |
| --- | --- | --- |
| No room for the frame | No change | No entry or peak change |
| Read fails after entry | Earlier stores remain, including a first word whose length could not be read | Restore the caller and retain the peak |
| Return | Keep reader writes and the observed address and byte | Restore the caller and retain the peak |

Only the byte is the return value. The address distinguishes
a miss from a hit returning 99. The [copy proof](../../scaffolding/tests/proof_lean_reader_transfer.tower)
recovers the previous reader's result when failure memory is
discarded. All three outcomes preserve the caller's bytes and
initialization bits below the old top.

To leave, restore the saved pointer count and caller frame,
use the callee frame as the new stack top and decrement depth.
A pointer store can replace an existing identity in place.
[Restoring the count](../../scaffolding/tests/proof_lean_reader_identity.tower)
therefore requires separation. Every saved slot starts below the
old top, and every completed update starts at or above it. The
proof restores the entire list, even after repeated updates of
one local. Cells from the four measured layouts also bound
whole words. The pointer parameter starts exactly at the old top
in both reloaded layouts.

[`HolderBridge.returnCalls`](../../scaffolding/tests/proof_lean_reader_activation_walk.tower)
relates the three calls to the recovered caller operations.
Each return supplies its restored state to the rest of the walk.
The final peak is the greater of the supplied peak and the old
top plus one rounded reader frame, 160 bytes at width four or
304 at width eight. This assumes an active caller, a peak between
the old top and the ceiling, and the earlier layout and loan
conditions. This projection treats slices as single operations.
The next result counts their stack reservations too.

The [range proof](../../scaffolding/tests/proof_lean_reader_retired.tower)
requires backed stack memory and separate live heap and literal
regions at or above the ceiling. It excludes positive spans crossing
the restored top below that ceiling. [Re-entry](../../scaffolding/tests/proof_lean_reader_exit.tower)
then requires fresh stores before either descriptor word can
supply a value. This argument assumes valid caller addresses and
nonwrapping target arithmetic for the measured reads.

The [executable tests](../../scaffolding/tests/execution_suite.tower)
exercise the actual deferred cleanup on a separate nested reader
over a heap allocation. Checked heap mode does not support taking
the address of a local descriptor in the window example. The
theorem takes completed pointer updates as input. Deriving those
updates and all corresponding byte stores from typed operations,
covering every accepted program and proving concurrent safety
remain open. See the [replay and test results](../journal/2027-01-02.md#stronghold--restore-the-caller-after-borrowed-reads).

### Stack space for seven borrowed calls

One invocation of [`shifted`](../../scaffolding/examples/stronghold_window.tower)
makes four slices, then three reads. Each callee returns before
the next one enters. The caller stays live throughout, so its
space counts once alongside the **larger** rounded callee.
The [helper layout check](../../scaffolding/tests/proof_lean_slice_slots.tower)
uses 77 declarations from each of four admissions. It distinguishes
the helper's one-word pointer parameter from the two words in
the caller where the helper returns a pointer and a length.

| Pointer bytes | Caller | Slice | Reader | Total bytes | Last caller base |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 976 | 336 | 160 | 1,312 | 3,930,848 |
| 8 | 1,952 | 656 | 304 | 2,608 | 3,929,552 |

[`HolderPeak.exactBase`](../../scaffolding/tests/proof_lean_slice_calls.tower)
proves that the space and depth test passes exactly when the
caller starts at or below the listed address and the current
depth is below 128. The stack ceiling is 3,932,160 bytes.
For example, at the last base and depth 127 the helper fits
exactly. Moving the caller up 16 bytes still leaves room for
the reader, yet the first slice can no longer enter. A failed
entry leaves the previous peak intact. See the
[boundary checks](../../scaffolding/tests/proof_lean_slice_peak.tower).

For a live caller at a positive, 16-byte aligned address, require
positive depth, enough room and a previous peak between the
current stack top and the ceiling. Each saved caller pointer
record must start below that top. Under these conditions,
`HolderBridge.sevenCalls` relates the [order of the calls](../../scaffolding/tests/proof_lean_slice_schedule.tower)
to the recovered operations. The final peak is the greater of the
previous peak and the caller base plus the total in the table.
Clearing the helper frame preserves the input descriptor.
Saving the result below the old top then gives the same caller
bytes and initialization marks as saving it without clearing
the helper frame. Subsequent steps use that caller state.
The model omits retired slice scratch traffic and keeps the
caller's pointer records fixed in this walk.

[Separate proofs](../../scaffolding/tests/proof_lean_slice_output.tower)
show why a record for the destination matters. Given a completed
pointer save between two groups of local saves, a matching caller
record keeps its new identity across truncation. If the address
had no record, truncation discards the new record even though
the stored bits survive. A successful pointer store alone cannot
establish that the length was initialized. The [Foundation controls](../../scaffolding/tests/execution_meaning.tower)
check those distinctions by explicitly reserving or omitting
the record and restoring the saved count.

The proof assumes faithful extraction, valid addresses and the
earlier loan and noninterference conditions. The space bound
concerns this Foundation model. Actual guest execution still
needs to justify the metadata updates, including the ownership
of the returned view. See the [results and remaining work](../journal/2027-01-02.md#stronghold--budget-the-four-slice-calls-and-three-reads).

## Acceptance order

1. **Enforce the profile from the build.** Check the final expanded
   program before emitting or running it. Follow entry points, exports,
   initializers and resolved callees. Reject unknown operations,
   unaccounted call targets and unverified inputs. No module can opt
   out or substitute its checker. Exercise raw Foundation, a new
   spelling, staged generation, imported helpers, aliases, callbacks,
   changed dependencies, cached objects and mixed units. A rejection
   must identify the source and prevent output or execution. Compare
   default builds and successful checked builds at one and four workers.
2. **Specify and prove safety.** Give the executable Foundation model precise
   allocation identity across reuse, lifetimes, byte initialization,
   type validity, bounds, ownership, permissions and checked failure.
   Compare transcripts and first invalid operations at both pointer
   widths. Include aliasing, relocation, stale handles and overflow.
   Mechanize preservation, progress up to declared failures, memory
   safety and race freedom. Connect the actual checker and admission
   decision to the theorem. Audit axioms independently and reject
   altered derivations. Extend the theorem with each subsequent rule.
3. **Infer ownership and borrowing.** Infer access from code. Replay
   each step with a small checker that binds the evidence to the
   program, target layout, policy and dependencies. Cover calls,
   branches, loops, moves, casts, generics, allocation and cleanup.
   Reject deleted, substituted and stale evidence. Keep necessary
   runtime guards in optimized builds. Foreign boundaries require
   explicit reviewed contracts.
   Infer shared reads, exclusive writes and automatic cleanup for
   nested allocations. Support safe pointer operations with evidence.
4. **Support general programs.** Exercise arrays, slices, strings,
   vectors, maps, allocators, arenas, recursion, generics, callbacks,
   error handling and foreign calls with positive and negative cases.
5. **Fast ECS.** Meet the ECS check below, including archetypes,
   sparse components, relationships and generational handles.
6. **Intuitive threading.** Meet the concurrency check below, including
   shared state, synchronization, atomics and requested determinism.
7. **Compiler self-hosting.** Pass the full compiler check below and
   include the features used by the compiler in the proof.
8. **Performance and usability.** Meet the beginner and measurement
   checks below for the earlier workloads.
9. **Reproduce the result.** Repeat the self-build, proof audit,
   examples, rejection corpus and performance comparisons in CI.
   Publish the scope, trusted code, remaining assumptions, measurements
   and editable examples on tower-lang.org as features land. Include
   collections, ownership, ECS simulations, threading and intentional
   safety violations. Run adversarial, differential and sanitizer
   tests, offline proof replay and the full Jenkins qualification.
   Distinguish the native and Playground paths.

## Required workloads and usability

* **Compiler self-hosting.** Inventory every Tower compiler unit and
  its dependencies from the build. Compile the compiler itself under
  Stronghold, then use that compiler under the same policy to rebuild
  itself from clean sources. Compare the two distributions and run
  the existing bootstrap and language suites. Check a deliberate
  violation in a compiler dependency. No unchecked Tower units, blanket
  compiler exemptions or fallback to ordinary Tower. List external
  LLVM and platform contracts separately.
* **Fast entity component system (ECS).** Support tables with multiple
  component types, queries, initialized storage, moves, growth, removal
  and stale handles. Use actual compiler passes and a simulation update.
  Compare with equivalent raw Tower using identical data, layout,
  optimization and synchronization. Inspect optimized loops for
  vectorization, redundant checks, allocation and synchronization.
  Require no added per-row overhead in the direct traversal and no
  reproducible throughput regression beyond measured baseline variation.
  Record warmup, sample spread, wall time, CPU time, memory and compile cost.
* **Threading.** Infer reads and writes through helpers. Schedule
  disjoint work concurrently and order conflicting work. Keep storage
  alive through joins, cancellation and failures. Exercise real
  overlap, nested work, worker reuse, aliasing across partitions,
  deferred structural mutation and cleanup. Check equivalent results
  at one and multiple workers, sanitizer runs and scaling against raw
  Tower. Measure the second invocation on the same pool separately.
* **Beginner experience.** Start with values and plain verbs such as
  read, write and move. Infer lifetimes, partitions and joins in
  everyday code. A beginner should be able to update positions from
  velocities, split work and fix an overlapping write without manual
  lifetime notation, proof terms or synchronization primitives.
  Point to both conflicting uses, say what is still using the data,
  and suggest a safe edit. Test examples and diagnostic locations.
  Observe first-time users completing these tasks with the guide
  alone and record where they need help. Automated output checks
  alone cannot establish that people understand a feature.
