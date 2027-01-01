# The shared optimizer

One optimizer for every output: bytecode, WebAssembly, shaders, x64, arm64, C and BrightScript. It reads finished functions of [rows](tower-instructions.md) and writes new ones. This page says how it works, how it is cut into parts, and what each part promises to the others.

**State, 1 January 2027:** designed and tried, and no compiler uses any of it. The numbers on this page come from a trial over the 904 functions of `scaffolding/check/check.tower`, if nothing else is said. [The modules](#f-the-modules) says which parts exist.

The [Temporal design brief](temporal-shared-optimizer.md) proposes what
to preserve when a pass copies, combines or drops rows. An inlined loop
could run many calls together while an edit to one result still wakes
only the readers of that result.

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
| 5 | **Loops**: find, then copy | the function of 4 | new rows | tests at the end, fixed work in front, short loops unrolled |
| 6 | 1 to 4 again | the rows of 5 | the final function | |

Level 1 runs 1 to 4, and puts finished callees of up to 8 rows in place of their calls. Level 2 runs all. Walks 5 and 6 are left out for a function in which 5 finds nothing to do. 533 of the 904 functions have no loop, so they need only the first four. Vector code goes between 5 and 6 later.

A function with labels is turned into blocks before all this (`site`). No pass here ever sees a `label` or a `jump`.

### Why a look comes first

The `param` rows of a loop stand directly behind the `loop` row. So whoever writes that row must know already which variables the loop changes. One look at the old rows finds this, and everything else that must be known early:

- **Which variables become values.** A *cell* is one place in a variable: the variable, the offset and the type of the access. A variable stays in memory if its address is used for anything but loads and stores of cells, or if two of its cells overlap.
- **Which cells each `{ }` writes**, if the variable was made in front of it. An inner region hands its list on to the outer one.
- **How each `{ }` ends**: how many ways lead out, and whether a part ever reaches its end.
- **Which calls are inlined**, see d).

A function can have many variables and deep nesting, and then the lists grow with their product. So all lists together may hold 4 entries for each row. Beyond that a variable stays in memory.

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
| A region whose result only decides the `if` behind it | See "Decided by the way" |
| Rows behind a `leave`, `next`, `return` or `trap` | They are not read |

**A value can be used where its `{ }` is still open.** Each new row remembers the row that began the part around it. This one comparison takes the place of a dominator tree, because the rows stand in its order already.

### Decided by the way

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
- A `leave` is kept only if something behind it, in the `{ }` that it leaves, is kept. So `if c { return; }` at the end of an inlined function disappears with its condition.

A loop stays unless its number of rounds is known. The walk notes at the same time what the function can do, which is the summary for its callers.

## b) The rules

A rule says that one operation can be written as a cheaper one. There is one door, `value_add`. Every new row goes through it. It applies the rules until none fits, then looks whether the same work was done already, and only then writes a row.

**Rules are data**, written with Tower's own operators:

```tower
s.rule(x % c, x & (c - 1)).only(RuleUnsigned).given(power(c));
```

`x`, `y` and `z` stand for any value, `p` for a bool, `c`, `d` and `e` for numbers. These lines run once when the compiler starts and build one table for all workers, in about 0.2 ms.

- **The right side is one operation, a value of the left side, or a number.** So a rule never adds a row, and nobody counts who else uses the values in between. It is never slower than the old operation: `x * 3 + x` stays a sum.
- **Each rule stands there once.** Where operands may change places, both ways are tried, and `x < y` is also found as `y > x`. Cranelift writes four to eight lines for that.
- **Conditions are terms, too**, computed by the same arithmetic as the program.
- **What depends on types is a function**: conversions, addresses, and floats.
- The sources stand above each family, as [Ported code](ported-code.md) wants it.

**Why data, and not a function for each operation?** Both were tried with the same 65 rules. A search joins three words with one bit for each rule: one for the first operand, one for the second, one for the type. So 80,361 rows needed only 4,667 comparisons, and 758 of them fitted. That takes 16 to 19 ns more for a row than functions do. In return the tests, the documentation and the proofs read the same rules.

**Constants are not a rule of their own.** An operation on two numbers is computed by `compiler/scalar_arithmetic.tower`. Both interpreters will use the same function, so a program computes the same at every level. It returns a fault where the program would trap, and then the row stays. On a graphics card nothing traps. So with the fault comes the number that such an output has there, such as `x / 0 = x`.

### What a rule must keep

- Traps. `x / x`, `0 / x` and `x % x` stay as they are unless `x` is known not to be 0. LLVM and Mesa fold them, because there a division by zero can't happen.
- `x / -1` traps for the smallest number, `-x` does not.
- `x < y + 1` is not `x <= y`, because sums wrap around. LLVM needs a promise for this, we need a range from e).
- Bits of floats. A sum turns every NaN into the one with fixed bits, so `x * 1` is `x` only if `x` came from arithmetic. `x + 0` is never `x`, because of `-0`. `x - 0` follows the rule of `x * 1`.

### The first 232

| Family | Rules | Sources |
|---|---:|---|
| Sums and differences | 29 | Cranelift `opts/arithmetic.isle`, `opts/cprop.isle`, LLVM `InstructionSimplify.cpp` |
| Products, quotients, rests, and powers of two in them | 17 | the same, LLVM `visitMul`, `visitUDiv`, `visitURem` |
| `and`, `or`, `xor`, `not`, and two comparisons joined | 62 | Cranelift `opts/bitops.isle`, `opts/icmp.isle` |
| Shifts, and masks made from them | 23 | Cranelift `opts/shifts.isle`, Go `generic.rules` (there a count of the width or more gives 0) |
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

| Two accesses never touch each other if | Known from |
|---|---|
| they have the same base and their bytes don't overlap | the short chain of `field` and constant `index` rows |
| both bases are different `local` rows, or different variables of modules | the base |
| one base is a `local` whose address never leaves the function, and the other is not based on it | the look |
| their entries in `accesses` say so | the access |

There is no rule by type, because Tower's pointers can be cast. A call changes the state unless the summary of the callee says that it writes nothing. It never touches a `local` whose address stays in the function.

These always stay, in their order: accesses with a memory order, `alloc`, `realloc`, `free`, calls that can be noticed, group operations of shaders. No load is added that the program would not make. `alloc` and `free` are never removed, because heap addresses have to be equal in every engine.

**What becomes a value.** 2,514 of 2,635 single variables did in the trial, but only 463 of 2,740 structs and arrays. Of the others, 1,732 stay because a call gets their address, 423 because a `fill` clears them, 114 because of an index that isn't known, and none because of a `copy`. So inlining matters most here. After it comes `fill`: with known numbers it writes its byte into each cell. A `copy` between two variables that are cells is one value for each.

## d) Inlining, and the order of the functions

**The callee is finished first.** Functions call each other, so they form a graph. `library/graph_components.tower` puts those that call each other in a circle into one group. A function starts its first half when all groups that it calls into are done. Inside a group nothing is inlined.

A call does not have to be visible for this: every function that a body names is a constant in it, also one that is only handed on. So the constants of the level 0 rows give the graph, without a walk over the rows, and every call that inlining makes visible later leads to a finished function.

**When a call is inlined.** The size is the number of rows after the first half, without parameters and `return`.

| Size | Level 1 | Level 2 |
|---|---|---|
| up to 8 rows | always | always |
| up to 40 | no | yes. 10 more for each argument that is a constant which decides a branch inside, or the address of a local that then becomes values |
| up to 400 | no | if this is the only call of a function that nobody outside can see |
| a function that calls itself, is larger, or never returns | no | no |

A caller may grow to four times its size plus 1,000 rows. Its calls are decided in the order of its rows, by facts of the callee and of the caller alone. So the result does not depend on the number of workers or on who is ready first. The numbers of level 2 are a first choice, and h) has what they cost.

**How.** The walk reads the rows of the callee as if they stood in place of the call. Its parameters are the arguments. `return` leaves a block around it, or is nothing if it is the last row. Its variables get places behind the frame of the caller, and calls that don't overlap share them. Each row keeps its place in the source and the call it came through.

**Jobs.** One coordinator owns the graph. A job is a list of functions that are ready, about 2,000 rows together, longest first, because handing out a job costs more than a small function. Each worker has its own scratch and two writers. Finished functions and summaries are read only. The coordinator publishes them after the join, in the order of the program.

**After an edit.** Each half has a key: the digest of the function's rows, the level, the target, the version of the compiler, and for each callee either the digest of its rows, if it was small enough to be inlined, or that of its summary. If a changed callee has the same summary and rows as before, its callers stay as they are. This is also the price of small calls at level 1: 171 functions of the trial disappear in their callers, with about 13 calls each. An edit in one of them writes these callers again. A callee that grows beyond 8 rows, or comes below, does the same once.

## e) Loops and ranges

**Facts.** Each new row with an integer, a `bool` or an address has a range: the smallest and the largest number it can be, in the order of its type. They follow from the operation and the ranges of its operands. A range with one number is a constant. In a part of an `if`, its condition is known, so `i < n` gives `i` a largest number there. The older range comes back at the end of the part.

In the trial they took 98 ns for each row, almost as much as the rest of the forward walk, and without the loop pass they decided 3 branches in 60,513 rows. So level 1 and the first half run without them.

**What removes a bounds check.** `if i >= n { trap }` in `loop { if i >= n { break; } ... }`:

1. The same comparison again is the same row, and that row is known to be false here.
2. A comparison of the same two values with another operator is looked up under its relatives.
3. With different numbers the ranges decide: `i < n` and `n <= 64` give `i <= 63`.
4. A loop parameter that starts at `a` and grows by a constant step, while a test keeps it below `n`, is between `a` and `n - 1`. This needs the proof that the step can't wrap around, and `n` as the bound gives it. The loop pass hands this range over to the walk behind it.

**What a pass has proved stands in the row.** `c` of an `index` is 0 if nothing has to be tested. `c` of `div`, `rem` and `convert` is 1 if the row can't trap where it stands. Then it may vanish when nobody needs it, and a writer leaves out the test. It may move only to a place where the same is known. Two equal rows count as equal whatever their `c` says. This comes into `operation_types` right after the shifts, in one commit with the checker and the model.

**The loop pass** looks once, then copies once.

| Step | What | When |
|---|---|---|
| Find | the tree of loops, what each one writes, which rows change in it, parameters with a constant step, the number of rounds | always |
| Test at the end | the rows in front of the first `leave` are written once in front of the loop, and once at the end of each round | those rows are at most 16 and write nothing |
| Move out | a row whose operands come from outside stands in front of the loop. A load too, if nothing in the loop can write there and it runs in every round. A row that can trap, only if it is the first effect of every round | the loop runs at least once, which the step before has made sure of |
| Unroll | the whole loop becomes its rounds, one behind the other | the number of rounds is known, and rounds times rows are at most 200 |

Then walks 1 to 4 clean up. Unrolling needs no other change, because a round is only one more copy of the same rows with other numbers for its parameters.

## f) The modules

Every part is a module of its own, and no compiler links it until the last one is ready. All of them need only `operation_types` and `operation_body` to be written and tested.

| Module in `compiler/` | Lines | What | Uses | State |
|---|---:|---|---|---|
| `operation_target` | 24 | What an output can do, and its limits | | done |
| `scalar_arithmetic` | 130 | The one definition of arithmetic on numbers | `library/float_bits` | done, workers |
| `operation_ranges` | 491 | Ranges, and what a condition says about them | `scalar_arithmetic` | done, workers |
| `operation_rules`, `_rule_list`, `_rules_typed` | 476, 315, 187 | Terms, the table, the match. The rules. Those by type | `scalar_arithmetic` | written, being tested |
| `operation_values` | 270 | The door | rules, ranges | written |
| `operation_memory` | 210 | States, and what can't touch each other | values | written |
| `operation_look` | 600 | Walk 1 | | tried |
| `operation_simplify` | 800 | Walk 2, without calls | look, memory | tried |
| `operation_inline` | 350 | The decision, and the callee in place of the call | simplify | tried, with a fault |
| `operation_unused` | 500 | Walks 3 and 4, and the summary | | tried |
| `operation_loops`, `operation_loop_copy` | 600, 500 | Walk 5 | values | open |
| `operation_optimize` | 500 | Levels, order of the functions, jobs, keys | all | open |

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
fn value_back(v: Values*, row: u32): void;                        // takes back this row and all behind it

// operation_memory. The door for every pass that looks at memory. Set values once.
fn memory_begin(m: Memory*, rows: usize): void;                   // begins the values, too
fn memory_add(m: Memory*, op: Op, origin: u32): u32;              // 0 for a store that changes nothing
fn memory_loop_writes(m: Memory*): void;                          // behind a `loop` in which something writes
fn memory_hidden(m: Memory*, local: u32): void;                   // the address of this variable stays in the function

// The walks. A callee without rows isn't inlined, and one without a summary can do anything.
struct FunctionSummary { effects: u8; returns: bool; size: u32; digest: u64[2]; }
struct Callee { body: Body*; summary: FunctionSummary*; }
struct Callees { program: void*; find: function(Callee, Callees*, Entity*); }
fn look(l: Look*, body: Body*, callees: Callees*, target: OpTarget*): void;
fn simplify(s: Simplify*, l: Look*, to: Memory*): void;
fn unused_remove(u: Unused*, from: BodyWriter*, to: BodyWriter*, callees: Callees*, summary: FunctionSummary*): void;
fn loops_find(l: Loops*, body: Body*, target: OpTarget*): bool;   // whether there is anything to do
fn loops_write(l: Loops*, to: Memory*): void;

// operation_optimize. One function in the memory of one worker. `result` gets a finished body of its own.
fn optimize_first(w: OptimizeWorker*, body: Body*, callees: Callees*, result: Body*, summary: FunctionSummary*): WorkBudgetError;
fn optimize_second(w: OptimizeWorker*, body: Body*, result: Body*): WorkBudgetError;
```

Each walk remembers the first error in its writer, as `operation_body` does. Nobody asks in between.

**No walk contains a number of an output.** A processor, a graphics card and the bytecode pay differently for a `select`, a call or a copied row. So every limit stands in `OpLimits`, one table for each output and level.

**A function beyond a limit is never an error.** It gets less optimization.

| Beyond | What happens |
|---|---|
| 4 list entries for each row, or 64 cells in one variable | the variable stays in memory |
| the size that a caller may reach | the other calls stay calls |
| the size that all unrolled loops of a function may add | the other loops stay loops |
| 65,536 `{ }` inside of each other | calls and decided branches that need another one stay as they are |
| the numbers of types, constants or rows in a body | the whole function stays as the last finished walk left it |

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
| Rules, ranges | a rule for unsigned numbers used for signed ones, a sum that wraps around, a range that stays behind the end of its part |
| Memory | a store through an unknown pointer is overlooked, a loop keeps the state from in front of it |
| Inlining | a `return` in a loop leaves only the loop, two calls share variables that live at the same time |
| Unused | a trap is dropped, a parameter goes from one list and not from the other |
| Loops | one round too many, a load moves in front of a store, a division in front of its test |

## h) What it costs

All counts are exact. The times were measured while other work used every processor, so they will be repeated, and should fall.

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
| finished, up to 80 rows | 62.3 ms | 471 | 160,438 | one wrong number | |
| as they were written, up to 8 rows | 37.2 ms | 752 | 68,121 | 9,850,874 | 96,834 |

So level 1 takes callees of up to 8 rows: 8% more time for the optimizer, 32% fewer calls. Finished callees are cheaper than written ones, because nothing is simplified twice. The trial had no limit for a caller, so the larger sizes will cost less than here. **Open:** the cause of the wrong number. It has to be found before `operation_inline` is written.

## i) What to read, and what to take

LLVM and MLIR at 23.1.8, Cranelift in wasmtime 52.0.1, Go 1.27.5, Binaryen 134. I looked up every name in these versions.

| Part | Read | Take | Leave |
|---|---|---|---|
| Look, cells | LLVM `SROA.cpp` `splitAlloca`, `presplitLoadsAndStores`. `PromoteMemoryToRegister.cpp` `rewriteSingleStoreAlloca`, `RenamePass` | how accesses to one struct are told apart, copies cell by cell | places for phi, loads of half a cell |
| Simplify | Cranelift `egraph/mod.rs` `insert_pure_enode`, `optimize_pure_enode`, `get_available_block`. LLVM `EarlyCSE.cpp` `processNode` | rules, constants and reuse when a value is made, in one walk | the e-graph itself |
| Decided by the way, `select` | LLVM `JumpThreading.cpp` `computeValueKnownInPredecessorsImpl`. `SimplifyCFG.cpp` `speculativelyExecuteBB`, `foldTwoEntryPHINode` | the cases that occur, and the limits for `select` | copying blocks |
| Rules | see b) | rules, and each condition that we need instead of a promise | everything that follows from undefined results |
| Memory | Cranelift `alias_analysis.rs` `process_inst`, `get_last_store`. LLVM `BasicAliasAnalysis.cpp` `DecomposeGEPExpression`, `aliasGEP`. `MemorySSA.cpp` `instructionClobbersQuery` | the last change as part of the key, the walk over stores that can't touch | rules by type, a graph of memory |
| Inlining | LLVM `InlineCost.cpp` `CallAnalyzer`, `InlineFunction.cpp` `InlineFunction`. Binaryen `Inlining.cpp` `worthFullInlining`. Go `inline/inl.go` `inlineCostOK` | what makes a callee cheaper here, limits for large callers | inlining of parts, exceptions |
| Order | Go `gc/compile.go` `compileFunctions` | longest first, scratch for each worker | |
| Ranges | LLVM `ConstantRange.cpp`, MLIR `InferIntRangeCommon.cpp`. Go `ssa/prove.go` `update`, `flowLimit`, `ssa/loopbce.go` `findIndVar` | the formula for each operation, facts from a branch, parameters with a step | a solver that repeats until stable |
| Unused | Go `ssa/deadcode.go` `liveValues`, LLVM `ADCE.cpp` | | |
| Loops | LLVM `LoopRotationUtils.cpp` `rotateLoop`, `LICM.cpp` `hoistRegion`, `canSinkOrHoistInst`, `LoopUnroll.cpp` `UnrollLoop`, `ScalarEvolution.cpp` `createAddRecFromPHI`, `howManyLessThans`, `howFarToZero` | when each step is allowed, the formula for the number of rounds | its expressions, the many shapes of loops |
| Division by constants | LLVM `DivisionByConstantInfo.cpp` | all of it, line by line | |

**Not ported at first:** `dse`, `memcpyopt`, `sccp`, `reassociate`, `indvars`, strength reduction, unswitching, `loop-idiom`. In the measurements for the plan, none of them saved more than 2% of the instructions of four or five library programs. Without `inline` they take 1.27 to 1.93 times as long, without `instcombine` 1.01 to 1.23 times. Nobody has measured this for the compiler itself, so the same count runs over `semantics.tower` and the parser once the walks exist. From HotSpot we only read, because of its license.

## j) Open questions

| Question | My suggestion |
|---|---|
| A field of a struct that was never written keeps what the memory held. As a value it has none | It is 0. That is one of the contents it could have had |
| The place of a variable in the frame changes when a call is inlined. So a program that prints the address of a local prints another number at level 2 | Accept it. Heap addresses stay the same |
| Where does an entry of `accesses` with a group for the option "addressing `object`" come from? | From the builder of the rows. The passes only hand it on |
| Labels inside of 128 `{ }` are an error today, and the blocks of a) make functions deeper | The limit rises to 65,536 with the first pass, as the page on instructions says already. No walk calls itself |
| Level 1 was planned with at most 10% more time for the whole build than level 0 | It adds 28 ms for the 904 functions. **Open:** the time of that build at level 0 isn't measured yet |
| Should the second half see ranges that the first one found? | The first half has none, see e). The second one computes them again after the loops |
