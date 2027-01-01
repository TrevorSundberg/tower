# Proof examples

[successor.tower](successor.tower) is the smallest example for the
[Lean-compatible checker](../../cornerstone/README.md). Run it to emit
`theorem two_is_next : (2 : Nat) = Nat.succ 1 := rfl`. The kernel computes
that both sides agree. No arithmetic lemma or axiom is needed here.
The triangle example below proves a statement about every
`n` by induction. A checked successor on a bounded Tower word also
needs evidence that it will fit.

## Check an array program with one command

Each call to [readback](stronghold_access/readback.tower) requests an
array. On success it lends the array to a helper three times, reads the
answer and frees the array. You can check this without writing a proof
or a lifetime. The command checks the named function and the supported
startup instructions in the Foundation model. It requires a separate
proof run even if the program builds with `--profile stronghold`.
To check a [library and a program that imports it](#check-a-library-before-writing-a-caller),
use the same tools.

Use Linux x86-64 with glibc, GNU `/usr/bin/env`, CMake 3.20 or newer,
Ninja, `clang-19`, `clang++-19` and LLVM 19 (`llvm-config-19` and
`libLLVM.so.19.1`). Install Lean 4.37.0
for Linux x86-64 with `lean`, `leanexport` and `leanchecker` in the same
directory. Run from the repository root in Bash with that Lean on your path.

```bash
LEAN_BIN="$(lean --print-prefix)/bin" &&
cmake -S . -B build/proofs -G Ninja -DTOWER_PARSER_ONLY=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/tower" \
  -DTOWER_RUNTIME_HOST_CC="$(command -v clang-19)" \
  -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DTOWER_LEAN_KERNEL=ON \
  -DTOWER_LEAN_EXECUTABLE="$LEAN_BIN/lean" &&
cmake --build build/proofs --target tower-prove --parallel 4
```

Building `tower-prove` also builds both checkers and the proof generators
`tower-returned-read` and `tower-returned-save`. No earlier proof run is
required. In the same shell, give the source file and exported name.
For a [top-level heap program](#verify-a-top-level-heap-program), put
`--infer-heap` in place of the name.

```bash
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_access/readback.tower \
  readback --lean-bin "$LEAN_BIN"
```

If you copy `readback.tower`, keep `can_transfer.tower` beside it.
Repeat the last command after each edit. For this example the command
rebuilds shared rules from [last_reader.tower](stronghold_access/last_reader.tower)
and prints the path to a fresh `build/proofs/proof.*` directory. Replay can take several
minutes. Wait for “Both kernels verified the exported array program on
32-bit and 64-bit layouts.”

On success, Lean and Tower have checked 122 results for this example
with a private helper. A direct copy such as [sensors](#prove-a-sensor-reading-through-a-saved-index)
has 86. Both sets cover source and printed Foundation at both word widths
and the agreement between those forms. Look for the recorded answers under
`def prints` in `Proof.lean`. The directory also contains Lean’s
`Proof.kernel.log` and Tower’s matching `Proof.1.log` and `Proof.4.log`.

If you move the tools, use `--root` for the checkout’s `scaffolding`
directory and `--out` for an existing writable directory. Set `--tools`
to the directory containing `tower-proof-check` and `tower-check-lean`.
Include `tower-returned-read` for `--returned-read` and
`tower-returned-save` for `--returned-save`.

For `readback`, the recorded run prints **13, 13, 29**. The [guard](stronghold_access/can_transfer.tower)
skips an out-of-range index on the first call and a self-copy on the
second. The third override succeeds. A failed allocation returns zero
and creates no identity or release.

**Which copy ran?** `measuredHelpers` follows the actual arguments of
each recorded call. In the first call, source 4 is out of range for
the second copy. The helper still runs and returns the loan without
reading or writing the array. In the third call, that copy reads 29
from index 2 and writes it to index 1. `helperCalls` checks each helper
position for every ready caller and fitting edit to the inputs. It
computes the source value from the earlier copies. A successful copy
writes that word and preserves every other element byte for byte. A
skipped copy preserves them all. When allocation fails, the function
returns zero without lending the array.

`safeNestedCalls` checks this recording. `allOffers` also compares runs
that start with different bytes in reusable stack slots. It assumes
those changes leave the allocator’s validated replies unchanged.
Both include `Ended`. Each new allocation is released exactly once.
Its identity stays unusable even if the same address is allocated again.

The proof covers [guarded array copies](#lend-an-array-to-a-helper)
on machine words and a straight-line caller. It relies on the checking
kernels, faithful extraction of typed Foundation, a valid heap with no
pending release, permitted loans and enough reserved stack space.
Applying it to a running program also requires the allocator, primitives
and backend to follow the model. This leaves general pointer use,
concurrent code and the native compiler outside the proof.

**Which inputs are covered?** The recorded printout shows one run.
The `allOrigins` proof also covers changing any number of literal
inputs in the caller at once. Each replacement must fit the target word.
The caller keeps the same operations, slot addresses and call targets.
For example, you can vary both indices of a call. The values read and
array elements accessed can change. The proof checks where each
argument comes from, the memory accesses and the release of each
new allocation. A different caller can also use that proof if its
instructions pass `Link.ready` for the same certified function and
frame capacity.

**Can I run it again on the same heap?** `repeatedCalls` covers any
finite sequence of startup runs for one certified function and layout.
Each run starts with the entire machine the previous run returned.
The caller’s instructions can change if they pass `Link.ready` for that
target. Allocation offers and initial local values can vary too. Each
run checks its own reads. Across the sequence, existing live allocations
and permitted loans survive, every new allocation is released once
and no released identity becomes usable again.

Look for `Narrow.bothEdited` and `Wide.bothEdited` in `Proof.log`.
Each compares source with printed Foundation at one word width after
the same literal changes by instruction and argument position. If the
same allocation requests succeed or fail in order, both runs print the
same values. The new answer can differ from the old one. Rerun the
command after editing source to check what the compiler actually produced.

**Try a mistake.** In `readback.tower`, find `copy_reading`. Change only
the right side of `values[destination] = values[source]` to
`values[destination]`. Repeat the last command. Expect “Use the same
source and destination in the guard and the copy.” The command exits
with `Proof incomplete.` before replay. The guard checks two indices,
but the assignment now copies the destination onto itself. Restore
`values[source]` on the right and rerun the command.

Try [editing the first call](#borrow-one-array-three-times),
[using the old index in an assignment](#when-does-the-index-change) or
[copying a sensor reading directly](#prove-a-sensor-reading-through-a-saved-index).

### Lend only the open shelves

[active_inventory](stronghold_access/active_inventory.tower) and
[owner_probe](stronghold_access/owner_probe.tower) both export
`active_inventory`. Each call asks for four shelves holding 7, 11, 19
and 23 items. With three shelves open, the helper may copy between
shelves 0, 1 and 2. The [guard](stronghold_access/can_transfer.tower)
checks both shelf numbers. The owner can still read shelf 3 after the
helper returns. With zero shelves open the helper changes nothing.
A length above four skips both the helper and the final read. The
owner frees the array and returns zero.

Choose how much of the program to check. Put one mode immediately
after the export name, before options such as `--lean-bin`.

* `--active-prefix` checks the exported function for any finite sequence
  of calls with lengths and indices that fit the target word. Use it
  even if you have only written the declarations. Startup calls and
  printed words remain outside this proof.
* `--active-entry` also checks the calls made at startup and each
  word passed to `print`. Use straight-line code
  with at least one call. Pass `usize` literals or copies of initialized
  words. Use a fresh variable for each saved word. Reassignment is
  unsupported. Save results, copy them and pass them to later calls.
  Print each result or one of its copies exactly once, in call order.
  You can make several calls before printing the first result.

For a caller that saves the address of one price across one inventory
call, see [`--held-entry`](#keep-a-price-across-an-inventory-call).

**Try five shelves.** Follow the [setup](#check-an-array-program-with-one-command)
through the build step. In [five_shelves](stronghold_access/five_shelves.tower)
the array holds five words. Each caller chooses how many shelves to open.
To change the capacity, change the count in `alloc`, initialize every
shelf in order and use the same count in the `active <= 5` check.

```bash
examples=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-prove "$examples/five_shelves.tower" active_inventory \
  --active-prefix --lean-bin "$LEAN_BIN"
```

Wait for exit zero and “Both kernels verified the active prefix function
on 32-bit and 64-bit layouts.” Given the same calls with 32-bit arguments
and the same allocation decisions, source and printed Foundation return
the same words on both layouts.

If allocation succeeds, the owner initializes all five words. The
[guard](stronghold_access/can_transfer.tower) allows a copy only between
different open shelves. With zero open, the owner still reads shelf 0
and returns 7. A length above five skips the helper and owner read,
returning zero. Both paths free the array. If allocation fails, the
function returns zero without reading, writing or freeing any array.

**Check startup too.** Run the second command on the same file to check
how the caller uses the first result.

```bash
examples=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-prove "$examples/five_shelves.tower" active_inventory \
  --active-entry --lean-bin "$LEAN_BIN"
```

Wait for exit zero and “Both kernels verified startup calls and each word
passed to print on 32-bit and 64-bit layouts.” With all four allocations
granted, the program passes **5, 7, 29, 0** to `print`. Shelf 4 is closed
on the second call. The third call uses the first result, 5, to open it.
If only the first allocation fails, the third call gets zero open shelves
and leaves shelf 0 alone. The words are then **0, 7, 7, 0**.

Each command writes a separate proof directory. In both, `Proof.log`
lists one axiom-free result ending in `Active.Observed.verified`. Open
`Proof.lean` and find `theorem verified` to see the scope.
`UniformLibrary` covers the exported function. `StartupLibrary` also
checks the recorded startup instructions, including each argument to
`print`. I/O formatting and the runtime remain outside both proofs.

**Keep the full word.** In [width_stock](stronghold_access/width_stock.tower)
the first shelf holds `type_layout(usize).max`. The program saves it,
makes another call that returns 5, then uses the saved value as a length.
The saved length is too large, so the third call returns zero. Using
the second result by mistake would open all five shelves and return 29.

| Target | All allocations succeed | Only the first allocation fails |
| --- | --- | --- |
| 32-bit | 4294967295, 5, 0 | 0, 5, 4294967295 |
| 64-bit | 18446744073709551615, 5, 0 | 0, 5, 18446744073709551615 |

When initial values differ between targets, look for `TargetLibrary`
or `TargetStartup`. Each target's source and printed Foundation must
agree for the same calls. Only the startup proof checks the calls
written in the file. Each target keeps its own answers. The startup
proof still requires matching literal arguments
and corresponding reads across targets. Saved results can differ.

Check the function on its own, its caller, a target-specific example
and a program that saves results for later in one command.

```bash
examples=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-prove "$examples/five_shelves.tower" active_inventory --active-prefix \
  --also "$examples/five_shelves.tower" active_inventory \
  --also "$examples/width_stock.tower" active_inventory --active-entry \
  --also "$examples/delayed.tower" active_inventory --lean-bin "$LEAN_BIN"
```

Each `--also` checks startup by default. Add `--active-prefix` after
that export name to check just that function. The command prints
the scope of each request when modes differ.

**Save results across calls.** In [delayed](stronghold_access/delayed.tower)
the first call returns a shelf count. The next call uses that count
before either result is printed. The program prints a copy of the count,
makes a third call, then prints the saved price and the last result.

```bash
examples=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-prove "$examples/delayed.tower" active_inventory \
  --active-entry --lean-bin "$LEAN_BIN"
```

Running the program with all three allocations granted prints 3, 19, 23.
The proof command checks the words without running the program. Change the first
call from `active_inventory(4, 1, 0)` to `active_inventory(1, 1, 0)`.
The first shelf stays at 7. The next call asks for seven shelves, so
it returns zero. The last call skips the copy from shelf 7. Run the
command again to check the edited program. With all three grants the
output is now 7, 0, 7.

Try replacing the last `print(other);` with `print(saved_count);`.
Both words are 7 on that run, but the first call has already been printed.
The startup proof stops and tells you to use the earliest unprinted
result. Restore `print(other);` to check the program again.

The array is freed at the end of each successful call. What survives
is a word in the caller’s own storage. The proof follows copies back
to the numbered call and checks the bytes of the printed word against
its most recent store. It checks alignment, bounds and the later stores
between that write and the print. The numbers identifying calls are
used only in the proof. The runtime does not have to track them.

Try changing which call supplies an intermediate copy. The proof follows
every copy to the original call, even when the two calls return the same
number. It also checks cleanup between any two startup instructions. A
later array can reuse the same address while the earlier allocation
identity stays retired.

For a four-word caller that passes a result as the next length, try
[dependent](stronghold_access/dependent.tower).

```bash
examples=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-prove "$examples/dependent.tower" active_inventory \
  --active-entry --lean-bin "$LEAN_BIN"
```

To check the three four-word examples together, put each extra file and its
exported function name after `--also`. Keep the path options last.

```bash
build/proofs/tower-prove "$examples/active_inventory.tower" active_inventory --active-entry \
  --also "$examples/owner_probe.tower" active_inventory \
  --also "$examples/dependent.tower" active_inventory --lean-bin "$LEAN_BIN"
```

Wait for exit zero and the same startup confirmation. The batch
also prints “All programs in this batch
passed.” It checks all input paths before starting and stops at the
first failure. Keep the source path and function name with the proof
directory printed for that program. All three programs use the same
theorem names.

Each invocation builds its own rules. A batch can share three compiled
modules within that invocation. It regenerates their source for each
program, checks that all three files and the Lean version are identical
and checks the axiom reports again. The next run starts fresh.

Each request gets its own `Proof.lean`, export and kernel replays.

The axiom report precedes kernel replay. Check `Proof.kernel.log` for
Lean’s acceptance and `Proof.1.log` and `Proof.4.log` for matching
acceptance by Tower. If the command ends with `Proof incomplete.`,
the files in that directory only describe the attempt.

**Use a result as the next length.** In [dependent](stronghold_access/dependent.tower),
shelf 1 starts with three items. The first call copies that count to
shelf 0 and saves the result in `count`. After printing it, the program
passes `count` to the second call. If both allocations succeed, it
prints 3 then 19. If only the first allocation fails, the second call
receives zero open shelves. It leaves shelf 0 alone and prints 7.

**Change one argument.** Replace `active_inventory(4, 1, 0)` with
`active_inventory(1, 1, 0)` in the first call and rerun the same command.
With only shelf 0 open, the first copy skips shelf 1. The result is 7,
which is too large for the next call’s four shelves. If both allocations
succeed the program now prints 7 then 0. The proof also covers denials.

For these equal initial values and the same allocation decisions, the entry proof checks that both
word widths and both forms of the program agree on the starting stock,
the arguments passed to each call and the words sent to `print`.
The same argument can occupy a different slot or byte offset in each
layout. In `Proof.lean`, follow each `.read` back to its `.store` under
`def actions` to see which earlier result supplied that argument.

**Check every word access.** The model predicts the exact sequence
of heap word reads and writes for each request, in order. It keeps
identical values and repeated addresses separate.

| What happens | Initial writes | Helper | Owner read |
| --- | ---: | --- | --- |
| Allocation fails | 0 | None | None |
| Length exceeds capacity | One per shelf | None | None |
| Length fits, but either index is outside the prefix or the indices are equal | One per shelf | None | One |
| Length fits and both indices are inside and different | One per shelf | Read source, then write destination | One |

Every successful allocation is freed. In `inventory_answers.lean`,
`Series.accessesAll` specifies the sequence. `Evaluates` follows the permission
schedule to its last step, where the call’s temporary loans have ended. `wordSafe`
derives the value of a load from the bytes present at that step.
The proof identifies both the allocation and the address. A later
allocation can reuse the address without inheriting the earlier value.

**See where the proof stops.** Restore the original
[dependent](stronghold_access/dependent.tower) and add a second
`print(count);` immediately after the first. With both allocations
successful, the Stronghold interpreter prints 3, 3, 19. Repeat the
`--active-entry` command. It stops before replay with “Print each call
result once. Remove the extra print.” This proof mode covers one print
per call. The `--active-prefix` mode leaves startup unchecked. Remove the extra
print and rerun the entry proof.

**Try opening another shelf.** Change `open_shelves` from 3 to 4 in
the two files below and rerun their proof commands. To see the output
as well, use a [compiler built from this checkout](../../../docs/install.md#build-from-source).
The proof setup builds the proof tools separately. The bootstrap compiler
can predate support for these examples.

```bash
./build/linux_x64/tower scaffolding/examples/proofs/stronghold_access/active_inventory.tower --profile stronghold --interpret
./build/linux_x64/tower scaffolding/examples/proofs/stronghold_access/owner_probe.tower --profile stronghold --interpret
```

With successful allocations, only the following answers change.

| File | Call | Three open | Four open | What the helper can do now |
| --- | --- | --- | --- | --- |
| `active_inventory.tower` | Second | 7 | 23 | Read shelf 3 and write shelf 0 |
| `owner_probe.tower` | Third | 23 | 7 | Read shelf 0 and write shelf 3 |

A failed allocation can hide a wrong input. If the second call in
`active_inventory.tower` is denied, both `(3, 3, 0)` and `(4, 3, 0)`
return zero. The entry proof checks the actual arguments for every
pattern of allocation successes and failures. Look under `def actions`
in the new `Proof.lean` for the copied length changing from
`.copy (.literal 3)` to `.copy (.literal 4)`. To try a different initial
count, change `levels[3] = 23;` to `levels[3] = 29;` in the first file.
Rerun its command and check `def stock` in the new proof. With successful
allocations and four open shelves the first two answers are now 29.

One startup theorem starts with an empty heap and passes each call’s
final memory to the next. A successful allocation gets a fresh identity even
at a reused address. Each array read uses a word initialized during that
allocation. The proof checks the result slot before reuse and one
release per success. Denials leave the heap alone.

**What if my caller already owns memory?** Both commands also prove a
function property. Start with a valid heap that leaves the model’s stack
space free, no release in progress and any legal set of caller loans.
For any finite sequence of well-typed requests, the calls preserve every
byte of each live caller allocation, including padding. The proof checks
the actual placement and reloads each answer from the return slot.
In the model a call can return zero because allocation was declined or
there was no admissible block. A successful call can also return zero.

For a concrete example, look for `stockedContinuations` in
`inventory_answers.lean`. Lend a word containing 7 for reading. After
the calls it still contains 7. Writing 8 or releasing the block while
the loan remains active fails the permission check. Return the loan and
either operation can proceed. These are two possible next steps from
the same state. This theorem supplies the caller and its loans in the
model. With `--active-entry`, the startup proof now runs the actual
projected calls, saved arguments and prints on that caller heap too.
See `Borrowed.OnCaller` for how each request for memory becomes a
grant at a free address or a denial. Later calls use the words the
program actually saved, including zero when an allocation fails.

Both modes reconstruct which shelves are borrowed and when the owner
gets them back. At every step the next heap action can proceed or the
sequence has finished. After a release, no later action needs that
allocation. With an existing caller heap, the proof checks each load
against the bytes present at that step. A callee cannot return a caller’s
loan early, write the same value and borrow again. Look for
[`Client.Monitored`](../../tests/proof_lean_capacity.tower) in the rules.

**Which write supplied a read?** Suppose the caller and the new array
both hold 7. Returning 7 alone cannot tell you which one the function
read. In both active modes, `Client.PerGrant` traces every byte to the
last write covering it since the current allocation. An old value at a
reused address cannot supply the answer. This works even when the
caller has no record of how it initialized its own blocks.

The proof starts with a valid heap, space reserved for the stack, no
pending release and legal caller loans. `Client.Isolation` checks every
step. Each array access is outside every live block the caller had at
entry, including blocks it never lent. `Client.Reclaimed` checks that
only the caller's original live blocks remain. A later operation cannot
read, write or free a retired identity, even if a new array uses the same
address. The allocator may retain free space for reuse.

Find these results in `inventory_answers.lean` in your proof directory.
The checker also follows the [permission schedule](../../tests/proof_lean_active_start.tower).
With a checked caller history it can trace byte origins across that
history and the new calls.

Both modes use one private copy helper. Keep the allocation size positive
and initialize every shelf in order with a constant that fits `usize`
on its target. Use the same size in the allocation and the length check.
The model leaves I/O formatting and the runtime outside the
result. It trusts the translation from Foundation and the checking
kernels. Running compiled code also trusts the backend. Use
`--library` for the fixed-length examples with repeated loans.

If a proof stops early, start with the first diagnostic. Allocate once
and put `defer free(levels)` inside the non-null branch. Pass the active
length you checked. Keep the source before the destination in the helper
parameters and both calls. Inside the guard, use
`levels[destination] = levels[source];`.

### Keep a price across an inventory call

In [held.tower](stronghold_access/held.tower), the caller saves the
address of a price. The inventory function allocates its own shelves,
copies the count on shelf 1 to shelf 0 and frees the shelves. Only then
does the caller read its price through the saved address.

```tower
prices[0] = 17;
var regular = &prices[0];
print(active_inventory(4, 1, 0));
print(*regular);
```

The first argument opens four shelves. The second selects shelf 1 as
the source and the third selects shelf 0 as the destination. You can
replace any one of these literals with a fresh `usize` local. Initialize
it to a literal just before the call, leave it unchanged and use it once.

Inside `copy_stock`, keep `shelf.can_transfer(active, source, destination)`.
The guard must use the length passed to the helper. With four shelves
allocated and only three open, a hard-coded `4` would let the helper
read shelf 3 while it’s closed.

From the repository root, use the native compiler built by
`bash playground/scripts/build-native.sh`. Keep
[can_transfer.tower](stronghold_access/can_transfer.tower) beside `held.tower`.

```bash
examples=scaffolding/examples/proofs/stronghold_access
build/native/tower "$examples/held.tower" --profile stronghold --interpret
```

The profile checks one target before execution. With both allocations
granted, the interpreter prints **3** and then **17**. This run tests
one path. If admission fails, keep `--profile stronghold` and resolve
the diagnostic. Never fall back to ordinary Tower.

After [building `tower-prove`](#check-an-array-program-with-one-command),
run the separate proof in the same shell with Lean 4.37.0 on your path.

```bash
LEAN_BIN="$(lean --print-prefix)/bin"
build/proofs/tower-prove "$examples/held.tower" active_inventory \
  --held-entry --lean-bin "$LEAN_BIN"
```

Require exit zero and “Both kernels verified the saved reference
across the call on 32-bit and 64-bit layouts.” Lean and Tower check
the source and printed Foundation in a sequential model. They check
the read through `regular`, both allocation decisions, the words
passed to `print` and one release for each successful allocation.
The proof command does not run the program.

**Try a named shelf.** Keep `var regular = &prices[0];` and
`print(*regular);`. Replace just `print(active_inventory(4, 1, 0));`
with these two lines.

```tower
var from_shelf: usize = 1;
print(active_inventory(4, from_shelf, 0));
```

Rerun both commands. With both allocations granted you still get **3**
then **17**. If inventory allocation fails you get **0** then **17**.
If price allocation fails the caller skips both prints.

Try each edit separately, starting from the two lines above. The numbers
assume both allocations succeed.

| Edit | Expected behavior |
| --- | --- |
| Rename both occurrences of `from_shelf` to `FromShelf` | 3 then 17 |
| Change just the initializer to `2` | 19 then 17 |
| Insert `from_shelf = 2;` after the declaration | Rejected before execution |

To fix the last edit, remove the assignment and set the initializer to
`2`. Stronghold also rejects a missing initializer or using the local twice.

**Open one more shelf.** Replace the two lines with the following.

```tower
var open_shelves: usize = 3;
print(active_inventory(open_shelves, 3, 0));
```

Rerun both commands after each edit. With both allocations granted,
only shelves 0 through 2 are open. The guard skips the copy from shelf 3,
so you get **7** then **17**. Change just the initializer to `4`. Shelf 3
now supplies 23 to shelf 0, so you get **23** then **17**.

You can also name the destination. Replace the two lines again.

```tower
var to_shelf: usize = 2;
print(active_inventory(4, 1, to_shelf));
```

With both allocations granted you get **7** then **17** again. This time
the copy runs, but it updates shelf 2 and the function returns shelf 0.
Replace both lines with the original three-literal call before moving on.

**Try five shelves.** The allocation sets the capacity. The first
argument says how many shelves are open for this call. To use the
fifth shelf, make these four edits in `held.tower` and rerun both commands.

1. Change `alloc(usize, 4)` to `alloc(usize, 5)` for `levels`.
2. Add `levels[4] = 31;` immediately after `levels[3] = 23;`.
3. Change `if active <= 4` to `if active <= 5`.
4. Call `active_inventory(5, 4, 0)`. Shelf numbers start at zero.

| Price allocation | Inventory allocation | Original words | Five-shelf words |
| --- | --- | --- | --- |
| Succeeds | Succeeds | 3, 17 | 31, 17 |
| Succeeds | Fails | 0, 17 | 0, 17 |
| Fails | Never requested | None | None |

The proof checks these cases for the supplied program. Rerun it on
the edited file to check the new allocation, stores and call.

**What happens during the call?** Once the caller gets its price storage,
`Held.livePrice` proves that every modeled heap and borrow step of the
inventory call can run. The same price allocation stays live and its
bytes still hold 17 at every step, even if the inventory allocation
fails. The proof checks a separate schedule that opens the borrow, runs
the inventory operations and returns the borrow. That schedule finishes
with no pending operations or loans. In the caller’s full schedule,
the borrow stays open through the read via `regular`. The caller then
ends the borrow and frees its storage.

Look for `theorem livePrice` in `inventory_answers.lean` in the proof
directory. The fifth result in `Proof.log` has a name ending in
`Held.Measured.verified`. It covers all four views of your program.

**Why does the second word stay the same?** Imagine two runs with the
same starting price and the same exported function name. In one,
inventory succeeds and returns 3. In the other, it gets no storage
and returns 0. If both callers get their price storage, both read 17
through the addresses they saved. The comparison theorem
(`Held.samePrice`, used by `Held.Agreed.compare`) applies when each program
satisfies the model’s checks. The requests and stock can differ.
Each run starts on its own heap. The command takes one program at a time.
Within one proof, all four views must agree on the price, the arguments,
the queried shelf and every initial count, including unused shelves.
They must also agree on which argument, if any, reads the copy of the
initialized local. Even if the count and source are both 3, moving the
read from one to the other in just one view fails this check.

**Try a rejection.** Once the five-shelf version passes, remove just
`levels[4] = 31;` and repeat the profile check. Stronghold should stop
before the copy can read an uninitialized shelf. Restore the store.

Now replace `print(*regular);` with `print(17);` and repeat the profile
check. With both allocations granted, **31, 17** would still look right.
Only `*regular` reads the price through the saved address after the call.
Stronghold rejects the literal before execution. Restore the read before
rerunning the proof.

The proof trusts the compiler’s translation into Foundation, the loaded
definitions and both kernels. Profile admission, native code generation,
the runtime and text formatting remain outside the proof.

To explore the code in the Playground, select **Stronghold keep a price
across an inventory call** in **Project**. The Playground runs ordinary
Tower. Use the local commands above for profile and proof checks.

### Check a library before writing a caller

A library file contains declarations only. [panel.tower](stronghold_access/panel.tower)
exports `right_brightness`, which copies a value directly.
[delay.tower](stronghold_access/delay.tower) exports `cue_delay`, which
lends a five-element array to a private helper twice. From the repository
root after [setup](#check-an-array-program-with-one-command), try either command.

```bash
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_access/panel.tower \
  right_brightness --library --lean-bin "$LEAN_BIN"
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_access/delay.tower \
  cue_delay --library --lean-bin "$LEAN_BIN"
```

Put `--library` immediately after the export name. The command rejects
startup code. Wait for “Both kernels verified the exported library
function on 32-bit and 64-bit layouts.”

Lean and Tower check **34 results** for the direct copy and **58** for
the helper example. Each proof covers all arguments that fit the target
word. The guard skips a copy if either index is out of bounds or both
indices are equal. A successful call reads initialized elements,
preserves existing loans and frees the array. If allocation fails,
the function returns zero without changing the heap.

In `Proof.log`, `Narrow.same` and `Wide.same` cover agreement between
source and printed Foundation at each width given the same arguments,
caller state and valid allocation reply. For the helper example,
`onGate` checks the owner’s allocation test, zero fallback and
initial writes. `callerGate` checks that each call follows the branch
selected by its allocation reply.
`clientHelpers` follows the borrowed calls at every helper position in
a checked client, including calls after earlier copies changed the array.

**Which callers are covered?** `sharedCalls` covers every finite,
straight-line caller that passes `Link.ready` with enough room for
all frames. Caller, callee and heap occupy disjoint regions in one
byte-addressed memory. The assumptions above still apply.
`callerContract` tracks argument origins, allows fitting changes to
literals and covers repeated runs for one target and frame layout.

The proof checks that a caller with a one-word frame fits. It passes
zero for each argument, saves the result and prints it. The result
follows the validated allocation reply, including failure.
`rejectsClient` checks that changing the target or shortening this
frame by one byte fails the readiness check.

### Check a program that imports the library

[mixer.tower](stronghold_access/mixer.tower) imports `delay` as `audio`.
Keep the mixer, `delay.tower` and `can_transfer.tower` together if you
copy them. To check the mixer’s startup code, pass the caller’s file and
the original export name `cue_delay`. Omit `--library`.

```bash
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_access/mixer.tower \
  cue_delay --lean-bin "$LEAN_BIN"
```

The mixer calls `audio.cue_delay` three times. Each call starts with
a fresh array if allocation succeeds. After a successful check, look
for **120, 480, 360** under `def prints` in the program’s `Proof.lean`.
The first call sets speaker 2 to 120. The next skips invalid speaker 5
and sets speaker 2 to 480. The last skips both copies and leaves
speaker 2 at 360.
Check the program again after editing any of the three files.

## Prove a returned shared address

Start with [the apple sale](../stronghold_apples.tower). The helper
returns the address of its caller's count. The caller reads through that
label before updating the count. After [building the tools](#check-an-array-program-with-one-command),
run the following from the repository root.

```bash
build/proofs/tower-prove scaffolding/examples/stronghold_apples.tower \
  --returned-entry --lean-bin "$LEAN_BIN"
```

The file has no export name or annotations. Change the argument to 5
and the proof should give 12 and 7. Change only the final
`print(apples);` to `print(*label);` and admission should stop at a
stale read. Both versions would print the same numbers in ordinary Tower.

Try [the same loan on two visits](stronghold_returned_loop.tower)
and [a conditional sale](stronghold_returned_sale.tower).

```bash
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_returned_loop.tower \
  --returned-entry --lean-bin "$LEAN_BIN"
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_returned_sale.tower \
  --returned-entry --lean-bin "$LEAN_BIN"
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_returned_break.tower \
  --returned-entry --lean-bin "$LEAN_BIN"
```

The loop copies a shared address and reads 21 on each visit. It checks
the guard three times and prints 42. Change 21 to 7 to get a proof for 14.
Restore 21 and uncomment `n = 21;`. Even though the bits stay the same,
the second copy would use an expired loan. The profile refuses that edit.
In the sale, 21 takes the branch and prints 21 then 8. With 20, the
caller skips the load and prints 8. Request a new proof after each edit.

In [the early exit](stronghold_returned_break.tower), a label lets the
caller read 21 before changing the price to 8. The literal `true` takes
the first break, so the program prints 29. Change it to `false`. The
next visit would read a stale label and admission stops before replay.
Keep `false` and move the label declaration into the loop. Each visit gets
a new loan, and the program prints 37.

The command asks the native profile to admit the expanded, typed
program, then prints and rechecks its Foundation independently at
pointer widths 4 and 8. It handles private one-argument calls, local
`i32` values and addresses, copies, loads, stores, integer addition,
subtraction, multiplication, signed comparisons, Boolean guards, blocks,
branches, loops, `continue`, `break`, early returns and prints.
A pointer result must forward the incoming pointer unchanged through
zero or more copies. The closed run must use a returned name and print.
Heap operations, callbacks, exported and external interfaces are outside
this mode. The Foundation observer has 10,000 steps. Replay allows 127
nested calls below the entry and bounds each frame walk by a recursion
depth of 20,001. Exhaustion prevents a certificate.

Inspect the four `input` and `printed` definitions and the final
`Returned.verified` theorem in the evidence directory. It checks the
following properties together.

* Each list of operations agrees with the others after numbering
  locals in declaration order. Function names, call targets, kinds,
  literals and operand sources are preserved, including untaken arms.
  Offsets and frame sizes may differ. Each layout is checked independently.
* The [normalizer](../../tests/proof_lean_return_logical.tower) compares
  each projected branch choice with its operand, including branches
  that never run. A local requires both paths. A Boolean literal
  selects one. [Literal.JoinLaw](../../tests/proof_lean_return_join.tower)
  proves that a valid selection executes like its scoped block with
  one extra decision event, for every initial world and fuel bound.
  This preserves failure, exits and cleanup. When the selected block
  succeeds and the surrounding history passes the safety checks,
  inserting that event preserves those checks.
* For the same choice, [the measured table](../../tests/proof_lean_return_selection.tower)
  covers all 64 states of each arm for one name above a suspended
  caller. The kernels check that the selected state survives intact
  for all 8,192 combinations. This trusts collection and encoding
  from the compiler helper. Arbitrary stacks and the correspondence
  of all live names to actual permissions still need a proof.
* The [execution](../../tests/proof_lean_return_run.tower) assigns a fresh
  identity at each parameter entry and initialization. [LifetimeOrder](../../tests/proof_lean_return_lifetime.tower)
  proves these identities strictly increase, including when two visits
  reuse the same address. Every block retires its own bindings on exit.
  Evidence includes parameter writes tagged by callee, preparation,
  initialization, operand reads, dereferences, assignments, branch
  decisions and words sent to print. These observations must match the
  Foundation interpreter in order.
* Every modeled shared use, including a copy, has an earlier issue of
  its permission on that same live object. No intervening write or
  retirement of that object is allowed. Stores require an ordinary
  address. At each shared use, `Live.Licensed` exhibits the memory
  reached by replaying the preceding events. The initialized pointer
  bytes identify a single live, initialized slot at that address with
  matching object ID, scalar type and width. Other readers can still
  share that slot. [Replay](../../tests/proof_lean_return_memory.tower) reduces
  word checks to typed byte operations and ends with no live stack slots.
* [Continuous.All](../../tests/proof_lean_return_interval.tower) locates
  the unique issue for each use. At every step from just before that
  issue up to the use, the same initialized target stays live and every
  byte of that object is unchanged.

The tool requires an axiom-free result, Lean's default kernel and
matching Tower checks at one and four workers. It trusts resolution of
the source and imports, the [typed projection](../../tests/proof_lean_return_input.tower),
the [observation callbacks](../../tests/proof_lean_returned.tower), the
operation meanings and the proof kernels. The theorem covers these
four modeled executions. It gives no guarantee about other inputs to
a helper, unreachable bodies, every profile admission, output formatting,
threads or the emitted native code.

### Prove a borrowed read for every page count

In [the page count](stronghold_returned_read.tower), `borrow_pages`
returns the address of its caller's `pages`. The `*` in
`*borrow_pages(&pages)` reads the number while it is still alive.
The caller returns the number for the final `print`.
Keep the helper first, the caller second and one top-level call with
an `i32` literal. This rule expects exactly these two functions.

Run the [first setup block](#check-an-array-program-with-one-command)
to build the proof tools, including `tower-returned-read`. In the
same Bash shell, from the repository root, give one file and omit
the export name. Keep `LEAN_BIN` set to the directory containing
`lean`, `leanchecker` and `leanexport` from Lean 4.37.0.

```bash
book=scaffolding/examples/proofs/stronghold_returned_read.tower
build/proofs/tower-prove "$book" --returned-read --lean-bin "$LEAN_BIN"
```

Wait for “Both kernels verified the returned read for every 32-bit
input word on 32-bit and 64-bit layouts.” Open the directory under
“Proof evidence”. Each of the four `def printed` lines in `Proof.lean`
contains `[320,]`. The tool checks the recorded run for source and
reloaded Foundation, each with 32-bit and 64-bit pointers.

Only the supplied call has recorded observations. The proof varies
just the top-level argument in each model. For any 32-bit word the
modeled run reads the live, initialized number with permission,
prints that word once and releases every stack slot.

Change `320` to `0` and check again. Or keep `borrow_pages` and
replace `page_count` and the last line with this.

```tower
fn show_pages(pages: i32): void {
    print(*borrow_pages(&pages));
}

show_pages(320);
```

A `void` caller can end after printing or finish with a bare `return;`.
To give the number a name, replace the body of `show_pages` with
these two lines and run the same proof command again.

```tower
    var copy = *borrow_pages(&pages);
    print(copy);
```

Now change only `print(copy);` to `print(pages);`.
The [profile](../../stronghold/README.md#return-a-shared-address-to-the-caller)
allows the shared read and the program still prints 320. To try the
profile separately, build the native compiler once and run the edited
file.

```bash
bash playground/scripts/build-native.sh
build/native/tower "$book" --profile stronghold --interpret
```

Run the proof command again. Expect `Proof incomplete.` and look in
`Read.log` for the failed check. The original parameter has the same
value, but printing it bypasses the saved read. This falls outside
`--returned-read`.

To try a second copy, replace the whole body with these lines and
run the proof command again.

```tower
    var copy = *borrow_pages(&pages);
    var second = copy;
    print(second);
    return;
```

Only the first line reads through the pointer. Each new local must
copy the number from the previous one. Print the last local once.
The [rule](../../tests/returned_paths/read_saved.tower) checks the
stack space for each copy and allows at most 19,996 Foundation copy
instructions after the load. In this example the [compiler emits
four copies](../../tests/proof_entry_cli.tower#L433-L443), two for
the named locals and two for temporary values.

In `Read.lean`, [`Returned.Static.Immediate.checkedRead`](../../tests/returned_paths/checked_read.tower)
checks [`Named.accepts`](../../tests/returned_paths/read_saved_trace.tower)
in all four views. `Fall.bothEndings` covers returning the number
directly. For a `void` caller, `Named.Many.proves` follows the load
through zero or more copies to the print. `Named.Many.matched` connects
those steps to the recorded observations for the supplied call.

The proof trusts the compiler's projection and observations, the
Foundation model and the proof kernels. It leaves source spellings,
signed text formatting and native code generation outside the claim.

### Keep a page count after changing it

In [the saved page count](stronghold_returned_save.tower), the
caller wants to print the original count after setting `pages` to zero.
`borrow_pages` returns the address of `pages`. Reading `*loan` copies the
number at that address into a separate local, `saved`.

```tower
fn show_pages(pages: i32): void {
    var original: i32* = &pages;
    var loan: i32* = borrow_pages(original);
    var saved: i32 = *loan;
    *original = pages;
    *original = 2147483647;
    *original = 0;
    print(saved);
}

show_pages(320);
```

The first write puts 320 back where it came from. Even this write
revokes permission to read through `loan`. The pointer still holds the
address of `pages`. The next two writes set `pages` to 2147483647 and
then to 0. The caller prints **320** from `saved`.

Run the [first setup block](#check-an-array-program-with-one-command)
to build the proof tools, including `tower-returned-save`. In the same
Bash shell, run this command from the repository root. Give the
example file and omit the export name. The file uses Foundation syntax
so the proof can follow the load directly into `saved`.
The Playground runs ordinary Tower. Use the command below to check
the loan and replay the proof.

```bash
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_returned_save.tower \
  --returned-save --lean-bin "$LEAN_BIN"
```

Wait for “Both kernels verified the saved read across owner writes for
every 32-bit input word on 32-bit and 64-bit layouts.” Open the directory
under “Proof evidence”. The four `def printed` lines in `Proof.lean` each
contain `[320,]`. They record the supplied call in source and reloaded
Foundation, each with 32-bit and 64-bit pointers. In `Save.log`, check
that `Returned.Static.Loans.Series.checkedSave` depends on no axioms.
Look for “Lean default kernel accepts the solution” in `Proof.kernel.log`.
Tower’s `Proof.1.log` and `Proof.4.log` should report identical results
with one and four workers.

**Try moving the read.** Move `var saved: i32 = *loan;` just below
`*original = pages;` and run the command again. Stronghold stops before
the proof and reports “Finish reading before writing or borrow the
updated variable again.” Move the read back to keep the original count.

**Which number did you print?** Remove the two writes of 2147483647
and 0. Leave the first write in place and check again. This still
passes. Now change only `print(saved);` to `print(pages);`. The profile
allows it and the result is still 320. Expect `Proof incomplete.` and
look in `Save.log`. The proof requires the print to read the saved local.

Restore `print(saved);` and remove the last remaining write. This also
passes the profile and fails the proof. For an example without writes,
try [the borrowed read](#prove-a-borrowed-read-for-every-page-count).

Keep the two functions and one top-level call with an `i32` literal.
Write through `original` at least once, using the current `pages` or a
32-bit integer literal. You can [copy the saved number between
writes](#print-a-receipt-after-the-next-job-starts). Print the last
copy once, then end the function or add a bare `return;`.

Only the supplied call has observations. For every 32-bit replacement
of its argument, [`checkedSave`](../../tests/returned_paths/claim.tower)
in `Save.lean` proves that the modeled caller prints the original word
once and releases its stack slots. The proof checks the saved number
[before the first write and after each write](../../tests/returned_paths/boundary.tower).
It stays readable and keeps its original value. The old loan permits
a read only before the first write.

The proof relies on the compiler's translation to the model, its
recorded observations, the Foundation operation meanings and the proof
kernels. General profile admission, output formatting, the runtime and
native code generation remain outside the claim.

### Print a receipt after the next job starts

The [print queue](stronghold_returned_ticket.tower) just finished a
19-page job. By the time the customer gets a receipt, the queue has
already taken a 73-page job and reset its counter to zero. Which number
will the customer see?

```tower
    var saved: i32 = *loan;
    var billed: i32 = saved;
    *queue = 73;
    var receipt: i32 = billed;
    *queue = 0;
    print(receipt);
```

The receipt says **19**. Only the first line reads through the loan.
The write of 73 ends permission to use `*loan`. Copying `billed` still
works because it holds the number itself.

In the Playground, choose **Stronghold print a receipt after the next
job starts**. If **Auto execute** is off, press **Execute**. The
Playground runs ordinary Tower. The proof command reads your local
file, so make the same edits there. [Build the proof tools](#check-an-array-program-with-one-command)
and run this command from the repository root.

```bash
ticket=scaffolding/examples/proofs/stronghold_returned_ticket.tower
build/proofs/tower-prove "$ticket" --returned-save --lean-bin "$LEAN_BIN"
```

Wait for the same success message as in [the saved page
count](#keep-a-page-count-after-changing-it). In `Proof.lean` the four
`def printed` lines now show `[19,]`. The proof follows the number
from `saved` to `billed` to `receipt` for every 32-bit input word.

**Try a different source.** Change `var receipt: i32 = billed;` to
`var receipt: i32 = pages;`. The program now prints **73**. Stronghold
allows reading the current count directly. Run the proof command again.
Expect `Proof incomplete.` and a failed check in `Save.log`.

Now change the last line to `print_receipt(73);`. The proof still
fails. Restore `billed` in the receipt line and check again. The output
stays 73 and the proof succeeds. This time the number came from the
first job, even though both jobs had the same page count.

The [rule](../../tests/returned_paths/mixed_rows.tower) checks the
Foundation instructions between the load and the print. Each copy must
read the most recent saved local. Each write must use the original
pointer passed to the helper. Copies and writes together count toward
a limit of 19,996 instructions. At least one write is required. The
compiler also has a separate step limit for recording the supplied call.
The proof checks [permission and the saved value after each
step](../../tests/returned_paths/mixed_boundaries.tower) in the same
[modeled execution](../../tests/returned_paths/mixed_safety.tower).

### Why can an ordinary Tower assignment miss the proof?

The receipt uses `import foundation_syntax;` to spell out which pointer
does the writing. Save this shorter example as `FareUpdate.tower` in
the repository root.

```tower
import tower;

fn borrow_fare(fare: i32*): i32* {
    return fare;
}

fn print_ticket(fare: i32): void {
    var quoted = *borrow_fare(&fare);
    // The discount starts with the next sale. This ticket should still show 24.
    fare = 18;
    var ticket = quoted;
    print(ticket);
}

print_ticket(24);
```

With the [native compiler](#prove-a-borrowed-read-for-every-page-count)
and proof tools built, run both commands there.

```bash
build/native/tower FareUpdate.tower --profile stronghold --interpret
build/proofs/tower-prove FareUpdate.tower --returned-save --lean-bin "$LEAN_BIN"
```

The profile allows the program and it prints **24**. The proof command
reports `Proof incomplete.` Look in `Save.log` for the failed checks.
The command stops before replaying an export with the two kernels.

The compiler takes the address of `fare` once for the helper and again
for `fare = 18;`. The proof expects the write to use the first pointer.
The extra address instruction falls outside that rule even though the
ticket kept the quote.

### Check every price in the sale model

For this particular example we can prove both branches for **every**
32-bit argument. The [Tower generator](../../tests/proof_lean_sale.tower)
imports the public proof for the unmodified sale. It varies the argument
of the entry call while leaving both callees and their layouts fixed.
At 21 all four images coincide with the observed originals. Every
other bit pattern skips the load. Even then, copying the returned label
requires the owner to stay live. The theorem requires a successful
execution, the exact prints, permission through the last use, continuous
lifetime and typed memory replay ending with no live slots. It also
requires agreement of the four normalized programs for each argument.

Run the sale command above first. Set `proof` to the absolute directory
printed after “Proof evidence”. In Bash, from the repository root with
the same tools, run the following. Elaboration can take several minutes.

```bash
(
  set -euo pipefail
  root="$PWD"
  cd "${proof:?set proof to the directory printed for the sale}"
  export LEAN_PATH="$PWD" LEAN_NUM_THREADS=1
  lean -j1 -o Proof.olean Proof.lean
  for name in Branch Price Together Views Joined
  do
    printf '%s' "${name:0:1}" | "$root/bootstrap/linux-x64/tower" \
      "$root/scaffolding/tests/proof_lean_sale.tower" --jobs 1 --interpret > "$name.lean"
    lean -j1 -o "$name.olean" "$name.lean" | tee "$name.log"
  done
  grep -Fx "'Returned.Sale.checkedSale' does not depend on any axioms" Joined.log
  roots=(Returned.{verified,Continuous.allUses,lastUseSafe,replaySafe,lifetimeOrder}
         Returned.Sale.{anchored,sameCode,everyPrice,Reprinted.everyPrice}
         Returned.Sale.{WideView.everyPrice,ReprintedWide.everyPrice,allPrices,checkedSale})
  leanexport Joined -- "${roots[@]}" > Joined.ndjson
  leanchecker --from-export Joined.ndjson
  for jobs in 1 4
  do
    IN=Joined.ndjson TOWER_LEAN_JOBS="$jobs" \
      "$root/build/proofs/tower-check-lean" --require-theorems "${roots[@]}"
  done
)
```

Read `Returned.Sale.checkedSale` in `Joined.lean` and `Safety` in
`Branch.lean`. For arguments other than 21 the proof concerns edits to
the model. It makes no claim about compiler admission, extraction or
observations of those edited sources. The public command alone checks
the supplied closed run. The additional theorem is specific to this sale.

### Check every price after an early exit

In [the early exit](stronghold_returned_break.tower), the loop changes
the price to 8. Does the program ever read the old label again?
We can answer that question from the code before running the loop.

The [path checker](../../tests/returned_paths/static_rules.tower) starts at the
grant of a single shared loan. It follows copies, loads, stores and
scope exits in the caller. Both branches must be well formed. A checked
literal selects one branch. A computed guard allows either branch.
`Returned.Static.checkedSuffix` proves that if this check passes, every
finite path through the lowered operations preserves permission at
each use, including paths cut short inside a loop. This small checker
works on the projected code. It reads no execution log.

For this example, [the link to execution](../../tests/returned_paths/prices.tower)
covers all four images. For **every 32-bit input** the modeled call
succeeds, prints the bit pattern `(input + 8) % 4294967296` and has
permission at every shared use in every prefix of the run. For the
same execution, [the memory proof](../../tests/returned_paths/memory.tower)
checks initialized reads and valid writes, the target's continuous
lifetime from grant through use, and cleanup of every stack slot.
Only the original input 21 has matching compiler observations here.

Change the first literal and its recorded choice to false in the model
at 21. Execution succeeds with 37, but the second visit copies a stale
address. The separate [Witness.controls](../../tests/returned_paths/witness.tower)
theorem identifies that copy and checks that a missing or inconsistent
choice fails lowering. The corresponding source edit fails profile admission.

Run the early exit command above with the original file. Set `proof` to
its absolute evidence directory. Use Bash from the repository root.

```bash
(
  set -euo pipefail
  root="$PWD"
  cd "${proof:?set proof to the directory printed for the early exit}"
  export LEAN_PATH="$PWD" LEAN_NUM_THREADS=1
  lean -j1 -o Proof.olean Proof.lean
  for name in Machine Prefix Reflection Static Witness Alignment Prices Memory
  do
    "$root/bootstrap/linux-x64/tower" \
      "$root/scaffolding/tests/returned_paths/${name,,}.tower" --jobs 1 --interpret > "$name.lean"
    lean -j1 -o "$name.olean" "$name.lean" | tee "$name.log"
  done
  grep -Fx "'Returned.Static.checkedBreak' does not depend on any axioms" Prices.log
  grep -Fx "'Returned.Static.Universal.Memory.allPrices' does not depend on any axioms" Memory.log
  grep -Fx "'Returned.Static.PathSafety.certifies' does not depend on any axioms" Memory.log
  roots=(Returned.verified Returned.Static.{checkedBreak,checkedSuffix,exampleBreak}
         Returned.Static.{Witness.controls,Link.both,Universal.anchor,Universal.prices}
         Returned.Static.Universal.Memory.{allPrices,unchangedPrint,edges}
         Returned.Static.PathSafety.{lastUse,certifies,projections,controls})
  leanexport Memory -- "${roots[@]}" > Memory.ndjson
  leanchecker --from-export Memory.ndjson
  for jobs in 1 4
  do
    IN=Memory.ndjson TOWER_LEAN_JOBS="$jobs" \
      "$root/build/proofs/tower-check-lean" --require-theorems "${roots[@]}"
  done
)
```

Read `Returned.Static.checkedBreak` in `Prices.lean` and `allPrices` in
`Memory.lean`. The permission check counts both copying the shared
label and loading through it as reads. The memory proof additionally
checks the entire sequence of memory events against the evaluator.
In `unchangedPrint` the price starts at −8 and the result wraps to zero.
Changing the recorded second read from 8 back to −8 leaves the recorded
zero untouched. Memory replay catches the changed read.

`PathSafety.certifies` also works for any projected call that passes
`PathSafety.checked`. Given the code, pointer width and branch choices,
the check runs the evaluator and aligns its permission events with a
path allowed by the static checker. It checks the bytes and lifetimes on
that same execution. It takes no claimed result or last-use verdict.
`projections` applies this to all four views at 21. The controls reject
an extra branch choice and the loop that copies a stale label. This
check needs a successful run and a matching path within 64 steps.

Only the argument varies in the all-prices proof. It relies on the
projection faithfully representing the typed program and on the
modeled instructions. General agreement with the production checker,
arbitrary call stacks and backend correctness remain open.

## Three proofs from Bedrock

Start with [swap.tower](swap.tower). It defines the syntax of conjunction,
declares two projection rules and an introduction rule, and uses them to
swap the two halves of a conjunction. Try changing `right_part` to
`left_part` on the first proof line. The premise then proves `P` and the
checker points to the line claiming `Q`.

[triangle.tower](triangle.tower) proves that twice the sum of the first
`n` natural numbers is `n * (n + 1)`. The calculation uses the recursive
equations for `triangle` and arithmetic laws from [hol.tower](hol.tower).
The induction hypothesis is available only in the successor case and only
at the predecessor. Try replacing `triangle(k)` in the hypothesis with
`triangle(k + 1)`.

[temporal.tower](temporal.tower) proves that reusing cached opcode
results agrees with fresh execution at every finite prefix of the
[bounded machine](../../../docs/research/temporal-model-contract.md).
Try changing `answer(q)` to `answer(saved(q))`. The checker requires
a separate step to use the equality between the two requests.

The first proof splits a lookup into a hit and a miss. A valid old
entry provides the result for its own inputs. A hit also establishes
that those inputs match the new request. The second proof uses this
lemma under a function application. Only a scalar result can come
from the cache. Both executions plan the next step using current
bytes and current control flow. The plan includes the read sources
and store effects, even when the value matches the previous revision.

## Run the checks

On any computer, [the check](../../../docs/ci/check.md) runs everything
here that needs no Lean. It also runs each example and compares its output.
Give a new program a line in [area_proofs.tower](../../check/area_proofs.tower).

```sh
sh .githooks/check proofs/
```

The Lean tests need Linux x64. Run them from the repository root with its
bootstrap, CMake 3.20 or newer, Ninja, Clang 19 and LLVM 19 including
`llvm-config-19` and `libLLVM.so.19.1`. These examples use their own Bedrock grammars and run in a
native proof driver. The Stronghold programs linked below also run in
the Playground. Use the native driver for proof replay.

```sh
cmake -S . -B build/proofs -G Ninja -DTOWER_PARSER_ONLY=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/tower" \
  -DTOWER_RUNTIME_HOST_CC="$(command -v clang-19)" \
  -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo &&
cmake --build build/proofs --parallel 4 &&
ctest --test-dir build/proofs --no-tests=error -R '^tower-proof-' --output-on-failure
```

If you used the [array proof setup](#check-an-array-program-with-one-command),
this runs the Lean tests too. Otherwise, enable the independent audit
with Lean 4.37.0 on your path. The extra tests generate proofs, ask
Lean to reject invalid alternatives and check the output of
`#print axioms`. No Mathlib download is needed.

```sh
cmake -S . -B build/proofs -DTOWER_LEAN_EXECUTABLE="$(lean --print-prefix)/bin/lean" &&
cmake --build build/proofs --parallel 4 &&
ctest --test-dir build/proofs --no-tests=error -R '^tower-proof-lean-' --output-on-failure
```

To inspect an individual export, run the driver without the mutation tests.
The optional middle argument selects the trusted natural-number logic.

```sh
tool=build/proofs/tower-proof-check
root=$PWD/scaffolding
examples=$root/examples/proofs
"$tool" "$root" "$examples/swap.tower" > build/proofs/Swap.lean
"$tool" "$root" "$examples/hol.tower" "$examples/triangle.tower" > build/proofs/Triangle.lean
"$tool" "$root" "$examples/temporal.tower" > build/proofs/Temporal.lean
lean build/proofs/Swap.lean
lean build/proofs/Triangle.lean
lean build/proofs/Temporal.lean
```

## Scope

The trusted inputs are Bedrock, the imported grammar, the declared rules
and laws, and the replay code. Choose the logic file as carefully as the
theorem. Changing a rule changes the logic. The Lean audit separately
derives the supplied rules and laws using Lean's natural numbers and
propositions. It checks every recorded step against those declarations.

The propositional checker accepts binder-free binary formulas. The
natural-number fragment supports one property of type `nat -> prop`,
equations, the numerals 0, 1 and 2, addition, multiplication and
`triangle`. The `algebra` tactic factors a common operand and reorders
the product. A proof with a different calculation may need another
tactic. See [the proposal](../../../docs/research/stronghold-proofs-proposal.md)
for the larger design.

## Temporal audit

The [Tower module](../../library/proof/prefix.tower) fixes the signature
and defining equations for this proof. It uses Cornerstone's equality
replay, with case-local assumptions and induction on the prefix length.
The [export](../../tests/proof_lean_machine.tower) gives Lean the concrete
machine, including the explicit call stack, little-endian memory, trace,
patches and traps. `four_parts` projects equality of the entire state
onto memory, live registers, control and observations. `next_revision`
uses a cache built from earlier steps. `atomic_publication` checks the
result of committing only a completed candidate. With `--mutations`
the export also tests the original 80 → 88 → 80 edit and undo, a load
whose producer changed without changing its value, and orphan rejection.

Lean 4.37 reports `propext`, `Classical.choice` and `Quot.sound` for
these theorems. The standard data and arithmetic definitions already
depend on them. The other two exports remain axiom-free. Inputs start
after bytecode validation and capture, including distinct event IDs
and valid literal conversions. The theorem covers the forward repair
algorithm on those inputs. Host token authentication, parsing, the
JavaScript and native implementations, and a bound on runtime require
separate evidence.

### Prove a local read and write

In [Stronghold local address](../stronghold_local_address.tower), two people
join a queue. The expression `&count` takes the address of this call's
local variable. The right side of `*(&count) = *(&count) + 2` reads its
current value. The left side writes the new count through the address.
In ordinary code, `count = count + 2` is simpler. This example uses the
address twice so you can see both accesses in the proof.

Run the example using a current compiler, then replay its proof using
the proof build described [below](#stronghold-heap-identity-replay).

```sh
tower scaffolding/examples/stronghold_local_address.tower --profile stronghold --interpret
ctest --test-dir build/proofs --no-tests=error --output-on-failure \
  -R '^tower-proof-lean-export-stronghold_local_address$'
leanchecker --from-export build/proofs/export_stronghold_local_address.ndjson
```

Try changing the initial count from 40 to 8. The program now prints 10.
In the generated Lean file, look for `flow32Source` and `flow64Source`.
Both contain an indirect read and an indirect store. The proof checks
that each address resolves to the live, initialized slot with the right
type. Running the example checks the output separately.

The `export` on `count_pair` lets a caller supply any `i32`. The
same test also checks `pairReturnsAndCleansUp` for every possible
input on both targets. It proves the call starts, the first step
stores that input in the live parameter slot, every reachable state
is safe, and the call delivers a typed result and clears the stack.
The model is still running after ten steps and finishes on step
eleven. Each step is a Foundation model transition. The theorem leaves
the numeric result unspecified.

Generate the statements from the repository root.

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --all-roots \
  "$PWD/scaffolding/examples/stronghold_local_address.tower" count-pair
```

The final argument selects a proof
specific to this function's name, signature and sequence of local
operations. Changing the initial count in the call keeps that sequence
intact. After changing the function body, omit `count-pair` to check
the general safety statement for the new program.

The Playground runs ordinary Tower. The current Stronghold profile
accepts this direct form but rejects some equivalent programs. For
example, declaring `var place = &count;` and then writing
`*place = *place + 2;` creates a pointer copy that the profile cannot
yet verify. A profile check alone does not run the proof.

You can also check the saved Foundation program. From the repository
root, keep this replay separate from the earlier proof directory.

```sh
B="$PWD/build/proofs"
R="$PWD/scaffolding"
work=$(mktemp -d)
tower "$R/examples/stronghold_local_address.tower" --profile stronghold \
  --emit foundation -o "$work/counter.foundation" &&
"$B/tower-proof-check" "$R" --all-roots "$work/counter.foundation" count-pair \
  > "$work/export_stronghold_local_address.lean" &&
(
  cd "$work" &&
  f=export_stronghold_local_address &&
  lean -o "$f.olean" "$f.lean" &&
  LEAN_PATH=. leanexport "$f" -- program_slots pairVisits pairReturnsAndCleansUp > Counter.ndjson &&
  leanchecker --from-export Counter.ndjson &&
  IN=Counter.ndjson TOWER_LEAN_JOBS=4 "$B/tower-check-lean"
)
```

Compare the first three declarations in `shapes32` in both Lean files.
The saved program makes a temporary explicit. Its position can change
the offset of the local count. The two pointers still have to identify
that count and carry its address in the current frame. The negative
test takes an address from a different live slot so it stays wrong
on either layout.

### Replay a program from its declarations

For your own program, use the general command from the repository root.
The proof build needs Lean and the two proof tools described below.

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --all-roots \
  "$PWD/scaffolding/examples/stronghold_admission.tower" > build/proofs/Museum.lean &&
(
  cd build/proofs &&
  lean -o Museum.olean Museum.lean &&
  LEAN_PATH=. leanexport Museum -- program_slots Restart.bothLayouts Restart.oneReport program_layout program_bindings program_links program_targets program_accesses Recover.sourceExactly > Museum.ndjson &&
  leanchecker --from-export Museum.ndjson &&
  IN=Museum.ndjson TOWER_LEAN_JOBS=4 ./tower-check-lean
)
```

In the museum example a group copies a pricing function, calls itself
for the next group and uses the saved price again. A proof needs to
track which binding each instruction reads. Inspect `shapes32` or
`shapes64` in the output. Each lists 44 declarations in order. Each
row gives the binding number, scalar type, pointer depth, pointer
width, byte offset, size and alignment. In `flow32Template`, declaration
6 names function 4. Slot 11 is a callback parameter. Slots 14 through
16 copy it. They get the function chosen for the current invocation.

The proof reconstructs the declaring frame, its size and any saved
target for each slot. It then uses the resulting `layout32` or
`layout64` to rebuild the other 96 visits from the instructions and the
stack of live slots, including visits in both branches. These counts
describe the compiler's static walk. A call at runtime can take either
branch and execute a different number of instructions.

`Recover.sourceExactly` proves that a list passes precisely when
there is a layout satisfying the binding rules, the initializations
agree with that layout and the full original checker accepts that
list. `program_bindings` proves uniqueness of the reconstructed rows
and visits and safety in the model. The simpler `program_slots`
statement still covers entry and public calls.

For a pointer, matching the number of a slot declared earlier is
insufficient. Its scope may have ended. `program_links` shows that
at every use in the static walk the slot is live and matches the
declaration at that number. A pointer has exactly one matching live
scalar target in its frame or at the root. Each has the right storage
size and alignment and fits in its frame. The pointer's saved address
is the target's offset in that frame. Follow `StaticWalk.EveryUse`
for the precise statement. The dynamic machine checks concrete
addresses separately when it allocates each call's frame.

To follow a load, open the counter's `flow32Template`. Slot 2 holds
the count. Slots 3 and 4 take its address. The read that initializes
slot 5 says `_load 4`, and the later store says `_load 3`. Neither
names slot 2. The proof looks up the pointer's declaration to find
its target. It first locates declarations using a plain read at each
load site. It fills in the actual loads, requires the same layout and
checks the whole resulting program. A missing target fails the check.

Compare the separate report in `checked32` or `checked64`.

| Visit, starting at zero | Pointer slot | Target slot | Scalar tag | Store destination |
| --- | --- | --- | --- | --- |
| 9 | 4 | 2 | 0 (i32) | false |
| 14 | 3 | 2 | 0 (i32) | true |

The counter reads through slot 4 and writes through slot 3. Even
though both pointers address the same integer, interchanging them
in the report fails. Try changing just the last field in either row
of `checkReports`. The proof reconstructs which operand was the
destination from the store instruction. It never uses the report to
choose a target, type or operation. `program_accesses` proves that
the complete report is unique. For each row, `AccessLog.locate`
identifies the exact visit and the two live slots of matching type.
The museum has no pointer accesses, so both lists are empty.

`program_targets` connects this lookup to the live slots, including
after a call moves its frame. In every reachable state of the entry
and each successful public call, a direct load into a new scalar
records preparation, a pointer read, a target read and initialization.
The new scalar receives the target's decoded value. Earlier live
slots keep their values. An indirect store reads the pointer before
the source operands, writes the computed value and preserves all
other live values. Follow `OperandTarget.loadAt` and
`OperandTarget.storeAt` for the precise instruction forms. The history
proof replays each transition from its starting memory and checks the
result, including each byte's initialization flag.

Try `OperandTarget.targetTests`. Redirecting either access to the
neighboring integer fails even though its type fits. Try
`StaticWalk.probes` in the counter proof. Two integers can both
have offset zero in different frames. Retiring the first and using
the second at that offset cannot keep a pointer to the first alive.
The old scope check accepts each probe in isolation. The added
check rejects the stale target and a change of frame, even when
both the offset and the type still match.

For the queue regression, `pairVisits` also compares every field with a
separately recorded walk. Try following `bindingTests`. Replacing
`&count` with the address of a different live integer passes the
local address checks. The store still expects the original count.
The full check rejects the mismatch. The other controls include a
declaration moved to another frame of equal size, a duplicate binding,
a forward reference, an empty program with a stray slot, and a callback
copy that would use the wrong invocation.

The proof still assumes that the compiler supplies the code being
built, its types, physical layout, operand identities such as the
pointer used by a load, and public signatures. The extra replay checks
the projected code against the pointer uses the observer reports.
It still trusts the observer to describe what the compiler checked.
A profile build alone does not establish this correspondence.

### How long does a pointer stay valid?

The [counter](../stronghold_local_address.tower) takes the address of
a local integer, adds two through the pointer and returns the result.
When a later call reuses that storage, even the same address, type and
value cannot identify which call owns the integer.

Run the proof and the address reuse checks together.

```sh
ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-lean-export-stronghold_local_address$'
```

Open `export_stronghold_local_address.lean` in the proof build directory.
For each live slot, `Lifetime.Latest` identifies the unique most recent
initialization or parameter binding in the execution history. The
slot stays live from that event. `Lifetime.Outlives` shows that the
target was already live when the pointer was created. It stays live
and cannot be replaced while the pointer is live. The program needs
no lifetime annotations.

`Restart.audit` checks the projected instructions, storage layout,
public declarations and the profile's access report together.
`Restart.bothLayouts` applies its safety theorem to this program on
both target widths. At entry and for every accepted exported call,
the evaluator may pause after any number of steps and continue for
any further number. Every recorded memory access has a live,
initialized slot within bounds. The running state or checked exit
agrees with memory replay. A checked failure still cleans up.

`Lifetime.Accesses` describes what you can do with a checked
dereference at that point. Reading the pointer and its target
leaves memory unchanged. A checked scalar write updates the
target and preserves every byte and initialization mark outside
it. Other live slots keep their values, including the pointer's
own address value. This is a sequential rule. Two pointers can
still refer to the same target.

The same proof runs with the general `--all-roots` command above.
It relies on the compiler faithfully projecting the program and
capturing the report. The ordinary profile build alone does not
establish this theorem. It covers the modeled sequential stack
operations. Heap ownership and concurrent borrowing need separate
proofs.

### From a report to an address

Open `program_addresses` in the generated file. For a checked row,
`RuntimeAccess.Along` considers every reachable state of the entry
and every accepted exported call. If the next instruction is a
matching direct load into a new scalar or a matching indirect store,
the pointer and target are live. The decoded address equals the
target's offset plus the base of the frame that owns it. The access
fits inside that frame. The pointer and the target can have different
owners. Appending the result slot for a public call preserves each
earlier lookup.

Follow `PairAccess.Steps` for the counter. After five steps from
launch, the program is about to read through slot 4. After that
load and the addition it writes through slot 3. The theorem follows
the actual evaluator steps and identifies the same live target,
in the same invocation, at both visits. It covers every i32 input
on both layouts. The checked result is typed and the stack is
cleaned up. The printed 42 is a separate test of the arithmetic.

The general statement requires a matching row and instruction.
A pointer can be used twice in the same way. Matching operands alone
does not distinguish those two visits. The counter proof uses the
specific instruction sequence to establish the correspondence.

### Compare a repeated access with an imported call

In [the Foundation example](stronghold_access/repeated.tower) one
pointer reads, writes, reads again, then writes again. The four
visits are numbered 5, 10, 11 and 16. Check `checked32` and
`checked64` in the generated file. The pointer, target and scalar
tag stay the same. The destination flag alternates. The program
prints 42.

In [the import example](stronghold_access/imported.tower) one
branch calls [a helper](stronghold_access/helpers.tower) once.
The other calls it twice. Try different starting values. The helper
has two static accesses, at positions 18 and 23, even when it runs
twice. The example prints 42 and 1.

For both 32-bit and 64-bit targets, the following proofs cover
every possible i32 argument to the exported function.

- `OrderedAccess.inOrder` checks the body selected by name. Each
  pointer operation consumes one row of the report in order. The
  two reads have identical operands. Swapping their positions still
  fails the report check. The proof follows 11 steps from the call
  through return and cleanup.
- `NestedAccess.teamRuns` follows the branch taken by the evaluator.
  Every call saves its own continuation. The helper clears its local
  slots before the caller receives the result. When there are two
  calls, the next argument is the value read back from the first
  result slot. The calls have different destinations even when
  they reuse the same stack space.

These are proofs about the projected Foundation programs. They
establish access order and typed delivery. The printed numbers above
are separate interpreter checks. The proofs rely on the projection,
report capture and executable model. Arbitrary control flow and
backend correctness remain outside their scope.

From the repository root with the proof build and Lean tools above,
run both programs and replay the proofs.

```sh
set -eu
R="$PWD/scaffolding"
B="$PWD/build/proofs"
for name in imported repeated
do
  source="$R/examples/proofs/stronghold_access/$name.tower"
  tower "$source" --profile stronghold --interpret
  case "$name" in
    imported) mode=team; roots=NestedAccess.teamRuns ;;
    repeated) mode=repeated; roots="OrderedAccess.routesComplete OrderedAccess.inOrder OrderedAccess.rejectsOtherOrders" ;;
  esac
  "$B/tower-proof-check" "$R" --all-roots "$source" "$mode" > "$B/Access.lean"
  (
    cd "$B"
    lean -o Access.olean Access.lean
    LEAN_PATH=. leanexport Access -- program_slots program_accesses program_addresses AccessLog.locate $roots > Access.ndjson
    leanchecker --from-export Access.ndjson
    IN=Access.ndjson TOWER_LEAN_JOBS=1 ./tower-check-lean
    IN=Access.ndjson TOWER_LEAN_JOBS=4 ./tower-check-lean
  )
done
```

### Check a chain of calls by name

Open [scoped_calls.tower](stronghold_access/scoped_calls.tower).
The two branches create different numbers of local values. Both
branches then resume at the same pair of calls. Each call uses
[the helper](stronghold_access/helpers.tower) to update a local
through a pointer. The interpreter prints 42 and 3.

Use the proof build and Lean tools above. Run from the repository root.

```sh
set -eu
R="$PWD/scaffolding"
B="$PWD/build/proofs"
source="$R/examples/proofs/stronghold_access/scoped_calls.tower"
tower "$source" --profile stronghold --interpret
"$B/tower-proof-check" "$R" --all-roots "$source" call-chain total_after_two_calls > "$B/Calls.lean"
(
  cd "$B"
  lean -o Calls.olean Calls.lean
  LEAN_PATH=. leanexport Calls -- program_slots Relay.copyAt Caller.Kept.cross Caller.hostReturn Caller.callsInOrder Caller.stable Caller.correctLinks > Calls.ndjson
  leanchecker --from-export Calls.ndjson
  IN=Calls.ndjson TOWER_LEAN_JOBS=1 ./tower-check-lean
  IN=Calls.ndjson TOWER_LEAN_JOBS=4 ./tower-check-lean
)
```

`Caller.callsInOrder` covers every i32 input on both target layouts.
The checker resolves the exported name, visits both branches and
checks the instructions they resume. The proof follows the branch
the evaluator actually takes. It accounts for the locals released
on the way out, the surviving caller values, the argument passed
from each return to the next call and the final typed return.
`Caller.stable` proves that giving the validator more steps than
it calculated cannot change its decision. The calculation only
limits validation. It does not bound the running program.

Try adding another nested call to the same helper and replay the
proof. For a negative control, change just the selected name to
`unchanged`. That export has the same signature and no helper
call. Its slot proof still passes, but Lean rejects the claim
that it runs a chain. Generating a file alone never certifies it.

The extra proof supports scalar copies, binary operations on a
slot and a literal, tests, branch cleanup, and a tail of direct
calls. Each call after the first must read the preceding result
or the last local in a sequence of copies of that result.
Each helper must match its own ordered pointer accesses.
The arithmetic answers and the sign comparison are outside
this theorem. The regular Stronghold build does not request this
extra proof automatically.

### Pass a result to a different helper

In [mixed.tower](stronghold_access/mixed.tower), `total` calls
[`add_pair` and `add_four`](stronghold_access/mixed_helpers.tower)
and then calls `add_pair` again. The first helper reads and writes
once per call. The second does both twice. The interpreter prints
42 and 0. To replay the proof, use the commands above with
`mixed.tower` as the source and `call-chain total` as the selector.

The checker groups access records by the function that owns the
pointer. A pointer can refer to a global, so looking at the target
alone would give the wrong answer. The proof establishes that every
checked record belongs to exactly one group and that each group
retains the order in the original report. It checks the function,
frame space and access order at every call. The last call uses
the same two records as the first. The intermediate return ends
after a longer body and its result supplies the last argument.

Try replacing the last argument with the earlier saved value in
the emitted Foundation. It still has type i32 and its storage is
live. The slot proof can succeed while the stronger claim that
the last call receives the most recent result fails.

### Keep a result for the next call

In [saved.tower](stronghold_access/saved.tower), `saved` holds the
result of the first call. The next helper takes `saved` as its
argument. The last call leaves its result in `answer` through
another local. Both calls and copies use ordinary Tower syntax.
The interpreter prints 42 and 0.

To check this example, use the [caller commands](#check-a-chain-of-calls-by-name)
with `saved.tower` and `call-chain total`. With Lean and the Tower
kernel enabled in the proof build, the registered test also runs
the axiom audit and replays the exported terms with both worker counts.

```sh
ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-lean-export-saved$'
```

`Relay.copyAt` proves that each copy reads a live scalar, writes
the same value into fresh storage and preserves every previously
live value. The caller checks the scalar type, range, placement
and liveness of each result. `Caller.hostReturn` connects the
final read to the same value in the host's result slot before
cleanup. The proof covers all i32 inputs on both layouts.

Try changing `return answer;` to `return result;`. The two values
are equal and both locals are still live. The ordinary safety check
can accept either read. The extra proof specifically requires the
last copy to supply the return, so its validation fails on the
changed example. It does not prove a formula for the printed numbers.

### Keep a result across a branch

In [branch.tower](stronghold_access/branch.tower), the first helper
returns a number. Each branch makes a different number of local
copies. When either branch ends, the next helper still receives
the original saved number. The two test inputs exercise both paths
and print 42 and −2.

Run the [caller commands](#check-a-chain-of-calls-by-name) with
`branch.tower` and `call-chain total`, or run the registered test.

```sh
ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-lean-export-branch$'
```

`Caller.Kept.cross` proves that the selected branch restores the
entering locals, clears the initialization bits of its own slots
and preserves the values that were live on entry. The validator
checks both branches. Between calls, each arm may be empty or
contain only copies into fresh locals and must fall through.

To try a mistake in the proof claim, emit Foundation and change
the initializer of `v5_8` from `first` to `v5_3`. Both are live
and contain the same number. The program runs, but the proof
that the next argument came from `first` fails.

### Stronghold heap identity replay

When an allocator hands out the same address twice, can an old pointer
read the new value? Open [reused_address.tower](../../tests/proof_invalid/reused_address.tower).
The program writes 42 to both allocations. The checked Foundation
evaluator prints 42 through the new pointer. It stops at `saved[0]`
because `saved` still names the first allocation, which was freed.
The proof changes only the allocation identity of the successful read
and shows that this suffices to make the read invalid.

All four programs initially print 42. The replay checks which operation
comes next on both 32-bit and 64-bit targets.

| Program | What the checker establishes |
| --- | --- |
| [Heap example](../stronghold_heap.tower) | The retained element survives relocation and the program finishes. |
| [Discarded element](../../tests/proof_invalid/discarded_element.tower) | Growth puts the index back in range. The discarded bytes still need initialization. |
| [Reused address](../../tests/proof_invalid/reused_address.tower) | The saved pointer's allocation has expired. |
| [Outside element](../../tests/proof_invalid/outside_element.tower) | The second element lies past the new length even though storage remains reserved. |

Use the proof driver for these ordinary Tower examples. The last three
deliberately attempt invalid reads. Keep them in the checked evaluator.
The Stronghold profile currently rejects all four at the raw allocation.
For an admitted program with a separate proof, try
[museum admission](#pass-a-price-to-a-recursive-function).

After the [initial build](#run-the-checks), put Lean 4.37 and `leanexport`
from the same installation on your path. Run the registered tests to
check the projection, the altered examples and both Tower worker counts.

```sh
cmake -S . -B build/proofs -DTOWER_LEAN_EXECUTABLE="$(lean --print-prefix)/bin/lean" -DTOWER_LEAN_KERNEL=ON
cmake --build build/proofs --target tower-proof-check tower-check-lean --parallel 4
ctest --test-dir build/proofs --no-tests=error -R '^tower-proof-(heap|heap-update|lean-heap|lean-inferred-heap|lean-offset-heap|lean-heap-update)$' --output-on-failure
leanchecker --from-export build/proofs/heap.ndjson
leanchecker --from-export build/proofs/inferred.ndjson
leanchecker --from-export build/proofs/inferred_offset.ndjson
leanchecker --from-export build/proofs/inferred_update.ndjson
```

To inspect the generated statements without the mutation checks, run

```sh
tool=build/proofs/tower-proof-check
root=$PWD/scaffolding
bad=$root/tests/proof_invalid
"$tool" "$root" --heap-program "$root/examples/stronghold_heap.tower" \
  "$bad/discarded_element.tower" "$bad/reused_address.tower" \
  "$bad/outside_element.tower" > build/proofs/Heap.lean
lean build/proofs/Heap.lean
```

`--heap` checks a history alone. `--heap-program` also checks that the
projected instructions consume that history in order. For the same
instructions, frame limit, pointer width and preceding actions, the
theorem `noSafeExtension` rules out every way of appending actions that
would make the program pass after a proven invalid read. This assumes
faithful projection from Foundation. The proof covers straight-line
scalar operations with an empty borrow table. Native code generation
and concurrent access remain outside this result.

### Follow borrows through a resize

The two registered heap tests use `--heap-permissions` to include
borrow checks in the same run. To inspect the generated proof, use
that option in place of `--heap-program` above. For the successful
example, the test driver borrows the second word exclusively while
the program writes to the first. It returns that borrow before the
resize. After relocation it borrows the first word twice for reading.
Returning just one of the two still leaves a write conflict.

`permissionProgramSafe` connects this schedule to the same ordered
actions as the instruction proof. At every step the live allocations
must still contain all borrowed ranges. Releasing or resizing a
borrowed allocation is forbidden. `rejectedPermissions` checks the
recorded grants and returns against the expected ones, including
their order. The test supplies the six explicit grants and returns.

### Check exactly where a read stops

Run the `--heap-permissions` version of the command above with the
three invalid examples. Each prints 42 in the model before the first
forbidden read. The discarded element lacks initialized bytes, the
saved pointer refers to an allocation that has ended, and the last
example reads beyond the shortened array. Look for `outcomeDenied32`,
`outcomeReused32` and `outcomeOutside32` and their 64-bit counterparts.

The proof checks every earlier instruction and its inferred permissions.
At the reported index it reconstructs the exact pointer and proves the
machine cannot take another step. For the same projected program, frame
limit and certificate, `agrees` proves that any two accepted outcomes
have the same output and agree on success or the first fault and its
reason. The registered test also moves a pointer copy across a write.
The stale read would still occur, but the earlier write now conflicts
with the copy. The result check rejects that history.

### Verify a top-level heap program

[update_heap.tower](update_heap.tower) runs from top to bottom and prints
**55, 37, 81**. After [building `tower-prove`](#check-an-array-program-with-one-command),
run this from the repository root in the same shell. The program has no
exported function to name.

```bash
build/proofs/tower-prove scaffolding/examples/proofs/update_heap.tower --infer-heap --lean-bin "$LEAN_BIN"
```

Look for “Both kernels verified this top-level heap execution on 32-bit
and 64-bit layouts.” Open the reported directory. The last line of
`Proof.log` should name `inferred_heap`. Search for `def printed` in
`Proof.lean` to see the three numbers for each width.

The proof checks each projected instruction and its inferred permissions.
At every reachable step, the remaining memory operations are safe and
lead to the same final machine state. The operations determine the bytes.
The heap extent, last allocation number and ordered block list must also
match the recorded result.

**Try address reuse.** Substitute [reuse_heap.tower](reuse_heap.tower)
for `update_heap.tower`. The first allocation stores 17, then the program
reads it and frees the storage. The second allocation gets the same
address in this model and a different identity. It needs a fresh write.
The second print is the word size in bytes, 4 or 8. Remove the write to
`next[0]` and repeat the proof command to see it reject the read.

**Try a conflicting write.** Replace the source path with
[`scaffolding/tests/proof_invalid/competing_update.tower`](../../tests/proof_invalid/competing_update.tower).
Ordinary Tower prints the original three numbers. The checker stops with
“Proof incomplete.” It points to the write through `cells[3]` on line 13,
the copy on line 10 and the read through `handle[1]` on line 14.
Write `handle[1] = 37;` or finish using `handle` before writing through
`cells[3]`.

This mode covers closed, straight-line top-level code with constant
indices in ordinary Tower. It assumes successful allocations and resizes
and faithful projection from typed Foundation. The theorem leaves
allocation failure, private function bodies, output formatting and
generated machine code open. It grants no build permission under
`--profile stronghold`. For a scoped owner that handles allocation
failure, try [the open shelves](#lend-only-the-open-shelves).

### Check a pointer copy without annotations

Open [shared_heap.tower](shared_heap.tower). Both copies read the first
element. The write to the second element can happen between the reads.
After the last read through the copy, the original pointer can write
the first element again. The program prints 14 three times and then 81.

To check your own version with both kernels, use the [heap command](#verify-a-top-level-heap-program).
To inspect the generated file separately, the following commands
export the obligations for both widths and check them with Lean alone.

```sh
root=$PWD/scaffolding
build/proofs/tower-proof-check "$root" --infer-heap "$root/examples/proofs/shared_heap.tower" > build/proofs/Shared.lean &&
  lean build/proofs/Shared.lean
```

Try changing `values[1] = 7` to `values[0] = 7`. The fourth access
would write the word still needed for the fifth access through `right`.
The driver reports the write, the pointer copy and the later read.
It gives source locations where available and emits no proof on
failure. Move the write after `print(right[0])` to resolve the conflict.

The driver follows pointer copies backwards from their last uses.
For each copy it compares later uses through that copy with intervening
uses through other pointers. Overlapping bytes of the same allocation
can be shared by readers. A write needs exclusive access to its range.
The proof reconstructs this check independently from the projected
instructions. Every claim must match an actual load or store in order.
The [conflict example](../../tests/proof_invalid/loan_conflict.tower)
has the same output and heap history as the resize example. Moving the
copies changes which writes are legal under this rule.

The theorem also tracks future accesses through allocation changes.
From the creation of an allocation until a promised read or write, its
bytes must stay in a live block with that same identity. Even if a
resize keeps the same address, a claim on the old allocation cannot
carry over to the replacement.

### Follow a pointer into an array

In the Playground, choose **Array elements through a copied pointer**.
Run it as ordinary Tower. To check the proof separately, use the
`--infer-heap` command above with `offset_heap.tower`.

In [offset_heap.tower](offset_heap.tower), `first` points at the second
element and `second` at the third. The copy named `handle` points at that
same third element. Reading `handle[1]` therefore reads `cells[3]`.
This is 12 bytes from the start on a 32-bit target and 24 bytes on a
64-bit target. The program prints 55, then 81.

Try these changes one at a time with the same `--infer-heap` command.

| Replace | With | Reason the check stops |
| --- | --- | --- |
| `cells[1] = 3` | `cells[3] = 3` | The write overlaps the pending read through the copy. |
| `print(handle[1])` | `print(handle[3])` | The read starts at the end of the allocation. |
| `print(handle[1])` | `print(handle[0])` | The third element has no initial value. |

For a change that passes, try `cells[2] = 3` or `cells[4] = 3`. Each
write touches a neighbor of the element that `handle[1]` will read.
Even `cells[3] = 55` fails here. Storing the same value still writes
to the element reserved by the copy.

**What the proof uses.** Start counting at the same pointer for both
accesses. The two copies move the starting point by two elements, so
`handle[1]` uses index `2 + 1` in `cells`. For elements of the same
positive size, the two requests are compatible exactly when their
indices differ or both requests read. `Indexed.throughCopy` proves
this for arbitrary indices and displacements. `Indexed.stores` proves
that a checked store leaves every other element's bytes and access
decision unchanged. Separate checks still establish bounds, alignment,
initialization and the lifetime of the allocation.

The generated theorem `verifiedHeap` covers every reachable instruction
in the successful replay. A load or store must use the source slot's
actual scalar type and the address given by its index. Each step keeps
slots aligned, inside the frame and separate. Execution can advance or
finish with the recorded output. No proof or lifetime annotations are
needed in the example.

This experimental command covers closed, straight-line top-level code,
constant indices, scalar reads, literal stores, pointer copies, printing
loaded values, allocation, resizing and release. It checks the scalar
accesses for the recorded execution. It assumes faithful projection
from typed Foundation. It does not infer the explicit grant schedule,
prove cleanup on arbitrary paths, cover other entry points or certify
machine code. The production profile still rejects raw allocation.

### Update through a copied pointer

Open [update_heap.tower](update_heap.tower), called **Update an
array through a copied pointer** in the Playground. Ordinary Tower
prints 55, 37 and 81. Use the [heap command](#verify-a-top-level-heap-program)
for both kernels. To inspect the generated file and check it with Lean alone, run

```sh
root=$PWD/scaffolding
build/proofs/tower-proof-check "$root" --infer-heap "$root/examples/proofs/update_heap.tower" > build/proofs/Update.lean &&
  lean build/proofs/Update.lean
```

The copy named `handle` points two elements into `cells`.
The first read of `handle[1]` gets the 55 written to `cells[3]`.
The write to neighboring `cells[4]` has no effect on it.

```tower
print(handle[1]);
handle[1] = 37;
print(handle[1]);
cells[3] = 81;
print(cells[3]);
```

Try replacing `handle[1] = 37;` with `cells[3] = 37;`. Both versions
print the same numbers. The heap checker rejects the edited version
because the fourth access writes through the original while the fifth
still needs the copy. Write through the copy until its last use.
After that, the original can write 81.

Try the [competing write](../../tests/proof_invalid/competing_update.tower)
with `--infer-heap`. The diagnostic points to three places.

| Source location | What happens |
| --- | --- |
| Line 13, column 1 | `cells[3] = 37` writes a word the copy still needs. |
| Line 10, column 1 | `var handle = second` creates the copy. |
| Line 14, column 7 | `handle[1]` reads the same word through that copy. |

Heap access numbers start at one. Foundation instruction numbers
start at zero and include the steps that compute each address.
If a generated instruction has no source span, use its instruction
number. The paired proof checks the copy, both instruction positions,
the access numbers and which operation writes. The compiler supplies
source coordinates separately.

For each read the proof follows every byte back to the moment of
copying or to the last write through the copy that covered that
byte. The [competing write](../../tests/proof_invalid/competing_update.tower)
can replay the same heap actions and output, but no assignment
of permissions satisfies this check for it. These are closed,
straight-line heap examples. The build profile still requires
[a scoped owner](#own-an-array).

### Stronghold row permissions

Run `"$tool" "$root" --row-policy` to inspect the Lean input for
`tower-proof-lean-row_safe`. The exporter calls the same
[policy](../../stronghold/row_policy.tower) as the coordinator for all 32
Boolean inputs. Lean checks that every list accepted by the modeled
all-pairs replay excludes structural access alongside any other claim
on the same owner. If two claims cover the same row of the same column
and owner, both must be readers. Lean 4.37 reports no axioms for this result.

The theorem assumes truthful claims, stable owner identities and separate
storage for distinct columns and owners. The Tower comparisons, enumeration
of pairs, job execution and lifetime of the backing storage still need a
proof. The native `tower-row-pool` test compares the coordinator with the
scheduler on all ordered mode pairs, varying owner, column and overlap.

### Audit variable use in a Stronghold program

From the repository root, compile the counter for both pointer widths and
ask Lean to check the resulting scope traces.

```sh
build/proofs/tower-proof-check --mutations "$PWD/scaffolding" --slots \
  "$PWD/scaffolding/examples/stronghold_counter.tower" > build/proofs/Slots.lean
lean build/proofs/Slots.lean
```

The exporter observes the profile's own walk over typed Foundation.
It numbers bindings by first appearance and records each parameter,
completed declaration, variable use and scope exit. Lean proves by
induction that successful replay requires a live binding with the same
scalar tag, pointer depth and target width at every recorded use. It also
checks that scope exits remove the expected binding and that the stack
ends empty. The mutation test changes a type in the trace and separately
changes an operand in the compiler's private world. Both must be rejected.

Without `--mutations`, the command can audit a single source file with
no variable uses. The proof trusts the frontend and event extraction.

The same audit independently projects the typed tree into sequences,
bindings, branches and loops. Try the [nested loop example](../stronghold_control.tower)
in place of the counter. Both examples print 42. The Playground uses
ordinary Tower. Select the Stronghold profile locally to check admission.

The path proof considers both arms of each conditional. A sequence
may stop early, and loops
can repeat any finite number of times. The projection checks variable uses
even in assignment targets and address expressions. Direct calls evaluate
arguments before entering a fresh parameter scope. Every export is also
checked as an independent entry without module globals. For every path in this
model, Lean proves the executable slot machine succeeds and restores its
starting stack. A test appends a read of a loop local after its scope ends
and requires rejection.

The frame audit uses Foundation's byte offsets, type sizes and alignments.
It places calls above the caller's rounded frame and resolves globals in
the root frame. Lean checks every live slot fits its frame and each
modeled read is aligned and has a unique live owner for each byte.
A separate bitmap starts empty. Completing a binding marks its bytes
initialized and retiring it clears them. Lean proves each modeled use
reads only marked bytes. Mutation tests cover overlaps, misalignment,
out-of-frame offsets and missing local tables.

The proof trusts type layout and projection. In particular it assumes a
completed initializer writes its whole slot. For an immutable saved
address, the audit records the binding named by the initializer.
Each dereference must match that binding and its scalar type. The proof
checks the pointer and target byte ranges separately. Lean proves the saved address fits its pointer width and
decodes to the target's numeric address on every modeled use. This holds
for arbitrary starting memory and scalar values across all modeled
writes. The proof models immutable pointers only.

The exporter also tests Foundation's memory routines on projected target
addresses in scratch storage. The fixtures compare individual bytes
against Lean for two full-width values.

An assignment captures a scalar destination, evaluates the right-hand
side and uses that same slot again for the write. Lean checks that each
modeled right-hand side restores the original live slots, including the
destination. Every completed assignment path ends in an explicit write.
Reads preserve memory. A write updates the entire scalar slot and marks
its bytes initialized. The checker rejects writes to saved pointers.

The executable Lean function `replayMemory` starts with no live slots and
all initialization bits clear. It consumes one value per binding or
assignment, using the projected target address for a pointer binding.
At each use it checks the live slot, every initialization bit and any
saved address against the current bytes. The theorem covers every
finite path in this projection, every initial memory and every sequence
of scalar values. The projection still supplies the events and layouts.

The replay can also stop after any number of events in a checked path.
The proof shows that all live slots still fit their frames, their bytes
are initialized and saved addresses decode correctly. Each saved pointer
must name an already live scalar when the pointer enters scope. At every
prefix its decoded address, target identity, scalar code and target
platform width still agree with a live slot. Reusing the same storage
under a different identity cannot satisfy an old reference. Replay can
continue from that state. This relies on stack order and the identities
supplied by the projection.

The Lean projection checks address formation without reading the target.
An indirect destination reads the saved pointer. A dereference used as
a value reads both the pointer and its target. The visible trace keeps
preparations, initializations, reads and writes. It omits scope exits,
which clear logical initialization bits and leave raw bytes alone.
For every prefix, Lean proves that replaying this trace yields the same
bytes and remaining input values as the checked memory model. Each
visible read has a matching live, initialized slot in the checked replay
and decodes the same value. Both models use the same little-endian
operations and input values. Deriving those inputs and the trace from
arbitrary Foundation executions remains open.

A declaration first clears its initialization bits. The name enters
scope only after the initializer finishes and stores the value. Lean
checks that even temporary bindings inside the initializer avoid the
pending slot. Every prefix of the modeled initializer leaves the slot's
raw bytes unchanged and its initialization bits clear. Parameters
receive their values on entry and have no initializer expression.

The counter and control tests also execute Foundation on the same typed
trees at both pointer widths. They check the sequence of assigned values,
each destination against its projected frame, the initialized bytes and
the printed output. An observer checks each declaration against its projected
address when preparation starts and when the value is stored. It also
checks parameter writes and rejects stores into pending slots.
The read observer compares successful scalar loads with the projected
node, frame, address and size. It checks each initialized byte against
the returned value and verifies saved addresses against their targets.
Read totals include temporary variables introduced by lowering.
A second walk of the typed tree maintains its own live cells, evaluates
the examples' integer and Boolean expressions and computes branch choices.
It compares each preparation, read and write in order by node, frame,
address, width and value. Taking an address does not read the target
bytes. An indirect assignment reads the saved address before evaluating
its right-hand side. Calls bind argument values and return results.
Leaving a scope removes its cells.

The tests change a store and its next load together to the same wrong
value. The walk rejects this pair even though the two observations agree.
Other mutations change a single value, branch, address, width, event
order, frame or trace length. This is an executable comparison for two
fixtures. It shares the typed tree and layout with Foundation. Unsupported
operations such as conversions fail this comparison. Ordinary Tower and
the Stronghold admission rules are unchanged.
The counter test stops inside the second call, then repeats with one more
unit of fuel. The temporary changes from unreadable to initialized while
the counter still contains 11. To repeat, run the tower-proof-slots and
tower-proof-control-slots tests. Ordinary proof export does not execute
the program. Proving that the interpreter always follows this model,
including how it computes values and stops on failures, remains open.
The audit rejects recursive calls and callbacks taking more than two
inputs. It limits traversal to 128 nested nodes and 10,000 visited
nodes. These limits apply only to proof export.


The slot proof also contains a TypeSafe predicate. It proves matching
scalar codes and widths for saved-pointer dereferences and rejects pointer
values as scalar write targets. This is a projection-level type invariant.
It is not yet the complete Foundation type-preservation theorem.

### Scalar expressions in the slot proof

Try [Stronghold arithmetic](../stronghold_arithmetic.tower) in the
Playground. Change `score(14)` to `score(10)` to see the result drop
from 42 to 29. The audit checks the exported function for every i32
input, even when the compiler replaces the example call with a constant.

[Stronghold unsigned clock](../stronghold_unsigned.tower) reserves zero
for a stopped clock. Try starting at 2147483647. The next tick is
2147483648, which would sort before the start under signed comparison.
Starting at 4294967295 wraps through zero and restarts at 1.

The same file has two ways to handle a sample index. Replace the last
two lines with `print(next_index(4294967295));`. On a 32-bit target
the next index wraps to 0. On a 64-bit target it reaches 4294967296.
Try `print(as_index(4294967296));` to check whether a saved index fits
instead. The 32-bit call stops before printing. To compare the targets
locally, run the edited file with `--profile stronghold --interpret`
and either `--target wasm32-unknown-unknown` or
`--target x86_64-unknown-linux-gnu`.

Lean checks operand and result types at 8, 16, 32 and 64 bits.
Addition, subtraction and multiplication wrap at the declared width.
The model also executes bitwise AND, OR and XOR, all four signed and
unsigned order comparisons, equality and inequality. A binary expression
visits both operands in order. Unsupported operations and conversions
stop proof export. The build also checks that literal bits fit the
declared type before the first store.

For each checked scalar expression in its lexical scope, ValueSafe
proves that evaluation produces a result in the declared range given
valid live inputs. Signed and unsigned integers use the same bit patterns
at each width. A Boolean uses zero or one.

Try [Stronghold checked conversion](../stronghold_conversion.tower).
Change the final argument to 2147483647 and then 2147483648. Only the
first fits i32. The second call stops before printing.

The same example exports `packet_length` and `widen_delta`.
Replace the last line with `print(packet_length(65535));` and try
65536. A packet length has only two bytes. Try `print(widen_delta(0 - 1));`
to widen a negative one-byte value to eight bytes. Its value stays −1.

Try `print(changed(0 - 2));` and then `print(changed(0));`. Both a
decrease and an increase count as a change. Zero alone becomes false.
Use `print(flag_byte(changed(42)));` to see why converting the Boolean
back to an integer gives 1. The `ScalarConversionSafe` theorem proves
this rule for every valid input, including both widths of `usize`.

For integers the ConversionSafe rule interprets a valid bit pattern as a sign and
magnitude. A successful conversion gives the unique representation of
that number in the destination type. A checked range failure means
that no representation exists there. For example, widening −1 from i8
to i64 changes 255 to 18446744073709551615 as unsigned bit patterns.
The execution proof applies these rules to Foundation KConvert initializers
of integer and Boolean locals, including temporary results.
On success the interpreter initializes the destination. On failure it
reports the source type, destination type and offending bits without
initializing that slot. The signal propagates through statements, loops
and calls, unwinding active scopes. The event model covers the path
that ends after preparation and operand reads as well as successful
initialization. FailedConversionSafe proves that the failed conversion
clears just the destination's initialization flags and leaves every
stored byte unchanged. The caller also prepares a result slot before
entering the callee, even if execution stops before the return.
The audit independently invokes all six exports at both pointer widths.
Other conversion positions remain outside this proof.

[Stronghold range error](../stronghold_range_error.tower) intentionally
fails inside a call. Run the audit with
`ctest -R tower-proof-lean-export-stronghold_range_error` in a Lean-enabled
build. For this fixture, program_slots also proves that running each
projected entry at depth 512 reports the observed u32 to i32 failure on
2147483648 with no output and an empty live stack. The general progress
theorem covers arbitrary depth limits.

The independent Tower trace replay checks the concrete operand,
conversion node and frame, requires the trap to be the last event and
checks that neither pending destination was initialized. Altered reads,
writes, branch decisions and terminal events must fail replay. This
checks one execution of the Foundation interpreter. The Lean theorem
still assumes the exporter faithfully translates the program. It does
not prove the interpreter or the browser backends correct.

The additional checkedRun replay validates the supplied writes before
applying them. It requires an integer of its declared size or a one-byte
Boolean with an exact little-endian encoding. A saved pointer initializer must supply
the recorded address. On a checked projected path this replay finishes
exactly when inputsOK accepts the stream. Every successful prefix from
empty memory supplies valid decoded cells for scalar evaluation.

The original byte replay still covers arbitrary scalar inputs, including
invalid Boolean representations. A well-typed but incorrect result can
pass the input check alone.

For each assignment in the exported flows, checkedStores requires
the destination to name the exact target slot and the right-hand side
to have its scalar type. Given typed memory in that scope, computeWrite
evaluates the expression from decoded bytes. A failed store check stops
the operation. On success Lean proves the target decodes to the computed
result, other live values stay unchanged and memory remains typed.
Feeding that result to checkedStep produces the same state, including
the remaining input stream.

For a local initialized by a scalar expression or an address, startLocal
checks the expression in the old scope and prepares fresh storage.
An address must identify the declared target, including its slot ID,
address, scalar type and pointer width. On success, the new slot decodes
to the computed value. Lean proves agreement with replaying prepare and
init, preservation of earlier cells and preservation of typed memory.
The localChain test starts with 41, saves its address and reads through
that pointer to initialize a third local to 42.

For a direct call in an initializer, the projection keeps the callee's
return separate from the caller's control flow. A call with no arguments
wraps just the body in `Flow.call0`. It creates no parameter slot. A call
with one or two arguments evaluates them in the caller's scope before
initializing the parameters in declaration order. The proof checks each
form with an empty loop context in the callee, so a jump cannot target
a loop in the caller.
The exporter keeps a value return distinct from an ordinary expression.
The structural check requires a return on both branches or a return
elsewhere in the sequence that covers fallthrough. A loop alone cannot
meet this requirement because it may execute zero times.

For each such return site, Lean assumes typed memory with the expected
live slots. It proves the scalar expression evaluates before the callee's
slots retire in reverse order. If the result passes the store check, it
decodes in the new caller slot to that same value. Other caller values
and the input stream are preserved. A failed store check rejects the
operation. In the returnedCount test the callee reads 41 through a
saved pointer, adds one, and retires the pointer. The caller receives 42.

The exporter keeps each if condition with its two arms. Independent
entry points remain separate alternatives. Given typed memory at an if,
Lean proves that the condition computes a Boolean from the live cells.
Zero selects the else arm and one selects the then arm. Both arms must
check, including the arm that a particular run skips.

A break leaves the loop and a continue starts the next iteration.
Neither can cross a function boundary. Lean tracks declarations since
the nearest enclosing loop. A nested loop starts its own list, and a
function binding resets the loop context. At a jump with the expected
live stack, Lean proves that unwinding removes exactly the inner slots
and preserves typed memory, bytes and the remaining input stream.
The tests change a count from 41 to 42 to switch the selected jump.
They also check that the saved pointer goes out of scope on either exit.

### Executing the exported flows

The Lean interpreter runFlow follows the selected arm and propagates
break, continue and return through nested scopes. Each declaration
retires its slot before passing control outward. A call with a result
uses the returned scalar to initialize the destination. A void call can
return early or finish normally. A failed conversion stops either call,
preserving earlier output and leaving any pending destination
uninitialized. Only an explicit print
adds to the output log, which stores each scalar type and bit pattern,
most recent first.

For every recursion depth limit, Lean proves that starting in typed
memory and completing a flow preserves typed memory, the original
live slot list and the external input stream. The proof composes the
memory invariants at each continuation. A program may update existing
cells. Rejection and exhaustion of the depth limit are separate outcomes.

The audit executes the counter and nested control examples at both
pointer widths with depth limit 512. Each must finish normally with
exactly one output of 42, no live slots and the input sentinel intact.
These executions test the result. A separate theorem rules out interpreter
rejection for every depth limit on these projected entries.

### Checking execution progress

To audit the counter or another supported program, generate the proof
and have Lean check it. Both commands must succeed.

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --progress \
  "$PWD/scaffolding/examples/stronghold_counter.tower" > build/proofs/Progress.lean &&
lean build/proofs/Progress.lean
```

For each width, `program_slots` includes `RunsSafely` through
[`CertifiedImage`](#reconstructing-the-checked-program). Pick the entry or
any export with arguments that fit its signature. Start with no live
slots, arbitrary bytes and any input stream. At every depth limit the
model either exhausts the limit or finishes with an allowed result or
checked failure. A completed run restores the empty stack and input
stream. Its actual storage operations form a checked path through the
selected code.

For example, incrementing through a saved pointer reads the destination
pointer, reads it again to fetch the old value, then writes the sum.
A later read must see that sum. The proof reconstructs the chronological
history from execution and checks each operation against the bytes left
by earlier operations. It proves that `memoryMatches` accepts the history,
that each step has typed memory and resolved pointers, and that replay
reconstructs the same final bytes. Changing a logged address or restoring
the stale value in the test makes replay fail.

The depth limit bounds recursive evaluation. On exhaustion the model
returns the state at the cutoff. `SafeSnapshot` proves that replay
reconstructs its live slots and bytes, including writes made by a loop
that never finishes. For a call interrupted during an initializer,
the callee's locals may still be live and the caller's destination
may still be uninitialized. The proof checks a structural continuation
of the storage path without assuming the program takes it.

`DepthRule` proves that giving the same invocation more depth preserves
the entire earlier history as a prefix. Once it finishes, increasing
the limit leaves its state and signal unchanged. For example, the
audit's infinite counter starts at 41. At depth 3 its last write stores
42. At depth 4 the next iteration reads 42 and writes 43. Both cutoffs
keep the counter live. Neither qualifies as a completed entry replay.

These results cover observations at every finite depth in the model.
The projection from typed Foundation to Lean remains trusted, and the
audit still covers a subset of programs admitted by the compiler.

### Replaying an entry against Foundation

[Output before failure](../stronghold_partial_output.tower) prints
`-1` and `true`. Converting that negative count to u32 stops execution.
The caller gives `report` a display function, `print_count`. After
printing the first two lines, `report` passes the function and the
count to `show`. When `unsigned_count` fails, both helpers have to stop.
Change the starting count to 3 to see `1`, `false`, `1` and `99`.

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --replay-entry \
  "$PWD/scaffolding/examples/stronghold_partial_output.tower" > build/proofs/Entry.lean &&
lean build/proofs/Entry.lean
```

Use this mode for a terminating example in the supported projection.
It includes the progress check. It also executes Foundation with 100000
units of fuel and independently replays the ordered accesses, branches,
prints and any conversion failure from the typed tree. The exported
program_slots theorem checks the projected entry at depth 512 for both
layouts. It traverses the export list to find the entry. For each layout
it proves that the run produced the exported sequence of observations,
including the binding number, address, size and bits for each read and
write. The sequence also includes parameter binding, preparation,
initialization, scope exit, branch decisions, typed prints and checked
failures. The result must be normal completion or the same range error,
including its operand and both types, with an empty live stack and
the original input sentinel. The audit rejects
truncated output, unsupported operations and exhausted execution budgets.
Use `--progress` alone for the depth-independent safety proof when
termination is unknown.

Look for `flow32Trace` and `flow64Trace` in the generated file. In the
partial output example a call prepares its result slot, binds a parameter,
then fails during a conversion. Only initialized slots retire. Try changing
a read's binding number in one trace and running Lean again. That layout's
replay must fail even with the original output.

The `EntryReplay` proof uses two checks on that same execution history.
`CheckedHistory` replays from empty storage and establishes typed memory
and resolved saved pointers at every step. Each read must equal the
decoded bytes of a live, initialized slot. Each write needs a live writable
scalar and a value that fits. `PendingSafe` checks that unfinished
destinations stay separate from intervening accesses. Initializations
commit in stack order. After a range error only cleanup is allowed.

Tower supplies the projected program and the interpreter observations.
It reconstructs retirements from block and call boundaries since the
interpreter has no byte callback for leaving scope. This correspondence
remains trusted. The proof covers a bounded entry execution in this model.
It does not verify text formatting, native code generation or all builds
accepted by the CLI.

The execution check tracks which exits a statement may take. A loop
can consume a break or continue. A function with a result must return
the expected scalar kind on success. A top-level program can finish normally
or report a checked conversion failure. The check also verifies slot sizes.
Lean proves that every valid Boolean fits a byte and every valid
integer bit pattern fits the declared number of bytes.

For both pointer widths, EntrySafe starts with an empty stack, arbitrary
initial bytes and an arbitrary input stream. At every depth limit the
interpreter exhausts that limit, completes normally or reports a checked
range error. Both completed outcomes leave typed memory, an empty stack
and the original stream. This allows infinite
loops. It does not establish termination, output correctness or safety
of generated machine code.

### Checking independent exports

Try [Stronghold exports](../stronghold_exports.tower) in the Playground.
The entry calls `show_round()`, which chooses how to display each score.
The first score is negative, so `announce` returns without printing.
The second call uses `announce_bonus` and prints 42. Change `0 - 1`
to `7` to print both scores.
Change `rounds` from 4 to 3 to see the second score drop to 32.
Try changing `return;` to `return value;`. The function promises
no result, so the compiler rejects the extra value.

Replace the last line with `announce(choose_value(positive(7), 7));`.
The three functions together print 7. To audit the original example,
use its path with `--replay-entry` above.
The audit also covers the
[standalone increment function](../stronghold_units/numbers.tower).

ModuleSafe checks the top-level flow and each exported function, even
if the program never calls it. Each function starts with an empty live
stack. The proof checks arguments in declaration order and rejects a
missing or extra argument, a wrong scalar type or a value outside its
representation. It proves that every checked export has at least one
valid argument list. For every valid list and every depth limit, an
invocation exhausts its limit, returns the declared result or reports a
checked range error. The last two outcomes leave typed memory, no live
slots and an unchanged input stream.

The progress audit records the list of exported functions when the
compiler schedules their bodies for checking. It encodes each name as
bytes and includes the function index, ordered parameter types and
result. A separate traversal projects the bodies. `PublicSafe` checks
the two lists agree on names, indices and order, with no omissions or
duplicates. Each parameter must have the type of the corresponding
binding in the body.

For example, `choose_value` takes a Boolean followed by an i32. Look
up its name in either projected layout. Lean proves that a valid pair
selects a call covered by `RunsSafely`. Passing two integers or reversing
the arguments fails before entering the body. This holds for any
argument list and evaluation depth. Lookup fails exactly for absent
names. The module entry also belongs to the checked executions, even
if there are no exports.

The model covers fixed-width integers, `usize` and Booleans. Each
`usize` carries the selected target width and keeps its own type even
when the representation matches `u32` or `u64`. `TargetExports` proves
that the model rejects arguments with the wrong target width before
entering the body and that successful results fit the declared type.

Direct calls to void functions support zero, one or two arguments. A void
function can reach the end of its body or use `return;`, including
inside a loop. Either way, the call retires its locals and parameters
and the caller continues without allocating a result slot. A checked
conversion failure unwinds through the caller. The checker still checks
the types of statements following a return, even when they cannot run.

The proof covers lookup in the model. The host calling
convention, cross-unit resolution and native linking remain outside it.

### Reconstructing the checked program

In [this example](stronghold_generated/generated.tower), `generate;`
expands to a second statement that prints `twice(21)`. The
[imported grammar](stronghold_generated/helper.tower) also defines an
export called `unused`. Both paths call the same generic specialization.

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --replay-entry \
  "$PWD/scaffolding/examples/proofs/stronghold_generated/generated.tower" > build/proofs/Generated.lean &&
lean build/proofs/Generated.lean
```

Try replacing `return 0;` in the helper with `var missing:i32; return missing;`.
The admission check stops at the uninitialized variable even though
the entry never calls that export. Discard partial output on any error.

With `--progress` or `--replay-entry`, the proof tool observes the
profile checker as it visits the expanded, typed program. It records
operations in each frame and numbers bindings in initialization order.
It must consume every visit in order, matching the actual Foundation
nodes while the program is still live. It emits one definition per
visited function. Calls refer to those definitions by index.

For each pointer width, Lean’s `checkImage` reconstructs the entry,
declarations and export bodies. It resolves direct calls, computes
frame bases, relocates slots and saved addresses, and checks the
sequence of initializations, uses and scope exits. It checks a shared
callee once in that sequence and places its body at each call in the
execution model. `checkImage_safe` proves that every successful result
satisfies the scope, path, progress, lookup and memory history guarantees
above. `program_slots` requires the reconstructed code to equal the
separately projected code. Changing the fallback literal in the
projected export alone now fails even though the signature still fits
and the entry still prints 42.

`RelocationSafe` connects each reconstructed slot to its declaration
and the frame that owns it. Its address is the frame base plus the
original byte offset. The whole slot fits inside that frame and has
the size and alignment required for its type on this target. The proof
covers successful lookups in the model.

For procedures, try `--progress` or `--replay-entry` with
`stronghold_void_saved_nested.tower`. The proof now derives declarations
and pointer targets from the projected instructions and ordered slot
shapes. It checks the owner, initialization order and physical layout.
Each indirect access records the visit number, pointer and target IDs,
scalar type and whether it writes. `ProcedureAudit.rejectConflict`
proves that changing the visits or the report, even together, cannot
give another accepted answer for the same template, shapes and width.
The compiler's projection of operations, symbolic operands and physical
shapes remains trusted. These visits describe code in declaration order.
The lifetime proof below describes the memory used during execution.

### What happens to a caller's locals

Each call gets a fresh frame above the caller's storage. For example,
if the caller uses four bytes starting at address 16, the next frame
starts at 32. The model counts padding against its 4 MiB stack limit.
It counts the root as the first of 128 levels. Reconstruction refuses
a call that would exceed either limit, even in an exported function.

`FrameChain` records the root, calls and declarations that place
live variables in those frames. `frameBounds` proves by induction
that every one of those variables fits below the next frame.
`frameScopeSafe` shows what happens when a checked argument initializes
a parameter there. All earlier values survive the write. If the
body preserves typed memory and restores its local scope, returning
or reporting a checked error retires the parameter and restores the
caller's live variables. The old bytes may remain in memory. The
parameter loses both its live slot and its initialization marks.
The rule allows repeated declaration identifiers in separate frames.

Consider `sum(n - 1)` when `n` is 9. The caller reads its own 9
and computes 8. A direct call with one scalar argument can now be
checked up to the first instruction in the body. `checkedStart_safe`
proves that the new parameter contains 8 and the caller still has 9.
If the stack is full, the caller has already read the argument.
Its memory and output have not changed. A bad signature or missing
operand fails the check even at the limit.

This step requires a checked call site, typed memory and a valid
frame history. When the body can be expanded, `SiteExpansion`
connects its binding and argument reads to the reconstructed program.

What happens when the stack is full? The entry step reports the
limit. The next operation, `abortCall`, retires all live slots,
starting with the innermost. `StackCleanup` proves that this leaves
typed memory with no live slots. It preserves any output already
printed. If the earlier history replays, adding the argument reads
and the retirements gives a history that replays to that final memory.
For example, two calls can both name parameter 0. Trying to retire
the outer one first fails because its address differs.

### Follow a recursive call

[Recursive sum](stronghold_recursive.tower) adds the numbers from 1
through 9. Each call saves its own value of `n` while it waits for
the next call to return. Try running this from the repository root.

```sh
tower --profile stronghold --interpret scaffolding/examples/proofs/stronghold_recursive.tower
```

The program prints `45`. In a build configured for Lean replay, run
`ctest -R '^tower-proof-lean-export-stronghold_recursive$' --output-on-failure`
from the build directory. The test follows the same function body
each time, retires the returning call's storage and checks that the
answer goes into the waiting caller's slot. It proves the result and
checks all 323 events for each target width. A separate check proves
that the entry call can take its first step using the types and
layout alone. For example, a return of an integer to a caller
expecting a Boolean fails the instruction check.

This test uses a closed entry with no exported functions. It requires
that exact result and event count within 128 statement steps. Changing
9 to 8 is a valid program but no longer proves this example. Running out
of proof steps fails the test. Only the execution stack check can
report a stack failure.

### Check every reachable step of a closed entry

[Nested calls](../stronghold_calls.tower) adds the full price of a ride
to the discounted price of a second ride. Free rides stay free.
The discount is one credit below 6 and two credits from 6 upward.
Each branch has its own `discount` variable. The caller needs the
original price after the helper returns.

Run **Stronghold nested calls** in the Playground. The three pairs
cost 0, 7 and 10 credits. Try changing the last price from 6 to 5.
The last total becomes 9. The Playground runs ordinary Tower. To
check both target layouts locally, use the Lean-enabled proof build
and the pinned Lean tools on PATH.

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --closed-entry \
  "$PWD/scaffolding/examples/stronghold_calls.tower" > build/proofs/Fares.lean &&
(cd build/proofs &&
  lean -o Fares.olean Fares.lean &&
  LEAN_PATH=. leanexport Fares -- program_slots > Fares.ndjson &&
  IN=Fares.ndjson TOWER_LEAN_JOBS=1 ./tower-check-lean &&
  IN=Fares.ndjson TOWER_LEAN_JOBS=4 ./tower-check-lean)
```

Require the axiom report for `program_slots` to say it does not depend
on any axioms and both replays to accept. The export command generates
a proof obligation. Only the kernel checks establish the theorem.
The registered test `tower-proof-lean-export-stronghold_calls` checks
the report and compares the two replays.

Try the same command with `examples/proofs/stronghold_recursive.tower`
under `scaffolding`. The proof checks both sides of the conditional and
every waiting caller. It needs no expected answer. At every reachable
instruction the memory is typed, the history has a legal replay, and
execution can take another step or exit. A stack failure must come
from a call that exceeds the depth or byte limit. Both exits release
all live slots.

Try [Stair routes](../stronghold_routes.tower) to see two recursive calls
in the same function. Five steps give eight routes. Change the last
input to 6 and run the example again to get 13. The same safety check
applies to either input. Each call checks its own argument and result
slot. The proof reuses the checked function body even when an earlier
call to that function is still waiting.

Try changing the second subtraction to use a variable defined only
in the other branch. For example, rename the first `discount` to
`small`, update its use and then subtract `small` in both branches.
Only the first branch can see it. The proof also checks both paths
when the input always takes the same branch.

In [Ticket receipt](../stronghold_receipt.tower), the child ticket
price depends on the list price. Discounted tickets print bonus points
first. Then both branches reach the same calculation for two adults.
The free ticket returns early. For a list price of 4, expect 2 points,
a child ticket for 3 and a pair for 8. Change 4 to 5 in the call to
get 1 point, a child ticket for 4 and a pair for 10.

Try adding `print(saving);` just before `var pair`. Only the discount
block can use `saving`. Move the print inside that block to fix it.
The checker closes the inner block first, keeping `saving` available
to compute the child price. It closes the outer block before computing
the pair. A new variable can safely reuse those bytes.

This mode covers a single entry, scalar locals and assignments, direct
calls and calls through a locally saved named function with zero or
more scalar arguments and a scalar result, nested loops,
`if` and `else` blocks, returns and output. It checks the fully lowered shapes.
Either branch may return early or continue after the conditional.
When both branches end in a return, remove any statements after the
conditional in the same block.
It rejects exports, unsupported instructions and exhausted static
budgets. The scan allows 1,024 steps per path in the entry and separately
in each function. Closing a block with locals before a continuation
costs one step. Resolving a saved function costs one more step. Calls check the remaining
caller instructions with the result initialized. Scalar expressions
can contain constants, local reads, reads through a saved local
address and binary operations. The checker also handles calls and
checked conversions that initialize a scalar. If a custom grammar
leaves one inside an expression, assign it to a new local first.
This is an optional Foundation proof, independent of the
broader build profile. It assumes faithful extraction and does not
certify native code.

### Check a loop and its callers

Run [Stronghold loops and branches](../stronghold_control.tower) in
the Playground. Each group has 21 odd numbers between 1 and 41.
Two groups print 42. Change `count_odds(41)` to `count_odds(40)`
to print 40. The Playground runs ordinary Tower. For the proof,
use the [closed entry command](#check-every-reachable-step-of-a-closed-entry)
with `stronghold_control.tower` or [the counter](../stronghold_counter.tower).

Try adding `print(candidate);` just after the loop in `count_odds`.
The candidate belongs to one iteration. To print every odd candidate,
put that line inside the loop, just after the check for even numbers.

At a `continue`, Stronghold's model releases the locals that were
created on that trip and are still live. It restarts with the outer
variables, including the updated value of `next`. At a `break`, it
releases the same set of locals and resumes after the loop. When
`count_odds` returns, the caller resumes its own loop. A function
can also nest loops. A `break` or `continue` acts on the innermost
loop in the current function. A helper cannot exit its caller's loop.

The static check visits the body and the code after it. Its budget
does not limit the number of trips at runtime. The theorem covers
every finite prefix, including a pause inside a call. It does not
promise that a loop will finish. Run both registered audits with
`ctest -R '^tower-proof-lean-export-stronghold_(counter|control)$' --output-on-failure`
in the Lean-enabled build directory.

### Check the entry and each public function

[Box office](../stronghold_box_office.tower) prints 6 for three tickets.
Change the last argument to 5 to get 10. Another program can call
`is_free` even though the example never does. Try changing its return
statement to `return price;`. The function promises a Boolean, so
return the comparison `price == 0` to fix it.

With the same proof build and tools as above, run

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --all-roots \
  "$PWD/scaffolding/examples/stronghold_box_office.tower" > build/proofs/Office.lean &&
(cd build/proofs &&
  lean -o Office.olean Office.lean &&
  LEAN_PATH=. leanexport Office -- program_slots > Office.ndjson &&
  IN=Office.ndjson TOWER_LEAN_JOBS=1 ./tower-check-lean &&
  IN=Office.ndjson TOWER_LEAN_JOBS=4 ./tower-check-lean)
```

Check the axiom report and both replay results. The proof covers the
same instructions as `--closed-entry` and adds public functions with
zero or more scalar arguments and a scalar result. It checks both target layouts.
The extra controls in `tower-proof-lean-export-stronghold_box_office`
depend on the original example. The command above works on edits.

The model starts each call with fresh storage. It looks up the name
and checks the number, type and range of the arguments before running
the function. The proof covers every input that fits the declared
type, including calls that reach the stack limit. On success, the
caller can read the typed result before its storage is released.
This optional audit assumes accurate extraction from Foundation.
It does not verify the native calling convention or the host.

### Calculate library fees with a saved function

Open [Stronghold library fees](../stronghold_fees.tower). Two adults
and two children return their books three days late. Adults pay two
credits a day and children pay one. The total is 18. Try changing
`late_fees(3, 2)` to `late_fees(4, 2)`. The total becomes 24.

The variable `fine` holds the function `charge`. Its type starts
with the result, followed by the three inputs in order. Try changing
`bool` in that type to `i32`. The checker rejects the mismatch.
Restore `bool` and change the adult call to `fine(days, true, 2)`
to give everyone the lower rate. The original group then owes 12.

Use the [public function command](#check-the-entry-and-each-public-function)
with `stronghold_fees.tower` to check your edits. The registered
`tower-proof-lean-export-stronghold_fees` test also checks when
each saved function in the original example is read and released.
Tower gives the two calls separate slots in Foundation. A recursive
call has its own slots. Each stores the same function number.

This example keeps the function in a local variable. A private
function can also accept a callback as its first parameter.

### Pass a price to a recursive function

Open [Stronghold museum admission](../stronghold_admission.tower).
Visitors pay two credits per day and members pay one. Two pairs of
visitors pay 24 credits for three days. One pair of members pays 6.
Change the last argument of `admission(3, 2, false)` to `true` and
the first total becomes 12.

The function `group` takes a price calculation called `rate`.
It saves a copy, charges one person, asks a smaller group to use
the same rate, then uses its copy for the second person. Change
`group(rate, days, pairs - 1)` to `group(member, days, pairs - 1)`.
The inner pair now pays the member price. The outer pair keeps the
visitor price, so the first total becomes 18. To see a type error,
change the copy's type to `function(bool, i32)`. Restore its result
type to `i32` to fix the error.

Use the [public function command](#check-the-entry-and-each-public-function)
with `stronghold_admission.tower` to check edits. The proof checks
every compatible function, the value passed to each new frame and
the order in which the copies are used and released. The registered
`tower-proof-lean-export-stronghold_admission` test also checks the
original prices and rejects forged signatures and fixed choices.

This audit supports one leading callback parameter followed by
scalar arguments. Both the helper and the callback return a scalar.
The helper must copy and use or forward its parameter within its
outer block. Tower inserts copies automatically for calls like
`rate(days)`. A public function can choose a callback internally.
Receiving one from an external caller still needs a checked contract.
The [earlier callback example](../stronghold_callback.tower) uses
a separate `--replay-entry` audit.

### Price tickets for a group

Open [Stronghold ticket prices](../stronghold_tickets.tower) in the
Playground. Four adults pay seven credits each. Two children pay
five each. The total is 38. Change the last argument of
`group_cost(4, 2, false)` to `true` and everyone pays five, for a total
of 30. Swap just the counts in the original call and the total is 34.
Both counts are integers, so the language accepts either order.

Try `group_cost(4, false, 2)`. The second argument must be the
number of children. Move the membership flag back to the end.
The separate `entry_fee()` function takes no arguments.

Use the [public function command](#check-the-entry-and-each-public-function)
with `stronghold_tickets.tower` to check your edits. The proof tracks
which caller value reaches each parameter, including recursive calls.
It cannot tell whether you meant four adults or four children.
The registered test `tower-proof-lean-export-stronghold_tickets`
also checks the price and the argument order for the original example.

### Count open seats with nested loops

Run [Stronghold open seats](../stronghold_seats.tower) in the
Playground. Row two is closed. Each other row has five seats with
the first reserved. The last row ends after seat three. The example
prints the running totals 4, 8 and 10, then the returned count 10.
Change `open_seats(4)` to `open_seats(6)` to get a final count of 18.

The first `continue` skips a row. The second skips a seat.
The `break` ends just the inner loop, so the last row still prints
its total. Try removing `= 0` from the declaration of `seat` and
running locally with `--profile stronghold --interpret`. Restore
the initializer to give the inner loop a starting value on every row.

Use the [public function command](#check-the-entry-and-each-public-function)
with `stronghold_seats.tower` to audit your edits. The proof checks
every input of the exported function. A caller may pause with both
loops suspended inside `next_seat`. On return, both loops must still
be there and the helper's locals must be gone. No runtime step
limit is required. The registered test
`tower-proof-lean-export-stronghold_seats` also checks the precise
pause and resume points of the original example.

### Update a local after a recursive call

[Ride pass](../stronghold_rides.tower) starts with 10 credits spent.
The first ride is free. Each of the three remaining rides adds 2,
so the example prints 16. Change `credits(4)` to `credits(5)` for 18.
To check your edits, use the public function command above with
`stronghold_rides.tower` in place of `stronghold_box_office.tower`.

In `cost = credits(rides - 1) + 2`, the compiler saves the address
of this call's `cost` before it evaluates the right side. Each call
has its own `cost`. After the inner call returns, the proof checks
that the saved address still selects the outer variable. This also
works in the entry when it updates `spent`.

Try replacing `return cost;` with `return *(&cost);`. The result
is the same. The address must refer to a live, initialized scalar
in this call. Try moving `var cost = 0;` into the `if` block.
The return then tries to read a variable outside its scope.
Keep the declaration before the block so both paths have a value.
The audit covers direct writes and reads and writes through a
fixed local address. The address cannot be reassigned or passed
to a different call.

### Keep two names for a local across a recursive call

[Tally](stronghold_access/tally.tower) prints 45. Change `tally(9)`
to `tally(4)` to get 10. Each call has its own `subtotal`. It saves
that variable's address in `first` and copies the address to `second`.
When the inner call finishes, writing through `second` updates the
same number that `first` reads. No lifetime declarations are needed.

From the repository root, run the proof checker on your edit.

```sh
file=scaffolding/examples/proofs/stronghold_access/tally.tower
tower --profile stronghold --interpret "$file"
build/proofs/tower-proof-check "$PWD/scaffolding" --all-roots "$PWD/$file" > build/proofs/Tally.lean
lean build/proofs/Tally.lean
```

The general checker verifies the entry and every exported call on
both target widths. The `tower-proof-lean-export-tally` test also
checks every 32-bit argument to the original function. It rejects
mixing a caller's saved address or subtotal with the inner call's
locals, even when their slot numbers match. A copy reads the address.
Only the later dereference reads the number. The proof permits a
checked stack limit and makes no promise that recursion terminates.

Open `CopyRights.proved` in the generated file. The calculation reads
the old subtotal before the store takes exclusive access. After the
store, either name can read the updated value. No lifetime annotation
is needed. The proof covers the modeled stack operations, including
the callers waiting for the recursive result.

Look for `InferAccess.both` to check how the verifier gets the
permissions. It reconstructs each use from the instructions and
layout, then checks that the result agrees with the compiler on
both targets. A missing use, an extra use or changing a copy into a
write fails the check.

The separate `ScopedArg.confined` proof uses these frame layouts
to model lending a local to a helper that reads it once. The helper
returns a number. Its private copies expire on return, even if the
next call reuses the same addresses.

In [the Foundation version](stronghold_access/via_name.tower), the
first assignment names the local directly. The next uses its saved
address. Each call adds one more than its count, so `adjust(9)`
prints 54. Try `adjust(4)` for 14. Run the same commands with
`via_name.tower` in place of `tally.tower`. Both store paths must
preserve the outer call's subtotal.

### Lend a local to a function

In the Playground, choose **Stronghold read a borrowed local**.
[The example](../stronghold_borrow.tower) calls `inspect` on two
different variables, then reads them again in the caller. It prints
42. Change `total(9)` to `total(37)` to get 154. The Playground runs
ordinary Tower. Use the native compiler to check your edits.

```sh
tower --profile stronghold --interpret scaffolding/examples/stronghold_borrow.tower
```

Try adding `*value = 0;` before the return. Stronghold rejects the
write inside a reader. This helper must be private and start by reading one
initialized local `i32` through its pointer parameter. It can calculate
with that value and return an integer. Stronghold checks the expanded
body, including unused declarations. The caller can update the local
or lend it again when the call returns. You need no lifetime declarations.

[Borrow again after an update](stronghold_access/reuse.tower) saves
an address, reads 10, changes the number to 15, reads 12 from another
local, then reads 15 through the saved address. The sum is 37. Try
changing `before + 5` to `before + 6` and check that it prints 38.

In the Playground, choose [Stronghold calculate a score](../stronghold_score.tower)
to try the same borrowing pattern with arithmetic. Each call adds
two to the number it reads, squares
that sum and adds one. The first call returns 145, so the update stores
150. The other two calls return 197 and 23105. The program prints 23447.
Try changing the input to 2147483647. With 32-bit wrapping arithmetic,
the result is 94.

In [Stronghold reset a score](../stronghold_reset.tower), `saved` and
`copy` both point at the starting score. The first call to `score`
reads 20. Calling `reset(saved)` gives the helper exclusive access
until it returns. The next call to `score(copy)` reads 11. Finally
`reset(&other)` changes the second score to 11. The sum is 42.
Change the assignment to `*points = 10;` to get 40.

```sh
tower --profile stronghold --interpret scaffolding/examples/stronghold_reset.tower
```

Try replacing the assignment with `*points = *points + 1;`. Now the
helper reads the score and updates it before giving access back.
The three terms are 20, 21 and 22, so the program prints 63.

In [Stronghold increment a score](../stronghold_increment.tower),
`saved` and `alias` point at the same score. Each call borrows one
score exclusively for the update. After the call either name works
again. You don't need to specify a lifetime.

```tower
fn increment(points: i32*): void { *points = *points + 1; }
```

```sh
tower --profile stronghold --interpret scaffolding/examples/stronghold_increment.tower
```

The first read gives 20. Two increments bring that score to 22.
Doubling the other score and incrementing it gives 15. The program
prints 57. Change `+ 1` to `+ 2` and it prints 60.

Call the private void helper directly with an initialized local
`i32`. It can assign a literal or combine one read of that same
integer with an integer literal using `+`, `-`, `*`, `&`, `|` or `^`.
Arithmetic wraps to 32 bits. For a calculation that needs a second
read, do the calculation in the caller. The helper cannot keep the
address, pass it on or write twice.

### Copy between two borrowed locals

In [Stronghold copy a score](../stronghold_copy.tower), the helper
borrows a destination to write and a source to read. Stronghold infers
both permissions from the assignment.

```tower
fn copy_score(destination: i32*, source: i32*): void {
    *destination = *source;
}
```

```sh
tower --profile stronghold --interpret scaffolding/examples/stronghold_copy.tower
```

The first call copies 21 into `other`. The caller then changes `n` to 18
through `alias`. The second call copies 21 back into `n`, so the sum
is 42. Try changing `total(21)` to `total(25)` to get 50.

Now replace `copy_score(&other, saved);` with `copy_score(alias, saved);`.
Both arguments point to `n`. Stronghold rejects the call because it
would lend the same variable for reading and exclusive writing at once.
Use a separate destination, or remove the redundant copy.

#### Read one variable twice

In [Stronghold read a score twice](../stronghold_shared.tower),
`saved` and `alias` both point to `score`. Passing them together
works because this private helper only reads through them.

```tower
fn add_scores(first: i32*, second: i32*): i32 {
    return *second + *first;
}
```

```sh
tower --profile stronghold --interpret scaffolding/examples/stronghold_shared.tower
```

With `total(21)`, the first call gives 42. Both borrows end at the
return. The assignment `*alias = 12;` changes what `saved` points
to, so the second call adds 9 and 12. The program prints 63.
Try `total(22)` for 65. To see the safety check, insert
`*second = 7;` before the helper returns and build with the profile.
Move the assignment back to the caller to let both reads finish first.

Load each parameter once before doing arithmetic. Either order
works. Try changing the helper to `return *second - *first;`.
The first call gives zero and the second gives 12 minus 9,
so the program prints 3. Both addresses must lead to initialized local `i32`
variables. The helper cannot retain either address. The Playground
runs ordinary Tower. Use the command above for Stronghold diagnostics.

To replay this example in a proof build, run

```sh
ctest --test-dir build/proofs -R '^tower-proof-(shared|lean-export-stronghold_shared)$' --no-tests=error --output-on-failure
```

For an edited two-reader program, use `--borrowed` as below with
your source path. Export `SharedRead.bothWidths` and
`SharedCode.checkedWidths` in place of the listed theorem names.
The first checks the recorded accesses and output for the supplied
input and proves safety for every `i32` input of the selected caller
in the Foundation model. The second follows the caller's declarations
and pointer copies independently. It checks which function received
each address and which variable that address pointed to, even when
the two variables hold the same value.

#### Save a score across updates

[Save a score across updates](../stronghold_round.tower) combines
the five supported helper forms in one caller. You can use ordinary
Tower pointers without adding lifetimes or proof annotations.

```tower
var before = add_scores(saved, alias);
transfer(&copy, alias);
reset(saved);
increment(alias);
var after = add_scores(&copy, saved);
var current = read_score(alias);
return before + after + current;
```

The two reads of 21 give 42. The copy keeps 21 while the original
changes to 11 and then 12. The second sum gives 33. Adding the last
read of 12 gives 87. Try changing the input to 22 for 90.

Replace `transfer(&copy, alias);` with `transfer(saved, alias);`.
Both names refer to the same local. The copy needs exclusive access
to its destination, so give it a separate variable again.

```sh
tower --profile stronghold --interpret scaffolding/examples/stronghold_round.tower
ctest --test-dir build/proofs -R '^tower-proof-(round|lean-export-stronghold_round)$' --no-tests=error --output-on-failure
```

The proof includes the same two theorems as the preceding example.
`SharedCode.fromImage` proves that selecting a caller suffices to
recover the destinations of returned values, the order and modes
of the loans, and the positions of both pointers and their targets
at each paired call. Its scan reads the typed instructions directly.
`SharedCode.checkedWidths` compares the recovered information with
the compiler observations at both pointer widths. A separate proof
export is still required to check a specific program this way.

Try repeating `transfer(&copy, alias);` immediately after the original.
The answer is still 87. Each transfer needs its own permission check,
even when the second stores the same value. `LiveVectors.bothWidths`
checks the instruction positions and the two argument lookups for
every paired call. It counts from zero in the expanded caller, where
one line of Tower can become several instructions. On the original
example, the paired calls are at 7, 11 and 18. A repeated transfer
gets its own position and moves the later call forward.

#### Which names can I use together?

Just before the first call, `saved` and `alias` both point to
`score`. Try these combinations one at a time.

| Call | What happens |
| --- | --- |
| `add_scores(saved, alias)` | Both arguments read the same score. |
| `transfer(saved, alias)` | The destination would be written while it is also the source. Stronghold rejects the call. |
| `transfer(&copy, alias)` | The destination and source are different variables. |
| `reset(saved)` after the read | The shared reads have finished, so this write can proceed. |

The optional proof export follows the declarations up to each caller
instruction. `CallerAccess.permission` proves that its decisions on
groups of names agree with the memory model, for every integer input
that fits the parameter. This includes names that have yet to be
declared and names that reach the same variable through copies.
`CallerTrace.equivalence` proves that the projected program checker
succeeds exactly when one complete report can pass replay. That
report includes the output and memory accesses for the input in
the program. These results cover the straight-line caller and helper
forms described here. The compiler checks the profile automatically.
The proofs run separately.

For two arguments, the exporter evaluates the compiler's rule for all
four combinations of read or write and same or different target. It
recovers the argument names and access mode from each supported call.
`PairAdmission.everyInput` proves that each such call has two live,
compatible requests for every input that fits. The check follows the
variables the pointers reach, so renaming a pointer cannot make a
conflicting write safe.

#### Replay the single-reader, setter and copy examples

For a separate proof of any of these programs or an edit, use a proof build
with Lean and the Tower checker. From the repository root run

```sh
build/proofs/tower-proof-check "$PWD/scaffolding" --borrowed \
  "$PWD/scaffolding/examples/proofs/stronghold_access/reuse.tower" \
  > build/proofs/Reading.lean &&
(
  cd build/proofs &&
  lean -o Reading.olean Reading.lean &&
  LEAN_PATH=. leanexport Reading -- TopLevel.checkedPrograms \
    TopLevel.checkedAccesses TopLevel.uniqueObservation ReaderOrigin.admissions \
    TopLevel.agreesWithFoundation BorrowedBody.stored WriteOrigin.admissions \
    WriteOrigin.excludes Adjust.correct AdjustImage.selected \
    BorrowedBody.progressAdjust WriteOrigin.intervals CopyImage.selected \
    CopyRule.correct HeldTogether.during WriteOrigin.uniformAdmissions \
    BindingStack.exact BindingStack.admissions Targets.iffRows \
    Targets.admissions FromCode.selected FromCode.independent \
    FromCode.admissions NamedLoans.exact NamedLoans.readOnly NamedLoans.conflict \
    NamedLoans.during NamedLoans.all NamedLoans.admissions > Reading.ndjson &&
  leanchecker --from-export Reading.ndjson &&
  IN=Reading.ndjson TOWER_LEAN_JOBS=4 ./tower-check-lean
)
```

The first command writes the statement and its proposed proof. Check
that every command succeeds. This exporter covers a straight-line
private caller with one `i32` parameter, direct calls to private readers
or writers and a single printed result. It supports local copies,
arithmetic and updates between calls. The proof checks the caller
for every 32-bit argument. It also compares the memory events and
printed value with the Foundation evaluator for the input in the
source. It does not prove text formatting or native code generation.

To see when the caller can write again, look for `ReadInterval` in
`Reading.lean`. The reader keeps the cell live and its bytes unchanged
until it returns. `Compute.call` checks that the reader retires all its
locals and temporary results before the caller uses the result.
The caller can then write to that cell. The proof
checks that each assignment preserves the other live values.
`TopLevel.checkedAccesses` connects those steps to the recorded run,
including the result slot and cleanup. `TopLevel.uniqueObservation`
rules out a different sequence of visible accesses even when the
printed number stays the same.

To check which call read which local, compare `reported4` and
`reported8` in the export. Each row names the function, address slot,
borrowed local and result slot. The exporter records the helper's
instructions during the first profile visit. Later visits must match
that sequence through the return. `ReaderOrigin.admissions` checks
that the rows follow the instructions of the selected caller. The
same helper can read a different local on the next call.

For the increment example, substitute `scaffolding/examples/stronghold_increment.tower`
for the input above. Each row of `loans4` and `loans8` starts with the
kind of call. The next three numbers identify the helper, address slot
and local. The last two numbers depend on the call.

| First number | Operation | Fifth number | Last number |
| --- | --- | --- | --- |
| 0 | Read | 0 | Result slot |
| 1 | Assign a literal | 0 | Stored bits |
| 2 | Read and update | Operator code, such as 0 for addition or 2 for multiplication | Literal operand |
| 3 | Copy between locals | Source address slot | Source local |

`AdjustImage.selected` checks which function and operation the caller
selected. `Adjust.correct` checks the calculation, preserves other live
values and retires the helper's five slots. `WriteOrigin.intervals`
tracks access through cleanup. `WriteOrigin.admissions` checks the
order of the calls against the program and the access trace.

For the copy example, use `scaffolding/examples/stronghold_copy.tower`.
`CopyImage.selected` checks the call, both arguments, the helper body
and all five temporary slots. `CopyRule.correct` shows that the final
destination holds the original source value, the other caller values
survive, and the helper releases its slots. `HeldTogether.during`
checks that the two permissions and their object identities stay
valid together through each step, including cleanup.
`WriteOrigin.uniformAdmissions` fixes the instructions and ordered loan
rows before choosing an input. It checks this same sequence of loans
through cleanup for every 32-bit argument. The values read and written
can change with the argument.

For each copy the checker also records the positions of both address
variables and both integers, counting from the newest live binding.
`BindingStack.admissions` follows those positions for every input.
It checks the pointer bytes and the target slots at the corresponding
call. `BindingStack.exact` shows that for two valid requests in
reachable memory the target comparison for a write and a read agrees
in both directions with separation of the memory they access. The
registered copy test changes each position in turn, swaps the calls
and checks for missing or extra calls. This checks the evidence
supplied by the compiler. The translation of the typed graph into
the proof still needs to be trusted.

Where does a saved address point? `Targets.derive` starts with the
caller's integer parameter. Each address initializer records the
local it names. Copying an address looks up the earlier declaration.
The next call uses that table to find the original variable for
each argument. `Targets.iffRows` proves the computed list agrees
exactly with the calls in a successfully reconstructed program.
`Targets.admissions` checks the compiler's list at both widths.
The two-copy test changes the address initializer, removes a
declaration, reads a variable before it exists and copies an
integer in place of an address. All four break the lookup or
produce a conflict. Taking the original address directly works.

`FromCode.reportOf` can compute the same list directly from the entry
and the function bodies. It uses the names in the instructions, before
slot layout and execution. In this fragment, changing a slot's proposed
target cannot change which variables an admitted program borrows.
`FromCode.independent` proves this for any two successful reconstructions
of one instruction image. The separate admission checks remain necessary
for types, actual address bytes, helper bodies and permissions. Try
changing the address used by the first call so the two arguments
refer to one variable. The copy test checks this edit on the instructions
themselves at both pointer widths.

Can two arguments point to the same variable? Shared readers can.
A writer needs the variable to itself for the call. For instance,
copying an address twice still leaves one underlying variable.
Reading through both copies is compatible. Writing through one
while reading through the other conflicts in either argument order.

`NamedLoans.check` takes each live address by its binding and requested
access. It follows the address before checking the mode of the original
variable. `NamedLoans.exact` proves that the check succeeds exactly when
all requests resolve and the byte ranges satisfy the access rules, for
any number of requests in the replayed memory. `NamedLoans.during` checks
the bindings, address bytes and allocation generations at every boundary
of a projected loan. This includes local variables created and retired
inside the helper. `NamedLoans.all` proves this for each call in a
successfully reconstructed caller, for every representable input. It
also checks assignments through a saved address. The copy test tries
repeated reads, distinct writers and conflicts through aliases. These
additional groups
exercise the proof model. The compiler still admits only the helper
forms described above.

Run the registered audits of these examples with
`ctest --test-dir build/proofs -R '^tower-proof-lean-export-(reuse|stronghold_score|stronghold_reset|stronghold_increment|stronghold_copy)$' --no-tests=error --output-on-failure`.
Run the original pair of calls with
`ctest --test-dir build/proofs -R '^tower-proof-lean-export-tally$' --no-tests=error --output-on-failure`.
In `export_tally.lean`, `TopLevel.checkedPrograms` checks the two
targets and the actual sequence of reported arguments, referents and
results. It covers the caller for every 32-bit input. `TopLevel.answers`
compares the original run with Foundation's memory events. The proof
applies to this projected fragment. A successful build alone does
not establish the theorem for an arbitrary edited program.

### Stop before storing a count that cannot fit

[Parcel count](../stronghold_parcel.tower) prints 7 and 256 before
stopping. The label needs an unsigned byte. It can hold 0 through
255. The conversion in `label_count` fails before `pack_box` can
overwrite `count`. The last print never runs. Try 255 instead.
Expect 7, 255, 255 and 9.

Run the public function command with `stronghold_parcel.tower`.
The audit checks the entry and both public functions for every
valid input. It checks that a successful integer conversion preserves
the number and that converting to a Boolean tests for a nonzero value.
If the integer cannot fit, the model preserves earlier output and
releases the live locals of the failing function and all its callers.
The same audit works on [Checked conversion](../stronghold_conversion.tower).

### Save and call a function

[Stronghold callback](../stronghold_callback.tower) saves
`double_points` as `bonus` and calls it with 21. Try changing the
first `i32` in `function(i32, i32)` to `bool`. The first type is the
result. The frontend rejects the mismatch. Separately, leave the
signature intact and try reading an uninitialized variable inside
`double_points`. The profile checks that body when it sees the reference.

Where does 21 come from? `short_round` returns it without taking an
argument. The type `function(i32)` gives only the result. Try changing
`score(start_round(short_round))` to `score(start_round(long_round))`.
The first score becomes 64. Use `double_points` as the starter instead
and the compiler reports that the function needs an argument.

The example also passes two different functions to `round_score`.
It forwards each choice and 21 points to `apply_bonus`. Both functions
take and return an `i32`. Doubling 21 gives 42 and adding one gives 22.
The last round uses `play`. It subtracts 11 from 32, passes the 21
points and the doubling function to `apply_bonus`, then passes the
result and a different bonus to the same helper. It prints 42 and
returns 43. Try changing `return 32;` to `return 35;`. The first
three scores stay the same and the last two become 48 and 49.

Inside `play`, `subtract` holds the function `points_left`. The
first type in `function(i32, i32, i32)` is the result. The other two
describe the inputs in order. Try `subtract(spent, earned)`. The types
still match, but the last two scores become -42 and -41.

Follow the function through `selected`, `chosen` and `calculate`.
Each name keeps the choice made for that round. Add
`selected = extra_point;` just below `var selected = bonus;` and
build with `--profile stronghold`. The compiler asks you to choose
the function when declaring the variable. To change just the first
round, pass `extra_point` in the first call to `round_score`.

```sh
build/proofs/tower-proof-check --mutations "$PWD/scaffolding" --replay-entry \
  "$PWD/scaffolding/examples/stronghold_callback.tower" > build/proofs/Callback.lean &&
lean build/proofs/Callback.lean
```

The audit checks that the saved function fits the target width, has
matching parameter and result types, and cannot be overwritten. It
checks the read of the saved function before its arguments. For
every modeled entry and export invocation, `DispatchRuns` proves that
each recorded callback read has a target and that dispatch using the
recorded bytes selects the same definition as the static lookup. This
holds for completed runs and for every finite depth cutoff.

`SavedCallSafe` covers the call to `start()` when the saved function
takes no arguments. For each successful translation, a live slot in
typed memory supplies the code of the selected function. The model
records exactly one function read and enters the reconstructed body
with no parameter slots. The same rule covers `function(void)` in
the [task that prints a count](../stronghold_partial_output.tower).
Try changing the starting count to 3 so the task returns normally.

The helper has one definition. Each call gets the target supplied by
its own argument. `TransferSafe` proves that copying a checked live
callback to a ready destination preserves its code word, dispatch
and every previously live value. This covers binding the parameter
and copying it into the temporary used by the call.

`CallbackRoutes` proves that every callback parameter in the checked
image has a sequence of copies leading to an invocation or a helper
argument in the same block. It follows the argument and result types
through every link. This describes the instructions. A checked
failure can stop execution before the call.

For each copy that reconstruction accepts, `CopySafe` identifies both
slots in the current frame and the function selected by this call.
Starting in typed memory with a live source and a fresh destination,
the copy preserves the stored function and all previously live
values. See [partial output](../stronghold_partial_output.tower) for
a void callback. Its copies leave scope even when conversion fails.

`DispatchTrace` identifies the unique memory reached by replaying
the events before each read. From there, `ForwardSafe` covers any
finite chain of checked copies. Other operations may intervene while
the current copy remains live. The last copy still contains the same
function code, and looking it up with any requested signature gives
the same answer, including a mismatch. Retiring that copy ends the
chain even if the bytes are still there. A later call starts a new
chain and can choose a different function.

`PairEntrySafe` proves that immediately before the body runs, both
parameter slots contain the values computed in the caller and every
previously live slot still decodes to its original value. The history
records the two arguments' reads from left to right, followed by both
parameter writes. Returning or reporting a checked range error retires
the parameters in reverse order. Stopping at the body's first instruction
leaves both parameters live.

`SavedPairSafe` connects that result to the call to `subtract`. The
checker reconstructs the two argument expressions and the body from
the definition selected by the saved word. The proof covers a live,
typed caller whose two parameter slots pass the entry checks. It
places the first argument in the first parameter and the second in
the second, even when both are integers of the same width.

For the unedited example, append `callback` after the source path in the
command above. This requires the five scores 42, 42, 22, 42 and 43.
The test swaps adjacent reads and parameter writes. It also swaps
the two integer values while keeping the parameter order. It tries
reusing an old function or point total at the same address, changing
the next read to agree. It tries the old function separately in the
three parameters and at each copy in all three helpers, including the
temporaries introduced by the compiler. Replay must reject each change.

In [Stronghold exports](../stronghold_exports.tower), `show_score`
accepts a `function(void, i32)`. The function takes an integer and
has no result. Try replacing `announce_bonus` in the second call with
`announce` to print 40, or with `add_bonus` to see why an integer
result cannot stand in for `void`.

The compiler CLI does not require this audit. It accepts a larger
language. The audit supports direct calls and locally saved functions
with up to two scalar arguments and a scalar or void result. Initialize
the local from a named function. Use it in the same block to make a
call or pass it to a private helper. The helper takes the callback
first, optionally followed by one scalar. It can make several copies
of that parameter in the outer block, then invoke a copy or pass it
to another such helper in that block. Callbacks with more than two inputs,
additional helper arguments, copies across blocks and recursion
remain outside this proof. The limits of 10,000 projected nodes,
128 levels of Tower projection and 256 levels of reconstruction are
audit limits, separate from execution depth.

We still trust the extraction of instructions, types, layouts, names
and events from the same immutable Foundation program. Replacing all
inputs and the proof together could certify a different program. The
theorem does not authenticate the source or verify the compiler,
generated machine code, heap operations or concurrent execution.

### Direct calls that return `void`

[`stronghold_void.tower`](../stronghold_void.tower) checks the smallest
reachability case for a procedure with no result slot. `count` calls one
helper that falls off its body and another that uses `return;`. Both calls
resume the top-level continuation, retire their parameter and local scopes,
and leave the following print reachable. There is no destination to
initialize, so a caller cannot accidentally read a fabricated scalar result.
The same projection checks the explicit return and the implicit fallthrough.

Run the native checker and Lean replay with:

```sh
build/proofs/tower-proof-check --mutations "$PWD/scaffolding" --progress \
  "$PWD/scaffolding/examples/stronghold_void.tower" > build/proofs/Void.lean &&
lean build/proofs/Void.lean
```

The mutation pass checks altered inputs and traces. Lean checks the
generated theorem. In `program_slots`, `Lifetime.Procedures` covers the
entry and each public call with matching arguments on both target widths.
Every finite run either reaches a checked exit with no live slots or
exhausts its evaluation budget with a safe history and live memory.
The theorem covers arbitrary initial bytes and input streams. The
procedure evaluator records the state where it stopped. The separate
`--all-roots` evaluator proves resumption for scalar calls.

[`stronghold_void_nested.tower`](../stronghold_void_nested.tower) extends the
same check through an `if` inside two nested loops. A helper that can return
explicitly calls another void helper on one branch, while the other branch
calls the helper directly. The projected continuation resumes the suspended
loop headers and caller locals, retires each void parameter, and reaches the
following print. Run it with the same command, replacing the source path with
`scaffolding/examples/stronghold_void_nested.tower`.

[`stronghold_void_saved_nested.tower`](../stronghold_void_saved_nested.tower)
uses the same nested-loop continuation through a saved
`function(void, i32)` value. The indirect call selects the saved function
from its live slot, allocates no scalar result destination, and resumes the
two loop scopes after the helper falls through or returns explicitly.
The statement `*(&inner) = *(&inner) + 1;` reads and updates that loop's
counter through its address. The next outer iteration starts a fresh
lifetime for `inner`. Run
`ctest --test-dir build/proofs -R '^tower-proof-lean-export-stronghold_void_saved_nested$' --no-tests=error --output-on-failure`
to check the entry trace, the general lifetime theorem and the borrowing
rules on both target widths. The mutation test changes the saved target
and requires the proof export to reject the altered dispatch.

In the Playground, choose **Stronghold borrowed counters**. Try changing
`nested(3);` to `nested(2);`. The last group of three numbers disappears
and the program still prints 99. No lifetime annotation is needed.
The Playground runs the program. The separate proof test calls
`tower-proof-check --mutations ROOT --replay-entry SOURCE borrows` with
the absolute scaffolding directory and the original source file.

Two temporary addresses refer to the same live counter. Both can read
together. Writing requires an exclusive turn. The test checks that a
request made in one iteration cannot authorize the next iteration's
write even when the address and slot identifiers repeat. The proof
covers the modeled stack operations and the permission checks on supplied
requests. Automatic inference for all accepted programs, ABI behavior,
extraction faithfulness, heap ownership, concurrency and termination
remain open.

In **Stronghold shared addresses**, [`combine`](../stronghold_aliases.tower)
saves the address of `total` in `left` and copies it to `right`. Both
names read the same number. Each assignment finishes its reads before
writing, so the second assignment sees the first update. Change
`combine(20)` to `combine(21)` in the Playground to get 44 instead of 42.
Stronghold infers the target from the declarations. To point at a
different variable, declare a new name. A saved address may also be
[lent to a private reader or setter](#lend-a-local-to-a-function).

Run `tower --profile stronghold --interpret stronghold_aliases.tower`
from the examples directory. The `tower-proof-aliases` test changes the
source of a copy while keeping the numerical result fixed. With the
Lean audit enabled, `tower-proof-lean-export-stronghold_aliases` checks
the projected example and the rules for copying and sharing a live
stack address. These rules cover one level of indirection in a single
thread. The compiler's translation to that model remains trusted.

The ordinary procedure proof now infers the requests for each
instruction. In `*left = *right + *left`, the two loads share a read
interval. Only after that interval ends can the store take exclusive
access to `total`. Copying `left` into `right` reads the address alone.
`AccessHistory.Safe` in `program_slots` ties each group to the current
live slots and the instruction that reads them. A branch contributes
its condition before the selected arm runs. Calls contribute their
argument reads before entering the callee. The proof covers completed
runs and runs that exhaust their evaluation budget in the procedure
model. For the recursive evaluator, see [Tally](#keep-two-names-for-a-local-across-a-recursive-call).

[`stronghold_void_saved_branch_nested.tower`](../stronghold_void_saved_branch_nested.tower)
keeps that saved callback live while a conditional chooses between the
indirect call and a direct void call on alternating inner-loop iterations.
The enclosing branch, both loop headers and the saved function slot remain in
the continuation while the selected helper runs. The proof checks that the
indirect branch reads the saved target, enters the matching body without a
scalar result slot, retires its parameter, and resumes the same inner-loop
continuation. The focused native checker and independent Lean replay both
reject mutations of the saved target and dispatch record. This is a separate
branch witness for saved void calls. It has the same finite typed-evaluator
boundary and does not establish ABI behavior, generated code, extraction
faithfulness, heap ownership, concurrency or termination.

## Borrow through either branch

[Choose points](stronghold_access/choose_points.tower) borrows two
integers. One branch copies the points into a saved value. The other
copies the saved value into the points. Both use the same local names.
After the branch, a final copy uses the original pointers and the new
contents. Run the two callers from the repository root.

```sh
tower --profile stronghold --interpret scaffolding/examples/proofs/stronghold_access/choose_high.tower
tower --profile stronghold --interpret scaffolding/examples/proofs/stronghold_access/choose_low.tower
```

[Starting at 21](stronghold_access/choose_high.tower) prints 21.
[Starting at 7](stronghold_access/choose_low.tower) prints 9. If
leaving the block also undid the write to the points, it would print 7.
Try changing either inner call to `transfer(local, local)`. Stronghold
checks the write against the read even in the branch the caller skips.
The programmer supplies no lifetime annotations or proof terms.

The optional audit checks both branches for this form of caller, then
compares the selected path's result and memory accesses with the
compiler's observations. With the proof tools configured, run

```sh
ctest --test-dir build/proofs -R '^tower-proof-(round|lean-export-stronghold_round)$' --no-tests=error --output-on-failure
```

The [proof journal](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--borrowing-through-a-conditional)
gives the exact scope of the result and the remaining assumptions.

## Checking two array indices

[can_transfer](stronghold_access/can_transfer.tower) asks whether a
library can read one element while holding a write to another. In an
array of length four, indices 0 and 3 work. Indices 3 and 3 overlap.
Index 4 is already past the end. The owner supplies the real length.
The guard only compares numbers, so the tests happen before either
address is computed.

The optional proof checks the exported guard on 32-bit and 64-bit
targets. It relates the answer to a model of the two accesses on a
live, initialized scalar array. The guard itself performs no copy.
With the proof tools configured, run

```sh
ctest --test-dir build/proofs -R '^tower-proof-(lean-)?guarded-transfer$' --no-tests=error --output-on-failure
```

Try changing `source >= length` to `source > length`. The edit is
valid Tower. The proof fails because it requires the original guard's
behavior on every representable input, including the first invalid
index. See the [library rule](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--a-library-rule-for-two-runtime-indices)
for the assumptions about the owner.

## Own an array

Try **Stronghold copy array elements** in the Playground. The
[owner](stronghold_access/owned.tower) and [bounds check](stronghold_access/can_transfer.tower)
are both editable. The Playground runs ordinary Tower. To check the
program locally, run the following from the repository root with
`BUILD` set to your native build directory.

```sh
"$BUILD/tower" scaffolding/examples/proofs/stronghold_access/owned.tower --profile stronghold --interpret
```

The array holds five scores. A failed allocation skips the block.
On success, `defer free(points)` schedules cleanup at the end of the
block. The first two requests use index 5, just past the end. The
third asks to read and write the same element. All three skip the
copy. The next two copy 42 from index 3 to index 1 and then to index 4,
so the program prints 42. Change the starting score at index 3 to 17
and it prints 17.

Try changing only the first `points[5]` to `points[3]`. The guard still
skips the copy, so ordinary execution gives the same answer. Stronghold
rejects the mismatch. Change the guard's source argument to 3 too, and
the two agree again. Removing the initialization of any element also
fails the build.

This first rule accepts a single top-level `usize` array with a positive
literal length. Inside the non-null arm it requires a complete fill with
literals in index order, zero or more guarded copies with literal
indices, one in-range printed element and a final release. The release
can come from `defer` or from an explicit `free` at the end. The checker
recognizes the expanded instructions and the exact helper body. Other
equivalent ways of writing the same algorithm can still be rejected.

The guarded-transfer tests above include both allocation outcomes.
To export a proof for a different owner in this subset, run

```sh
proofs=scaffolding/examples/proofs
build/proofs/tower-proof-check scaffolding --infer-heap "$proofs/offset_heap.tower" \
  --guard "$proofs/stronghold_access/can_transfer.tower" \
  --owner "$proofs/stronghold_access/owned.tower" > Owner.lean
lean Owner.lean
```

The first input supplies the existing heap laws and their replay
fixture. The last supplies its own typed initializer, access requests,
observed result and allocator history for each target. The exporter
can run out of evaluation fuel on large inputs. A successful profile
build does not itself run Lean. See the
[proof boundary](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--a-checked-array-owner).

To see which operations the proof covers, compare `input32Ids` and
`input32Rows` in the generated file with `input64Ids` and `input64Rows`.
The first list records the slot assigned to each declaration. The
second starts with the allocation count and records the instructions
that fill, copy, read, print and release the array. The proof
reconstructs their operands from the checked contract. A consistent
renumbering is allowed. Reusing a live slot or switching a read to
another element fails the comparison, even in a skipped branch.
See [the projection and proof](../../tests/proof_lean_array_bindings.tower).

## Choose array indices at a call

Open **Stronghold choose array indices** in the Playground to edit
[forward.tower](stronghold_access/forward.tower) and
[can_transfer.tower](stronghold_access/can_transfer.tower) together.
The Playground runs ordinary Tower. To run the safety check locally,
use the following from the repository root.

```sh
proofs=scaffolding/examples/proofs
"$BUILD/tower" "$proofs/stronghold_access/forward.tower" --profile stronghold --interpret
```

Each call starts with 7 and 42. On successful allocation the seven
calls print 42, 7, 7, 7, 7, 42 and 7 on separate lines. The first call copies
element 1 to element 0. The next three requests leave element 0 alone
because the two indices coincide, the source is out of range, or the
destination is out of range. The fifth call uses the first answer as
its destination. Save that answer, change the destination to zero and
restore it after the sixth call. The final call uses the restored value.
The caller supplies no proof or lifetime.

If an allocation fails, that call returns 0 without touching the array.
When only the first allocation fails, the program prints
0, 7, 7, 7, 42, 42 and 42. Calls five and seven now copy into element 0.

Try changing `values[into] = values[from]` to
`values[into] = values[into]`. Ordinary Tower can run that edit.
Stronghold reports that the operands disagree with the guard. A check
on the wrong index would give no assurance about the actual read.

### When does the index change?

Open **Stronghold use the previous index** in the Playground or edit
[assign_result.tower](stronghold_access/assign_result.tower). In
`index = forward(1, index)`, the caller saves where to write, reads the
old index as the copy destination and calls `forward`. Only after the
call returns does its result replace `index`.

Run it with `var index: usize = 0;`. Slot 0 receives **42** from slot 1.
Change the initializer to **1** and run again. The guard skips copying
slot 1 onto itself, so slot 0 keeps **7**. These are the two answers
you should see when allocation succeeds. Either version prints **0**
if allocation fails.

After the [proof setup](#check-an-array-program-with-one-command), check
either version from the repository root. Save your edits in a local copy
beside `can_transfer.tower` and set `file` to that copy when you rerun.

```sh
file=scaffolding/examples/proofs/stronghold_access/assign_result.tower
build/proofs/tower-prove "$file" forward --lean-bin "$LEAN_BIN"
```

On success, Lean and Tower have checked 86 results covering source and
printed Foundation on both word widths. In the new `Proof.lean`, find
`def actions` to see the read before the call and the assignment after it.
Each `def prints` shows the recorded answer for that version.

Here `forward` owns the array. For any two machine-word indices, the proof
checks that the guard protects the copy, the owner frees the array before
returning and a failed allocation returns zero without touching the array.
For this caller it also checks which write supplies each read. The proof
covers this pattern of guarded copies and straight-line calls. It assumes
faithful extraction of typed Foundation, a valid heap, enough stack space
and permitted outstanding borrows. Running the compiled program also
requires the allocator, runtime and backend to follow that model.

The test suite checks `bothWords`, `actualTrace` and `acceptedTwice`
separately from the 86 public results. `bothWords` varies both the source in
`forward(1, index)` and the initial destination over every pair of
`usize` values on each target. The saved argument retains the old index.
The assigned word, reloaded word and print agree. A successful allocation
gives **42** only for source 1 and destination 0. Every other pair gives
**7**, including out-of-bounds indices. Allocation failure gives **0**.

`actualTrace` checks the memory actions of the very run that prints the
answer. With storage available, copying 0 to 1 and copying 1 to itself
both print **7**. The first reads and writes a word. The second skips
both transfer actions. Both read the final word and release the array.
Try `4294967295` on both layouts. The 64-bit
maximum `18446744073709551615` exceeds the 32-bit range, so the
two-layout command rejects it.

`acceptedTwice` checks two successful runs on the same heap. The first
copies from slot 1 to slot 0 and the second copies from slot 0 to slot 1.
The allocator reuses the address with a fresh identity. The old identity
cannot authorize an access, and the new allocation starts with
uninitialized bytes.

`staleThenFresh` runs the original assignment three times. The allocator
offers the same address with identities 1, 1 and 2. The second offer
uses an identity the first call already released, so the allocator
check treats it as a failed request. The three calls print **42, 0, 42**
and release identities 1 and 2 once each.
`linkedThree` connects those calls to one execution history. The
memory safety and release proofs cover the whole sequence, including
the failed request. For any sequence of callers accepted by `Link.ready`,
`Series.responsesFor` checks that every allocation request has a reply
and every caller makes at least one request.

### Prove a price copy

Open **Stronghold copy a shelf price** in the Playground or edit
[prices.tower](stronghold_access/prices.tower). The three shelves start
at 16, 24 and 32. The first call copies shelf 2 to shelf 0. The next
call starts with fresh prices and tries to copy shelf 3. There is no
shelf 3, so the guard leaves the first price alone. With successful
allocations the program prints 32 and 16. Change `shelf = 3` to
`shelf = 1` and the second price becomes 24.

The Playground runs the example. To check the proof separately, use a
proof build and Lean from the repository root.

```sh
build/proofs/tower-proof-check scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/prices.tower > Prices.lean &&
  lean Prices.lean
```

Use your own file or its emitted Foundation in place of `prices.tower`.
The exporter takes the guard from the compiled program. It checks a
single exported array function and its straight-line caller on both
word widths. The general proof covers arbitrary typed indices and
allocation outcomes under the model's contracts. The recorded run
additionally checks the observed reads, writes and output for that
execution. Ordinary `--profile stronghold` builds skip proof replay.

Try changing the imported guard from `source >= length` to
`source > length`. The edited guard would allow a read one element
past the end. Stronghold rejects it before producing proof text.

### What if someone calls the function with different indices?

In [prices](stronghold_access/prices.tower), `first_price(0, 2)`
copies from shelf 2 to shelf 0. In [forward](stronghold_access/forward.tower),
`forward(1, 0)` takes the source first. The proof checks the parameter
order in each compiled function. You can remove all calls after the
function and still check the export.

With Lean and replay enabled in your proof build, run both tests.

```sh
ctest --test-dir build/proofs --no-tests=error --output-on-failure \
  -R '^tower-proof-export-frames$' &&
ctest --test-dir build/proofs --no-tests=error --output-on-failure \
  -R '^tower-proof-lean-last-reader$'
```

The first test generates the proof. The second checks the shared array
rules and the exports. To check an edited file after that, keep the
compiled rules in the Lean search path.

```sh
prices=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-proof-check scaffolding --export-frame \
  "$prices/prices.tower" first_price "$prices/forward.tower" forward > Shelf.lean &&
  LEAN_PATH=build/proofs lean Shelf.lean
```

The [export audit](../../tests/proof_lean_exported_frame.tower)
compiles each example on both word widths, prints Foundation and
compiles that text again. The [proof](../../tests/proof_lean_exported_execution.tower)
follows the values and addresses through each stack layout for all
indices that fit the target word. A failed guard skips both array
accesses in the copy. A failed allocation returns zero. Given the
same valid caller heap and allocation outcome, the two versions return
the same value and produce the same heap and sequence of heap actions.
Existing valid caller borrows survive. This checks the exported
function under the model's allocator and stack contracts.

### What if the first allocation fails?

In [forward](stronghold_access/forward.tower), the first call returns
42 when it allocates the array. Later calls use 42 as an index. The
guard skips those writes because the array has only two elements.
If the first allocation fails, the index becomes zero. Those same
writes now succeed whenever the later call can allocate its own array.
You can check the calls in the program as well as the function itself.

```sh
prices=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-proof-check scaffolding --export-entry \
  "$prices/forward.tower" forward "$prices/relay.tower" last_price > Calls.lean &&
  LEAN_PATH=build/proofs lean Calls.lean
```

Look for three results in the report.

- `result` covers every sequence of checked allocation outcomes. Each
  startup read gets its value from a previous write. The program
  preserves live caller storage and existing loans.
- `replay` compares one recorded execution with the model, including
  startup reads and writes, heap actions and printed numbers.
- `both` pairs the variables in the two compilations even if Foundation
  renumbers them. Equal allocation outcomes give equal printed numbers.
  Both executions preserve the caller independently.

For inline owners such as `forward` and `first_price`, look for
`lifetime` and `recordedLifetime` too. The first checks cleanup for
every allowed sequence of allocation results. Each success has one
matching release, each failure has neither event, and no new live
block remains. The second checks the exact allocation and release
events and final block table against the recorded run. These proofs
use separate callee storage.

The next two results put the caller, owner and heap in one memory.
In `allShared`, the owner receives the actual argument slots, keeps
the waiting caller's live storage intact and returns the bytes the
next call will see. This covers every allowed allocation outcome.
In `sharedReplay`, those steps also produce the recorded output,
accesses, releases and final block table. Try changing the first
argument in `forward` and regenerating the export. The values may
change, but the same safety obligations apply.

In `directLifetime`, follow one call from allocation to its last read.
If allocation fails the function returns zero with no heap accesses.
On success, each guard either skips the copy or permits a read and
a write at distinct in-bounds positions. The function reads the result
before releasing the array and returns the saved value. Try changing
`forward(1, 0)` to `forward(0, 0)`. The first answer changes from 42
to 7 because copying a location onto itself is skipped.

Use the [library command](#check-a-library-before-writing-a-caller) to
require a file with declarations only. The lower-level `--export-frame`
checks the function alone even when startup code exists. `--export-entry`
also checks a nonempty supported initializer. The
[startup proof](../../tests/proof_lean_startup.tower) assumes the
compiler faithfully extracts the typed
instructions, the modeled allocator and primitives, and enough space for
the disjoint frames. The earlier `result` and `both` proofs keep the
callee's stack separate. The shared proofs follow
caller and callee in the same memory.

### Prove a sensor reading through a saved index

Open **Stronghold restore a backup sensor** in the Playground or edit
[sensors.tower](stronghold_access/sensors.tower). The display normally
reads sensor 1. Each call fills three readings with 18, 23 and 31.
With successful allocations, choosing backups 2, 0, 3, the saved 2,
then 1 prints **31, 18, 23, 31, 23**. The [guard](stronghold_access/can_transfer.tower)
skips the copy for 3 (out of bounds) and 1 (same sensor). If allocation
fails, that call returns zero.

For all 86 results, use the [array proof setup](#check-an-array-program-with-one-command)
with `sensors.tower` and the export name `display_reading`. To check
individual results, prepare the shared rules once per compiler or proof
change. These rules also support the manual [inventory](#follow-a-borrowed-array-back-to-its-allocation)
and [readback](#borrow-one-array-three-times) exercises.

Run from the repository root in Bash on Linux x86-64. Start with the
[proof build](#run-the-checks) and use Clang 19 and Lean 4.37.0
with `lean`, `leanexport` and `leanchecker` in the same directory. Keep
the original examples unchanged. The test checks the five sensor calls
for all 32 combinations of allocation outcomes and supplies
`build/proofs/recorded_last_reader.olean`.

```bash
LEAN_BIN="$(lean --print-prefix)/bin" &&
export PATH="$LEAN_BIN:$PATH" &&
cmake -S . -B build/proofs -DTOWER_LEAN_KERNEL=ON -DTOWER_LEAN_EXECUTABLE="$LEAN_BIN/lean" &&
cmake --build build/proofs --target tower-proof-check tower-check-lean --parallel 4 &&
ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-lean-last-reader$'
```

In the same shell, make a working copy and change the initial backup to 0.

```bash
sensors=$(mktemp -d "$PWD/build/proofs/sensors.XXXXXX") &&
  cp scaffolding/examples/proofs/stronghold_access/{sensors,can_transfer}.tower "$sensors/" &&
  echo "$sensors/sensors.tower"
```

With successful allocations the first and fourth readings should both
become 18. Regenerate the proof after each edit. This manual replay
selects 26 results. It checks six for each of the four projections
and `bothEdited` once per word width. It stops if a selected result is
missing, uses an axiom or fails replay. It checks your copy independently
of the original example’s fixed answers.

```bash
(
  set -eu
  b="$PWD/build/proofs"
  "$b/tower-proof-check" "$PWD/scaffolding" --export-entry \
    "$sensors/sensors.tower" display_reading > "$sensors/Sensors.lean"
  cd "$sensors"
  export LEAN_PATH="$PWD:$b"
  "$LEAN_BIN/lean" -o Sensors.olean Sensors.lean > Sensors.log
  fn=OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Physical.Copies.Exports.Function0
  roots=( "$fn".{Narrow,Wide,Printed.Narrow,Printed.Wide}.{directLifetime,startupCalls,recordedCalls,allOrigins,repeatedCalls,measuredOrigins} )
  roots+=( "$fn".{Narrow,Wide}.bothEdited )
  for name in "${roots[@]}"; do
    grep -Fx "'$name' does not depend on any axioms" Sensors.log
  done
  "$LEAN_BIN/leanexport" Sensors -- "${roots[@]}" > Sensors.ndjson
  "$LEAN_BIN/leanchecker" --from-export Sensors.ndjson
  IN=Sensors.ndjson TOWER_LEAN_JOBS=1 "$b/tower-check-lean" --require-theorems "${roots[@]}" > Sensors.1.out
  IN=Sensors.ndjson TOWER_LEAN_JOBS=4 "$b/tower-check-lean" --require-theorems "${roots[@]}" > Sensors.4.out
  cmp Sensors.1.out Sensors.4.out
  cat Sensors.1.out
)
```

Read `directLifetime` for one call. A fresh allocation identity can use a
previously freed address. Every admitted success initializes the array,
checks the indices before copying, saves the reading and releases that
same allocation once. If the allocator declines, the call returns zero
with no heap accesses or release. The model also treats an invalid offer
as a refusal. A skipped copy still reads 23 and frees the array.

`startupCalls` follows the actual calls in one memory. `allOrigins` checks
each argument in order for every allowed allocation outcome. A literal
takes no read. Each slot argument has one read at its own address, every
byte initialized, with the value last written there. Those values reach
the checked function in the same order. No newly allocated block remains
live. `recordedCalls` and `measuredOrigins` tie those facts to one recorded
execution, including its reads, outputs, allocation events and final heap.
`repeatedCalls` lets the next checked caller start from the state the
previous one returned.

These statements cover this projected initializer and array function,
on 32-bit and 64-bit words, from source and printed Foundation. They
assume a valid initial heap with no release pending, admissible loans,
disjoint frames with enough space, and faithful extraction of typed
instructions. Applying them to execution also requires the allocator
and primitives to follow the model and the backend to preserve it.
The two kernels check proof terms. Neither certifies the compiler or
every Stronghold program.

### Lend an array to a helper

Open **Stronghold lend an array** or edit
[lent.tower](stronghold_access/lent.tower). The caller initializes
three prices, lends the array to `copy_price`, then reads the first
price. The caller keeps its `defer free(prices)`. The helper takes a
normal `usize*` and two indices. You do not have to write a lifetime
or a proof.

Try changing `prices[source]` to `prices[destination]` in the helper.
Stronghold checks that the guard protects the actual read and write
even when a particular call skips the copy. Try moving the release
into the helper. It only borrows the array, so that also fails.

To replay the proof from the repository root, use the same proof build
and Lean as for the direct copy.

```sh
build/proofs/tower-proof-check scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/lent.tower > Lent.lean &&
  lean Lent.lean
```

This rule covers a sequence of direct calls to the same private
helper inside the initialized array's non-null branch. The helper
performs one guarded copy per call.
The length in the guard must match the allocation. Both indices
come from the caller's parameters. The proof follows their bindings
into the helper even though the caller takes destination first and
the helper takes source first. Returning a reference, retaining the
pointer or passing it on to another function is outside this rule.

To check the exported functions for **every index that fits a word**,
run the export audit above first. Then try the four helper examples
together.

```sh
prices=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-proof-check scaffolding --export-frame \
  "$prices/lent.tower" first_price "$prices/relay.tower" last_price \
  "$prices/restock.tower" last_price \
  "$prices/destination_first.tower" first_price > Shelves.lean &&
  LEAN_PATH=build/proofs lean Shelves.lean
```

In [relay](stronghold_access/relay.tower), try changing the first index
from 0 to 3. The first call now skips its copy. It still gives the
array back before the next call. In [restock](stronghold_access/restock.tower)
the owner uses the same array directly before and after the loan.
The [proof](../../tests/proof_loan_rules.tower) checks both stack
frames, the range of each helper access and the return of exclusive
access, including when the guard skips the copy. The caller keeps any
valid loans on other allocations. The proof assumes room for both
frames and a valid allocator. With `--export-entry`, the initializer
uses that same proof for each call.

In [destination_first](stronghold_access/destination_first.tower),
`first_price(0, 2)` first asks to copy shelf 0 onto itself. The
guard skips that request. The second request copies shelf 2 to shelf
0 and returns 32. Change the second argument to 3 and the function
returns 16 because shelf 3 is outside the array. These results assume
allocation succeeds. The function returns zero if allocation fails.
The proof follows the two argument slots through both calls, including
the skipped one. Changing the order of the helper parameters is safe
when the guard, read, write and call agree on their meaning.

For each helper example, look for `loaded` in the proof report. This
checks that the function table leads to the guard, private helper and
public function whose bodies were proved. The check follows the
argument slots even if two of them happen to contain the same value.
The `bindings` and `malformed` checks reject altered calls and bodies,
including a change to the last call in a sequence. These checks assume
the compiler exports the typed Foundation records faithfully.

With `--export-entry`, look for `privateCall` as well. It checks a
single helper call with arguments, temporary values and the array
in one memory. The helper can change its own slots even when it
skips a copy. It must leave every byte of the waiting caller intact.
The proof assumes an initialized array, room for both frames and no
conflicting loan. In this check the proof starts at the helper boundary.

The `suspendedCalls` result follows the three argument assignments for
each helper call and the copies in order. Each call sees the bytes left
by the previous call. The proof starts with the array filled and the
owner pointer and incoming arguments already in their slots. It ends
at the array query, before the return and cleanup instructions.

The optional `tower-proof-lean-last-reader` test runs the `--audit-entry`
checks on eight examples. Two owners copy directly and six use a private
helper. For each helper the test also checks that a second call using the
same slots leaves the array alone when the guard skips the copy.

Look for `throughStartup` and `observedRun` in the report. Both follow
the caller and owner in one memory. For every allowed sequence of
allocation outcomes, `throughStartup` checks the expected answers, traces
caller reads to writes and preserves live allocations and loans. Each successful
request has one matching release. A failed request adds neither event.

`observedRun` checks one recording against the model, including printed
answers, caller reads and writes, ordered heap events and the final block
table. Reusing an address cannot make a released identity usable again.
These results assume a valid starting heap, permitted loans and space
for the stack.

The test separately uses `--export-entry` for inventory, sensors, readback
and the [index assignment](#when-does-the-index-change). It checks their
original answers in `inventory_answers`. For your own edits, the public
export command generates the proof without those fixed answers.

### Follow a borrowed array back to its allocation

Open **Stronghold update inventory between loans** or edit
[inventory.tower](stronghold_access/inventory.tower). The owner fills
four shelves with 7, 11, 19 and 23. In the first run a helper copies
7 from shelf 0 to shelf 1. The owner copies it to shelf 2 and the
helper copies it to shelf 3. Each call hands back the array before
the next change. The owner releases it once.

With successful allocations the four runs print 7, 11, 23 and 23.
An index of 4 skips a copy. Copying a shelf onto itself leaves its
value alone. If allocation fails, that run returns 0.

If you have not prepared the shared rules, run the
[sensor setup](#prove-a-sensor-reading-through-a-saved-index) first.
The interpreter needs a separate native build. Run
`bash playground/scripts/build-native.sh` if you need `build/native/tower`.

From the repository root, make a working copy in the same Bash shell.

```bash
trial=$(mktemp -d "$PWD/build/proofs/inventory.XXXXXX") &&
  cp scaffolding/examples/proofs/stronghold_access/{inventory,can_transfer}.tower "$trial/" &&
  echo "$trial/inventory.tower"
```

In that copy, change the first call to `inventory(start, 2, 1, 3)`.
The 7 now travels through shelves 2 and 1 in that order. Run the
interpreter and check the new proof with Lean. This step displays
the Lean report, including `bothEdited` at each width. For all 122
results in both kernels, use the [one-command check](#check-an-array-program-with-one-command)
with `"$trial/inventory.tower"` and the export name `inventory`.

```bash
(
  set -eu
  program="$trial/inventory.tower"
  build/native/tower "$program" --profile stronghold --interpret
  build/proofs/tower-proof-check "$PWD/scaffolding" --export-entry "$program" inventory > "$trial/Inventory.lean"
  export LEAN_PATH="$PWD/build/proofs"
  cd "$trial"
  "$LEAN_BIN/lean" Inventory.lean
)
```

Now change only the helper's write to `levels[source]` and repeat the
block. Stronghold rejects the mismatched destination before proof
generation. Restore `levels[destination]` to check the proof again.

Look for these results at each word width, for source and printed
Foundation. `everyArgument` follows the array from its allocation
through the caller's stores into the helper's first slot. Both
index arguments must exist. The guard and the copy must agree on
which to use, even if both accesses select the same argument.
For both the helper and the direct copy, the proof follows the
two base pointers into the index calculations. When the guard
allows a copy, the address saved for the destination survives the
read. The store writes the source value and leaves the other
shelves unchanged. When the guard skips a copy, the body makes
no heap access.

The last read and the release use pointers copied from the same
owner. The proof follows the value into the result slot, then
checks the release operand and the returned value. Immediately
after release the old address is still readable from a scratch
slot. That does not make it usable. Even when a later allocation
gets the same address, the old identity cannot authorize a read,
write, resize or second release in any checked continuation.

`originOfCalls` connects each loan to the same execution that
initializes, reads and releases the array, across all modeled
allocation outcomes. `actualArguments` ties that execution to the
recorded startup output, accesses, heap events and final heap.

`typedArms` checks the helper and inline guard operands against a
second reading of the typed program. Even an untaken branch must
use the right slots. `onlyArms` proves that a second accepted list
has to match the first, including the operands of the final store.

`everyRelease` tracks successful allocations in order. A failed
request consumes no identity and issues no release. `withoutStorage`
shows what happens when all four allocations fail. The program
prints four zeros and makes no heap accesses. The separate inventory
checks try reusing an old identity at the same address, then allow
a later allocation. That later call still gets a fresh identity.

These proofs cover one owner with a fixed-size array and a private
guarded copy helper. There is no intervening allocation during the
loan. The proof relies on the compiler's translation into the model
and on the modeled allocator and memory operations. It does not yet
track every interior pointer through arbitrary Tower code.

### Borrow one array three times

In **Stronghold read after three array loans**, each call to
[`readback`](stronghold_access/readback.tower) requests its own array.
If allocation fails, the call returns zero. Otherwise it lends that
array to `copy_reading` three times. The three calls stage 13, try a
replacement and copy the staged reading to the output.

With successful allocations you see **13, 13, 29**. The first replacement
skips index 4 because it is out of bounds. The second skips a copy onto
itself. The third takes 29 from index 2. In the first print statement,
change `readback(0, 1, 4, 3)` to `readback(0, 1, 2, 3)` and you should see
**29, 13, 29**.

The proof uses the position of the caller instruction and the position
of the copy inside that call. It counts the preceding allocations,
releases, reads and writes to locate the copy in the recorded history.
Two identical copies can start at different positions. Two skips can
share a position in the history because neither touches the array.
The instructions still identify them separately.

**Can the same answer hide a different copy?** Replace the three print
lines with these two and repeat the proof command.

```tower
print(readback(0, 1, 4, 2));
print(readback(2, 1, 4, 2));
```

Both print **37** if allocation succeeds. The first call stages 13 at
index 1. The second stages 29 there. Both skip the out-of-range
replacement and copy the staged word to index 2. Neither changes index
3, which holds the answer. In `Proof.lean`, the first two entries
named `actualScalars` cover the two target widths. In each, look at
accesses 6 and 7 for the first copy from index 1 to index 2, then 15
and 16 for the second.

Now change just the read in `copy_reading` to `values[source + 1]`.
The two calls can still print 37. The guard allows source 3 with
destination 1, so that addition could read index 4. Stronghold points
to the addition. Restore `values[source]` to use the index the guard
checked.

The Playground runs the program. To check all 122 results, repeat the
[one-command check](#check-an-array-program-with-one-command) on a local
copy. The manual replay below selects 38 results. It checks nine per
layout and input form, plus `bothEdited` once per word width. First
prepare the rules in the [sensor setup](#prove-a-sensor-reading-through-a-saved-index).

From the repository root, copy both files in Bash.

```bash
loan=$(mktemp -d "$PWD/build/proofs/readback.XXXXXX") &&
  cp scaffolding/examples/proofs/stronghold_access/{readback,can_transfer}.tower "$loan/" &&
  echo "$loan/readback.tower"
```

Run the following in the same shell, then make the edit in the copy
and repeat this block. Keep `LEAN_BIN` set to an absolute path.

```bash
(
  set -eu
  b="$PWD/build/proofs"
  export PATH="$LEAN_BIN:$PATH"
  "$b/tower-proof-check" "$PWD/scaffolding" --export-entry "$loan/readback.tower" readback > "$loan/Readback.lean"
  cd "$loan"
  export LEAN_PATH="$PWD:$b"
  "$LEAN_BIN/lean" -o Readback.olean Readback.lean > Readback.log
  fn=OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Physical.Copies.Exports.Function0
  roots=( "$fn".{Narrow,Wide,Printed.Narrow,Printed.Wide}.{originOfCalls,actualArguments,everyRelease,allOrigins,repeatedCalls,measuredOrigins,checkedReruns,allOffers,safeNestedCalls} )
  roots+=( "$fn".{Narrow,Wide}.bothEdited )
  for name in "${roots[@]}"; do
    grep -Fx "'$name' does not depend on any axioms" Readback.log
  done
  "$LEAN_BIN/leanexport" Readback -- "${roots[@]}" > Readback.ndjson
  "$LEAN_BIN/leanchecker" --from-export Readback.ndjson
  for jobs in 1 4; do
    IN=Readback.ndjson TOWER_LEAN_JOBS="$jobs" "$b/tower-check-lean" --require-theorems "${roots[@]}" > "Readback.$jobs.out"
  done
  cmp Readback.1.out Readback.4.out
  cat Readback.1.out
)
```

`repeatedCalls` covers running the whole caller again on the same heap.
`checkedReruns` lets the helper’s stack space change after every return
within one call to `readback`.

`allOffers` compares two runs of these calls. In the second run,
even the owner’s stack space can change after each return. The next
call starts with those changes. Each run may start each call with
arbitrary values in the local slots outside the arguments.

This works for any valid caller with permitted loans and any stable
allocator. Stable means that changing only reusable stack bytes cannot
change which allocation the model accepts or whether it fails. For
each such policy, both runs are memory safe in the model and agree on
caller accesses, heap actions and printed answers. Existing live
allocations stay intact and no new ones remain live. The answers can
vary with the allocator. A failed request gives zero for that call.

`safeNestedCalls` checks the exact caller accesses, answers, allocation
events and final heap in the recording. This case uses the recorded
allocator replies, the initial heap, no outstanding loans and zero as
the starting value for local slots outside the arguments.

The [sensor assumptions](#prove-a-sensor-reading-through-a-saved-index)
apply, including faithful extraction and modeled allocator behavior.
Replay alone cannot certify native code or tell whether the edited
program prints what you intended.

### Copy between shelves

Open **Stronghold copy between shelves** or edit
[relay.tower](stronghold_access/relay.tower). The shelves start
at 16, 24 and 32. Each successful call to `last_price` allocates a
new array. It copies from the first index to the middle one and
then from the middle index to the last one. The result is the price
on shelf 2. Allocation failure returns zero.

| Arguments | First copy | Second copy | Result on allocation success |
| --- | --- | --- | ---: |
| `0, 1, 2` | Writes 16 to shelf 1 | Reads the new 16 from shelf 1 | 16 |
| `3, 1, 2` | Skipped | Reads the original 24 from shelf 1 | 24 |
| `0, 1, 3` | Writes 16 to shelf 1 | Skipped | 32 |
| `0, 3, 2` | Skipped | Skipped | 32 |

Try a third call, `copy_price(prices, first, last);`, just before
the final read. The fourth result changes to 16. Each call returns
access to the owner, even when the guard skips the copy. To check
the proof after editing the file, run

```sh
build/proofs/tower-proof-check scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/relay.tower > Relay.lean &&
  lean Relay.lean
```

### Use an array after a loan

Open **Stronghold use an array after a loan** or edit
[restock.tower](stronghold_access/restock.tower). Start with prices
16, 24 and 32. The owner copies the first price to the middle shelf,
asks `copy_price` to copy the middle price to the last shelf, then
copies the last price back to the first shelf. Each step checks its
own indices and skips the copy if they are equal or out of bounds.
The function returns the price on shelf 0, or zero if allocation fails.

With indices `0, 1, 2`, the three steps make every price 16. Change the
middle index to 3. Only the final copy runs, so shelf 0 now holds 32.
The checked build lets the owner write again after the call without
a lifetime annotation. Adding `free(prices);` before that write makes
the check fail. Keep the original `defer free(prices);` inside the
non-null branch.

Run the profile and the separate proof check from the repository root.

```sh
build/native/tower scaffolding/examples/proofs/stronghold_access/restock.tower \
  --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/restock.tower > Restock.lean &&
  lean Restock.lean
```

This rule covers a sequence of guarded copies and a private helper
with the checked body. Keeping a pointer in the helper for a later
call is outside this rule.

### Which references can stay live during a copy?

Suppose you are copying the last price into the first shelf. A
reader of the last price can keep reading it. A reader of the first
price would conflict with the write. A reference to the middle price
is unaffected. If the guard skips the copy, neither element is used.

The proof above also checks two ways to lend access in the sequential
memory model. `Reborrow.both` checks which existing references can
stay live. `ReturnedLoan.targets` lets the owner give up exclusive
access temporarily and regain it after **each** guarded copy. It uses
the same actions that produced the answer. The owner ends its loan
before the final direct read and release.

The proof exporter constructs these permission checks automatically.
The example keeps its array local. A general function taking an array
pointer still needs a checked connection to its caller.

### Keep one price while updating the others

Open **Stronghold keep a reference while copying** or edit
[saved_price.tower](stronghold_access/saved_price.tower). The program
initializes three prices and takes a reference with
`var saved = &prices[0];`. A guarded copy can read that same price
and write to another shelf. The caller prints `*saved` after both
copies, then the deferred cleanup frees the array. Expect 16 when
allocation succeeds and no output if it fails.

Change `&prices[0]` to `&prices[2]`. The second copy writes shelf 2
before the print. The compiler points to that store. Even setting the
initial price on shelf 2 to 16 leaves the conflict. Restore the
reference to shelf 0 or choose a different destination for the copy.
A skipped copy does not write anything.

Run the profile and replay the proof separately from the repository root.

```sh
build/native/tower scaffolding/examples/proofs/stronghold_access/saved_price.tower \
  --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-saved-element \
  scaffolding/examples/proofs/stronghold_access/saved_price.tower > Saved.lean &&
  lean Saved.lean
```

The single-read proof command supports one shared reference to a fully initialized
`usize` array in the top-level program. Use literal indices, the
imported guard and one final read through the unchanged reference.
The proof uses the guard compiled with this program, checks the
pointer bindings and excludes release while the reference is live.
See the [scope of the proof](../../../docs/research/stronghold-proofs-proposal.md#2026-12-24--keeping-an-array-element-through-the-final-read).

### Write after the last read

In [last_use.tower](stronghold_access/last_use.tower), save two
prices from the same allocation. Read the first one, then copy a
different price into that slot. The second reference still works.
After its last read the second price can change too. The program
prints 16 and 24 when allocation succeeds. If allocation fails,
there are no reads, writes, prints or releases.

Try adding `print(*first);` immediately after the copy from 1 to 0.
The earlier write now conflicts with a later read. Put both reads
before the write to make the program safe again. A second name for
the first price would keep it protected until that name's final
read too. A copy skipped by the guard touches neither element.

```sh
program=scaffolding/examples/proofs/stronghold_access/last_use.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-last-use "$program" > LastUse.lean &&
  lean LastUse.lean
```

The `--record-last-use` proof accepts references taken after all the
initialization stores and before the first read or guarded copy.
Use constant indices, unchanged references and a single deferred
release in the successful allocation arm. The proof command checks
the imported guard and both target widths. The compiler infers
the last use without lifetime annotations. Changing the pointer
bindings or returning a borrowed pointer from a helper is outside
this rule.

### Read a price after it changes

In [fresh_price.tower](stronghold_access/fresh_price.tower), read
the price at index zero, replace it with the price at index one,
then take a new reference to index zero. The new reference sees
24. The reference to index one still works throughout. On success
the program prints 16, 24, 24 and 24. A failed allocation prints
nothing and needs no cleanup.

Try replacing the final `print(*updated);` with `print(*first);`.
The output would be identical. The old reference would now be
live across the write, so Stronghold points to the conflicting
assignment. Read through `updated` to see the replacement or copy
the old price before changing it.

```sh
program=scaffolding/examples/proofs/stronghold_access/fresh_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Bindings.lean &&
  lean Bindings.lean
```

The profile infers when each reference is needed. The optional
proof checks the order of saves, copies and reads against the
compiler's slot numbers on both layouts. It covers one fully
initialized array of `usize` values, constant indices, immutable
local references and copies guarded by the checked `can_transfer`.
The original owner releases the array after all uses.

### Pass two elements to a function

[Set a price](stronghold_access/set_price.tower) passes addresses
from one allocation to a private helper. The destination needs
exclusive access during the call. The source can have other readers.
Stronghold infers both from the body.

```tower
fn set_price(destination: usize*, source: usize*): void {
    *destination = *source;
}
```

In `set_price(&prices[0], &prices[1]);`, the last use of the old
reference to element zero precedes the call. Reading element one
through a saved reference afterward is fine. Take a fresh reference
to zero to see the new price. Now use two saved references.

```tower
var last = &prices[2];
set_price(last, updated);
print(*second);
print(*updated);
print(*last);
```

The call writes through `last`. It stays valid, so you can read the
new value through it or use it as the destination again. The source
`updated` stays valid too. On success the complete example prints
16 followed by four lines of 24. Allocation failure skips the block.

Try passing `first` instead of `updated` to the second call. Both
refer to element zero, but the first call wrote it after `first`
was saved. The compiler points to that write even if you never
print element two. You can remove every `print` from the original
example. Passing `updated` still counts as reading element zero,
and passing `first` still fails.

Try `set_price(last, last);` for the second call. Both arguments
would now point to the destination. Or add `var old = &prices[2];`
before that call and replace the last print with `print(*old);`.
Even though `old` and `last` refer to the same price, only `last`
can be used across the write. Read through `old` before the call
or take its address again afterward.

```sh
program=scaffolding/examples/proofs/stronghold_access/set_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > ElementCall.lean &&
  lean ElementCall.lean
```

Use a fully initialized `usize` array, distinct constant indices
and one private copy function. Each argument can be a direct
address or a saved reference. This example needs
no guard import, lifetime annotations or proofs from its author.
The optional replay checks the caller, helper and observed heap
accesses on both layouts. It also supports interleaved conditional
copies using the checked guard. General pointer parameters, returned
references and arbitrary helper bodies remain outside this rule.

### Can a helper change a price and then return it to the caller?

[Restore a price](stronghold_access/return_price.tower) saves the
first price, copies the second into its place and then restores the
saved number. It prints 31, 16 and 31. The second price stays readable.
Change the second argument of `copy_price(first, second)` to `first`
and Stronghold rejects the call. A second name for the first element
would have the same problem.

To check the proof for this example and a [conditional copy](stronghold_access/branch_call.tower),
use the proof tools from the setup above. The first input supplies
the shared rules for reading and releasing an array.

```sh
prices=scaffolding/examples/proofs/stronghold_access
build/proofs/tower-proof-check scaffolding --record-bindings "$prices/last_reader.tower" \
  --admit-arrays "$prices/return_price.tower" "$prices/branch_call.tower" > ArrayCalls.lean &&
  lean ArrayCalls.lean
```

The [exporter](../../tests/proof_lean_admitted.tower) takes the
initializer and private helper from the compiler after Stronghold
accepts the program. The [proof](../../tests/proof_lean_copy_expansion.tower)
checks both target widths and all starting prices that fit those words.
It follows the actual pointer slots, requires different array elements
and checks that the caller can continue after the store. A
[second evaluator](../../tests/proof_lean_copy_execution.tower)
uses the original caller slots and follows just the chosen branch.
For these helpers, after a successful allocation, the proof shows
that both evaluations produce the same output and memory accesses,
preserve the same caller bytes and release the array. The
[borrow schedule](../../tests/proof_lean_copy_sites.tower) identifies
the exact read and write of every reached call. On allocation failure,
the body is skipped and the caller's heap stays unchanged. One extra
check runs the proof with two other allocations still borrowed and
reuses a freed block between them. The proof assumes the compiler
supplied a faithful typed projection. The example author
writes no proof or lifetime annotation. This extra audit runs
separately from an ordinary Stronghold build.

### Does a skipped copy invalidate a reference?

In [guarded changes](stronghold_access/guarded_changes.tower), `current`
points to the second price. The array has three elements, numbered
0 through 2. The guard returns false for source 3, so the assignment
never writes to that second price. The next line can use `current`.

```tower
var current = &prices[1];
if access.can_transfer(3, 3, 1) { prices[1] = prices[3]; }
if *current < 20 { *current = previous; }
```

Change both occurrences of the source index from 3 to 0, keeping
the length at 3. Now the assignment would write through another
reference before the last use of `current`. Stronghold rejects it.
Move the assignment after the last use or take the reference after
the assignment. Changing just the subscript also fails because the
guard must describe the exact copy, even when the guard is false.

The [optional proof](../../tests/proof_lean_guard_entries.tower)
checks the imported function and its arguments on both target widths.
It follows the actual decision when known and checks both arms when
the outcome depends on a price. For each executed access it tracks
the active references and checks the address read from the stack.
With the Lean toolchain configured, run
`ctest --test-dir build/proofs -R '^tower-proof-lean-last-reader$' --output-on-failure`.
The [heap proof](../../tests/proof_lean_guard_heap.tower) checks what
happens when the caller already has live references into other arrays.
Each read gets permission at that instruction, even if an earlier read
used the same address. A successful allocation can reuse a gap between
two borrowed blocks. The new array starts uninitialized, the caller's
blocks and references survive, and the program releases the array once.
If allocation fails, the program skips the body. The proof assumes a
faithful compiler projection, the modeled operations and a conforming
allocator. It covers these examples on both target widths.

### Copy a price without a helper

[Copy a price](stronghold_access/copy_price.tower) uses ordinary
assignments. After initialization, `sale` names the first element
and `regular` names the second.

```tower
var sale = &prices[0];
var regular = &prices[1];
print(*sale);
*sale = *regular;
print(*sale);
*sale = prices[2];
print(*sale);
prices[3] = *sale;
var copy = &prices[3];
print(*copy);
prices[2] = prices[1];
var updated = &prices[2];
print(*updated);
print(*regular);
```

On allocation success the first three lines of output are 16, 24
and 32. The next three are 32, 24 and 24. The first price changes
twice. You can keep using `sale` because both writes go through it.
The second price remains available to every reader.

Try changing `*sale = prices[2];` to `prices[0] = prices[2];`.
That writes through a different name for the same element. Stronghold
points to the write because the next line still reads through
`sale`. Use the original assignment, or finish using `sale` and
take a fresh reference after the write. Try `*sale = *sale;` to
see the diagnostic for overlapping source and destination.

```sh
program=scaffolding/examples/proofs/stronghold_access/copy_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Store.lean &&
  lean Store.lean
```

The compiler checks permissions automatically. The separate proof
checks the actual caller instructions, including the source of
the loaded word and the address used by the store. This rule
covers constant indices in one fully initialized `usize` array
with saved references, a null check and deferred release.

### Copy a reference after a write

[Copy a reference](stronghold_access/copy_reference.tower) starts with
three prices. On allocation success the program prints 55, 55, 37
and 81. Build a current compiler and try it with Stronghold.

```sh
program=scaffolding/examples/proofs/stronghold_access/copy_reference.tower
build/native/tower "$program" --profile stronghold --interpret
```

```tower
var original = &prices[0];
var handle = original;
print(*original);
print(*handle);

*handle = prices[1];
var current = handle;
print(*current);

prices[0] = prices[2];
print(prices[0]);
```

Both names can read the first price. The write through `handle`
ends access through `original`. Try changing `var current = handle;`
to `var current = original;`. Stronghold points to the stale name.
Copy the writer or take a fresh address with `&prices[0]`.
Even writing the same number counts as a write. After the last read
through `current`, the array can update its first element again.

No proof or lifetime annotation is required to compile this example.
Use the rebuilt compiler for the profile check. The Playground runs
ordinary Tower. To inspect the proof separately, run

```sh
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Reference.lean &&
  lean Reference.lean
```

This rule covers new names for constant-index elements of one
initialized, null-checked `usize` array with deferred release.
You can pass the names to a checked transfer helper for distinct
elements. For a conditional write, see [Keep a reference across a
choice](#keep-a-reference-across-a-choice).

### Restore a price through a copied reference

[Restore a price](stronghold_access/restore_price.tower) puts the
first price on sale and then puts it back. On allocation success
it prints 37, 55 and 37.

```tower
var previous = *original;
var sale = *second;
*handle = sale;
print(*handle);

var current = handle;
*current = previous;
print(*current);
print(*second);
```

The number in `previous` stays 55 when the first price changes.
The name `original` can no longer supply a reference after the write
through `handle`. Try changing `var current = handle;` to
`var current = original;`. Stronghold rejects the copy. Even setting
both initial prices to 55 leaves the old reference stale.

You can run the example in the ordinary Playground. With a rebuilt
compiler, run the profile and then inspect the separate proof.

```sh
program=scaffolding/examples/proofs/stronghold_access/restore_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Restore.lean &&
  lean Restore.lean
```

The proof checks which address and saved number each assignment
uses, including the two rows that create each copied reference.
A later read of the second element keeps its own permission
through both writes to the first.

### Keep a reference across a choice

[Choose a price](stronghold_access/choose_price.tower) saves the
first price and chooses a new one. Both paths write through the
same reference. We can still copy that reference afterward.

```tower
var first = &prices[0];
var price = first;
var previous = *first;
if prices[1] < 40 {
    *price = prices[1];
} else {
    *price = prices[2];
}
var current = price;
print(*current);
*current = previous;
print(*current);
```

On successful allocation the example prints 37 and 55. Change 40
to 30 and it prints 81 and 55. Now change just the second write
to `*first = prices[2];`. Stronghold rejects the copy of `price`
after the choice, even with the limit back at 40. On one path
`first` has changed the element and `price` has expired. Either
write through the same name on both paths or take a fresh address
afterward with `var current = &prices[0];`.

The saved number in `previous` stays 55 throughout. Stronghold infers this from the
operations. Try the example in the ordinary Playground. For
the profile check and separate proof use a rebuilt compiler.

```sh
program=scaffolding/examples/proofs/stronghold_access/choose_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Choice.lean &&
  lean Choice.lean
```

The proof checks both paths and the code following the decision.
You can copy a reference before or after a price comparison and
between successive comparisons. Inside an arm you can also
[make a local copy](#copy-a-reference-inside-a-branch).

### Copy a reference inside a branch

[Local offer](stronghold_access/local_offer.tower) gives each
branch its own name for the price. No type or lifetime
annotations are needed.

```tower
var price = &prices[0];
if prices[1] < 40 {
    var offer = price;
    print(*offer);
    *offer = prices[1];
    var updated = offer;
    print(*updated);
} else {
    var other = price;
    *other = prices[2];
    print(*other);
}
print(prices[0]);
```

On successful allocation this prints 55, 37 and 37. Change 40
to 30 and the other path prints 81 twice. In the first branch,
try changing `var updated = offer;` to `var updated = price;`.
The write through `offer` ended the original reference. Copy
the writer or take a fresh address. Stronghold checks that rule
even when the test would always take the other path.

After the choice, use the owner again. Both local names
have left scope, and either write can invalidate `price`.
The final indexed read uses a fresh borrow. Run the ordinary
program in the Playground. To check it with the profile and
replay the proof locally, use the commands above with
`stronghold_access/local_offer.tower`.

### Change a price only if an offer qualifies

[Optional offer](stronghold_access/optional_offer.tower) updates
the first price only when the second price is below 40.

```tower
var price = &prices[0];
var offer = &prices[1];
if *offer < 40 {
    *price = *offer;
}
print(*price);
```

On successful allocation this prints 37. Change 40 to 30 and it
prints the original 55. The final read works on either path. The
only possible writer is `price`, and `offer` reads a different
element. The skipped path has no writes.

Try adding `var earlier = price;` before the test and changing
the final line to `print(*earlier);`. Stronghold rejects the
later read even with the limit set to 30. To keep the original
number, save the value with `var earlier = *price;` and use
`print(earlier);`. To read the current price, use `*price` or
take a fresh address after the test.

Run the example in the Playground. Check the source with
`--profile stronghold` locally. The registered tests
`tower-proof-optional-offer` and `tower-proof-lean-optional-offer`
export and check both target widths. The proof covers this
array program form, including the unchosen path.

### Borrow two prices for a call

[Offer helper](stronghold_access/offer_helper.tower) passes the
destination and source to a private function. If allocation succeeds,
it prints 37. Change 40 to 30 to skip the call and print 55.

```tower
fn copy_price(destination: usize*, source: usize*): void {
    *destination = *source;
}
```

The call borrows the destination for writing and the source for
reading. Try passing `price` twice. The references would overlap,
so Stronghold rejects the call. The example also imports
[can_transfer](stronghold_access/can_transfer.tower). That public
function has its own safety proof. The private copy uses two
statically known indices and needs no call to the public guard.

Run `tower-proof-offer-helper` to export the two target layouts
and `tower-proof-lean-offer-helper` to replay them. The checker
uses the declaration order to distinguish the two functions and
checks the helper body and arguments against the caller's rows.

### Check before borrowing a price

[Guarded offer](stronghold_access/guarded_offer.tower) starts with
three prices, 55, 37 and 12. The imported guard checks that the
source and destination are different and within the array. It allows
the first copy, so the first price becomes 37. The comparison then
applies the discount. The program prints 12.

Try changing the source from 1 to 3 in both the guard and the copy.
The guard returns false. The program leaves the first price at 55,
skips the discount and prints 55. Neither branch reads element 3.

Run `tower-proof-guarded-offer` to export the program and
`tower-proof-lean-guarded-offer` to replay its proof. The proof
checks the guard's actual arguments, the copy and the subsequent
borrowed accesses for both target layouts.

[Guarded sequence](stronghold_access/guarded_sequence.tower)
prints 12, 37 and 12. It saves a value before a copy, checks
another index while a reference is live and makes a final copy
after the last read through that reference.

Change both uses of index 3 in the second transfer to 2. Keep
the array size at 3. The write now runs while `price` still refers
to the destination. Stronghold points to the write. Move
`var price = &prices[0];` below that copy to read the new value
safely. Run `tower-proof-guarded-sequence` and
`tower-proof-lean-guarded-sequence` to export and check the
original program. The proof covers interleaved guards before
and after one comparison. It checks both comparison paths for
every initial price list of the same size that fits the target.
Guards still use constant indices.

### Restore a price after checked copies

[Guarded restore](stronghold_access/guarded_restore.tower) saves the
number 55. It copies 37 over that entry, skips a copy from the
out-of-range index 3, and prints 37. It restores 55 through
`current`, copies the restored price into the last entry and prints
55 twice. The saved number stays valid even when the array changes.

Try changing both source indices in the second transfer from 3 to 2.
That makes the copy run. It would overwrite the entry while
`current` still needs it. Move both `sale` and `current` below that
transfer to read the updated entry instead. The three outputs
are now 12, 55 and 55.

Use `tower-proof-guarded-restore` to export the original program
and `tower-proof-lean-guarded-restore` to replay its proof. Both
target widths check the skipped copy, the saved number, the
reference used for the write and the release of the array.

Try changing the three starting prices to 33, 77 and 19. After
successful allocation the program prints 77, 33 and 33. Change
the last price alone and the output stays the same. The checker
still verifies the store to that element. It also checks that
each printed number came from the right place, even if you set
all three prices to five.

The proof follows any number of calls in the model. Each call can
start with different prices. A failed allocation leaves the caller
unchanged. If a later allocation reuses an address, the previous
reference to that address stays invalid.

### Use the result of one discount in the next comparison

[Guarded changes](stronghold_access/guarded_changes.tower) lists
a price of 55, offers it for 37 and discounts it to 12. The
second comparison sees 12 and restores the listed price. After
successful allocation the program prints 12, 55 and 55.

Try setting the discount to 20. The second comparison asks
whether the price is below 20. It keeps 20 at the boundary and
all three prints show 20. Change the offer to 40 and the first
discount no longer applies. All three prints now show 40.

The write guarded by `can_transfer(3, 3, 1)` never runs. Change
its source to 2 in both the call and the assignment. That would
overwrite the element that `current` will read. Take the address
after the copy to read the new value safely.

The tests `tower-proof-guarded-changes` and
`tower-proof-lean-guarded-changes` check the projected
instructions. They include both comparisons and the original
instructions for the skipped copy.

The second test also follows the bytes of `previous` from the
initial allocation through the first guarded write. For any three
prices that fit the target word, the first copy after a successful
allocation leaves the original first price in `previous`. The first
two array elements now hold the second price. The comparison reads
that price through `sale`. If it is below 40, the first element gets
the third price. Either way `previous` still holds the first price.

The stack check then follows the first print through the updated
reference. It proves that the second comparison reads this same
price after the copy to element one. The skipped transfer changes
only its guard byte. The proof includes an example where unused
space after the array holds a readable number. That space still
belongs to no array element.

For every fitting triple, the first print shows the sale price.
The next two show the original listed price if the sale price is
below 20, or the sale price otherwise. The stack check follows
both arms through the second print, the copy to the last element
and the final print. It checks that the owner releases the same
allocation once. A reference to element zero has the same address
and lacks that permission.

These checks run in the optional proof suite on both target
layouts. The program needs no annotations. The proof covers this
program structure and its input prices. It relies on the
compiler's projection of the instructions and proves properties
of the memory model. It gives no general guarantee for other
Stronghold programs or generated machine code.

The [general cleanup check](../../tests/proof_lean_owner_release.tower)
follows the actual owner and final temporary when slot numbers
change. It checks the copied address and permission to free the
array. An extra local moves the last temporary from 62 to 64.

The [stack write check](../../tests/proof_lean_owner_release.tower)
reads the destinations of both arms, even when a test skips one.
After a successful allocation it checks the alias, branch flag
and initializer writes against the actual slot layout. From any
starting stack bytes, these writes preserve the owner and leave
the cleanup temporary untouched. The general proof still needs
a connection from the remaining body operations to those checked
destinations.

The [allocation proof](../../tests/proof_lean_owner_allocation.tower)
starts with the allocator's result. It writes the result slot,
reads that slot to set the owner and follows the actual branch.
On failure the body and release are skipped. Later slots keep
their original bytes. On success the body sees the checked stack
and initialization preserves the owner. Both outcomes hold for
any initial stack contents and all fitting price triples. This
uses the modeled allocator and a separate stack and heap.

The [complete example proof](../../tests/proof_lean_owner_close.tower)
runs the body on the bytes produced by that same initialization.
If the second price comparison triggers a restore, the proof
reads the first saved value after copying its destination address.
Otherwise it skips both moves. In either case the release reads
the original allocation address. For this particular program,
the output, changes to the heap and checked permissions agree
on both target widths. The proof is separate from compilation
and does not establish safety for arbitrary array programs.

When the example saves `*listed`, the [read proof](../../tests/proof_lean_owner_allocation.tower)
uses the address in the actual reference slot. It checks that
all the bytes are present, the read is allowed and the saved
number reaches its own slot. The following helper changes the
array, and the proof shows the saved number still has its old
value. The example needs no lifetime annotation or proof text.

Try changing the first saved index and the two arguments of the
first copy. Keep the copy in bounds with distinct source and
destination indices, and update its assignment to match. Run
`tower-proof-check scaffolding --record-bindings SOURCE` on the
edited file. Look for `OwnerLayout.followsBoth` in the axiom audit.
The [transfer proof](../../tests/proof_lean_owner_transfer.tower)
checks the saved read and the first taken copy for both target
widths, including when the copy overwrites the element you saved.
Now look for `OwnerLayout.inspectBoth` too. The
[comparison proof](../../tests/proof_lean_owner_comparison.tower)
checks the next direct test through the first reference or
a chain of copies of it. For example, try replacing the sale
binding with these three lines.

```tower
var raw = &prices[0];
var budget = raw;
var sale = budget;
```

The test reads 37 from the updated array while the saved
price stays 55. Both target widths check the value and the
branch flag for every fitting list of the same length. When
the true arm copies through these two references and the
false arm is empty, look for `OwnerLayout.updatesBoth` and
`OwnerLayout.joinedBoth`. The [assignment proof](../../tests/proof_lean_owner_update.tower)
checks that the taken branch reads 12 and writes it into the
sale price in this example. Try changing 37 to 40. Now the
assignment is skipped and the sale price stays 40. The
[join proof](../../tests/proof_lean_owner_join.tower) matches
the actual accesses to the permissions of the selected path.
When the very next statement prints through the same
reference, `OwnerLayout.displayBoth` connects its output
to the update. The [print proof](../../tests/proof_lean_owner_display.tower)
checks the borrowed read on either path. Printing the discount
instead can give the same answer here. It does not give the same
proof about the sale price.

There is a separate check for the rest of the stack.
`OwnerLayout.anyPricesBoth` checks the [source of each operand](../../tests/proof_lean_owner_stack_flow.tower)
on every modeled path for fitting prices of this length. A skipped
write cannot initialize a slot. Changing unrelated initial stack
bytes cannot change an operand read given the same path and
writes.

The [execution proof](../../tests/proof_lean_owner_run_execution.tower)
then derives the branch choices and writes from the operands. For
the single array, `OwnerLayout.freshResultBoth` proves that changing
any initial stack bytes cannot change the optional result. A checked
stop is possible in this model. The [example proof](../../tests/proof_lean_owner_run_example.tower)
also proves success on both widths for the original prices and the
two boundary inputs. The original prints 12, 55, 55. Replacing 37 with
40 prints 40 three times. Replacing 12 with 20 instead prints 20 three
times. Each successful execution [releases the array exactly once](../../tests/proof_lean_owner_run_history.tower).

To check your own variation, use the proof build above and point the
exporter at your source. Keep any imported helpers beside it.

```sh
source=scaffolding/examples/proofs/stronghold_access/guarded_changes.tower
build/proofs/tower-proof-check "$PWD/scaffolding" --record-bindings "$PWD/$source" > build/proofs/Prices.lean &&
  lean build/proofs/Prices.lean
```

For a supported forward body, look for [`OwnerLayout.executeBoth`](../../tests/proof_lean_owner_body.tower)
in the axiom report. It applies the same check to both recorded layouts
and the original instructions. For one supplied live array, the model
checks each operand's type and source before use. Each completed access
is aligned and in bounds. A checked stop leaves earlier output and memory
intact, but it can leave the array live. The theorem alone does not
guarantee success or a particular printed price. The ordinary Stronghold
build does not run this proof. Translation from typed Foundation to the
model remains trusted.

For a guarded body with multiple comparisons, also look for
[`Initializer.executeBothFrames`](../../tests/proof_lean_owner_initializer.tower).
The exporter [reads the typed initializer again](../../tests/proof_lean_owner_foundation.tower).
The kernel recovers the instructions from that structured record and
checks their agreement with the first export. Try changing only
`*sale < 40` to `*sale < 37` in a copy. The two programs have identical
slot layouts. At equality the first assignment is skipped, and all
three outputs become 37. An export that keeps the old comparison and
its matching test fails agreement with the edited initializer.

Look for [`Initializer.preserveBoth`](../../tests/proof_lean_owner_operands.tower)
to check the values read along each path. Supply a non-null, aligned
allocation of the requested size within the target address space.
Any previous stack contents are allowed. For the guarded array model
each pointer operand denotes a cell in that live array, each word fits
its slot and every branch reads zero or one. Both branch edges must
leave a path to cleanup. Every normal exit releases the array once.
A checked stop can still report an invalid access, a failed guard
call or an unsupported helper. This theorem assumes one allocation.
It does not cover pointer identity across a second allocation.

For a supported body without private helpers, look for
[`Initializer.finishes32` and `Initializer.finishes64`](../../tests/proof_lean_owner_relocation.tower).
The kernel checks the program's own guard and output at one reference
address (4194304) on a zeroed stack. It proves the same output for
every valid allocation address and every initial stack. Moving the
array preserves each pointer's element index. A number stays unchanged
even if it happens to equal the original address. Each execution
completes without a checked stop and releases the array once. For
example, the guard skips the read of element three in a three-element
array. The proof assumes successful allocation of one isolated array.

To vary the starting prices, see
[`Initializer.checkedPrices32` and `Initializer.checkedPrices64`](../../tests/proof_lean_owner_prices.tower).
Replace any or all initial prices with values that fit the target word.
Keep the same number of cells. A new price can change which assignment
runs. The proof still covers the operand types and initialized reads
on the path taken, and one release on normal exit. It allows a checked
stop. It makes no prediction about the new output.

For the example's actual guard, [the stronger
result](../../tests/proof_lean_owner_cells.tower) proves that these
edits finish and release the array exactly once. No expected output
is required. The checker follows both arms of a price comparison.
It can skip an arm only when it knows the guard result, so the
out-of-range read behind the false guard is safe. A second write
to the same cell cannot initialize its neighbor. This extra check
currently applies to the direct guard and one array.

The [guard proof](../../tests/proof_lean_owner_guard_sites.tower)
checks that the call names the right function and supplies the
length and indices of the copy that follows. It reads the returned
bit from the caller's stack. A false result skips exactly five
instructions. A true result enters the copy with live, in-bounds
source and destination words whose byte ranges do not overlap.
This result concerns the selected branch and its addresses.

The [copy proof](../../tests/proof_lean_owner_copied_words.tower)
follows the source word through the caller's stack slots to the
destination store. At the next statement, the source still holds
that word and every byte outside the destination is unchanged.
When the guard returns false, the array stays unchanged. This
applies to each reached copy, including copies of earlier results.

The [allocation proof](../../tests/proof_lean_owner_object.tower)
starts with a successful allocator event for a nonempty array of
the declared length and word type. It follows the scalar accesses
of the executed body and its final release. Objects already live
in the caller keep their bytes, including padding. Reusing the
same address cannot make the previous identity usable again.
This is a sequential model. It assumes the exported declarations
and instructions faithfully describe the selected typed program.

[The combined check](../../tests/proof_lean_owner_placement.tower)
selects the checked guard by word size. For any pair of records
passing this check, the model computes the allocation size, finds
the first fit and takes the actual null branch if the request
would exceed 256 MiB. The null branch runs no user statements.
On success the object is initialized before reads and released
once. The caller starts with a valid, idle heap, word-aligned
blocks and end address, and zero logical lengths on free blocks.
The proof covers these two outcomes for every fitting set of
initial values in the checked example. Ordinary profile builds
still rely on the compiler's checks without replaying this proof.

[The call sequence check](../../tests/proof_lean_owner_calls.tower)
accepts a finite list of these projected array programs at one
word width. Each invocation starts with independent stack bytes
and the previous call's actual heap. At every heap step there is
a unique state for that prefix. Each byte loaded from the array comes from
the latest covering write in the same invocation and allocation.
This applies even when the address and values match an earlier
call. The guard and single-owner restrictions above still apply.
The check does not cover recursion between these bodies or
concurrent use of their arrays.

The proof also runs an evaluator called `runAdmitted`. It takes the
two records for each invocation and the initial stacks. It computes
the per-call output, ordered heap actions and final machine without
any of these as inputs. Every accepted list has a result. Every
execution under the model's `CallsMade` rules agrees with that result.
In one example two calls receive address 32 in succession. Each
prints 12, 55, 55 and releases its own allocation. A failed allocation
leaves the caller unchanged and contributes an empty output list.
This extra check still relies on the compiler to supply the right
programs and on the caller to specify which invocations to check.

For [guarded changes](stronghold_access/guarded_changes.tower),
the [startup check](../../tests/proof_lean_owner_startup.tower)
derives the invocation from the projected top-level program.
It requires one owner scope. The four calls to `can_transfer`
are part of that scope. The export itself contributes no extra
invocation. Omitting the owner, running it twice, or substituting
another body fails the check even if the printed values agree.

`Startup.runs` proves that every accepted startup has a result
from the initial machine for arbitrary stack contents. It inherits
the operand, lifetime and byte guarantees above. The check covers
both alternatives of each comparison when looking for references
to absent private helpers. It also checks the aligned space for
all twelve guard slots above the owner's frame.

Which function runs matters. A guard could compare the source
with the length where it should compare it with the destination.
It would still have the right signature and could print the same
three prices. The [declaration reader](../../tests/proof_lean_owner_foundation.tower)
records the imported function from the typed program's table.
The checker and evaluator both use the code reconstructed from
that declaration. The [proof](../../tests/proof_lean_owner_import.tower)
matches its parameters, locals, instructions and public signature
to the scalar check, including the two early returns. It accounts
for the scalar reader visiting the parameters in reverse order.

The [call check](../../tests/proof_lean_owner_live_owner.tower)
also verifies the result slot, space for the callee and the width
of each argument at every call site. `LiveCertificate.certified`
relates the result of startup to calls reached in that execution.
On successful allocation, the proof uses the initialized header
and the writes that actually happened. Skipping a copy leaves its
temporary slots uninitialized.

The [guard](../../tests/proof_lean_owner_live_guard.tower) runs on
the same stack as the owner. It returns true exactly when both
indices are in bounds and distinct. The caller reads the returned
byte at the checked address. A true result copies one element and
preserves the others. A false result leaves the array unchanged.
Both paths resume the same owner, which eventually releases the
allocation. If allocation fails, no call runs. The two projections
also pass this check for any initial prices that fit their element
width and preserve the array length.

The program saves `current = &prices[1]` before its third
guard. [The returned pointer proof](../../tests/proof_lean_owner_returned.tower)
checks the caller's bytes against the heap at every reached guard.
The owner still points to the start of the allocation. Each
initialized pointer retains its value and designates a complete,
aligned cell in that same live block. A read of a given word passes
the heap check exactly when the cell contains that word. Once
the array is freed, no later read or write under its old identity
can pass, even if the same address is reused. Look for
`ReturnedOwner.certified`, `ReturnedOwner.both` and
`ReturnedOwner.revised` in the replay. These results say which
bytes a pointer designates. Exclusive permission to modify those
bytes through an alias is a separate obligation.

To check which reference each indirect access uses, add
`--check-loans` after the file name. For example, run

```sh
source=scaffolding/examples/proofs/stronghold_access/guarded_changes.tower
build/proofs/tower-proof-check "$PWD/scaffolding" --record-bindings "$PWD/$source" --check-loans > build/proofs/Loans.lean &&
  lean build/proofs/Loans.lean
```

Read the axiom report for [`Covered.certified` and
`Covered.revised`](../../tests/proof_lean_owner_covered.tower).
The proof traces each indirect load and store back to taking an
element's address, possibly through copies. It checks the [pointer
bytes and the next heap operation](../../tests/proof_lean_owner_loan_slot.tower)
in the same execution. If a guard permits a transfer to an element,
an [older reference](../../tests/proof_lean_owner_prior_loan.tower)
to it cannot be used later, even to make another copy. Equal prices
do not change that rule. Take a fresh address after the transfer.
A skipped transfer leaves earlier references intact.

For writes through a saved reference,
[`WriteLoan.certified` and `WriteLoan.revised`](../../tests/proof_lean_owner_write_loan.tower)
follow the last move into the pointer operand of each reached
store. The reference that supplied it can be used again. No other
older reference to that element may be used afterward. Taking a
fresh address works.

For a write directly through an address, there is no lending slot.
[`DirectLoan.certified` and `DirectLoan.revised`](../../tests/proof_lean_owner_direct_loan.tower)
exclude later uses of earlier references to the element after a
direct write that actually runs. The proof covers every fitting
vector of the declared length at both target widths. On this example,
`--guarded-example` also checks that both stores through saved
references are reached. Reading through the older alias instead
preserves the three printed prices but fails the write check.

For a write through a copy, the two pointer variables can refer
to the same element. Their own storage must be separate.
[`TypedLoan.certified` and `TypedLoan.revised`](../../tests/proof_lean_owner_write_bytes.tower)
prove this for the two declared locals. At the write, both
slots hold a pointer of the expected width and decode to the
same live address. `Lender.certified` shows that the code actually
initialized the source slot on the path taken, even if it is
never read again. `WriteBytes.certified` checks the byte ranges
of earlier references used later. Disjoint ranges rule out a
conflict. A read still needs a live, initialized element.

How do we know a saved reference is still current when we use it?
The [write rule](../../tests/proof_lean_owner_store_version.tower)
gives each element a new version at every write, even when the bits
stay the same. Taking an address remembers the current version.
Copying a reference preserves the version it remembers. A write
through a copy updates the supplying reference. Other references
to the same element can stay in memory if nobody uses them again.
A write to a different element leaves those versions alone.

[`UntilUse.certified`](../../tests/proof_lean_owner_until_use.tower)
reconstructs that history on every path reached by an initializer
passing `UntilUse.approve`. Every use of a saved reference has the
current version. At a dereference the proof connects that same slot
to the actual heap access. `UntilUse.revised` covers every fitting
list of prices of the example's declared length on both layouts.
The proof uses mathematical counters. The program stores none.

The extra condition in `UntilUse.approve` tracks the source of a
store's pointer separately for each slot. An intervening move of
the price is fine. After a branch, jump or write the check needs a
new address or copy to establish the link again. This conservative
condition belongs to proof replay. It leaves ordinary compilation
and the Stronghold build profile unchanged.

Can a version wrap around and make an old reference look current?
[`VersionWidth.certified`](../../tests/proof_lean_owner_version_width.tower)
rules that out when the encoded program length fits in the counter.
Each store advances the version by at most the number of words the
instruction consumes. Skipping an arm spends no versions.
`VersionWidth.revised` proves that every fitting price list of the
declared length leaves exactly 276 words in each example projection.
Both 32-bit and 64-bit comparisons agree with the mathematical ones.

What if only one branch writes? The checker must consider both.
[`BranchWords.bothPaths`](../../tests/proof_lean_owner_branch_words.tower)
proves the bounded writer tags and join give the same permission
answer as checking the continuation separately on both paths.
This covers direct arms with inherited references, provided the
reference table fits, each slot has storage and the next branch
stamp and row fit. The two small counterexamples in
`BranchWords.overflow` show how wraparound could invalidate that
answer. The compiler's Foundation positions, list of touched
elements and branch-local bindings still need a correspondence
proof.

This replay of successive comparisons requires a guarded
transfer without a separate copy helper. It considers both arms of
a comparison and can reject a program whose only conflict is on an
unreachable arm.

Exporting text alone gives no guarantee. Check the generated proof
with the kernel.

These results belong to the optional proof replay. They cover one
sequential initializer with the specified guard. The proof relates
two evaluators at each call. It still trusts the compiler to map
declarations to the right entities and the readers to capture
the typed program faithfully. Arbitrary entry points, alternative
implementations of the guard, private callees and concurrent access
remain outside the theorem.

If you change which reference the test reads, check the
exported theorem names again to see how far the proof goes.

### Check a reference after one comparison

In [branch price](stronghold_access/branch_price.tower), `first` and
`same` point to the same element. Only `first` writes to it. After
the comparison, `*first` is safe whichever path ran. Change that
last read to `*same` and the checker rejects the program, even if
you lower the sale limit so the write never runs. To read the
current price, keep `*first` or take a fresh `&prices[0]` after
the comparison.

```sh
source=scaffolding/examples/proofs/stronghold_access/branch_price.tower
build/proofs/tower-proof-check "$PWD/scaffolding" --record-bindings "$PWD/$source" --check-loans > build/proofs/Branch.lean &&
  lean build/proofs/Branch.lean
```

Try [a private copy helper](stronghold_access/offer_helper.tower)
or [a reference created inside the branch](stronghold_access/branch_call.tower)
with the same command. Look for
[`ForAnyInput.projected`](../../tests/proof_lean_fork_inputs.tower)
in the axiom report. It keeps each target's actual slots, helper,
comparison and instructions fixed and covers every fitting list of
initial values of the same length. The proof checks the permissions
on both paths and the byte sources of loads under the model's layout
and allocation conditions. The caller proof assumes a valid starting
heap and handles allocation failure separately.

To see which references you can still read, look for `input32Access`
and `input64Access` in `Branch.lean`. Each entry gives the local slot,
the array index and whether the reference is still current. In this
example the entry `⟨2,0,false⟩` marks `same` as stale even if the sale
writes the original price. The entry `⟨3,1,true⟩` keeps `second` current.

[`ActualAccess.recorded`](../../tests/proof_lean_observed_join.tower)
checks the compiler's full list against a separate calculation that
starts each arm with the permissions from before the comparison.
It includes stale and unused references, and excludes names created
inside the arms. `ObservedJoin.recorded` checks which elements the
compiler visited, in order, and which name it renewed for each.

To see which write renewed `first`, look for `input32Stamps`. In
[branch price](stronghold_access/branch_price.tower) the row starts
with `⟨0,21,21`. Element zero and the renewed reference both carry
the position of the `if` in the typed array body. The four remaining
fields describe temporary writer and reader state. A zero in the
third field means no reference was renewed. The reader fields also
read as zero when there is no reader table.

Try replacing `defer free(prices);` with `free(prices);` just after
the last print inside the allocation check. Run the same proof command.
The position drops to 20 because the initial empty block disappears.
The permissions stay the same.
[`PhysicalPosition.captured`](../../tests/proof_lean_physical_position.tower)
checks both versions against the original instructions, including
skipped guards. It checks the position even when neither arm writes.

Which of two names can still be used? On element zero of
[branch price](stronghold_access/branch_price.tower), the final
`3` in the join row `⟨0,3,0,3⟩` means slot 1 (`first`).
The writer tag adds two to distinguish a named write from no write
or a direct write. Slot 2 (`same`) cannot also be current.
[`RenewedAccess.projected`](../../tests/proof_lean_physical_position.tower)
checks both directions. A renewed slot must refer to this element
and have permission. If an earlier name for this element is used
anywhere in an accepted continuation, it must be the renewed one.
This rule applies to elements written on at least one path. Two
names can still read an untouched price.

`Immediate.lastUse` connects that bit to the loan rules. If the last
thing you do after the comparison is read or write that element through
the saved name, both paths must allow it. Later reads can still rule
out a write. For example, two names may both be current now, yet
writing through one would invalidate a later read through the other.

[`Continuation.allTails`](../../tests/proof_lean_continuation.tower)
covers any finite sequence of modeled reference bindings, reads and
writes after the comparison. It starts with the reported permissions
and the earlier bindings. The answer agrees with applying the loan
rules separately to both complete paths. `Continuation.tails` checks
the example's actual sequence on both target widths. For instance,
you can read through `same` before a write through `first` while
both are current. A read through `same` after that write needs a
fresh binding. A name made inside one arm cannot escape it.

These extra proofs cover a single comparison and rely on the compiler
reporting its instructions and observations faithfully.

[`BoundedAdmission.equivalent`](../../tests/proof_lean_bounded_admission.tower)
relates acceptance and rejection to the original loan rule and the
space needed for its version counters. The [sparse join](../../tests/proof_lean_touched_join.tower)
updates only elements written by either arm. Arms that introduce
new bindings in the visit list use separate scans, close both
scopes and check the shared continuation.

Try [local_offer](stronghold_access/local_offer.tower) to see a copy
made inside a branch. Every new reference needs a first use in that
branch. A write through that name counts as its first use. Reading
one name twice cannot discharge a second name's pending use.
[`PendingUses.bothLayouts`](../../tests/proof_lean_fork_pending.tower)
checks each arm's pending counts. Under the independent permission
rule and space bound, the counters finish at zero exactly when every
explicit binding gets a timely first use. Grouped local reads have
their own use checks.

The same replay checks when a copied reference expires. In
[`local_offer`](stronghold_access/local_offer.tower), replace
`var updated = offer;` with `var updated = price;`. The write through
`offer` has ended the old reference to that element. Copy the writing
reference or take a fresh address after the write. Even a store of
the same price ends the old reference.

[`CheckedCounters.equalDecision`](../../tests/proof_lean_checked_counters.tower)
proves that starting the write counters late gives the same loan
decision on accepted and rejected inputs. The checker keeps the
identity of earlier writers. It starts counting by the first explicit
local binding. A later write changes the element's count and renews
only the writing name. The [bound](../../tests/proof_lean_arm_stamps.tower)
uses the physical frame to exclude wrap across both arms, even when
the second arm [inherits the first arm's counts](../../tests/proof_lean_live_counters.tower).

The same check also covers a local that writes through its own
reference. The compiler [lists the elements it wrote](../../tests/proof_lean_forward_log.tower)
in the order it first encountered them. Both branches may write the
same element. Its index occurs once and [clearing that list](../../tests/proof_lean_cleared_tables.tower)
resets the writer tables and counts. [LocalTags.inputs](../../tests/proof_lean_local_tags.tower)
checks that a writer's slot fits, a local write cannot look like no
write, and the versions from that list let the checker continue on
both target widths.

The [growth proof](../../tests/proof_lean_log_growth.tower) follows the
list through allocation and reuse. The first eight changes can fill
the initial buffer. A ninth may need a larger one. Each copied entry
keeps its index, including when the first write came from an arm the
program never executes. The proof bounds the byte counts and checks
that the stored indices fit on the target and on a 64-bit host.
The [byte proof](../../tests/proof_lean_writer_relocate.tower)
checks that copying the live prefix and appending a word gives
the same list when decoded. Try the one-byte-short copy in
`Relocate.controls`. The missing byte has the expected value zero,
but the checker cannot read the word because that byte was never
initialized. Resetting the list length after the join keeps its
allocation. The next scan reads only the new list.

The checker walks the list once when the branches meet. It saves the
writer tags before clearing each entry. Losing those tags can leave
the writing reference stale. Skipping an entry can let an old
reference pass. The [loop proof](../../tests/proof_lean_writer_walk.tower)
follows the stored indices through the last live entry and checks the
references available to the rest of the program.

The [field proof](../../tests/proof_lean_writer_fields.tower) bounds
each word the modeled loop touches, including a local writer's slot
after its name goes out of scope. It assumes live, aligned buffers of
the sizes derived from the checked program. The [proof driver](../../tests/proof_check.tower)
checks the corresponding sizes, alignments and offsets at compile time.

What if the table fits but the bookkeeping before it does not?
The [size check](../../tests/proof_lean_writer_header.tower) accounts
for all four header words and the allocator's extra word of headroom.
The [initialization proof](../../tests/proof_lean_writer_initialize.tower)
tracks every byte the checker clears on first allocation. In the
model an unused byte beyond the table stays unreadable. Reusing the
same address for a new allocation cannot revive an old reference
when the allocation has a fresh identity.

If the list needs to grow, the checker reserves space for the new
buffer while the old one is still live. The [reservation proof](../../tests/proof_lean_writer_rollback.tower)
checks every growth point in the modeled list. On allocation failure
the old storage and live reservations survive. Returning the new
reservation twice fails. A retry can use the same slot with a new
generation. Even a copy of the old receipt cannot release that grant.
On success, the [handoff proof](../../tests/proof_lean_writer_replace.tower)
checks that the old reservation is released and only the new one
owns the list. At each append and on failure, disposal leaves the
other active reservations intact. This assumes a valid serial
budget, a free slot when supplied, and no concurrent ledger changes.
The byte proof also applies to a standalone list without a budget.
Both rely on the host providing fresh, disjoint, aligned storage
and implementing the modeled copy and release operations.

For a guarded transfer, the arithmetic
bound covers the visits left after the guard checks reconstruct
the selected rows. The proof still trusts the projection from typed
Foundation, the allocator's lifetime and identity guarantees and the
correspondence of physical positions to the model's logical counters.
Use the proof replay to check the result.
A successful profile build alone gives no kernel certificate.

### Read prices by index

[Read prices](stronghold_access/read_price.tower) needs no saved
pointers, helpers, annotations or proofs. An indexed read borrows
the element just long enough to print the value.

```tower
print(prices[0]);
prices[0] = prices[1];
print(prices[0]);
prices[1] = prices[2];
print(prices[0]);
print(prices[1]);
```

On successful allocation this prints 16, 24, 24 and 32. Copying
a value does not keep the two elements linked. Changing the second
price leaves the first at 24. A failed allocation skips the body.

Try `print(prices[3]);`. A three-element array ends at index 2.
For a different mistake, save `var old = &prices[0];` before the
first copy, then add `print(*old);` at the end. Printing through
the array in between does not make `old` safe to use again.
Either finish using it before the copy or borrow the new value
afterward.

```sh
program=scaffolding/examples/proofs/stronghold_access/read_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > ReadPrice.lean &&
  lean ReadPrice.lean
```

The compiler runs the program after static checks. The
optional proof checks the projected array accesses, printed words
and cleanup on both target widths. This rule uses constant indices
in one initialized, scoped array of machine words.

### Read a saved price

[Read a saved price](stronghold_access/read_saved.tower) keeps the
address of one initialized element and prints the value through it.

```tower
var regular = &prices[0];
print(*regular);
```

The first line saves the address. The second line reads 16 on
successful allocation. No copy function or guard import is needed.
Try adding `var other = &prices[0];` before the print and
`print(*other);` after it. Both names can read the same element.
Inserting `prices[0] = prices[1];` between those prints makes the
second read invalid. Finish reading before the write or take a
fresh reference afterward.

```sh
program=scaffolding/examples/proofs/stronghold_access/read_saved.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > SavedRead.lean &&
  lean SavedRead.lean
```

The proof follows the address from the original array through
the two temporaries to the saved name. Each successful read must
use its own load result. The null arm has no memory accesses.

### Compare an array element where you use it

[Cap a price](stronghold_access/capped_price.tower) starts with a
regular price of 31, an offer of 16 and a cap of 25. The comparison
reads one element. You can write to the array immediately afterward.

```tower
if prices[1] < 20 {
    prices[0] = prices[1];
} else {
    print(prices[0]);
}
```

The next decision reads `prices[0]`. With the original offer, it
sees the new price and prints 16. Change the offer to 22. The first
decision prints 31 and the second applies the cap and prints 25.
Try reading `prices[3]` in that second test. The compiler points to
the invalid access before either branch can print.

The proof exporter follows the actual load into each comparison,
even when you never take a reference by name. With the proof
build enabled, run `ctest -R 'tower-proof-(lean-)?capped-price$'`
in the build directory. The first test exports both widths. The
second checks the proof, including the effect of the first decision
on the bytes read at the second.

The replay proves more than the result for 31, 16 and 25. For any
three starting numbers that fit in a `usize`, the same comparisons,
assignments and cleanup are safe in the model. This includes values
that change which branch runs. The proof checks the exact numbers
in the initialization instructions. A record for 31 cannot be used
for 32, even if the offer would overwrite either value. To replay
a different run, edit the numbers in the program and export it
again. The threshold, indices and array length stay fixed in this
theorem.

Try making both the regular price and the offer 16. The answer
stays 16, but the assignment still writes a new price. The proof
follows that write for every byte the second comparison reads.
It also checks which allocation owns those bytes and that the
allocation is still live. Reusing a freed address would give the
new array a different identity. A fresh allocation needs its own
initialization before the first read.

### Use a reference after a conditional write

[Change a price](stronghold_access/branch_price.tower) starts with
16 and 31. Both `first` and `same` point to the first price. Each
branch uses just the reference it needs.

```tower
if sale < 40 {
    *first = sale;
} else {
    print(*same);
}
print(*first);
print(*second);
```

On successful allocation the last two lines print 31 twice. Change
the limit to 20 and the program prints 16, 16, 31. Try replacing the
first print **after** the branch with `print(*same);`. Stronghold
rejects the change even with the lower limit. One path writes
through `first`, so the older reference `same` cannot be used there.
Keep using `first` or take a new address after the branch. If both
paths write through different names, take a new address.

[Choose the sale price for a label](stronghold_access/sale_label.tower)
compares the price right where you need it.

```tower
var offer = &prices[1];
if prices[1] < 20 {
    var label = &prices[0];
    var old_label = prices[0];
    *label = *offer;
    print(old_label);
    print(prices[0]);
} else {
    var backup = &prices[0];
    *backup = prices[2];
    print(prices[0]);
}
```

Try `if *offer < 20 {` to read through the reference instead. The
comparison reads the price once. You can change that price in the
branch. If you need the old number later, save it in a variable
before the test.

The first branch copies through a name. The second copies by index.
Each reads a different element from the one it writes. Both leave
the offer available. After the branch the example takes the address
of the first element again and prints the new price and the offer.
The first branch saves 24 in `old_label`. The read ends at that
assignment. After the write, you see 24 from the copy and 16 from
the updated element. The last two prints both show 16. Change the
limit to 15 to see 12, 12 and 16. The copy belongs to its branch.
To use the old price after either path, save it before the comparison.

Try the same update with two identical prices. Set `prices[0] = 16;`
and add these lines immediately after `var offer = &prices[1];`.

```tower
var first = &prices[0];
print(*first);
print(*first);
```

Both reads are fine. The second print is the last use of `first`,
so the branch can update that element through another reference.
Now add `print(*first);` after `var current = &prices[0];`. Stronghold
rejects this use even when the update writes 16 over 16. A borrow
protects the element during those reads, even if the number stays
the same. Use `*current` for the updated price or save a copy of
the number before the branch. Try the limit of 15 as well.

Try `*backup = prices[0];`. Even at the original limit, Stronghold
catches the overlapping read and write. Choose a different source
or save the number before taking the destination address.

```sh
program=scaffolding/examples/proofs/stronghold_access/sale_label.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Label.lean &&
  lean Label.lean
```

[Try a proposed price](stronghold_access/trial_price.tower)
writes by index. The shop keeps the original price as a number
and borrows the proposed price from a different element.

```tower
var display = &prices[0];
var offer = &prices[1];
var original = *display;
var proposed = *offer;
if proposed < 40 {
    prices[0] = *offer;
    print(original);
    print(prices[0]);
    prices[1] = original;
} else {
    prices[0] = prices[2];
    print(original);
    print(prices[0]);
}
var current = &prices[0];
```

Use `current` to read the new price. The indexed write ended
`display`, even if the price stayed the same. The saved number
`original` is still yours. No path writes the third element, so
the example keeps a reference to it across both comparisons.

The first two lines show the old and new prices. The second decision
prints the price before and after restoring the backup. With a
successful allocation the output is 16, 31, 31, 16, 16, 16, 45.
Change 31 to 41 to see the old price of 16 followed by five 45s.

Try `print(*display);` in place of `print(original);`. Stronghold
catches the stale reference even in the branch you did not take.
Restore the saved number to run the proof. The proof traces each
saved print to the earlier load that supplied the word. It also
checks that displaying the word makes no new array access and
does not release any pending reference.

```sh
program=scaffolding/examples/proofs/stronghold_access/trial_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Trial.lean &&
  lean Trial.lean
```

[Copy in a helper](stronghold_access/branch_call.tower) takes two
addresses inside a branch. The helper writes through the first one
and reads through the second.

```tower
var offer = &prices[1];
var original = &prices[0];
print(*original);
copy_price(original, offer);
print(*original);
print(*offer);
```

The three prints show 16, 31 and 31. The name `original` points at
the first element even after its value changes. The helper can also
write through this name before its first read. The source `offer`
stays readable because it points at a different element.

After the branch, take a fresh address to read the first price.
The old name `first` is still usable on the other path, where the
helper never ran. Stronghold checks both paths, so it rejects
`print(*first);` after the branch. Try this even with a limit of
20, which skips the copy. With the fresh address you get 16, 16
and 31 at that limit, or 16 followed by four 31s at the original
limit. These examples assume allocation succeeds.

Try changing the destination in the call to `second`. Both arguments
then point to the same price. Give the helper a different destination
or copy the value into a number first.

```sh
program=scaffolding/examples/proofs/stronghold_access/branch_call.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Offer.lean &&
  lean Offer.lean
```

[Check the new price](stronghold_access/price_changes.tower) saves the
old number, makes the conditional copy, then tests the price it reads
back. The condition `if *second < 40 {` reads the offer directly.
The helper reads through `second` while `offer` points at that same
price. In the first branch, `old_price` keeps the number read
through `original` before the call. The second comparison takes fresh
references. Its restore branch saves the number about to change.

```tower
var listed = &prices[0];
var other = &prices[1];
print(*first);
var displayed = *listed;
*listed = previous;
print(displayed);
print(*listed);
print(*other);
```

The restore changes what you read through `listed` from 31 to 16.
The saved `displayed` stays 31. Writing through `listed` ends the
borrow through `first`. Try moving
`print(*first);` below the assignment. The compiler will report the
conflict even when the other branch runs. The second element still
holds 31, so you can use `other` after the write.

An extra comparison that leaves both prices alone cannot make
`first` current again. Take a fresh address, as `final_price` does.
[The proof for successive comparisons](../../tests/proof_lean_repeated.tower)
checks every interval of branches. A reference used after that
interval must have been current at its start and survived both arms
of each comparison. This also covers names created while preparing
the first test in the interval. The proof separately checks the
version at a load, including a read used to decide which arm to take.
Comparing the saved number `current` does not read the array again.

To see why a reference stops working, look for `input32Versions`
or `input64Versions` in the proof below. Each comparison lists the
reference slot, element index, version saved by the reference and
current version of the element. In this program `first` goes from
`(1,0,22,22)` to `(1,0,22,28)`. The last two numbers differ after
the restore. The reference to the other element keeps its two zeros
even though the comparison wrote to the same array. You never need
to write these numbers in the program.

With the original limits the first branch prints 16 and 31. The
restore branch prints 31, 31, 16 and 31. The last three numbers
are 31, 16 and 31. Change 25 to 40 to keep the new price. Or lower
the first limit to 20 to skip the copy and see 16, 16, 16, 16, 31.

```sh
program=scaffolding/examples/proofs/stronghold_access/price_changes.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Prices.lean &&
  lean Prices.lean
```

The checked build tracks references on both paths at every decision.
The optional proof checks the projected Foundation on 32-bit and
64-bit layouts. It covers every branch choice for permissions and
compares the recorded decisions, prints and memory events with the
model. These examples use one scoped array of initialized machine
words and successive comparisons of saved numbers against constants.
Branches can read and write through existing names and call the
private copy helper.

The [version proof](../../tests/proof_lean_chain_versions.tower)
checks the positions reported by the compiler against a separate
walk of the typed statements. When no intervening operation or
branch writes the element, even a stale reference keeps both
versions. Writing the same value again still counts as a write.
The [writer proof](../../tests/proof_lean_chain_writers.tower)
checks both versions against the operations that produced them.
For example, the first reference in `price_changes` keeps version
22 when the second comparison writes version 28 through another
name. Claiming the old version was 23 would still reject the read,
but fails the proof because statement 23 never wrote that value.
Guarded copies before the first borrow still affect memory and
statement numbering. Version tracking begins when the compiler
creates the reference table.

The final check accounts for every reference still in scope, even
one that nobody reads again. Dropping a stale name from the record
fails this check. A later use requires permission on both paths
through the comparison.

The proof covers the projected array operations in these examples.
It does not yet cover every program accepted by the profile.

### Can two readers stay live while another price changes?

[Read one price through two references](stronghold_access/shared_price.tower)
gives the first price two names, `first` and `listed`. A later test
reads through one or the other. The offer occupies a separate element,
so it can change while both readers are still needed.

```tower
if *offer < 12 {
    *offer = *first;
}
if *offer < 25 {
    print(*first);
} else {
    print(*listed);
}
```

Try reversing the assignment to `*first = *offer;`. Now a possible
write through `first` ends the borrow through `listed`. Stronghold
reports the read of `*listed` even with both prices set to 16. To
read the updated price on either path, use `first` on both paths or
take a fresh address after the assignment.

The [proof](../../tests/proof_lean_shared_intervals.tower) considers
the interval between the first two comparisons. It checks that the
last comparison really uses both names on different paths. For every
pair of initial prices that fits the target, every byte of the first
price stays unchanged across the interval. This holds even on the
path that assigns the offer. The argument uses the sequential
Foundation array model and its executable checker.

```sh
program=scaffolding/examples/proofs/stronghold_access/shared_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" --shared-example > Shared.lean &&
  lean Shared.lean
```

### Does the copy still use the right price after another comparison?

In [checkout](stronghold_access/checkout_price.tower), the shelf and
receipt share the list price. The offer starts at 42. The program
prints it, caps it at 32, then checks the adjusted price before choosing
which reference to display. The output is 42, 32, 32, 32.

Try swapping the two sides of `*offer = *receipt;`. The assignment
now changes the shared list price. Stronghold reports the later
read through `shelf`. To keep the list price, write to `offer`.

The [proof](../../tests/proof_lean_ordered_copy.tower) identifies
the copy and both later reads by their positions in the projected
instructions. It follows the bytes up to the selected print. This
last step checks that the chosen branch leaves the list price alone
until the print. A write through the only remaining reference could
be safe and still change what gets printed.

```sh
program=scaffolding/examples/proofs/stronghold_access/checkout_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" --checkout-example > Checkout.lean &&
  lean Checkout.lean
```

### When can I change a price that several readers share?

In [last reader](stronghold_access/last_reader.tower), the shelf,
receipt and label all refer to `prices[0]`. The offer refers to
`prices[1]`. The program can change the list price as soon as the
label has finished reading it. You can still read the offer afterward.

```tower
print(*label);
prices[0] = *offer;
print(*offer);
```

Move the first print below the assignment. Stronghold points to the
write and asks you to move it after the last read. Try this even when
the prices are equal. To print the new price, read `prices[0]` after
the assignment instead of using the old label.

```sh
program=scaffolding/examples/proofs/stronghold_access/last_reader.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > LastReader.lean &&
  lean LastReader.lean
```

The [permission proof](../../tests/proof_lean_owner_permissions.tower)
checks both sides of each comparison and every store through cleanup.
It covers both layouts for every pair of prices fitting the target
word size. If allocation returns null, the program skips the body.
Otherwise the [reader proof](../../tests/proof_lean_owner_readers.tower)
tracks the array through its final release. Each read gets the last
price written to that word. The caller can already own other storage
and hold loans on it. Those bytes and loans survive the call. The
profile checks the program when you build it. Run the second command
separately to generate and check this proof.

### How long can I use a reference created inside a branch?

[Swap two prices](stronghold_access/local_price.tower) saves both
numbers before the branch. The sale path writes the second price
into the first slot, then takes a reference to that new price.

```tower
*first = sale;
var updated = &prices[0];
print(*first);
print(*second);
*second = old;
print(*updated);
print(*second);
print(*updated);
```

You can finish the swap before reading through `updated`. The first
two prints show 31. Writing through `second` changes element 1 to 16,
while `updated` still points to 31 in element 0. The next three
prints show 31, 16 and 31. After the branch, `print(*first);` prints
31. Change 40 to 20 to try the other path, which prints 16 twice.

Try changing `*second = old;` to `*first = old;`. This overwrites
the element that `updated` is waiting to read. Move the assignment
past the last use of `updated`, or take the address after the write
if you want the new value. Even writing the same number back would
require exclusive access.

You can read through `first` or `updated` in either order. Use each new
name for a read or a write before another name writes to that
element or the branch ends. A helper can read through either name if it writes
to a different element. Keep each new name inside its branch.

The optional proof checks the Foundation instructions. On the
executed path it follows the stored bytes from the declaration to
the first read through the new name. Earlier prints and copies
through other names for that element must see the same bytes.
The proof follows later reads across unrelated writes. When the
new reference itself writes, it follows the stored number or the
source of the copy to the next read.

```sh
program=scaffolding/examples/proofs/stronghold_access/local_price.tower
build/native/tower "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > LocalPrice.lean &&
  lean LocalPrice.lean
```

### Select separate inputs for the array proof

The optional guarded-transfer proof checks the function on both target
widths for every representable pair. To include a different exported
function of this form, use the following command without the fixture
assertions. Import the guard first, initialize the result to zero,
fill each array element in order, use parameters as both indices and
assign the final element read to the result before leaving the scope.
The proof exporter selects one exported array function per file.

```sh
build/proofs/tower-proof-check scaffolding --infer-heap "$proofs/offset_heap.tower" \
  --guard "$proofs/stronghold_access/can_transfer.tower" \
  --owner "$proofs/stronghold_access/owned.tower" \
  --array-function "$proofs/stronghold_access/forward.tower" > Forward.lean
lean Forward.lean
```

The [journal](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--caller-supplied-array-indices)
describes the difference between ordinary profile admission and the
separate proof replay.

To check the initializer too, use `--array-entry` in place of
`--array-function` above. Both modes check the function for arbitrary
typed arguments. Entry mode also checks the actual arguments and
result slots used by straight-line `usize` declarations, copies, calls,
assignments and prints. Each read must name an earlier binding at the
recorded offset. A direct store needs an initialized scalar destination.
When Tower saves a destination address, the initializer can copy words
or call the checked array owner before writing the result. The call
takes `usize` values. It can read the old value of the destination but
cannot take the saved address as an argument. The initializer must use
that address exactly once for the matching write before taking another
address, writing directly, printing or ending. Discard any partial output
if the exporter fails.

The entry proof runs the caller and the array on one byte map. It
checks that a saved address still names the intended word, a heap
operation preserves the caller’s variables and a caller write stays
inside its frame. The proof only covers the supported initializer
and array function. Running the example alone does not replay it.

For this file the registered test also proves the printed numbers
for all 128 combinations of allocation success and failure. The
test checks three concrete scenarios and deliberately altered
instructions. See the [assignment proof and its assumptions](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--checking-assignments-and-all-seven-allocation-results).

The registered `score --array-entry` test goes one step further.
It executes that program in the Foundation memory model and checks
the recorded accesses against the shared memory proof. Consider
`var saved = first;` when both variables hold 42. Changing which
variable supplies a later read could leave every printed value
unchanged. The proof compares the address as well as the value.
One control redirects a read to a different slot holding the same
number and requires rejection. Another changes a local result
pointer to a different aligned address before its store.

Only the score test requires those particular answers and negative
controls. Use `--record-array-entry` for an observed run of your own
supported program, or `--array-entry` without `score` for the separate
proof over all allocation choices without recording a run. See the
[proof and assumptions](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--comparing-actual-caller-reads-with-the-shared-memory-proof).

The caller can reuse stack space containing data from an earlier
call. A word left there can still hold 42. Reading that word as a
new variable before writing it would be a bug, even if 42 happens
to be the right answer. The entry proof checks that every caller
load gets its value from the latest write to that word in the
current invocation. This includes loads of temporary addresses.
The [initialization proof](../../../docs/research/stronghold-proofs-proposal.md#2026-12-23--initialization-in-reused-stack-space)
requires no changes to the program or extra bookkeeping at runtime.
