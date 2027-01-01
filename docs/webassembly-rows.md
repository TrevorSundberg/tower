# WebAssembly from rows

Tower's own writer for WebAssembly goes over the [rows](tower-instructions.md) of a function and writes its code. It is the same writer for every level. Without optimization it gets the rows as the checker's program gives them, and later it gets what the optimizer makes of them. This page says what the writer does with each part of a function, and how we find out that it is right.

**State on 1 January 2027:** a design. Today WebAssembly comes from LLVM at every level, and nothing of this is used yet. `--backend` will choose between the two until Tower's writer is as good, and never by itself.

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
- **Values that a loop carries** have locals of their own. `next` pushes all new values and then stores them from the last to the first. So values can change places without a copy.
- **One result** of a block, `if`, `switch` or loop goes over the stack. Several go through locals.
- **Variables in memory** lie in a part of memory that grows downwards from `__stack_pointer`, as today. A function without such variables doesn't touch it.

To move rows so that more values can stay on the stack is work for the optimizer. C and shader text need the same for nested expressions.

## Parts

| Rows | WebAssembly |
|---|---|
| `block`, `if`, `else` | The same. An `if` that only leaves becomes `br_if` |
| `loop` | `loop`, in a `block` if something leaves it |
| `switch` | `br_table` if the cases lie close together, else comparisons |
| `leave`, `next` | `br`. Nothing at all if the target follows anyway |
| `label`, `jump` | Don't occur behind step 3 |
| `call` | `call`, or `call_indirect` for a value. 0 is no function, so null is found before the call |
| `copy`, `fill` | `memory.copy`, `memory.fill` |
| `print`, `alloc`, `realloc`, `free`, `trap` | Calls of Tower's runtime, as today |

Behind an `end` that no path reaches stands `unreachable`, because WebAssembly's rules can't see that.

## Numbers and addresses

- `bool`, whole numbers up to 32 bits, pointers and `usize` are `i32`. Narrow ones hold only numbers of their own type, with their sign. So C functions get what they expect. `i64`, `u64`, `f32` and `f64` are what they are.
- `+`, `-`, `*` and `<<` on narrow numbers are followed by the instruction that brings them back to their width. The count of a shift is taken modulo that width.
- **Wherever a row can trap, the test stands in front of it**, with the message and the place in the source. WebAssembly traps too, but without a message. No test is written if a constant shows that it can't fail, such as in a division by 10.
- A float that became a NaN gets Tower's one pattern of bits, as today. In native mode it keeps what the processor gave. Conversions to whole numbers compute here what the software routine does today.
- A constant offset becomes part of a load or store if the address can't wrap around: for variables in memory, for variables of the module and for text. For other pointers only with `--address-semantics object`, as today.
- Addresses are plain numbers. Code that has to work at any address adds the base first. Today every program gets such code unless it asks for the other kind, and that turns around.

The writer may use what every browser of the last years has: sign extension, several results of a function, copying and filling memory. Vectors, atomic operations and others come only with `--target-features`.

## One table for all instructions

`backend/wasm_rules.tower` has a line for each instruction: its name, its number, what it takes, what it gives and what stands behind it in the code. The writer, the disassembler, the validator, the tool that counts instructions and the tests read the same lines. An operation that is one instruction needs nothing but a line.

## Places in the source

For each function the writer also gives a list: from this byte on, the code comes from that place in the source. The linker moves it along with the code. The view of the code beside its source reads it, and so can a debugger later. Names of functions go into the `name` section, as today.

## Tests

- Functions of rows, written by hand, one for each case above. A validator in Tower, written from the specification and not from the writer, has to accept their code.
- Every program of the execution suites is compiled, linked and run. Its output, its message and the place of the message have to be those of the interpreters. A small interpreter for WebAssembly runs them in the same process, so this needs no browser and takes seconds.
- Node runs the same modules, all in one process. So a mistake can't hide in our interpreter and our writer alike.
- The same bytes with 1, 2, 4 and 8 threads, and on every computer.
- Programs with known results for every engine, `tests/engines.tower`.

## What counts as done

**Level 0:** all tests above, and building is at least as fast as through LLVM. The page can then run a program as WebAssembly without loading LLVM.

**Levels 1 and 2** need the shared optimizer. Then, as decided: no larger than today's code, at most 1.2 times today's run time, and the tests of the playground pass with LLVM's image blocked.

**Not part of this:** recording for Temporal is a step on the rows that all outputs share. Until it exists, such programs go through LLVM.

## Sources

- WebAssembly specification 3.0: section 3 and the appendix on validation, section 5.4 for the numbers of instructions.
- WebAssembly tool conventions, `Linking.md`: object files.
- LLVM 19.1.7, `lib/Target/WebAssembly`: `WebAssemblyRegStackify.cpp` for which values stay on the stack, `WebAssemblyRegColoring.cpp` for sharing locals, `WebAssemblyFrameLowering.cpp` for variables in memory.
