# Temporal-Opcode Concept

## Direction: typed repair blocks

Compile repair from the checked operations of the original function. A static
site identifies the code to execute. A dynamic occurrence identifies a
particular call and loop visit, the producers of its live inputs, and storage
for its results. The original activation may have returned before an edit.

LLVM emits one repair function for the instrumented module. Each site has a
basic block that reads its operands by address and stores the result using
the original LLVM type. A wrapping `u32` add stores 32 bits. An `f32`
multiply uses the compiled floating-point operation. These blocks share one
entry address on native and Wasm targets.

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

Temporal-opcode is the idea that we can undo and redo changes made by a language opcode; go back in time and fast forward. In a typical undo/redo stack, when we undo back to a point and make a different change, that typically wipes out the redo future. However, temporal-opcode differs in that it rigorously tracks all load/store/operation dependencies in a way that we can know only exactly what was affected by changing the past, making fast forwarding take zero time if the change didn't affect the future. Similar to the butterfly effect, but with dependency tracking to minimize the changes that the butterfly wings could affect.

A requirement of temporal-opcode is that all instructions are well defined and determanistic, there is no undefined behavior allowed.

Also to note, this feature may not be always turned on as it potentially has performance implications, but to support the Tower compiler's minimal rebuild feature, the compiler itself (when written in Tower) would enable this feature to intstrument the opcode.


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
interpreter unit when rebuilding and linking `towerc` itself.
[Immutable-module measurements](temporal-opcode-research-journal.md#receiver-check-of-immutable-module-publication)
