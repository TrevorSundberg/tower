# The shared optimizer

One optimizer for every output: bytecode, WebAssembly, shaders, x64, arm64, C and BrightScript. It reads finished functions of [rows](tower-instructions.md) and writes new ones. This page says how it works, how it is cut into parts, and what each part promises to the others.

**State, 1 January 2027:** both halves run with `--backend tower`, at `--level 1` and `--level 2`: for bytecode, WebAssembly and machine code for x64 and arm64. [Where it stands](#where-it-stands) says what of its goal is reached, and [The modules](#f-the-modules) which parts exist. The numbers on this page come from a trial over the 904 functions of `scaffolding/check/check.tower`, if nothing else is said.

The [Temporal design brief](temporal-shared-optimizer.md) proposes what
to preserve when a pass copies, combines or drops rows. An inlined loop
could run many calls together while an edit to one result still wakes
only the readers of that result.

## Where it stands

This stage of the plan is done when four things hold. On 1 January 2027, for the 18 programs of [Benchmarks](benchmarks.md):

| What has to hold | Today |
|---|---|
| Bytecode of level 2 runs at least as fast as the one that LLVM has optimized, on every benchmark | **It does.** It takes less than a fifth of LLVM's instructions in the mean, from 0.01 (`flocking`) to 0.75 (`spring_scene`), and it took 0.22 of its time when both were last measured. Only `spring_scene` took as long as LLVM's, 17.9 and 17.7 ms. The computer was busy, so a quiet one has to measure the times once more. LLVM makes no bytecode of `circles` and `collisions` |
| No benchmark takes more instructions at level 1 or 2 than at level 0 | **None does**, and none of the five programs `tests/engines/speed_*`. Level 1 takes 0.65 of level 0 in the mean, and level 2 takes 0.48. `histogram` gains least, with 0.91 |
| A build at level 1 takes at most 10% longer than at level 0 | **It does.** Checking a program and making its bytecode take 0.7% longer together in the mean. `layout` takes 3% longer, which is the most |
| The step that records a run passes today's tests of Temporal | **Open.** The optimizer notes [what became of each row](#what-became-of-a-row), and `operation_scratch` says what a call does with memory. The recorder uses neither of them yet |

What is missing, the largest first:

- **Several workers, and keys after an edit.** See "Jobs" and "After an edit" in d). Today one thread optimizes all functions, and always all of them.
- **The only call of a function.** Its rows could stand in place of it, however many they are.
- **Division by a constant** without dividing.
- **Stores that nobody reads**, if the next store to the same place is in another `{ }`, or if only a call could read it.
- **An `if` that costs more than a `select`.**

## The idea

- A function is optimized in two halves. **The first half** makes it small: variables become values, calls are inlined, rules apply, unused work goes. Callers read the result of this half. **The second half** changes loops, and then simplifies once more. It needs no other function.
- Both halves use the same three walks: a look at the old rows, one walk forward that writes new rows, one walk backward that drops what nobody needs.
- Nothing is repeated until it is stable. Every pass has a fixed number of walks. In the trial a second round of the first half changed nothing in 59,908 rows.
- Rows are never changed in place by a walk that can add some. It reads one listing and writes another.

## a) The passes

| # | Walk | Reads | Writes | Leaves behind |
|---|---|---|---|---|
| 1 | **Look**, forward | the old rows | columns by old row | which variables become values, which of them each `{ }` writes, whether it writes other memory, which calls are inlined |
| 2 | **Simplify**, forward | the old rows and 1 | new rows | no variables that can be values, no decided branch, no work done twice |
| 3 | **Unused**, backward | the new rows | a mark for each | what the program can notice, and what that needs |
| 4 | **Pack** | rows and marks | the kept rows with new numbers | a finished function, and its summary for the callers |
| 5 | **Loops**: find, then copy | the function of 4 | new rows | tests at the end, fixed work in front, short loops as their rounds |
| 6 | 1 to 4 again | the rows of 5 | the function with its loops changed | |
| 7 | **Chains**: find, then write, and 3 and 4 again | the function of 6 | the final function | one `switch` for several tests of one value |

Both levels run all walks. Level 1 puts finished callees of up to 8 rows in place of their calls, and level 2 also longer ones. Walks 5 and 6 are left out for a function in which 5 finds nothing to do, and so is 7 for one without such tests. 533 of the 904 functions have no loop, so they need only the first four. Vector code comes behind all of them later, because a short loop has to become its rounds first, and those have to be simplified.

A function with labels is turned into blocks before all this, by `operation_blocks`. No other pass ever sees a `label` or a `jump`.

`--level` chooses, and `--no-optimize` is level 0. A package holds the rows as they were written, so whoever runs it chooses the level again. What LLVM has optimized stays as it is.

### Why a look comes first

The `param` rows of a loop stand directly behind the `loop` row. So whoever writes that row must know already which variables the loop changes. One look at the old rows finds this, and everything else that must be known early:

- **Which variables become values.** A *cell* is one place in a variable: the variable, the offset and the type of the access. A variable stays in memory if its address is used for anything but loads, stores and fills of cells, or if two of its cells overlap.
- **Which cells each `{ }` writes**, if the variable was made in front of it. An inner region hands its list on to the outer one.
- **How each `{ }` ends**: how many ways lead out, and whether a part ever reaches its end.
- **Which calls are inlined**, see d).

A cell that a `{ }` writes is handed over on each way out of it and at each `next`. With many variables and deep nesting that grows with their product. So all ways together may hand over 4 cells for each row, plus 1,000. Beyond that a variable stays in memory.

### How the forward walk goes through `{ }`

It is one loop over the old rows with a stack of open regions. It never calls itself.

| Place | What it does |
|---|---|
| `loop` | The cells that the loop writes become `param` rows behind the parameters it has |
| `leave`, `next` | The values that these cells have now go along, behind the values in the list |
| `end` | A value that is the same on all ways, and that can be used outside, needs no result. The others become results |
| `if` with a known condition | Only the part that runs is read. It becomes part of the rows around it |
| `if` whose first part never reaches its end | It ends there. The second part becomes part of the rows around it. An `if` whose second part never does is turned around |
| `if` whose parts only hand over values, or do little work without effects | It becomes one `select` for each, within the limits of the output |
| Two `if` that test one value with numbers, if both lead to the same rows or the second is all that stands in the first | One `if` with one comparison, see [Two comparisons as one](#two-comparisons-as-one) |
| A region whose result only decides the `if` behind it | See "Decided by the way" |
| Rows behind a `leave`, `next`, `return` or `trap` | They are not read |

**A value can be used where its `{ }` is still open.** Each new row remembers the row that began the part around it. This one comparison takes the place of a dominator tree, because the rows stand in its order already.

### Decided by the way

This follows as a commit of its own.

`if is_space(c) { X } else { Y }` becomes, after inlining, a region that hands over `true` or `false`, and an `if` that tests it. Each way out knows already where it goes. The look finds this pair, and the walk writes three blocks instead:

```tower
done: {
    otherwise: {
        then: { ... break then; ... break otherwise; ... }
        X
        break done;
    }
    Y
}
```

No row is written twice. LLVM needs jump threading and copies of blocks for this. It also works for a loop that searches. An output that can't leave several blocks at once gets the `if`.

### What the backward walk keeps

From the last row to the first: a row stays if the program can notice it, or if a row that stays uses it. Two cases need care.

- A result or a loop parameter that nobody uses loses its place in every list that hands it over. A parameter that only computes its own next value goes with it.
- A `leave` is kept only if something behind it, in the `{ }` that it leaves, is kept. So `if c { return; }` at the end of an inlined function disappears with its condition. Sometimes that something is needed only for the next round of a loop, and the walk has passed the `leave` already. Then every `leave` of these `{ }` stays after all.

An `else` without rows goes, and so do the `{ }` of a block that only its last row leaves. The frame ends with the last variable that stays. A loop stays unless its number of rounds is known. The walk notes at the same time what the function can do, which is the summary for its callers.

## b) The rules

A rule says that one operation can be written as a cheaper one. There is one door, `value_add`. Every new row goes through it. It applies the rules until none fits, then looks whether the same work was done already, and only then writes a row.

**Rules are data**, written with Tower's own operators:

```tower
s.rule(x % c, x & (c - 1)).only(RuleUnsigned).given(power(c));
```

`x`, `y` and `z` stand for any value, `p` for a bool, `c`, `d` and `e` for numbers. These lines run once when the compiler starts and build one table for all workers, in less than 0.1 ms.

- **The right side is one operation, a value of the left side, or a number.** So a rule never adds a row, and nobody counts who else uses the values in between. It is never slower than the old operation: `x * 3 + x` stays a sum.
- **Each rule stands there once.** Where operands may change places, both ways are tried, and `x < y` is also found as `y > x`. Cranelift writes four to eight lines for that.
- **Conditions are terms, too**, computed by the same arithmetic as the program.
- **What depends on types is a function**: conversions, addresses, and floats.
- The sources stand above each family, as [Ported code](ported-code.md) wants it.

**Why data, and not a function for each operation?** Both were tried with the same 65 rules. A search joins three words with one bit for each rule: one for the first operand, one for the second, one for the type. So 80,361 rows needed only 4,667 comparisons, and 758 of them fitted. That takes 16 to 19 ns more for a row than functions do. In return the tests, the documentation and the proofs read the same rules.

**Constants are not a rule of their own.** An operation on two numbers is computed by `compiler/scalar_arithmetic.tower`. Both interpreters will use the same function, so a program computes the same at every level. It returns a fault where the program would trap, and then the row stays. On a graphics card nothing traps. So with the fault comes the number that such an output has there, such as `x / 0 = x`.

**The size of a type is a constant of its own kind** in the rows that the compiler makes, so a listing can show which type it belongs to. The forward walk makes a plain number of it. Otherwise no rule for numbers would know `bytes / sizeof(T)`, and it stayed a division.

### Two comparisons as one

`x < 0 || x > 5` is `x > 5` without a sign, and `x >= 3 && x <= 9` is `x - 3 <= 6` without a sign. No rule can say that, because the right side needs several rows and numbers that depend on all others. So `operation_intervals` does it, and the door asks it about each `and` and `or` of two comparisons.

- **The numbers of a type stand in a circle**, and behind the last one comes the first one again. The numbers for which a comparison with a number is true stand side by side in it. `x != 3` is all of them but one. Two comparisons are one if their numbers touch, and that holds with a sign and without. An `and` is false where neither of both is true.
- **A sum, a change of the sign and a conversion to more bits are seen through**, so `c - 48 < 10 || c == 58` is one comparison, too. If the numbers don't touch but differ in one bit, a mask takes that bit away: `(c | 32) == 97`, written as `(c & 223) == 65`.
- **It never costs more** than the two comparisons and the `and`: at most a sum and one comparison. The other rows, to 32 bits and to no sign, are free for most outputs.
- `x < 0 || x >= count` is `x >= count` without a sign, if `count` is known not to be below 0.

Most conditions never become an `and` or `or`. `if a || b { return; }` stands there as two `if` with the same rows, and `if a && b { ... }` as one in the other. So the walk also looks from each `if` to the next one. If both tests are one comparison, it writes one `if`. What stands between them then happens in any case, so these are at most two rows that nobody can notice, and what was proved there has to be proved again. Both ways out have to do the same. A `trap` only does if it stands at the same place in the source. Two stores stay two, because nobody could tell afterwards who asked for it. Where steps are counted, both tests stay.

### Several tests as one `switch`

An interpreter asks what its next instruction is. It is written as `if code == A { ...; continue; }`, once for each instruction, or as `match`, which the checker turns into `if code == A { } else { if code == B { } else { } }`. So the last of 80 instructions needed 80 tests. A `switch` needs one jump through a table, or a search that halves the numbers each time. That is for the output to decide. `operation_chains` only makes the `switch`, and it comes last, because every other walk knows more about `if`.

- **It follows the way on which no test was true yet.** What belongs to a test can lead away, come back behind its `}` or stand in front of an `else`. The next test can stand behind the `}`, in the `else`, or in the `if` itself, if that one asks for all other numbers. All of them become cases of one `switch`, in any mix. What remains at the end of the way comes behind the `switch`, or into its last case if nobody else gets there.
- **A test can hold for several numbers:** `x == 1 || x == 5`, `x >= 48 && x <= 55`, `!(x != 1 && x != 5)`. It is read as the intervals above. A comparison has up to 8 numbers, a test up to 32 and a chain up to 1,024. With more than that, the chain ends there. `(x & ~4) == 1` is 1 and 5.
- **The first test wins**, so a number that comes again belongs to the first one. But if the case of the first one comes back, the second test can be true for it, too. Then the chain ends in front of it.
- **Between the tests** stand at most two rows that the tests don't need, and nobody may be able to notice them. They come in front of the `switch`, so they are done for all cases.
- **It pays from 3 tests on** if the numbers lie so close that a table has less than 8 places for each of them. From 8 on, it pays for any numbers, because then a search needs fewer tests than one after the other. Both are limits of the output, `switch_tests` and `switch_any`.
- **A case goes on where it went on before.** So the `}` of an `if` stays as that of a block, unless only a jump stands behind it, or the `}` of the next test. Then each case does that jump by itself, with the values that it hands over.

In the relation, all tests of a chain are decided by its `switch`, and the value of a `}` that is gone is the one that comes out where the jump leads. For a graphics card nothing of this is done, because a case can't leave a block there.

### What a rule must keep

- Traps. `x / x`, `0 / x` and `x % x` stay as they are unless `x` is known not to be 0. LLVM and Mesa fold them, because there a division by zero can't happen.
- `x / -1` traps for the smallest number, `-x` does not.
- `x < y + 1` is not `x <= y`, because sums wrap around. LLVM needs a promise for this, we need a range from e).
- Bits of floats. A sum turns every NaN into the one with fixed bits, so `x * 1` is `x` only if `x` came from arithmetic. `x + 0` is never `x`, because of `-0`. `x - 0` follows the rule of `x * 1`.

### The first 241

| Family | Rules | Sources |
|---|---:|---|
| Sums and differences | 29 | Cranelift `opts/arithmetic.isle`, `opts/cprop.isle`, LLVM `InstructionSimplify.cpp` |
| Products, quotients, rests, and powers of two in them | 17 | the same, LLVM `visitMul`, `visitUDiv`, `visitURem` |
| `and`, `or`, `xor`, `not`, and two comparisons joined | 62 | Cranelift `opts/bitops.isle`, `opts/icmp.isle` |
| Shifts, and masks made from them | 23 | Cranelift `opts/shifts.isle`, Go `generic.rules` (there a count of the width or more gives 0) |
| Two shifts that turn a number, for outputs that have an instruction for it | 9 | LLVM `convertOrOfShiftsToFunnelShift` |
| `==` and `!=`: of a sum, a mask, a shift, a `select` | 58 | Cranelift `opts/icmp.isle`, LLVM `foldICmpEquality` |
| `<`, `<=`, `>`, `>=` with numbers | 14 | Cranelift `opts/icmp.isle`, LLVM `simplifyICmpWithConstant` |
| `select`, `min`, `max`, and an `if` that became one | 29 | Cranelift `opts/selects.isle`, LLVM `visitSelectInst` |
| By type: `convert` and `bits` of each other, addresses, comparisons of widened numbers, floats | 5 functions | Cranelift `opts/extends.isle`, LLVM `isEliminableCastPair`, `visitGetElementPtrInst`, `foldICmpWithZextOrSext`, `visitFDiv` |
| Division by other numbers | 1 routine, later | LLVM `DivisionByConstantInfo.cpp`, once there is a high half of a product |

A study of 334 rules in LLVM found that ten of them make 70% of all changes. So each run can count how often each rule fits in our own programs, and a rule that never does is removed.

## c) Memory

The state of memory is a number: the row that changed it last. Where ways meet that changed it differently, or where a loop that writes begins, the state gets a new number that belongs to no row.

- **A load** is looked up under its address, type and state. A store is noted there too, as the load that it answers.
- **If nothing is found, it looks one state back**, as long as the store in between can't touch the address. After six such steps it gives up.
- **A store of what is there already is left out.**
- **A load that waits for another thread** (`acquire` or stronger) changes the state too, because the other one may have written anything before.

| Two accesses never touch each other if | Known from |
|---|---|
| they have the same base and their bytes don't overlap | the chain of `field` and constant `index` rows, of up to 16. Behind a longer one nothing is known |
| both bases are different `local` rows, or different variables of modules | the base |
| one base is a `local` whose address never leaves the function, and the other is not based on it | the look |
| they belong to different groups of `accesses` | the access |

There is no rule by type, because Tower's pointers can be cast. An address that was computed from a variable never reaches another one, however far the index goes.

An index can be negative, and with its own sign, also one of 8 bits. And with pointers of 4 bytes an address can come around. So bytes only count as known if they lie less than 2 GiB behind the base.

**Calls.** A call changes the state unless the summary of the callee says that it writes nothing. The summary also says for each parameter whether the callee may keep the address, and whether it writes through it. So a variable whose address only goes to callees that don't keep it still belongs to this function alone. Another call never touches it, and one that gets the address only if it writes through it.

These always stay, in their order: accesses with a memory order, `alloc`, `realloc`, `free`, calls that can be noticed, group operations of shaders. No load is added that the program would not make. `alloc` and `free` are never removed, because heap addresses have to be equal in every engine.

**What becomes a value.** 2,514 of 2,635 single variables did in the trial, but only 463 of 2,740 structs and arrays. Of the others, 1,732 stay because a call gets their address, 423 because a `fill` clears them, 114 because of an index that isn't known, and none because of a `copy`. So inlining matters most here. After it comes `fill`: with known numbers it writes its byte into each cell. A `copy` between two variables that are cells is one value for each.

**Fields behind a call, later.** A struct stays in memory if a call gets its address, also if the callee only touches one field of it. With a list of the words that a callee reads and writes through each parameter, the other fields could stay values. What it reads would be stored in front of the call, and what it writes loaded behind it. I counted what is left for this after the walks, with callees of up to 8 rows in place:

| | `check.tower` | the compiler's `semantics.tower` |
|---|---:|---:|
| Variables in memory | 2,367 | 1,057 |
| their address only goes to callees that have such a list | 1,848 | 768 |
| Loads and stores of all functions | 12,589 | 20,664 |
| that would go, at least | 1,376 | 443 |
| that would go, at most | 5,664 | 3,699 |

So it is worth about 100 lines, but behind the loops and `operation_inline`. `operation_scratch` makes such a list and puts it into `FunctionSummary.bytes`. Temporal needed it first, to know on which bytes a call depends, and Stronghold proves it for its helpers in `stronghold/local_bytes.tower`. It tells three things apart: bytes that the callee may read before it writes them, bytes that it may write, and bytes that it has written whenever it returns. The optimizer doesn't ask for it yet. With callees of up to 40 rows in place, at least 1,805 of 17,267 and 581 of 36,645 would go. Only to know what a call leaves alone brings nothing: then 56 more loads of `check.tower` have a known value.

## d) Inlining, and the order of the functions

**The callee is finished first.** Functions call each other, so they form a graph. `library/graph_components.tower` puts those that call each other in a circle into one group. A function starts its first half when all groups that it calls into are done. Inside a group nothing is inlined.

A call does not have to be visible for this: every function that a body names is a constant in it, also one that is only handed on. So the constants of the level 0 rows give the graph, without a walk over the rows, and every call that inlining makes visible later leads to a finished function.

**When a call is inlined.** The size is the number of rows after the first half, without parameters and `return`.

| Size | Level 1 | Level 2 |
|---|---|---|
| up to 8 rows | always | always |
| up to 40 | no | always |
| up to 255 | no | if at most 40 of the rows stay with the arguments of this call |
| up to 400, later | no | if this is the only call of a function that nobody outside can see |
| a function that calls itself, or is larger | no | no |

`operation_inline` reads a callee of the third line with the arguments of the call. What a constant argument computes or decides would be gone in the caller. So would the loads and stores of a local that can become values because this call was the last use of its address. The rest is counted, and a call in there counts as 5 rows. Without a constant or such a local among the arguments the callee isn't read at all.

A caller may grow to four times its size plus 1,000 rows. Its calls are decided in the order of its rows, by facts of the callee and of the caller alone. So the result does not depend on the number of workers or on who is ready first. The numbers of level 2 are a first choice, and h) has what they cost.

**How.** The walk reads the rows of the callee as if they stood in place of the call. Its parameters are the arguments. `return` leaves a block around it, or is nothing if it is the last row. Each variable that stays in memory gets a place of its own behind the frame of the caller, even if the same callee stands there twice. So no byte belongs to two variables, and no pass has to ask which of them is there at the moment. Each row keeps its place in the source and the call it came through.

**Jobs.** One coordinator owns the graph. A job is a list of functions that are ready, about 2,000 rows together, longest first, because handing out a job costs more than a small function. Each worker has its own scratch and two writers. Finished functions and summaries are read only. The coordinator publishes them after the join, in the order of the program.

**After an edit.** Each half has a key: the digest of the function's rows, the level, the target, the version of the compiler, and for each callee either the digest of its rows, if it was small enough to be inlined, or that of its summary. If a changed callee has the same summary and rows as before, its callers stay as they are. This is also the price of small calls at level 1: 171 functions of the trial disappear in their callers, with about 13 calls each. An edit in one of them writes these callers again. A callee that grows beyond 8 rows, or comes below, does the same once.

## e) Loops and ranges

**Facts.** Each new row with an integer, a `bool` or an address has a range: the smallest and the largest number it can be, in the order of its type. They follow from the operation and the ranges of its operands. A range with one number is a constant. In a part of an `if`, its condition is known, so `i < n` gives `i` a largest number there. The older range comes back at the end of the part.

Both halves keep them. In the trial they decided only 3 branches in 60,513 rows before the loop pass, so the first half did without at first. But most functions have no loop, and the first half is all that they get. There a range shows that a quotient or a masked number is small enough, and the test behind it goes. With ranges and sizes, `packets` takes a third less at level 1 and half at level 2. They make the optimizer 9% slower at both levels: for the 1,763 functions of `units/semantics.tower` it is 32,000 cycles more for a function at level 1 and 58,000 at level 2.

**What removes a bounds check.** `if i >= n { trap }` in `loop { if i >= n { break; } ... }`:

1. The same comparison again is the same row, and that row is known to be false here.
2. A comparison of the same two values with another operator is looked up under its relatives.
3. With different numbers the ranges decide: `i < n` and `n <= 64` give `i <= 63`.
4. In the rest of a loop whose head asks the same, the loop pass knows the answer already.

A parameter that grows by a constant step up to a limit has a range, too. In the 969 functions of `check.tower` that decided 2 branches more than the 720 that the ranges decide without it, so nobody asks for it.

**What a pass has proved stands in the row.** `c` of an `index` is 0 if nothing has to be tested. `c` of `div`, `rem` and `convert` is 1 if the row can't trap where it stands. Then it may vanish when nobody needs it, and a writer leaves out the test. It may move only to a place where the same is known. Two equal rows count as equal whatever their `c` says. This comes into `operation_types` right after the shifts, in one commit with the checker and the model.

**The loop pass** looks once, then copies once.

| Step | What | When |
|---|---|---|
| Find | the tree of loops, what each one writes, how its parameters change, the number of its rounds | always |
| Test at the end | the rows up to the first `if` that leaves the loop are its head. They are written once in front of the loop, and once at the end of each round | the head has at most 16 rows, and no call, variable or loop |
| Move out | a row that gives the same in every round stands in front of the loop, and of as many loops as possible | see below |
| Copy the rounds | the loop becomes its rounds, one behind the other | the number of rounds is a constant, and together they have at most 200 rows |

A loop with its test at the end looks like this. What the head computes for the rest of the round is a parameter of the new loop:

```tower
if i >= n { break; } else {
    /* what moves out */
    loop (i) {
        /* the rest of the round */
        next = i + 1;
        if next >= n { break; }
        continue (next);
    }
}
```

If several ways lead to the next round, each of them ends with the head, as long as all these heads have at most 48 rows together and no way begins in an inner loop. Otherwise the rest of the round stands in a block, and all of them leave it. In the rest of the round the answer of the test is known: it was no. So `if i >= n { trap }` in there is gone, and what follows it is as sure as in front of it.

**Which `if` is the test.** It is the first one from which a row leads out of the loop, and nobody may go on behind it when the answer was yes. In `past: if i >= n { if i < last { break past; } break; }` somebody does, because `break past` leads to the end of the `if` itself. So the answer can be both behind it, and the loop keeps its form.

**What moves out.**

| Row | Condition |
|---|---|
| without effects | its operands come from outside. It also leaves an `if`, so it can run for nothing |
| `load`, or a call that only reads | also: no row of the loop can write there, and the loop is sure to come there in its first round |
| one that can trap, also `if c { trap }` | also: nobody could notice anything that the loop does before it |

- **Sure** is a row of the first round if no `if`, no way out and no other loop comes before it. Because the head stands in front of the loop, the rows behind it are sure. A loop may never end, so nothing behind it is sure, unless it becomes its rounds.
- What another thread has written can be seen behind an atomic operation, and behind a load that waits for such a write. So each of them counts as a write to all memory that others know.
- So no row in front of a loop traps or reads memory on a way that did not do so before. A recorded run never depends on bytes that the program did not read, and an edit of them wakes nobody for nothing.
- If somebody counts the steps (`counts_steps` in `OpTarget`), they notice which way an `if` took and that a call ran, and a call stays where it is. So at each trap the number of old rows that have run still follows from the way to it.
- All loops are left at once. For each row the walk knows the innermost loop in which it has to stay.
- So that the time never grows faster than the function, a loop with more than 32 rows that write can change everything, and a load leaves at most 8 loops in one pass.

**What becomes of the rows.** The head has two copies in the relation: round 0 in front of the loop, and every round after that at the end of the one before, for each way to it. The loop's own numbers say what the rest of a round has of its values. Each round of a loop that becomes its rounds has a copy, but for the first one, which is the loop itself. Another way out of such a loop stays an `if` in every round, with its own number in each, so an edit can still change where the loop ends. Rounds are never joined: each keeps its own stores. A round has no numbers for rounds of its own, so the loops of a function are written anew only once.

Then walks 1 to 4 run once more, and take nobody's callees. Only the copy in between has no ranges, because it doesn't note what a condition says. Copied rounds need nothing else, because each of them is the same rows with other numbers for the parameters.

### Which rounds can be done at once

Whoever packs several rounds of a loop into vectors lets each row do all of them before the next row begins. `operation_rounds` says how many rounds allow that. Nothing uses it yet.

**Every address is a sum** (`operation_strides`): some values, each a fixed number of times, a number, and a step for each round that has passed. Two addresses with the same values and the same step stay equally far apart, so their distance is a number. Two rounds can't change places if the row that comes first needs what the other one does in an earlier round:

| In each round | At once | Why |
|---|---:|---|
| `out[i] = a[i] + b[i]` | all | if `out` doesn't begin just behind the beginning of `a` or `b`. Two checks |
| `a[i] = a[i] + 1`, `a[i] = a[i + 1]` | all | what a round reads has not been written by an earlier one |
| `a[i + 3] = a[i]` | 2 | the third round after this one reads what it writes, and the number is a power of two |
| `a[i + 1] = a[i]` | 1 | the next round needs it |
| `counts[a[i]] += 1` | 1 | nobody knows the address before the round begins |

**A number can wrap around.** `i + 3` has 32 bits and the address has 64. A sum is right in the bits of its row. Before it becomes a part of something longer, the ranges have to show that it never wraps around. If they don't, that is a claim: the sum has to stay between two numbers in all rounds. It goes straight from round to round, so the first and the last round tell.

**Checks.** What only the running program knows is checked in front of the loop, and every check is one comparison without a sign: a sum, which can have a step for the last round, is at most another one.

- How many rounds there are can be computed without wrapping around. `i <= n` needs a check for that, `i < n` with a step of 1 does not.
- Two groups of addresses with the same step: their distance lies outside of one interval. So an array may also be changed in place.
- Two groups with different steps: all bytes of one lie in front of all bytes of the other one.
- The claims, and that no index and no conversion ends the program in one of these rounds.

If a check says no, the loop runs as it was written. A loop needs at most 12 checks, and has at most 64 accesses. Otherwise, or if something else is in the way, `Rounds.why` and `Rounds.row` say what and where.

## f) The modules

Every part is a module of its own, with its own test. All of them need only `operation_types` and `operation_body`. `compiler/units/optimizer.tower` compiles them for the compiler, once. The bytecode, C, BrightScript and the writers of object files call it through `compiler/optimizer_api.tower`. An output can bring limits of its own in its `OpTarget`. If a function has become too large for it, as a Roku allows only so many jumps, `optimizer_undo` gives that one its rows of level 0 back.

| Module in `compiler/` | Lines | What | Uses | State |
|---|---:|---|---|---|
| `operation_target` | 32 | What an output can do, and its limits at each level | | done |
| `scalar_arithmetic` | 157 | The one definition of arithmetic on numbers | `library/float_bits` | done, workers |
| `operation_ranges` | 519 | Ranges, and what a condition says about them | `scalar_arithmetic` | done, workers |
| `operation_rules`, `_rule_list`, `_rules_typed` | 479, 339, 183 | Terms, the table, the match. The rules. Those by type | `scalar_arithmetic` | done |
| `operation_intervals` | 124 | Comparisons with numbers as intervals, and two of them as one | rules, ranges | done |
| `operation_values` | 396 | The door | rules, ranges, intervals | done |
| `operation_callees` | 70 | What a body may know of the functions that it calls | | done |
| `operation_groups` | 40 | The functions, in circles that call each other | | done |
| `operation_scratch`, `operation_scratch_program` | 820, 76 | What a call does with memory, and the same for all functions of a program | callees, groups, ranges | done. Temporal is to ask it, and the optimizer can |
| `operation_memory` | 264 | States, and what can't touch each other | values, callees | done |
| `operation_look` | 516 | Walk 1 | callees | done |
| `operation_simplify` | 710 | Walk 2, also through the callees that replace their calls | look, memory | done |
| `operation_unused` | 347 | Walks 3 and 4, and the summary | memory | done |
| `operation_relation` | 270 | What became of each row, if somebody asks | | done |
| `operation_optimize` | 293 | Levels, both halves of a function, the order of the functions | all | done for one thread. Jobs and keys are open, workers |
| `operation_inline` | 149 | Which calls are replaced | look | done. The only call of a function is open |
| `operation_loops`, `operation_loop_copy` | 813 | Walk 5. The second one writes what the first one has found | memory, look, steps | done |
| `operation_loop_steps` | 138 | What each round adds to a parameter, which test stops it, and how many rounds there are | ranges | done |
| `operation_strides` | 351 | Where the accesses of a loop stand in each round, and how far apart they are | memory, steps, ranges | done, not used yet |
| `operation_chains` | 420 | Several tests of one value as one `switch` | intervals, values | done |
| `operation_rounds` | 289 | How many rounds can be done at once, and what has to be checked for that | strides, callees | done, not used yet |
| `operation_division` | | Division by a number that is no power of two | values | open, workers |
| `operation_places` | 262 | For whoever writes code from rows: which values can have one register or local together, so that nothing moves when one becomes the next | | done. Bytecode and WebAssembly use it |

The files of the first three say how to call them. These are the calls between the others. They are fixed: whoever needs another one changes this page in the same commit.

```tower
// operation_rules. Each worker has a RuleRun with the table, its writer and the target.
fn rules_build(table: RuleTable*): void;                          // once
fn rules_apply(run: RuleRun*, op: Op*): u32;                      // 0 means: write `op`, which may have become another one

// operation_values. Set writer, target, table and ranges once. Without ranges, leave them null.
fn value_begin(v: Values*, rows: usize): void;                    // begins the writer, too
fn value_add(v: Values*, op: Op, origin: u32): u32;               // a row or a constant. Also for `if`, `end` and `return`
fn value_number(v: Values*, type: u16, number: u64): u32;
fn value_known(v: Values*, value: u32): u32;                      // the number that it has to be here, or itself
fn value_usable(v: Values*, value: u32): bool;
fn value_lasts(v: Values*, value: u32): bool;                     // the same behind the end of the innermost { }
fn value_harmless(v: Values*, op: Op*): bool;                     // whether its work may also be done where the program would not do it
fn value_back(v: Values*, row: u32): void;                        // takes back this row and all behind it

// operation_memory. The door for every pass that looks at memory. Set values and callees once.
fn memory_begin(m: Memory*, rows: usize): void;                   // begins the values, too
fn memory_add(m: Memory*, op: Op, origin: u32): u32;              // 0 for a store that changes nothing
fn memory_back(m: Memory*, row: u32): void;                       // as value_back. None of these rows may have changed memory
fn memory_loop_writes(m: Memory*): void;                          // behind a `loop` in which something writes
fn memory_hidden(m: Memory*, local: u32): void;                   // the address of this variable stays in the function
fn memory_place(body: Body*, address: u32): MemoryPlace;          // its base, and the bytes from there if they are known
fn memory_apart(rows: MemoryRows*, address: u32, bytes: u64, group: u16, row: u32): bool;   // whether this row leaves these bytes alone

// operation_callees. A callee without rows isn't inlined, and one without a summary can do anything.
struct FunctionSummary { effects: u8; returns: bool; size: u32; depth: u32; keeps: u64; gives: u64; writes: u64; bytes: work_vector(AddressBytes); listed: bool; alone: bool; digest: u64[2]; }
struct Callee { body: Body*; summary: FunctionSummary*; relation: OpRelation*; function: Entity*; }
struct Callees { program: void*; find: function(Callee, Callees*, Entity*); uses: function(void, Callees*, Entity*, u8); }

// operation_scratch. What a call does with its variables and with the bytes behind its addresses. It changes no row.
fn scratch(s: Scratch*, body: Body*, callees: Callees*, pointer_bytes: u32): void;
fn scratch_private(owner: ScratchOwner*): bool;                   // whether this variable belongs to one call alone, and could be anywhere
fn scratch_alone(s: Scratch*): bool;                              // whether only the bytes behind its addresses tell others that the call ran
fn scratch_summary(s: Scratch*, summary: FunctionSummary*): void; // fills bytes, listed and alone
fn scratch_program(p: ScratchProgram*, program: OpProgram*): WorkBudgetError;     // the summaries of all functions, without the optimizer

// operation_relation. Every pass that writes rows has a field for its OpRelation, which is null if nobody asks. If not, its
// writer notes `asks` for each row: the number of the old row at work, or 0.
fn relation_copy(r: OpRelation*, writer: BodyWriter*, body: Body*, from: u32, function: Entity*, before: OpRelation*): u32;   // one more copy of a body, and the number of its row 0
fn relation_round(r: OpRelation*, writer: BodyWriter*, start: u32, end: u32, from: u32, round: u32, every: u32, by: u32): u32;       // one more round of a loop. The row plus this is the number
fn relation_note(r: OpRelation*, writer: BodyWriter*, number: u32, value: u32, none: OpWhy, other: OpWhy): void;            // which value an old row has now
fn relation_join(next: OpRelation*, writer: BodyWriter*, result: OpRelation*): void;                                        // what `next` did, behind what was done before

// The walks. look_summary says what the function does with the addresses that it gets.
// Look.inlines decides which calls are replaced. It is asked in the order of the rows.
fn look(l: Look*, body: Body*, callees: Callees*, target: OpTarget*): void;
fn look_summary(l: Look*, summary: FunctionSummary*): void;
fn simplify(s: Simplify*, l: Look*, to: Memory*): void;
fn unused_remove(u: Unused*, from: BodyWriter*, to: BodyWriter*, target: OpTarget*, callees: Callees*, summary: FunctionSummary*): void;
fn loops_find(l: Loops*, body: Body*, callees: Callees*, target: OpTarget*): bool;   // whether there is anything to do
fn loops_write(c: LoopCopy*, l: Loops*, to: Memory*): void;

// operation_chains. Behind everything else. Set the budget and the relation once.
fn chains_find(c: Chains*, body: Body*, target: OpTarget*): bool;     // whether there is anything to do
fn chains_write(c: Chains*, writer: BodyWriter*): void;               // leaves comparisons and blocks that nobody needs

// operation_rounds. For a loop without another one in it. Set strides.budget and strides.target once. Without ranges, hand over null.
fn rounds_find(r: Rounds*, rows: MemoryRows*, ranges: Range*, around: u32, most: u32): void;   // at_once, why, checks and last
// operation_strides. Also for rows without a loop, which have one round. Then `around` is 0.
fn strides_find(s: Strides*, rows: MemoryRows*, ranges: Range*, around: u32, first: u32, end: u32): void;
fn stride_meets(s: Strides*, a: StrideAccess*, b: StrideAccess*, first: u32, most: u32): u32;  // after how many rounds a touches what b touches now

// operation_optimize. One function in the memory of one worker. `result` gets a finished body of its own. whole_frame is
// for the program's own code: the variables of the modules stand at the beginning of its frame.
fn optimize_first(w: OptimizeWorker*, body: Body*, begun: OpRelation*, callees: Callees*, whole_frame: bool, result: Body*, summary: FunctionSummary*): WorkBudgetError;
fn optimize_second(w: OptimizeWorker*, body: Body*, begun: OpRelation*, callees: Callees*, whole_frame: bool, result: Body*): WorkBudgetError;   // nothing in `result` if nothing changes
fn optimize_third(w: OptimizeWorker*, body: Body*, begun: OpRelation*, callees: Callees*, whole_frame: bool, result: Body*): WorkBudgetError;    // the same
```

Each walk remembers the first error in its writer, as `operation_body` does. Nobody asks in between.

### What became of a row

Temporal, a debugger and a profile want to know which work of the program a new row does, and where an old row has gone. They set `relates` in the optimizer. Nobody else pays for it: no row grows, and a walk only asks once for each row whether somebody wants to know.

**No pass counts as done without this.** For every row of level 0 it says which rows have taken its place, or why there is none. That goes for packing, for callees and for loops, and later for vectors. A pass may be bold inside of one result: 64 rounds can become one loop or one vector. But results that can change each by itself stay apart here, so the relation says which lane belongs to which round. What others notice is done by a row of its own for each old one that asked for it.

**Each new row names the old one that asked for it**, or 0 if a pass needed it for itself, such as the parameter that carries a variable around a loop. **Each old row has a fate:**

| Fate | Its value is now | Example |
|---|---|---|
| `Done` | in the row that was written for it | |
| `Shared` | in a row that was written for another one | `a + b` for the second time |
| `Carried` | in the row that it handed on | the load of a variable that became a value, a parameter that is always the same |
| `Known` | a constant | `3 * 4` |
| `Straight` | it had none, and only said where to go on | an `if` whose condition is known |
| `Unneeded` | nowhere, because nobody could notice it | an `end` whose result nobody uses. The relation still says where it stands |
| `Unreached` | nowhere, because no way leads there | |

An old row can have several new ones, because a callee stands in place of several calls. So old rows are numbered through all copies: first the function itself, then one copy for each call that was replaced, with the call it replaces. A round of an unrolled loop gets a copy of its own, too, because the same old `if` can be decided in one round and open in the next. If the test of a loop goes to its end, the rows up to the test have two copies, one in front of the loop and one at the end of each round, for each way to the next one. Ways that have become one in the meantime each have theirs. What one walk did and what the walk behind it did are joined into one relation, in one go over both.

**What a run is charged.** Each row of level 0 that runs is one step. A call also takes the frame of its callee, rounded up to 16 bytes, and is one more open call. There are limits for all three, and a recorded run has to end at the same place at every level, although the call is gone. So each copy keeps the frame that its call took. The rest follows from the rows of level 0. The first recorded run that uses optimized rows will ask for more, and nobody else pays for it:

- At each row where ways divide or meet stand three numbers: how many old rows have run since the last such row, and the most open calls and frame bytes that the piece in between reaches. That is one subtraction and two comparisons for each straight piece.
- An `if` whose ways cost different numbers of steps stays, because nobody could tell afterwards which one it was. If the rows are recorded one by one, every undecided `if` and `switch` stays.
- Several tests that become one `switch` keep the first of these rules. Each case belongs to one test, so the number of old rows on the way to it is known. For the second one, the limit `switch_tests` is 0.

**What a function has used of others** is noted as well, one entry for each callee: its rows, only its size, its effects, or what it does with the addresses it gets. Whoever keeps finished functions compares just these. The entry names the function, because two functions can have the same bits and read different variables. No digest shows that.

The test runs each random program twice in the model, before and after, and writes down every value. What an old row had must have been a value of its new row, in the same order.

**No walk contains a number of an output.** A processor, a graphics card and the bytecode pay differently for a `select`, a call or a copied row. So every limit stands in `OpLimits`, one table for each output and level.

**A function beyond a limit is never an error.** It gets less optimization.

| Beyond | What happens |
|---|---|
| 4 cells handed over for each row, plus 1,000, or 64 cells in one variable | the variable stays in memory |
| 1,024 bytes of variables in memory, if the callee has any | the call stays a call, because its caller may call itself again and again |
| 64 calls inside of each other, all of them replaced | the call stays a call. Each row names all calls by which it came, so without a limit a chain of short functions would cost the square of its length |
| the size that a caller may reach | the other calls stay calls |
| the size that all unrolled loops of a function may add | the other loops stay loops |
| 65,536 `{ }` inside of each other | calls and decided branches that need another one stay as they are |
| 65,504 types in a body, because of its callees | their calls stay. If that isn't enough, the function stays as the last finished walk left it |

Each limit counts rows, entries or depth, in the order of the rows. None counts time, bytes or free memory. So the result is the same with every number of workers. The budget of the compiler is different: if it refuses memory, the build ends with that error, as everywhere else.

**Shaders.** The order is: checked program, rows, this optimizer at level 1 or 2, `backend/device_fit`, writer. [Rows for graphics cards](shader-rows.md) says the same from the other side. `device_fit` uses the same door. Rows with the effect `OpTogether`, such as a barrier, are never moved, copied, reused or put under another condition.

## g) How it is proven right

| Test | What it compares |
|---|---|
| Rules | each one alone: both sides with all bytes, signed, unsigned, as bools and as floats, with and without traps. It has to be cheaper, so that no two undo each other, and never slower. Then as rows of all 13 classes, where each has to be used. Then 6,000 rounds of random operations |
| Arithmetic | all pairs of bytes with the model's own definition, and the edge values of the other types |
| Ranges | all pairs of ranges of 4-bit numbers: no result lies outside |
| Each walk | random functions (`tests/operation_random.tower`) before and after it: `operation_check` finds nothing, and the model of the rows gives the same results, output, memory and place of a trap |
| All walks | the same after each of them, and the execution suites at levels 0, 1 and 2 |
| Workers | the same bytes with 1, 2, 4 and 8 workers, and with the jobs in a shuffled order |
| Size | one function with 1,000,000 rows, and one with 10,000 `{ }` inside of each other. Twice the rows may take 2.2 times the steps |
| Speed | counts and no times: steps of the compiler for each row, and operations that the benchmarks execute |

A rule can later be proved for every word and not only tried. It is data, so a small program can write it as a theorem for Lean, as `check/area_proofs.tower` does for a checked program. That program is new work.

**Planted faults.** A test that never failed shows nothing. So each part is broken on purpose, and its test has to fail.

| Part | Faults that have to be found, at least |
|---|---|
| Look | overlapping cells become values, a variable that an inner loop writes is missing in the list of the outer one |
| Simplify | a value is used behind its `}`, two ways with different values give no result, two traps change places |
| Two comparisons as one | one number is missing or too many at each end of an interval, a sign is overlooked, two ways are joined although somebody can tell them apart, the relation forgets one of them |
| Several tests as one `switch` | a number goes to another test than the first one that it fits, a case that comes back hides the next test, a case goes on at another place, the value of a `}` that is gone comes out nowhere |
| Rules, ranges | a rule for unsigned numbers used for signed ones, a sum that wraps around, a range that stays behind the end of its part |
| Memory | a store through an unknown pointer is overlooked, a loop keeps the state from in front of it |
| Inlining | a `return` in a loop leaves only the loop, two calls share variables that live at the same time |
| Unused | a trap is dropped, a parameter goes from one list and not from the other |
| Loops | one round too many, a load moves in front of a store, a division in front of its test, a round has the numbers of another one |

## h) What it costs

The first two tables are from the trial. All counts are exact. The times were measured while other work used every processor, so they will be repeated, and should fall.

| Walk | Time for each row it reads | All 904 functions |
|---|---:|---:|
| Look | 32 ns | 2.6 ms |
| Simplify, with values, memory and rules | 136 ns | 10.9 ms |
| Unused | 22 ns | 1.3 ms |
| Writing and packing what is kept | 98 ns | 5.9 ms |

- **Measured in one go they take 22 ms, or 274 ns for each row of level 0.** 80,361 rows became 59,908, 14,001 loads 5,696, and 11,182 stores 4,060. `operation_check` found nothing wrong.
- Half of the functions have at most 45 rows. The first half takes 12 µs for 45 rows, and I expect 30 µs for both. The goal for a small function at level 2, with machine code, is 90 µs, then 60. Today LLVM takes 457.
- A finished function has 34.7 bytes for each row. The goal is 32 at level 0 and 75 at level 2. All columns of a worker had 273 KB at the highest point.

**What inlining brings.** Time and size are those of the same 904 functions. The last two columns are a program that works with nine parts of the library, run in the model. Before any walk it executes 18,269,777 rows.

| Callees put in place | Time | Functions left | Rows | Rows executed | Calls executed |
|---|---:|---:|---:|---:|---:|
| none | 26.0 ms | 904 | 59,895 | 9,925,899 | 141,693 |
| finished, up to 8 rows | 28.1 ms | 733 | 66,703 | 9,842,580 | 95,973 |
| finished, up to 16 rows | 37.8 ms | 630 | 72,755 | 9,706,605 | 79,198 |
| finished, up to 40 rows | 55.2 ms | 536 | 113,147 | 9,420,868 | 30,794 |
| finished, up to 80 rows | 62.3 ms | 471 | 160,438 | wrong, see below | |
| as they were written, up to 8 rows | 37.2 ms | 752 | 68,121 | 9,850,874 | 96,834 |

So level 1 takes callees of up to 8 rows: 8% more time for the optimizer, 32% fewer calls. Finished callees are cheaper than written ones, because nothing is simplified twice. The trial had no limit for a caller. Its code is gone, and with it the one wrong number that it gave with callees of up to 80 rows.

**The modules themselves**, with the same 904 functions, on 31 December. `operation_check` finds nothing wrong at any of these sizes, and the program with the nine parts of the library prints the right numbers in the engine, also with callees of up to 200 rows.

| Callees put in place | Time | Functions left | Rows | Loads | Stores | Calls |
|---|---:|---:|---:|---:|---:|---:|
| before | | 904 | 80,361 | 14,001 | 11,182 | 6,746 |
| none | 31.7 ms | 879 | 56,928 | 5,408 | 4,022 | 6,538 |
| up to 8 rows | 36.8 ms | 746 | 64,158 | 7,197 | 5,392 | 6,046 |
| up to 40 rows | 53.6 ms | 559 | 105,434 | | | |
| up to 80 rows | 76.7 ms | 517 | 154,087 | | | |

For the line with none, the trial took 26.0 ms, on the same busy computer at another time.

## i) What to read, and what to take

LLVM and MLIR at 23.1.8, Cranelift in wasmtime 52.0.1, Go 1.27.5, Binaryen 134. I looked up every name in these versions.

| Part | Read | Take | Leave |
|---|---|---|---|
| Look, cells | LLVM `SROA.cpp` `splitAlloca`, `presplitLoadsAndStores`. `PromoteMemoryToRegister.cpp` `rewriteSingleStoreAlloca`, `RenamePass` | how accesses to one struct are told apart, copies cell by cell | places for phi, loads of half a cell |
| Simplify | Cranelift `egraph/mod.rs` `insert_pure_enode`, `optimize_pure_enode`, `get_available_block`. LLVM `EarlyCSE.cpp` `processNode` | rules, constants and reuse when a value is made, in one walk | the e-graph itself |
| Decided by the way, `select` | LLVM `JumpThreading.cpp` `computeValueKnownInPredecessorsImpl`. `SimplifyCFG.cpp` `speculativelyExecuteBB`, `foldTwoEntryPHINode` | the cases that occur, and the limits for `select` | copying blocks |
| Chains | LLVM `SimplifyCFG.cpp` `simplifyBranchOnICmpChain`, `foldValueComparisonIntoPredecessors`, `ConstantComparesGatherer` | which tests belong together, and how the numbers of one are found | one test after the other, until nothing changes |
| Rules | see b) | rules, and each condition that we need instead of a promise | everything that follows from undefined results |
| Memory | Cranelift `alias_analysis.rs` `process_inst`, `get_last_store`. LLVM `BasicAliasAnalysis.cpp` `DecomposeGEPExpression`, `aliasGEP`. `MemorySSA.cpp` `instructionClobbersQuery` | the last change as part of the key, the walk over stores that can't touch | rules by type, a graph of memory |
| Inlining | LLVM `InlineCost.cpp` `CallAnalyzer`, `InlineFunction.cpp` `InlineFunction`. Binaryen `Inlining.cpp` `worthFullInlining`. Go `inline/inl.go` `inlineCostOK` | what makes a callee cheaper here, limits for large callers | inlining of parts, exceptions |
| Order | Go `gc/compile.go` `compileFunctions` | longest first, scratch for each worker | |
| Ranges | LLVM `ConstantRange.cpp`, MLIR `InferIntRangeCommon.cpp`. Go `ssa/prove.go` `update`, `flowLimit`, `ssa/loopbce.go` `findIndVar` | the formula for each operation, facts from a branch, parameters with a step | a solver that repeats until stable |
| Unused | Go `ssa/deadcode.go` `liveValues`, LLVM `ADCE.cpp` | | |
| Loops | LLVM `LoopRotationUtils.cpp` `rotateLoop`, `LICM.cpp` `hoistRegion`, `canSinkOrHoistInst`, `LoopUnroll.cpp` `UnrollLoop`, `ScalarEvolution.cpp` `createAddRecFromPHI`, `computeExitCountExhaustively` | when each step is allowed, the number of rounds by counting them | its expressions, the many shapes of loops |
| Division by constants | LLVM `DivisionByConstantInfo.cpp` | all of it, line by line | |

**Not ported at first:** `dse`, `memcpyopt`, `sccp`, `reassociate`, `indvars`, strength reduction, unswitching, `loop-idiom`. In the measurements for the plan, none of them saved more than 2% of the instructions of four or five library programs. Without `inline` they take 1.27 to 1.93 times as long, without `instcombine` 1.01 to 1.23 times. Nobody has measured this for the compiler itself, so the same count runs over `semantics.tower` and the parser once level 2 exists. From HotSpot we only read, because of its license.

**Strength reduction** has a count of its own, because our loops walk over arrays of structs. An address on x64 has room for a factor of 1, 2, 4 or 8. These are the `index` rows in loops after level 1, by the size of an element:

| Size of an element | The multiplication takes | `check.tower` | `semantics.tower` |
|---|---|---:|---:|
| 1, 2, 4, 8 | nothing | 938 | 1,012 |
| 16, 32, 64, 1,024 | one shift | 86 | 70 |
| 24, 40, 72 | one more `lea` | 65 | 55 |
| others | one multiplication | 81 | 46 |

`site` has counted how often they run, for eleven kernels and nine parts of the library, in the model of the rows. Every `index` that ran in a loop had an element of 1, 4, 8 or 16 bytes. So there is no strength reduction at first. **Open:** the same count for the compiler at work, where the last two lines of the table stand.

## j) Open questions

| Question | My suggestion |
|---|---|
| A field of a struct that was never written keeps what the memory held. As a value it has none | It is 0. That is one of the contents it could have had |
| The place of a variable in the frame changes when a call is inlined. So a program that prints the address of a local prints another number at level 2 | Accept it. Heap addresses stay the same |
| Where does an entry of `accesses` with a group for the option "addressing `object`" come from? | From the builder of the rows. The passes only hand it on |
| Labels inside of 128 `{ }` are an error today, and the blocks of a) make functions deeper | The limit rises to 65,536 with the first pass, as the page on instructions says already. No walk calls itself |
