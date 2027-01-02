# WebAssembly from rows

Tower's own writer for WebAssembly goes over the [rows](tower-instructions.md) of a function and writes its code. It is the same writer for every level. Without optimization it gets the rows as the checker's program gives them, and later it gets what the optimizer makes of them. This page says what the writer does with each part of a function, and how we find out that it is right.

**State on 1 January 2027:** all steps exist. `--backend tower` takes them at the levels 0, 1 and 2, for an object or a program from one source with `--target wasm` or `wasip1`. The execution suites and the programs for every engine run this code. What doesn't work yet ends with a message, see [what is missing](#what-is-missing). Without the option WebAssembly still comes from LLVM at every level. The option chooses between the two until Tower's writer is as good, and nothing else does.

## The order

| | Step | Who else uses it |
|---|---|---|
| 1 | Checked program to rows | every output |
| 2 | The shared optimizer, at levels 1 and 2 | every output |
| 3 | Labels to blocks, for functions that have labels | shaders, C |
| 4 | Where each value is kept, `backend/wasm_places.tower` | |
| 5 | The code of each function, `backend/wasm_code.tower` | |
| 6 | The object file, `backend/wasm_object_write.tower` | |
| 7 | Tower's linker for WebAssembly | as today, also for objects from C |

Steps 4 and 5 look at one function and nothing else, so each function is one job. Places that depend on the rest of the program stay open in its code, with a note of what belongs there. Step 6 puts the functions together in the order of the program and fills in these places. So the code is the same with any number of threads, and the code of a function stays the same when something else in the program changes.

An object file stays what it is today. So the runtime, archives, the WASI SDK and the tests keep working while both writers exist, and a program can even have parts from both.

## Where a value is kept

WebAssembly has a stack for the operands of the next instruction, and any number of locals.

- **A value that only one row uses stays on that stack**, if it lies on top when the row comes. Then it costs nothing. Constants, the places of variables and values in locals are pushed where the first operand behind them begins. So no row ever moves, and nothing has to be proved about the order of effects.
- **Every other value gets a local.** Two values share one if they have the same kind and are never needed at the same time. `operation_uses` already says how long each one is needed. So a large function needs few locals. V8 refuses a function with more than 50,000, and through LLVM a small program that Temporal records comes to 52,000 without optimization.
- **Values that become each other share a local**: a variable of a loop, what each round makes of it, and the result of an `if` that changes it on one way only. So nothing is moved at the end of a round, and `if c { x += 1; }` needs no second half. `compiler/operation_places.tower` finds them, as it does for the registers of the bytecode. Where both values are needed at the same time, `next` pushes all new values and then stores them from the last to the first. So they can change places without a copy.
- **One result** of a block, `if`, `switch` or loop goes over the stack, and one instruction behind its end stores it. If one of the ways has it in the right local already, each of the others stores it itself. Several results go through locals.
- **A row that gives its operand back has no code**, and its users read the operand: the first field of a struct, an index of 0, and `convert` or `bits` between whole numbers that look the same here. Of a conversion that can fail, only the test is left.
- **Variables in memory** lie in a part of memory that grows downwards from `__stack_pointer`, as today. A function without such variables doesn't touch it. One that returns at several places gives its part of the stack back at one.

To move rows so that more values can stay on the stack is work for the optimizer. C and shader text need the same for nested expressions.

## Parts

| Rows | WebAssembly |
|---|---|
| `block`, `if`, `else` | The same. A half that only jumps becomes `br_if`, and one that does nothing isn't written |
| `loop` | `loop`, in a `block` if something leaves it |
| `switch` | `br_table` if the cases lie close together, else comparisons |
| `leave`, `next` | `br`. Nothing at all if the target follows anyway |
| `return` | `return`, or `br` to the end of a `block` around the whole function, behind which the frame is given back |
| `label`, `jump` | Don't occur behind step 3 |
| `call` | `call`, or `call_indirect` for a value. 0 is no function, so null is found before the call |
| `copy`, `fill` | `memory.copy`, `memory.fill` |
| `print`, `alloc`, `realloc`, `free`, `trap` | Calls of Tower's runtime, as today |

Behind an `end` that no path reaches stands `unreachable`, because WebAssembly's rules can't see that.

**A round ends with one jump.** The optimizer puts the test of a loop at its end: an `if` that leaves, and `next` behind it. Here the condition is turned around and is the `br_if` to the next round. What the `if` holds stands behind that. So the program falls out of the loop there, and most loops need no `block` around them.

## Numbers and addresses

- `bool`, whole numbers up to 32 bits, pointers and `usize` are `i32`. Narrow ones hold only numbers of their own type, with their sign. So C functions get what they expect. `i64`, `u64`, `f32` and `f64` are what they are.
- `+`, `-`, `*` and `<<` on narrow numbers are followed by the instruction that brings them back to their width. The count of a shift is taken modulo that width.
- A load fills 64 bits itself, and a store takes the lower part of 64 bits. So the conversion between them has no instruction.
- **Wherever a row can trap, the test stands in front of it**, with the message and the place in the source. WebAssembly traps too, but without a message. No test is written if a constant shows that it can't fail, such as in a division by 10.
- A float that became a NaN gets Tower's one pattern of bits, as today. In native mode it keeps what the processor gave, but `min`, `max`, `sqrt` and the four that round always give that pattern. Conversions to whole numbers compute here what the software routine does today.
- A constant offset becomes part of a load or store for variables in memory, because their addresses can't wrap around. For variables of the module and for text it is part of the address that the linker fills in. For other pointers it has to wait for `--address-semantics object`.
- Addresses are plain numbers. Code that has to work at any address adds the base first. Today every program gets such code unless it asks for the other kind, and that turns around.

The writer may use what every browser of the last years has: sign extension, several results of a function, copying and filling memory. Vectors, atomic operations and others come only with `--target-features`. So far the writer refuses a function with an atomic operation, and there are no rows for vectors.

## One table for all instructions

`backend/wasm_rules.tower` has a line for each instruction: its name, its number, what it takes, what it gives and what stands behind it in the code. The writer, the disassembler, the validator, the tool that counts instructions and the tests read the same lines. An operation that is one instruction needs nothing but a line.

## Places in the source

For each function the writer also gives a list: from this byte on, the code comes from that place in the source. The linker moves it along with the code. The view of the code beside its source reads it, and so can a debugger later. Names of functions go into the `name` section, as today.

## Tests

- Functions of rows, written by hand, one for each case above, with the code that they should get in words. Thousands of random functions follow. A validator in Tower, `backend/wasm_validate.tower`, written from the specification and not from the writer, has to accept the code of all.
- Every program of the execution suites also runs as WebAssembly. Its output, its memory, its message and the place of the message have to be those of the checked program. A small interpreter for WebAssembly, `tests/wasm_run.tower`, runs them in the same process, so this needs no browser and takes seconds.
- Node runs the same modules, all in one process. So a mistake can't hide in our interpreter and our writer alike.
- The same bytes with 1, 2, 4 and 8 threads, and on every computer.
- Programs with known results for every engine, `tests/engines.tower`.
- The compiler of the page, made from rows at level 2, without and with threads, `webassembly/page`. It is the largest program that we have. The bytecode that it writes in Node, with 1 and with 8 workers, has to be that of the compiler of this computer.

## What counts as done

**Level 0:** all tests above, and building is at least as fast as through LLVM. The page can then run a program as WebAssembly without loading LLVM.

**Levels 1 and 2** need the shared optimizer. Then, as decided: no larger than today's code, at most 1.2 times today's run time, and the tests of the playground pass with LLVM's image blocked.

**Not part of this:** recording for Temporal is a step on the rows that all outputs share. Until it exists, such programs go through LLVM.

## What is missing

`--backend tower` ends with a message for each of these. Nothing goes through LLVM by itself.

- Several sources in one command (`--unit`), tests, pages and Stronghold.
- Shaders in a program, modules that a running program exchanges, and recording for Temporal.
- Vectors and memory that several threads share (`--target-features`), `--cpu`, `--optimize size` and `--small-aggregates registers`.

The compiler in the page doesn't have this writer yet, because its download may have 5 MiB at most.

### Several threads

**The compiler in the page needs no atomic rows for its threads.** Its version with threads links the same objects as the one without. Threads, semaphores and locks are functions of the WASI SDK's library for `wasip1-threads`. Tower's linker writes the shared memory and the start that copies the data into it once. Both versions are made from rows in every check, without any part from LLVM, see [Tests](#tests). Nobody has run all tests in Node with them yet, or several workers for a long time.

**Programs with threads** can't be made for WebAssembly today, also not through LLVM. They need:

- The rows from `atomic_load` to `atomic_compare_exchange` as instructions, for 4 and 8 bytes, with the tests for null and for the alignment in front of them. [The table of instructions](../scaffolding/backend/wasm_rules.tower) has them. The check of a module, the program that runs it in the tests and the one that counts have to learn them.
- `--target-features +atomics` and a shared memory in the command and in its link.
- A way to start a thread in the page and in WASI, each with a stack of its own, and a lock around the allocator.
- Rows for waiting and waking, as soon as the WASI SDK's library isn't used any more.

## Sources

- WebAssembly specification 3.0: section 3 and the appendix on validation, section 5.4 for the numbers of instructions.
- WebAssembly tool conventions, `Linking.md`: object files.
- LLVM 23.1.8, `lib/Target/WebAssembly`: `WebAssemblyRegStackify.cpp` for which values stay on the stack, `WebAssemblyRegColoring.cpp` for sharing locals, `WebAssemblyFrameLowering.cpp` for variables in memory.
