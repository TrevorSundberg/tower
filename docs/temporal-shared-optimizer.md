# Make Temporal a client of Tower's shared optimizer

**The idea in one sentence.** Compile a lot of local work into a fast
helper, remember only what matters across its boundary and inside it
for exact repair, and skip the helper when its inputs, effects and
execution limits permit reuse.

## The request for the compiler team

As we bring the relevant parts of SPIRV-Tools, LLVM, Binaryen and MLIR into Tower,
please design the shared instructions so the optimizer can answer
three questions about ordinary Tower code.

1. What can run directly with private mutable scratch?
2. Which exact inputs can change this particular result?
3. What is the least information Temporal must retain to repair and
   inspect this execution correctly?

The ambition is to leave Temporal enabled during normal use, including
while Tower compiles itself. A small edit should be able to skip a large
function. A large edit should run close to ordinary compiled speed.
Writing a history record for every temporary load, store and arithmetic
operation makes both goals harder.

Take the useful part of the shader model. Give an invocation a few
inputs, substantial private work, and clearly defined outputs. Inline
helpers, specialize, unroll profitable loops and keep intermediates in
registers or reusable local storage. Preserve the independence of the
results that can change separately. Real shader programs can have loops,
mutable storage, shared memory, atomics, barriers and other effects.
The compiler still has to account for those.

**Make the code inside an invocation large when that helps. Keep the
set of things that wake together small.** The compiler could issue 64
independent invocations together and still repair one of them tomorrow.

## An ordinary Tower example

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

The first call checks four boxes and ticks four. The second checks
three and ticks two. Both start with an empty checklist. Together they
read seven input bytes. If the checklists are provably private, keeping
a separate history of their initialization, seven internal reads and
six internal writes may be avoidable. The code still does that work.
Neither checklist needs to become persistent application state.

- Change A's last byte from 4 to 2. Its answer changes to true. All
  of B can stay asleep.
- Change 4 to 8 instead. A needs attention, but its answer is still
  false. A consumer of only that answer can stay asleep.
- Change B's last byte. The earlier repeat ended the call before
  that byte. If the repeat disappears on a later edit, B must then
  observe the current fourth byte and subscribe to its producer.
- Redirect the pointer to equal bytes. The answer may be identical.
  The subscription must still move. Edit each producer separately
  to test both directions.

This is why a pointer equality check, a hash alone or a handwritten
dependency list is inadequate. Track the bytes, lengths, lifetimes,
selectors, failed lookups, EOF and other observations that mattered
along the path actually taken. The compiler can prove some ranges
statically. Record the dynamic choices it cannot prove.

## What the shared instructions can already tell us

We tried a read-only query on this ordinary Tower source.

```tower
import tower;

fn marked(x: u8): u8 {
    var a: u8[256] = default;
    a[x] = 1;
    return a[7];
}

print(marked(7));
```

The result is 1 exactly when x is 7. The interesting question is
what the compiler can establish **before** executing the function.

For both 4-byte and 8-byte pointers the checked function had eight
rows. The private query found the local owner at row 2, a zero fill
of all 256 bytes at row 3, a one-byte write selected by x at row 5
and a one-byte read of index 7 at row 7. The write can land anywhere
from 0 through 255. It still touches just one byte per invocation.
The return is a byte. No address leaves through it.

Shrinking the array to 255 or widening the index to usize stopped
the proof at the first index. Leaving out initialization or exposing
the address as an integer stopped it too. The prototype also stops
at operations it does not understand. An ordinary conditional is
legal even when the analysis cannot yet explain it.

This is one small part of the proposed optimization. We ran a
private analysis on real compiler output. We did not omit records.
To do that safely we still need the lifetime, external alias, step,
trap, inspection and convergence checks described below.

### What must be initialized, and what actually changed

A [second experiment](journal/2027-01-01.md#byte-initialization-across-nested-calls-kinmenb)
passed an interior pointer through two helpers. In a six-byte array,
byte 2 selected byte 4 or 5. Both branches wrote byte 3. These are
three different questions the shared analysis can answer.

- Which bytes might be read before a write? The caller must supply
  2, 4 and 5 for all paths to be safe.
- Which bytes might be written? Include a byte if any path writes it.
- Which bytes must have been written on a normal return? Both paths
  wrote 3, so the caller could read it without first clearing it.

The private query checked ten cases at both pointer widths. Removing
one required initialization exposed the missing byte. Removing one
arm's write lost the guarantee about byte 3.

Temporal needs a fourth answer. **Which source supplied this visit?**
If 4 and 5 are equal and the selector switches from 4 to 5, a reader
of the answer can stay asleep. A later edit to 5 must now wake the
selected read. An edit to 4 must leave it alone. Graph and Fast
matched fresh execution at both widths over 24 publications and
four cancelled previews per configuration. Both still recorded the
full bodies. The proof and the runtime observation complement each
other.

## What we measured on the compiler

A spelling suggestion uses three scratch rows to calculate one edit
distance. We exercised the same distance algorithm for two word pairs.
We compared recording its ordinary body, putting a direct call around
each comparison, and computing both answers in one direct call.

| Representation | x64 live bytes | Wasm live bytes | Distances computed by direct calls |
| --- | ---: | ---: | ---: |
| Record the body | 619,892 | 415,412 | Instrumented internally |
| One call per pair | 48,268 | 28,596 | 20 |
| One call for both pairs | 47,804 | 28,404 | 34 |

Bytes are for the whole guest after the first edit. Computation counts
cover the initial image, nine publications, six cancellations and six
restorations on each target. A fresh direct execution for every action
would do 44 comparisons. The combined helper ran 17 times, each time
computing two distances. Joining the answers saved another 464 bytes
on x64 and 192 on Wasm at the cost of 14 additional comparisons.

The separate version retained about **92% less on x64 and 93% less on
Wasm** than recording the body. These private tests ran in ordinary
mode on x64 and metered mode on Wasm with
explicitly declared external reads and different logical instruction
streams. Each version had its own fresh reference. We have yet to
demonstrate that the optimizer can make this transformation on the
original program while preserving its entire logical history, or that
it improves elapsed time. [Experiment and controls](journal/2026-12-31.md#where-to-stop-inlining-a-spelling-comparison).

There is a second opportunity even where the body must stay inspectable.
In one compiler growth edit, 11,864,828 visits came from 49,760 sites.
For eligible repeat visits, 95.15% repeated the ordered producer
**sites**, while only 5.03% repeated the actual producer **identities**.
Share the description of the work. Preserve which occurrence supplied
each input. [Census and limitations](journal/2026-12-31.md#charge-the-shared-and-per-visit-parts-of-a-compiler-history).

### An eight-byte local in the real decimal parser

We measured the compiler's
[`semantic_decimal_magnitude`](../scaffolding/compiler/semantic_integer_literal.tower)
through [the literal scanner](../scaffolding/tests/compiler_source_repair/literal_scan.tower).
As it reads digits, the helper checks for overflow, then updates a
private `u64` named `number`. On either exit it writes the accumulated
value through a caller's pointer. These two writes have different
lifetimes even though the lowered code uses pointers for both.

| Input | Stores to `number` | Loads | Byte versions | Reader links | Bytes in those two tables |
| --- | ---: | ---: | ---: | ---: | ---: |
| `12345678` | 9 | 17 | 72 | 136 | 3,328 |
| `18446744073709551616` | 20 | 40 | 160 | 320 | 7,680 |

Graph and Fast agreed at both pointer widths. Each populated version
and link took 16 bytes in these runs. The counts exclude spare capacity,
the instructions and the separate records for addresses. They measure
the current representation. We have yet to remove any of these records.

For eight digits, the helper accounted for 2,198 of 2,863 live rows
on Graph with four-byte pointers. Yet changing the last digit from 8 to
9 dispatched just 60 operations across the program. An optimizer that
always ran the entire helper after a change could lose that advantage.

**Preserve the relationship between an address and the local it came
from.** Even the assignment to `number` went through a saved pointer.
An analysis that recognized only a direct store missed it. Prove that
all eight bytes have one writer per store in this call, then test
whether a single writer identity and a byte offset can answer every
original dependency query. Preserve the digit where overflow occurs,
the prefix returned on failure, the caller-visible write and the points
where an edit can stop. Measure the extra proof and indexing costs.
[Observer and controls](journal/2027-01-01.md#the-decimal-accumulator-in-graph-and-fast).

## What to preserve in the shared instructions now

Give the checker, optimizer, interpreters, CPU and GPU generators,
Wasm writer, debugger and Temporal a common account of each operation.
Use the same checked entities, structured block results, label arguments
and operation table. Keep these passes above target-specific lowering.
Avoid a separate Temporal compiler or a pass confined to LLVM. Keep Foundation as the semantic interchange.
Publish analysis results as derived components of the owning world.
Keep the existing order of the toolchain migration. We can preserve
the necessary information before we implement the full optimization.

| Shared fact | What Temporal needs it for |
| --- | --- |
| Logical operation, source span, call site and inlining path | Trace optimized code back to the work a visit represents. Distinguish repeated calls and unrolled iterations. |
| Checked type, target byte layout, defined bits and arithmetic rules | Compare results exactly, including signed zero, NaN payloads and observable padding. |
| Value uses, branch conditions, loop exits, live values and immediate post-dominators | Enter affected work, stop at convergence, and find the first valid control-flow join. |
| Allocation identity and lifetime, address space, ranges, aliasing, initialization and escape | Separate local scratch from caller memory, shared state and other invocations. |
| Reads, writes, possible traps, logical step charges, calls, atomics, barriers and ordered effects | Determine when work can move, run together or be omitted. End history at the same trap or limit. |
| Proof assumptions and the inputs that justified them | Recheck a proposed transformation when the callee, code, layout, target capabilities or effect contract changes. |

A source location alone cannot identify a dynamic occurrence. Keep
the static origin mapping once for the code. Bind visits to their
actual ordered producers at runtime. When a pass rewrites, removes,
duplicates or combines instructions, it must update the mapping and
proofs or invalidate the affected analysis. The mapping may be many
to many. Keep the ordinary build free of per-visit recording costs
when recording is off.

For example, an optimizer can reuse the arithmetic of two equivalent
expressions. Two loads through equal pointers on opposite sides of
a store might read different versions. Moving a check above a branch
might introduce a trap on a path that used to skip it. Unrolling a
loop does not erase the places where an edit can change its exit.
Treat these as concrete tests for the new passes.

### Where this fits in the new row implementation

There is a concrete place to start in [Tower's instructions](tower-instructions.md#what-a-function-consists-of).
The following are proposed uses of existing facilities.

- [OpSource and OpAccess](../scaffolding/compiler/operation_types.tower)
  already describe an inlined source chain and facts such as memory
  space, ordering, alias group and shader resource. Keep a zero group
  unknown. Two copies of one row can still be different executions.
  A resource number alone cannot say which bytes a visit observed.
  In [build_load and build_store](../scaffolding/compiler/operation_build.tower)
  ordinary accesses currently use index zero. Treat that as unknown.
  Let a proof supply a more precise range when one is available.
- [BodyCopy](../scaffolding/compiler/operation_body.tower) already
  remaps sources and values. Try emitting a separate, optional relation
  from logical operations to transformed rows as it copies, replaces,
  duplicates or omits work. Include an explicit reason for omissions.
  Freeze that relation with the body. A single old-to-new row number
  cannot describe both an unrolled loop and two expressions sharing
  one computed value. Do not enlarge every row to hold visit data.
- Use [value uses](../scaffolding/compiler/operation_uses.tower) and
  [numeric ranges](../scaffolding/compiler/operation_ranges.tower)
  to help prove where scratch stays private. A last use of an address
  does not prove the last use of the storage through aliases. Combine
  this information with access and escape checks. Use the control-flow
  graph to find joins, including early exits and paths that trap.

When caching a [function summary](optimizer.md), record exactly
which callee facts the caller used. The [row digest](tower-instructions.md#what-a-function-consists-of)
omits symbol addresses. Rebind symbols in the new checked world
before trusting a cached result. For a test, redirect a call to a
function with the same signature that reads a different byte. Even
if both return the same bits and the caller's rows look identical,
the old read dependency is wrong. A caller that relied on the old
byte range must also reconsider its proof.

There is already a good first test in the
[label-to-block transformation](../scaffolding/compiler/operation_blocks.tower).
It can synthesize a local, a store and a load to carry a value across
a jump. Preserve the logical jump and argument. Mark the additional
traffic as compiler-generated and prove what it can affect. A callback
only on copied rows will miss that traffic. Account for operand
swaps and roll back the associated analysis when a writer cuts rows.
Publish the relation when the new body is complete.

For the inliner, try copying the same helper twice,
then unroll a loop in only one copy. Check that the two copies can
still wake separately. Change a producer to an equal one, then edit
both producers in turn. Make one copy exit early and make its neighbor
trap. Check the charge, the trap offset and the entry result separately.
That tests information the optimizer needs to preserve even before
it changes a single byte of the recorder.

In that test, keep a caller's local byte live across both calls.
Give the helper a local at the same original frame offset. When
combining the bodies, assign distinct storage wherever lifetimes
overlap. The copier preserves plain offsets and interns access
descriptions. Recheck alias groups in the combined body or mark them
unknown. A copied source chain says where a load came from. It cannot
prove the load still reaches the right byte.

For scratch, start with `build_address_leaves` and the shader writer's
[width check](../scaffolding/backend/device_fit.tower). A field address
or a fill can set the local's address-use flag even if the storage
stays private. Follow derived addresses. Prove which bytes are written
before any read, including padding where observable. An uninitialized
array or struct can retain previous contents. Reusing a worker's buffer
must never turn those contents into an untracked input.

**A small test for the inliner.** We built a caller and helper with
[Tower's instruction writer](../scaffolding/compiler/operation_body.tower)
and ran the [execution model](../scaffolding/compiler/operation_meaning.tower)
at both pointer widths. The caller stores 7 in a local, calls the helper
with 11 and 13, then adds both results to the local. The helper stores
its argument in its own local and reads it back. Each local is a
four-byte word at offset zero in its original frame.

| Arrangement | Result at both widths |
| --- | ---: |
| Ordinary calls with separate frames | 31 |
| Copy both bodies without moving their locals | 37 |
| Keep the caller at 0 and use 4 for each completed helper in turn | 31 |
| Keep the caller at 0 and give the helpers 4 and 8 | 31 |

The deliberately wrong copy passed the row checker. Every access fit
the frame, but the last store of 13 replaced the caller's 7. The two
helpers could safely share one slot here because the first result had
already been loaded and its address never escaped.

Even the copy that returned 31 needed more work. Ordinary calls took
19 model steps. The copy took 13. With 14 steps available the ordinary
program ran out and the copy returned 31. With room for only one
aligned frame or one more call, the ordinary program trapped at the
first call and the copy finished. Preserve the logical charges and
the point of failure when eliminating a physical call. These are
[private probes](journal/2027-01-01.md#copying-two-helpers-into-one-frame)
of possible transformations. They do not establish a production compiler bug.

### Two tests for the shared optimizer

**Two addresses can become one.** In the
[device function test](../scaffolding/backend/device_fit_test.tower)
the caller passes a selected element and element 6 to a swap that
also increments each argument. Run with selector 2, then 6, then 2,
starting each time with the same data. At 6 both arguments refer to
one word. The first increment reads 16 and writes 17. The second must
read 17 and write 18. The next swap makes output slot 1 equal to 19.
At selector 2 that slot ends at 18. All three runs fit six functions.

Both software models agree. In a deliberate error we made the second
increment see the original word. The old case still passed. The new
one caught 18 where it expected 19. The models refit each case.
The first swap has the same pointer types at both selectors. Only
at runtime do the two offsets coincide. Each call needs its own
relation between addresses and writers.

**One vector can carry four independent results.** A proposed test
for [add4](../scaffolding/tests/driver_codegen_policies.tower) starts
with five words `[10, 20, 30, 40, 50]`. Read the first four, add
`[1, 2, 3, 4]` and store into the last four. All reads happen before
any store. The result must be `[10, 11, 22, 33, 44]`. Change the
third input from 30 to 31. Only the fourth output word changes,
from 33 to 34, even though the third word was overwritten.

Run this with vectorization on and off. Interleaving each load with
its store would produce `[10, 11, 13, 16, 20]` on the original input.
Preserve the version each lane read, its logical byte range and its
destination when packing operations together. One machine instruction
can implement several results that wake different readers.

## Three decisions the optimizer can make independently

**Choose a unit of invalidation.** Start with a loop iteration, a
helper, or one result within a helper. Prefer substantial private work
and few incoming and outgoing values. Split at independently changing
outputs, observable writes, possible early convergence or unresolved
effects. A single function can contain several such units.

**Choose how to execute it.** Use ordinary inlining, scalar replacement
of aggregates, propagation, dead store elimination, loop optimization
and vectorization where valid. Keep a direct entry for ready work and
a way to enter only the affected portion of a partially changed unit.
Reuse stack storage or worker-owned buffers when their initial state,
last reader and lifetime are proved. Charge scratch, initialization
and spills. An allocation whose address, failure, budget or cleanup
is observable cannot silently disappear.

**Choose what has to survive the visit.** Keep static instructions,
internal use relationships and layouts once. For each visit, retain
only the dynamic facts required to distinguish it, bind its inputs,
repair its outputs and preserve every observable part of the logical
history. These can include exact selections, control outcomes, reader
links, values at possible convergence points, effects and terminal
state. Use a lossless representation. A repair restarts at the start of
the recorded piece that holds the changed operation. It never starts
earlier, and never goes backward from there. Such a piece has no call,
no loop and no effect outside, and depends on its recorded inputs
alone. If an intermediate is needed beyond its piece, retain it or
split there. Do not reconstruct it by rerunning what stands before the
piece. The inspector may run such a piece again to show a value inside
of it, and also a whole private call that is proved to depend on its
recorded inputs alone and to have no effects. So values that only an
inspector would read need not be kept. The owner decided this on
1 January 2027.

One place to keep that information is the proposed
[`memory_add` operation](optimizer.md). When a redundant store emits
no row, tell clients what happened to its logical write. Suppose the
caller writes 7, a branch conditionally writes another 7, and then
the caller reads the word. A physical store can disappear while the
conditional write still supplies the read. Turn the branch on, edit
each producer separately and check which one wakes the reader. Cancel
and undo the change. Put a step limit immediately before that write
and check the last visible operation too.

The attractive special case is a chain in which each next operation
is known to be affected and ready. Execute through it directly. If a
mask can make two inputs equal, check its result before continuing
into its dependents. For example, changing 3 to 7 leaves the low two
bits at 3. A long calculation using only those bits can stop there.

Test an earlier branch that grows by one logical step. A helper
still receives exactly the same bytes but now reaches the step
limit just before its second store. The first store must survive
and the history must end at the limit. The second store must never
happen. Undo the edit and check both stores, their readers and the
output against fresh execution. A direct entry must be able to stop
partway through. General forward repair remains available for every
legal program and edit.

## How an edit works

1. Apply the byte edit to the proposed input revision. For insertions
   and deletions, derive positions from order. Find contiguous shifted
   matches by indexed lookup independent of suffix length, verifying
   all relevant recorded inputs before reuse.
2. Wake affected consumers in occurrence order. A new producer with
   the same bits still takes over its readers. Propagate only the
   results or byte ranges whose bits changed.
3. For a changed decision, follow the new path from that decision
   to its immediate post-dominator using earlier recorded operations.
   Compare every byte written on either path and the region's live-ins.
   Account for writes that disappeared. A trap can end the path first.
4. Derive scheduling state from recorded thread operations and rejoin
   at the first equal state. Batch only work whose dependencies and
   ordering allow it. Workers own scratch. The coordinator validates
   producer identities and revisions, then publishes in order.
5. Publish a successful proposal atomically to the user. Cancellation
   leaves accepted input, output, subscriptions and resources intact.
   No checkpoints, backward execution, suffix replay, refusal of
   unequal lengths or whole-program recording as a repair fallback.

## The design: records over rows

Today's recorder keeps 56 bytes for every operation that has run, and
its links on top of that. The next one works on
[Tower's rows](tower-instructions.md) and keeps one **record** for a
whole piece of work. This is the plan for it, and the first two steps of
it are built, see [the order](#in-which-order). The numbers come from
[counting in the model](journal/2027-01-01-2.md#temporal--how-large-a-record-should-be)
and from [the recorder itself](journal/2027-01-02.md#temporal--recording-in-the-model-of-the-rows).

### What a record is

A *visit* is a call, a loop, or one round of a loop, together with
everything that runs inside of it. A visit without another one inside
is one record. In every other visit, each piece of code between two
visits is a record. So a record never contains a call or a loop, and
compiled code knows where each one begins and ends.

Some rows are always a record of their own, and cut every visit around
them: `print`, every call of the host, `allocate`, `reallocate` and
`free`, atomic accesses, waiting and notifying, starting and joining a
thread, and `await`. Threads take turns only there.

The cut depends only on the rows that have run, so a repair makes the
same one as a fresh run. Recorded runs always take the same rows, from
one fixed recipe of the optimizer, whichever engine runs them. The
level then only says how much work goes into the machine code. Level 0
rows serve to stop inside of a record. They never cut one.

One function says where a record ends, `record_cut` in
[`operation_records`](../scaffolding/compiler/operation_records.tower),
and everybody asks it. If records
turn out to cost too much time, it can join small visits into one
record. In the programs below, joining all visits of up to 256 rows
would save 0.2 bytes per row, and up to seven times as many rows would
run again. So nobody joins them now.

### What the history keeps

A record keeps only what nobody can find out again without it:

- **How it went on**, where no value tells it. An `if` that asks for `i < 8`
  keeps nothing, because `i` is known. If one value from memory decides
  about the whole record, this value is kept. Otherwise it is the *way*:
  one number for all choices of the record together. For a loop whose
  rounds all go the same way, it is only how often it went on.
- **Values that follow from memory**, if the next record gets them, or
  if a place or the bytes that it writes follow from them. Of
  `from[0] + from[1]` only the sum is kept. If one record reads a number
  and the next one computes a place from it, that is the number.
- **What came from outside**: an answer of the host, or the address of
  new memory, if somebody needs it.

In front of all records stand 16 bytes: how many there are, and how the
run has ended.

What follows from known values by adding a number, or by multiplying
with one, is never kept. A record that gets `i` and hands on `i + 1` is
an example, and so is the place of `text[i]`. Neither are bytes that a
record only moves from one place to another.

Nor is a value that a record has only **read for the next one**, if that
one just compares it or writes it somewhere. An example is the next
letter of a text. Whoever wants to know it reads it where the first of
the two has read it, as it stood there at that time. In the meantime the
program may have written another letter there, so the place alone
doesn't say enough. Both records are readers of this place: an edit of
it concerns the second one even if the first one comes to the same
result.

So somebody who goes through a history knows without the memory of the
program which way each record took, which values one hands to the next,
or where it has read them, where it reads and writes, and what it
writes, unless it only moves it. And nobody has to run one record for a
value of another.

Some of the kept values are places themselves, such as the start of a
word that the program had written down. Behind an insertion they all move
by the same distance. Then one entry says so for the whole stretch of
records, and nobody rewrites them.

Everything else is made from this when somebody needs it. It can be
thrown away at any time:

- **What a way means.** The values and bytes that it takes from outside,
  those that it leaves behind, which of them may move, its steps as
  level 0 counts them, and the most calls and frame bytes above its
  start. One description serves all records that went this way. Memory
  that nobody outside can see isn't in it. The query about private
  scratch finds that.
- **A summary for each larger visit**, see below.
- **Who reads what.** The places follow from the records, so a search
  finds every reader of a byte. An index only makes it faster.

To show a value inside of a record, the inspector runs that record
again from its inputs. A record depends on nothing else, and has no
effect outside. The owner has allowed this for every record, and for a
whole private call (1 January 2027).

### What a debugger gets

The Playground is to get a visual debugger that walks through a recorded
run and shows the history as it is really saved (the owner, 1 January
2027). So the layout of the records is data, in
[`operation_record_layout`](../scaffolding/compiler/operation_record_layout.tower):
for each byte of a record the row it belongs to, its place, its width and
its form. Whoever writes or reads a history goes by this table, so the two
can't differ. It is made while compiling, and a record gets no larger for
it.

[`operation_record_view`](../scaffolding/compiler/operation_record_view.tower)
gives the run as a list of records with their rows. For every value it says
one of these, and never nothing:

- it is **saved**, and where,
- an instruction of this record **computes it again**, or **reads it again**
  from the memory of that time, and who has written it there. That can
  also be an instruction of the record in front, which has read it for this
  one,
- the run has **begun** with it,
- it came from outside and nobody needed it, so it is **not known any
  more**,
- there is none, because the call hasn't come to this instruction, or
  has gone by on another way, or because a pass of the compiler has changed
  it. Then it says which one, by the
  [relation](optimizer.md) between the rows.

`print_history` shows all of that as text:

```
print_history ROOT DEPFILE game.tower --set game.moves=10 --edit "game.moves[5]=3"
```

It calls the function in the file with the memory that the options
describe, and shows its source, its instructions and every record: the
bytes, what they mean, and the values that aren't saved. Then it changes
the memory and shows which records come out differently, and why. Such
texts stand beside their programs in `scaffolding/tests/history`, and
the check compares them byte for byte. `stars` is the one with a value
that is read for the next record.

### What may move

Insert one letter in front of a text. The program reads every later
letter one place further on, and most of its work stays the same. So
the description of a way says which of its inputs **may move**: those
that it only hands on, compares or uses as a place.

This is a claim, so it has to come from the operations. The operation
table says for each operand what happens to the row if that operand
moves by a distance:

| Mark | What it says | Where it stands |
| --- | --- | --- |
| `Same` | The row hands it on as it is | what `select` chooses from, `bits`, the value of a `store` |
| `Along`, `Against` | The result moves by the same distance, or by it in the other direction | `add`, `sub`, `field`, the base of `index` and `back`, `convert` between integers as long as the number fits |
| `Times` | The result moves by a multiple of it | the number in `index` and `back`, `mul` and a shift to the left by a known number |
| `Asked` | The answer has to stay the same | every comparison |
| `Place` | The same bytes have to stand at the new place | the address of a `load`, `store`, `copy` or `fill` |
| `Exact` | Every bit counts | everything else, and every operation without an entry |

The recorder goes by the same marks when it asks whether a value follows
from another one.

An input is exact as soon as one of its uses is. Division, masks,
floats, `print` and the host make it exact. So a place that is hashed,
printed or masked for its alignment never moves. For an input that is
asked, the values say how far it may move in both directions until an
answer changes. Two inputs that are compared with each other, or whose
difference is used, have a limit for the difference.

### A summary for each larger visit

A repair has to get past thousands of records without looking at each
one. So a visit of more than 256 rows has a summary: what it takes from
outside, what it leaves behind, and how far its inputs may move. It is
made of the descriptions inside, just as those are made of rows. In a
long loop, 16 rounds each get one as well, and so do 16 of these.

A summary may say too much, for example a whole array instead of a few
places in it. Then the repair opens the visit and asks its parts. It may
never say too little.

Summaries also add up the steps. That finds the record in which a limit
strikes, and only this one runs at level 0, to the exact row.

### What the numbers say

Seven programs at level 2. All of them read their whole input at once
and then work with places in it, which is the hardest case for an
insertion. The JSON text is the largest one, with 5,027 letters.

**The history.** At 56 bytes for each row, the JSON text alone would
take 14 MB.

| Program | Rows that ran | Records | Bytes | Per row |
| --- | ---: | ---: | ---: | ---: |
| `numbers` | 1,436 | 87 | 760 | 0.53 |
| `repeats` | 366 | 36 | 75 | 0.20 |
| `spelling` | 7,907 | 275 | 2,496 | 0.32 |
| `digest` | 27,796 | 1,581 | 5,766 | 0.21 |
| `sorted` | 5,137 | 238 | 798 | 0.16 |
| `objects` | 3,973 | 301 | 2,658 | 0.67 |
| the JSON text | 250,565 | 18,424 | 151,211 | 0.60 |

About half of the values that are kept were only read from memory and
handed on. Without them the JSON text takes 112,273 bytes.

Against the library `temporal_history` with its 320 bytes for each tick,
here is a small game of eight ticks,
[`play`](../scaffolding/tests/history/play.tower). Its history in that
library has 3,488 bytes, 928 for the input and 2,560 for the ticks. Ours
has 48, and 16 of them are the front. A repair needs the readers of a
place on top of that. The library has them in its bytes already.

The summaries aren't counted yet. The next two tables come from the
count that was made before there was a recorder, with the rows of that
day.

**One letter changed in place.** What runs again:

| Program | Rows that ran | Records again | Rows again |
| --- | ---: | ---: | ---: |
| `numbers` | 1,472 | 2 | 34 |
| `repeats` | 385 | 3 | 19 |
| `spelling` | 8,957 | 10 | 378 |
| `digest` | 28,858 | 146 | 6,116 |
| `sorted` | 5,411 | 13 | 228 |
| `objects` | 4,089 | 0 | 0 |
| the JSON text | 260,413 | 1 | 29 |

In `objects` the letter is a digit. The number made of it only moves.

**One letter inserted or deleted.** What runs again, in percent of all
rows, for a place in front, in the middle and near the end. The first
column shows how it would be if a record kept its places as numbers.

| Program | Inserted, places as numbers | Inserted | Deleted |
| --- | ---: | ---: | ---: |
| `numbers` | 45 / 15 / 9.3 | 15 / 4.9 / 4.9 | 13 / 2.1 / 2.1 |
| `repeats` | 89 / 52 / 18 | 0 / 0 / 0 | 0 / 0 / 0 |
| `spelling` | 92 / 65 / 28 | 36 / 17 / 9.5 | 24 / 14 / 10 |
| `digest` | 51 / 47 / 25 | 45 / 42 / 22 | 45 / 42 / 22 |
| `sorted` | 96 / 76 / 57 | 18 / 13 / 7.1 | 16 / 11 / 3.2 |
| `objects` | 92 / 78 / 69 | 4.4 / 3.0 / 2.7 | 3.7 / 2.3 / 2.5 |
| the JSON text | 93 / 77 / 61 | 0.1 / 0.0 / 0.0 | 0.0 / 0.1 / 0.0 |

`digest` computes a checksum of its text, and every later value of it
really is another one.

After the insertion in front of the JSON text, 16,494 records have
moved. They lie in 30 stretches of visits side by side, so a repair
asks some sixty summaries and runs nine records.

### What a record costs

Recording is meant to be always on, so its time decides and not its
size. Compiled code doesn't set a bit for each `if`. It adds a number on
some of the branches, so that the sum at the end names the way (Ball
and Larus, *Efficient Path Profiling*, 1996). Then it stores this sum and
the values, and moves the end of the history.

A piece with one way and no value has nothing to store. A loop whose
rounds all go the same way only needs their number.

To know the price before the writer exists, the seven programs were
written as C from their rows, without and with the recording, compiled by
Clang at `-O2`, and their machine instructions counted step by step:

| Program | Instructions | With recording | More |
| --- | ---: | ---: | ---: |
| `repeats` | 449 | 551 | 22.7 % |
| `numbers` | 1,288 | 1,610 | 25.0 % |
| `sorted` | 2,556 | 3,211 | 25.6 % |
| `objects` | 5,108 | 6,478 | 26.8 % |
| `digest` | 18,779 | 22,090 | 17.6 % |
| `spelling` | 7,320 | 8,375 | 14.4 % |
| the JSON text | 414,027 | 495,209 | 19.6 % |

One more thing will take a part of that away, see [the order](#in-which-order).
The count is made again with the real writer, and decides whether small
visits have to be joined.

### How a repair goes

A repair follows the old records in the order of the program. It carries
the **differences** between then and now: values and bytes that are new,
and others that have only moved. After an insertion these are the new
letter, and all bytes behind it, which are the old ones one place
further on.

1. The summaries lead to the next visit that takes one of the
   differences. Nobody looks at the ones in between.
2. If everything it takes has only moved, and not too far, it stays. What
   it hands on has moved as well.
3. Otherwise the repair opens it and asks its parts. At the bottom is a
   record. It runs from its first row, with its inputs as they are now.
   What comes out with the same bits is no difference any more.
4. If the program then takes another way, it is recorded until it comes
   to a visit that the old run had too: at the same place in the code,
   with inputs that are equal or have moved. The differences know where
   each byte was before, so the visit that has read it there is the right
   one, however many follow. From there on the old records stay.
5. What the old run did in between is dropped. The places where it has
   written become differences.
6. The repair is done when nobody takes a difference any more.

### Where a repair stops, and what a pass has to keep

Today's recorder runs everything again from a decision that has changed
to the first place that all ways from there have to pass, the *immediate
post-dominator*. A pass can move this place. On 1 January 2027 a shorter
list of LLVM's passes left a second test of `count == 0` in front of a
loop, and the way for "none" went from there past the next loop, too. The
program never took this way. But the place now was behind the next loop,
so an edit of the decision ran all of its rounds again.

Records don't need such a place. A repair stops at the first record that
the old run had too, step 4 above, and that compares the ways that were
taken and not those that could have been. So these passes may run for
recorded functions as for all others: a `leave` that goes past a loop
because the answer is known there, a `{ }` that hands `true` or `false`
to the `if` behind it, and an `if` in front of a loop.

What a pass has to keep is that **a piece of code behind an `if` stands
there once, for both of its ways**:

- It doesn't write a loop, a call or a row with an effect twice, once for
  each answer. LLVM calls that jump threading and unswitching. An edit
  that turns the answer would run the whole copy, although nothing in it
  is different. Copies that end inside of one record are fine, and so is a
  loop with a known number of rounds that becomes its rounds.
- It doesn't hand on a value that only says which way it was. Everything
  that gets it would run again.

The test for that is the program in which it was found,
`tests/whole_program_generic_multiple_signals_fixture.tower`, with 128
rounds. If the decision turns so that the first loop is skipped, the new
run has 20 instructions that the old one didn't have, of 2,991. Turned
back they are 919 of 3,890, because then that loop is really new. No
repair can run fewer. From step 3 of [the order](#in-which-order) on, the repair itself is
counted there.

### When the code is edited

Today each edit of the code records a new history. With records it is an
edit like any other.

**The identity of a piece is what it does, not where it stands.** It is
a digest of its rows. In it, values from outside are numbered in the
order in which these rows first use them. A function is named by its
declaration, and a variable of the module by its name. The steps of level
0 belong to it, too. Row numbers don't. Two pieces with the same digest
do the same with the same inputs, so they share their ways and the
descriptions of them.

1. The compiler makes the rows of the edited functions again, and of
   those into which they were inlined. A function that is only called
   doesn't change its callers.
2. In each of them, the old and the new pieces are laid side by side in
   their order, like the lines of two texts. Pieces that both have keep
   their descriptions and their records. Summaries above any other piece
   are dropped.
3. At a piece that is new or gone, the program takes another way, as in
   step 4 above. Behind it a record stays if its piece is still there
   and its inputs are equal or have moved. The repair compares the values
   for that. That a name is the same says nothing, because it may come
   from another piece now.
4. If a frame or a variable of the module has another size now, the
   places behind it have moved, like the letters behind an insertion.

### What never happens

- **Nothing outside of a record runs again for it.** It starts from its
  own inputs, and those follow from the history. Nobody runs a part of
  the program to find them.
- **No effect is repeated.** A row with an effect is a record of its
  own, and runs only if one of its own inputs has changed.
- **Nobody runs a later record** before one of its inputs differs.
- **Nothing goes back.** Records run in the order of the program, each at
  most once for an edit, and only when all in front of it is settled.
- **No copy of the state is kept**, and nothing is refused.

What does happen is that a record runs from its first row, although only
a later one needs it. That is a piece of code without a call or a loop
in it, at most 58 rows in these programs. Running only the changed row
would take a record for each one. The owner has allowed this on
1 January 2027: a repair restarts at the start of the recorded piece that
holds the changed operation, never earlier, and never goes backward from
there.

### What has to hold after every edit

The random tests check this after every single edit, from the first
version on:

- The history is bit for bit the one that a fresh run of the same input
  makes: the same records, cut in the same places, with the same ways,
  values and digest.
- It takes at most 9/8 of the bytes of a fresh one, plus 4 KiB.
- Each record alone, run from its inputs, goes the same way and gives
  its outputs. So nothing is missing among its inputs.
- Each record alone, run with its inputs moved by any distance within
  the limits, gives its outputs moved as the description says. One step
  beyond a limit, an answer differs. So the marks are true.
- Each summary is the one that its parts give now.
- The output, the addresses and the place where a limit strikes are
  those of an ordinary run.

The edits change, insert and delete one or more bytes, undo them, and
change nothing at all. Some insertions fall into the middle of a stretch
that has moved before. Later the code is edited in the same way. The
tests also count what a repair has looked at, so that nobody asks every
record by mistake.

These faults have to be found when somebody puts them in: a place that
is hashed, printed or masked and may still move; a comparison of two
places that have moved by different distances, without a limit; a
length that is written and then read as a place; a limit that is one too
far; a summary that leaves out an input; a value that the way doesn't
tell and nobody keeps; a stretch that keeps its old distance behind a
second insertion; a record that stays although its piece of code is
another one.

### In which order

1. The query about private scratch. Done on 1 January 2027:
   [`operation_scratch`](../scaffolding/compiler/operation_scratch.tower)
   says for each byte of a variable, and for each byte behind an address
   that a call gets, whether the call may read it before it writes it,
   may write it, or has always written it at the end. What it can't
   prove, it tells with the row that stands in the way.
   [What it found](journal/2027-01-02.md#temporal--what-a-call-does-with-memory-that-only-it-can-see).
2. Recording in the model of the rows, with the layout as data, and a
   text that shows a history record by record. Done on 1 January 2027,
   [how it was tested](journal/2027-01-02.md#temporal--recording-in-the-model-of-the-rows).
   A value that was only read, and that the next record only compares or
   writes, isn't kept: whoever wants it reads it again where it stood.
   One more thing comes before the writer, because it makes the records
   smaller and the recording cheaper: memory that only one record can see
   needs no places.
3. Repair in the same model. Then it can be counted what the loops with a
   small known number of rounds cost if they are written out: their rounds
   become one record, so more runs again.
4. The writer: the pass that puts the recording into the rows, so that
   every engine writes the same history as the model, and the count of
   its instructions. Then threads, the heap, limits, and edits of the
   code. After that the programs of `generic/` move over, and today's
   recorder stays until then.

## Ordinary Tower, Stronghold and external calls

Encourage code that a person or agent can test independently. Pass
inputs and bounded output views explicitly. Keep mutable lists,
pointers and temporary arrays local when practical. Separate producing
a result from publishing it. Allow existing mutable code to keep
working. A missed proof should explain which access prevented the
optimization. It should never turn a valid program into an error.

Share ownership, initialization, lifetime and access facts with
[Stronghold](../scaffolding/stronghold/access.md). A proof of
exclusive scratch is valuable. Even a memory-safe function can
observe a changing file, a clock or another worker's publication.
Dependence, determinism and effect ordering need separate evidence.

Start with [Stronghold's first byte example](../scaffolding/examples/stronghold_first_byte.tower).
`first_byte(data, 0)` returns zero without reading the byte. Now
change the length to one while the byte is zero. The consumer of
the answer can stay asleep. The call now needs a subscription to
that byte. Change the byte and check that the answer changes. Set
the length back to zero and check that a subsequent byte edit
does nothing to the call. Stronghold can prove when reading the
byte is safe. Temporal needs to know when it was actually read.

[Stronghold's field example](../scaffolding/examples/stronghold_fields.tower)
gives us another test. A caller keeps a pointer to a game's name
length while a helper increments the score. Both fields belong to
the same record. Share the checked field offsets and the helper's
write range. An edit to the score can leave the name-length reader
alone. A consumer that reads the entire record still needs to see
the edit. Change the helper to write the name length and the
previous proof no longer applies.

A first shared test can use Stronghold's
[packet initializer](../scaffolding/examples/stronghold_initialize.tower).
Its `prepare` reads byte 1, always initializes byte 2 and sometimes
writes byte 3. Byte 0 can stay borrowed across the call. Start at
serial 40, then change it to 255. The next number changes from 41 to
1 and the flag from 0 to 1. Change 255 to 0. The helper takes a
different branch but still produces 1 and 1. Now change the caller's
initial flag. Its reader should stay asleep until a later serial
makes the conditional store disappear. Stronghold establishes the
[byte guarantees](research/stronghold-safety-goal.md#initialization-through-a-byte-helper).
Temporal needs the writer that supplied each byte on this visit.

The [returned view example](../scaffolding/examples/stronghold_view.tower)
shows why an inliner should keep the origin of a returned address.
Two calls to `following` make `saved` point at `packet[2]`. Its last
read, `saved[2]`, observes `packet[4]`. Writing `packet[5]` before
that read is fine. Moving the write to byte 4 conflicts. Try the
same test before and after inlining. The shared analysis should
identify the same owner and offsets in both forms. For Temporal,
also redirect the view to equal bytes in another packet and edit
each packet independently. The read must follow the new owner.

Keep explicit policy at the smallest boundary the compiler cannot
inspect. Tower already has [foreign access declarations](../scaffolding/library/foreign_access.tower)
for guest memory. A proposed additional attribute could name a Tower
provider function for the invocation. It could inspect arguments,
tracked observations and an optional previous result, subscribe to
an event, refresh an answer, or prepare an effect for acceptance.
The decision itself must be safe to run in preview.
A newly inserted call has no previous result even if its neighbor
has identical arguments. Removing a call can release a subscription
or cancel prepared work. A cache hit still has to bind its readers.

For a file read, track the relevant bytes, length and EOF. For a
clock, define the tick that expires an answer. For a write, prepare
during preview and publish once when accepted if the provider supports
it. A nonrepeatable network operation requiring an immediate response
needs explicit interaction semantics. The compiler cannot undo it.

## Why sharing shader instructions matters

The same analysis can describe a CPU helper, a SIMD batch or a shader
invocation. Keep the meaning of a logical result independent of the
number of lanes used to compute it. Respect address spaces, precision,
subgroup behavior, partial batches, barriers and atomics. A shared
instruction set does not guarantee identical target behavior.

Tower's operation table already gives two useful test cases.
`Sample` carries `OpTogether` because neighboring coordinates can
choose the mip level. An invocation with unchanged coordinates may
need to wake when its neighbors change. `TextureSize` observes a
resource's extent without reading a texel. Track the version of that
description even when no texel access was recorded.

We tested this sequence on the [texture model](../scaffolding/backend/device_fit_test.tower).
Hold y at 1 and change x from 3 to 7 to 8 and back to 7. The 4 by 2
source mip clamps all four reads to (3, 1), giving the same 13.0.
The 8 by 4 destination write moves from (3, 1) to (7, 1), disappears,
then reappears. A reader of the number alone can stay asleep.
A reader of either destination must see the correct writer.
The fitted rows and the SPIR-V model agree on all four fresh
executions. Removing work across edits is the next test.

**Change only the destination extent.** In the same test the
texture and image now use binding 0 in different descriptor sets.
Keep the source, x = 7, y = 1 and the value 13.0 fixed. Give the
destination a width of 7, then 8, then 7 at the same height of 4.
The two models agree that there is no store, one store, then no
store. Each resolves the resource it actually uses. A deliberate change that gave all
resources the same size caused an out-of-bounds store. The new
check caught it.

The [fitted store](../scaffolding/backend/device_fit.tower) tests
the coordinates against `ImageSize`. A pass looking only for
`OpReads` would miss the dependency on the extent. Resource queries
can observe a description without reading any texel. Keep the
descriptor and allocation lifetimes distinct if resizing replaces
the backing storage.

In a [separate CPU experiment](journal/2027-01-01.md#which-writer-supplies-a-pixel)
both writers initially supplied A. Widening the destination made
the conditional writer take over. Its reader saw exactly the same
A. Editing the displaced writer left the pixel read asleep. Editing
the conditional writer woke it. Shrinking the destination switched
the subscription back. Graph and Fast passed with 4- and 8-byte
pointers. The CPU test used ordinary Tower stores. The device tests
run each case fresh. Incremental GPU execution remains a proposal.

Keep the logical byte range separate from the physical access.
[Tower's device lowering](../scaffolding/backend/device_memory.tower)
can read a byte by loading a word and shifting. It can write a
private byte by merging it into a word. Extend the
[existing layout test](../scaffolding/backend/device_fit_test.tower)
with an edit to a neighboring byte. A consumer of the first byte
alone should stay asleep. A consumer of the whole word should
observe the change, including after a private store to the first
byte. Keep checking the physical word for valid access and races.
Two workers updating different bytes by rewriting the same shared
word can still lose each other's writes. Keep the current restriction
on those shader stores.

An existing pair of entries makes a useful compiler test.
[feedback.tower](../distribution/checks/feedback.tower) defines
`points` and imports [triangle](../distribution/checks/vertex.tower).
Compile the module once per named entry. In a test input, change the
diameter written by `capture` from 7.0 to 8.0. The `points` entry
calls it. The `triangle` body does not. Keep checking the edited
source and any diagnostics. Count whether the compiler can skip
regenerating the unchanged triangle code. Then edit the imported
triangle and do the reverse. Select the other entry without touching
the source. Compare each product and diagnostic with a fresh build.
This would test the compiler's dependencies before attempting to
repair a live GPU submission.

**Include an entry the module never calls.** Today
[operation_program](../scaffolding/compiler/operation_program.tower)
starts with the module root and discovers further functions through
references in the rows it builds. A shader chosen by name from
outside that call graph can be absent. Seed the selected checked
entry explicitly and let the same discovery find its callees. Supply
the resulting bodies to `DeviceFit.find` while the checked world is
live. The [row fixture](../scaffolding/tests/device_rows.tower)
currently provides its own `hand_find`. Exercise the named entry
through the actual lookup as well. Select a different entry in
the same module, then edit a callee shared by both. Check that
both users see the new callee and that switching entries alone
never changes which function a cached call refers to.

For a possible Vulkan provider, model an allocation with a lifetime
and versioned subresources. A handle can stay equal while the contents
of a mip or layer change. Two views can also alias the same storage.
Track command order, actual reads and writes, synchronization and the
versions still needed by accepted work or in-flight submissions.
An overwritten frame can retire after its last reader and completion
fence. Frame age alone is insufficient. Unknown filtering footprints
or cross-invocation effects require conservative tracking until we
can establish precise dependencies. This is a proposal for GPU work.
The existing CPU texture experiment does not establish GPU replay.

## A first implementation the teams can share

1. Pick one scalar-input helper with a small fixed local array. Add
   a query over the checked function that reports its inputs, result,
   scratch owner, size, lifetime, initialization and first unproved use.
   Exercise escaping addresses, aliases, incomplete initialization,
   out-of-range indices and early exits. Leave recording unchanged.
2. Carry those facts and operation origins through one real inlining
   pass and one loop transformation. Verify the mapping after each.
   Ask for the same analysis from an interpreter and a code generator.
3. Generate a direct entry for the proven case. Keep the general path
   for other cases. Demonstrate equivalent convergence, logical
   occurrences, digest, inspection, limits, trap position and outputs
   before omitting any private history.
4. Move to two independent spelling comparisons in the compiler.
   Edit just one pair in place. Change an input without changing the
   answer. Swap equal producers and edit each separately. Insert,
   delete, cancel, restore and undo. Show the unchanged comparison
   disappearing entirely from the work performed on the edit.
5. Measure ordinary execution, fresh recording and incremental repair
   separately. Count history bytes written, retained bytes, bindings,
   scratch, code growth, allocator peak and process peak. Report skipped
   calls, actual operations, wrong results, refusals and fallbacks.
   Compare separate and joined units across realistic edit patterns.

Preserve all existing gates. Zero wrong results, refusals or fallbacks.
Live history at most 9/8 of fresh plus 4 KiB. At 90% re-execution or
more, repair at most 1.5 times fresh plus 0.5 ms and peak at most
accepted history plus one fresh history. A speedup in one benchmark
cannot substitute for these checks.

The immediate design win is to **preserve the information needed to
make these decisions once in Tower**. If the IR keeps origin, effects,
control, layout and access relationships intact, the same passes that
make ordinary code fast can help Temporal decide which work it can
avoid and which history it can safely stop writing.

See [typed repair blocks](temporal-opcode.md#direction-typed-repair-blocks),
[private scratch](temporal-opcode.md#private-scratch-and-independent-calls)
and [external call decisions](temporal-opcode.md#external-call-decisions).
