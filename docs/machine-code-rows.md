# Machine code from rows

Tower's own writer for processors goes over the [rows](tower-instructions.md) of a function and writes its instructions. This page describes x64 at level 0: how instructions are chosen, where values are kept and how functions are called. At the end it says what arm64 shares, and what changes at levels 1 and 2.

**State on 1 January 2027:** level 0 for x64 works, for Windows and for Linux:

```
tower program.tower --backend tower --no-optimize -o program
```

Nothing of LLVM is in such a program. 347 programs of the tests do the same as in the interpreter. All other machine code still comes from LLVM, also in everything that we ship. `--backend` chooses between the two until Tower's writer is as good, and never by itself. What only LLVM can do yet, such as levels 1 and 2, arm64, tests, Stronghold, recording, shaders and `--cpu`, is refused with a message that says so.

## The order

| | Step | Who else uses it |
|---|---|---|
| 1 | Checked program to rows | every output |
| 2 | The shared [optimizer](optimizer.md), at levels 1 and 2 | every output |
| 3 | Look back: which rows need no instruction, `backend/machine_look.tower` | bytecode does nearly the same |
| 4 | One walk that gives out registers and writes instructions, `backend/machine_code.tower` with `x64_code.tower` or `arm64_code.tower` | |
| 5 | The object file with its unwind tables, `backend/machine_object.tower` | |
| 6 | Tower's linkers | as today, also for objects from C |

Steps 3 and 4 look at one function and nothing else, so each function is one job, and the code is the same with any number of threads. There is no second list of instructions between the rows and the bytes. Addresses outside of the function stay open, with a note of what belongs there.

An object file stays what it is today. So a program can have parts from both writers.

## An example

The function `sum` from [the page about rows](tower-instructions.md#an-example) at level 0, for Linux. LLVM writes 60 instructions for it without optimization and runs 48 of them in each round. Here they are 18 and 10.

| Row | Code | |
|---|---|---|
| | `sub rsp, 56` | 32 bytes for the variables, 16 for two values, 8 to keep the stack aligned |
| 1, 2 | `mov [rsp+32], rdi`<br>`mov [rsp+40], rsi` | The rounds need `data` and `n`, so both are stored once |
| 4, 6 | `mov dword [rsp+16], 0`<br>`mov qword [rsp+24], 0` | `total` and `i` |
| 7 | `round:` | From here on nothing is known about the registers |
| 8 | `mov rax, [rsp+24]` | |
| 9, 10 | `cmp rax, [rsp+40]`<br>`jae out` | The `if` compares. Its `else` only leaves, so it jumps there itself |
| 11 | `mov ecx, [rsp+16]` | |
| 12 | | `rax` still holds `i` |
| 13 to 15 | `mov rdx, [rsp+32]`<br>`add ecx, [rdx+4*rax]` | The sum reads its operand from memory |
| 16 | `mov [rsp+16], ecx` | |
| 20 to 22 | `add rax, 1`<br>`mov [rsp+24], rax` | |
| 23 | `jmp round` | |
| 25, 26 | `out: mov eax, [rsp+16]`<br>`add rsp, 56`<br>`ret` | |

## Which rows need no instruction

One walk from the last row to the first finds them:

- constants that fit into an instruction, and the addresses of variables, functions and texts
- an address that every load and store of it can add up itself: a register, a second one times 1, 2, 4 or 8, and a number
- a comparison that only one `if` or `select` uses. It is done there
- a load right in front of the only row that uses it
- a load of a variable that nobody writes while the value is needed, if its address goes nowhere else (`b` of `local` is 0). The variable is the place of the value
- a new name for the same bits, such as `convert` where nothing changes

Three rules keep this right:

- Only computations on values move to the row that uses them, because values never change. A load stays where it is. So a comparison that moves can't read its operand from memory.
- A test stays where its row is, also if nobody needs the value: the limit of an `index`, and what can fail in `div`, `rem` and `convert`.
- What a moved row reads is kept until the last use of its result.

## Choosing instructions

Most operations are one line with the forms of an instruction, as [the table of x64](../scaffolding/backend/isa_x64_rows.tower) calls them:

```
add     whole numbers   add Ev,Ib; Ev,Iz; Gv,Ev
mul     whole numbers   imul Gv,Ev,Ib; Gv,Ev,Iz; Gv,Ev
sub     f64             subsd Vo,Ho,Wq
```

**The writer takes the first form that all operands fit.** The encoder answers that, so the limits of an instruction stand in one place only. If none fits, the operand goes into a register first. The table also says which operand is read and written at once, and which registers change without being named.

Rows that need more have a function of their own:

| Rows | x64 |
|---|---|
| `div`, `rem` | The test for 0, then the one for the smallest number by -1, each with its own message. Then `idiv` or `div`, which need `rax` and `rdx` |
| Shifts by a value | The count goes into `cl`. 8 and 16 bits need their own modulo first |
| `eq`, `ne` of floats | Two conditions, because a NaN sets the same flag as "equal" |
| `select` | `cmov`, and a jump for floats |
| `index` | An `i32` gets its sign in 64 bits first. Sizes other than 1, 2, 4 and 8 need `imul` |
| `copy`, `fill` | Up to 64 bytes of known length through `xmm` registers, all loads before all stores. Else a call of the runtime |
| `switch` | Comparisons that leave half of the cases each time. A table of distances for cases that lie close together comes later |
| `print`, `alloc`, `realloc`, `free`, `trap` | Calls of the runtime, as today |

## Where a value is kept

Registers are forgotten behind every call and where several ways meet: at a loop, a label and most `end` rows. What lies between two such places is a **stretch**.

- **A variable stays in memory**, at the place that the checker gave it. So a debugger can look at each one after every row.
- **A value gets a register** where it is made and keeps it until the last row that needs it. If the first operand ends there, the result takes its register, because most instructions of x64 write over their first operand.
- **A value that is needed behind its stretch is stored once, right where it is made.** Each later stretch that needs it loads it again. A value never changes, so this one store is enough for every way through the function.
- **If no register is free**, the value whose last use is farthest away is stored. Constants and addresses are made again instead.
- **A register also remembers the variable** that it was loaded from or stored into, until somebody writes the variable. That is only done if its address goes nowhere else.

Both parts of an `if` begin with what was in registers and what was stored at the condition. An `end` that only one way leads to goes on with the registers of that way, such as behind `if a == null { return; }`.

Places in the frame are given out like registers, and are free again behind the last row that needs them. `operation_uses` knows that row, also for loops. So one look at each row is enough.

Values for the next round of a loop or for a label go to places in the frame, in the order that `library/ordered_copies.tower` finds. Out of a `{ }`, one result goes through `rax` or `xmm0`, like that of a call. Several go through places that are theirs from its beginning on.

Level 0 doesn't use the registers that a function has to preserve. So there is nothing to save, and the start of a function is one `sub`.

## Calls

Every call follows the rules of the platform, also inside of a program. They are a table:

| | Linux, macOS | Windows |
|---|---|---|
| Whole numbers and addresses | `rdi rsi rdx rcx r8 r9` | `rcx rdx r8 r9` |
| Floats | `xmm0` to `xmm7` | `xmm0` to `xmm3`, counted together with the others |
| Result | `rax` or `xmm0` | the same |
| Registers for values at level 0 | `rax rcx rdx rsi rdi r8` to `r11`, all `xmm` | `rax rcx rdx r8` to `r11`, `xmm0` to `xmm5` |
| On the stack | | 32 bytes in front of the arguments |

- The look back knows which value is an argument of which call, so most are computed right in their register. The others move in one step.
- **We send small numbers with their sign, in 32 bits.** Not every platform promises that. So every function brings its small parameters to that form again, and every call the result of a foreign function or of a value. Nobody asks who else calls a function, because then its code would depend on the rest of the program. At level 2 the coordinator can say that all callers are Tower's.
- The call of a value tests for null after its arguments.
- Tower's own rules between functions of a program, with several results, are decided and come later. They are one more table.

**The frame**, from `rsp` upwards: arguments for other functions, variables, places for values. `rsp` doesn't move in between. The start of the function is written last, when the size is known. From 4,096 bytes on it touches every page in order, on every system, so that recursion that goes too deep is always noticed. LLVM does that by itself only for Windows. For the others our compiler asks it to (`backend_touch_pages`).

**Unwind tables** come from one short list of [steps](#from-the-walk-to-the-object-file). Windows, ELF and Mach-O each have a writer for it. A table for Windows can't describe a stack register that moves in a loop, and running out of stack happens right there. So on Windows another register goes down over the pages, and `rsp` moves once behind it. Linux before version 5.0 refuses an access far below `rsp`, so there `rsp` goes along, and `r11` stands for it in the steps.

## Numbers, traps and jumps

- Whole numbers up to 32 bits are held as in [WebAssembly](webassembly-rows.md#numbers-and-addresses), and the upper half of the register is 0. Floats, NaN and conversions follow the same rules as there.
- In the deterministic mode, every NaN that is computed gets the same bits. `min`, `max`, `sqrt` and rounding give Tower's own NaN in both modes, like [their functions in the library](../scaffolding/library/number_instructions.tower). Rows that compute with floats set how the processor rounds in front of them, and behind them it rounds as before. So whoever is called from there, and the caller after a trap, finds its own setting.
- **Wherever a row can trap, the test stands in front of it.** The call of the trap, with its text and place, stands behind the function, so the usual way goes straight on. No test is written where a constant or the row itself (`c`) says that it can't fail.
- Jumps down have 4 bytes for their distance. At level 2 a last step shortens them. Jumps up are as short as possible from the start.
- Places in the source are a list for each function, as in WebAssembly.

Only SSE2 is taken for granted. SSE4.1, BMI2, AVX2 and others come with `--cpu` and `--target-features`, as today.

## What the parts hand to each other

The walk over the rows, the encoder of each processor and the object file are written and tested on their own. This is all that they know of each other.

### From the walk to an encoder

[The table of instructions](../scaffolding/backend/isa.tower) has an entry for each form, such as `add Ev,Ib`. An `IsaCode` is a form with its values: registers, addresses and numbers. `x64_write` and `arm64_write` make bytes of it, and the disassembler makes the same record from the bytes.

**A value that doesn't fit is an answer and no error.** `x64_write` returns 0 bytes and `arm64_write` false, and nothing else has happened. `x64_fits` and `arm64_fits` ask about one value. So every limit stands in the encoder only, and nobody compares with 127 or 4,095 anywhere else. The walk tries the forms of a line in their order and takes the first one that fits. If there is none, the number goes into a register first.

**A number that comes later**, such as a distance in the file, is marked with `later`. It gets all the bytes that it can have, whatever it is now. Afterwards `at` and `bytes` of the value say where it stands in the instruction.

### From the walk to the object file

For each function of the program there is a `MachineFunction` from [machine_types.tower](../scaffolding/backend/machine_types.tower), in the order of the rows. All places in it count from its first byte, so a function can be put anywhere, and can be kept for the next build.

| | What it says | What comes from it |
|---|---|---|
| `code` | The bytes, with zeros where something comes later | |
| `notes` | What the code names from outside | The work of the linker |
| `marks` | Where in the source the instructions come from | The table of lines |
| `steps` | How the frame comes and goes | The unwind tables |

**A note** has two halves: what is meant, and how the instruction holds it.

| How | Instructions | ELF | Windows | Mach-O |
|---|---|---|---|---|
| `Call` | `call`, `bl` | `PLT32`, `CALL26` | `REL32`, `BRANCH26` | `BRANCH`, `BRANCH26` |
| `Distance` | `lea rax, [rip+x]` | `PC32` | `REL32` to `REL32_5` | `SIGNED` to `SIGNED_4` |
| `Table` | `mov rax, [rip+x]` | `REX_GOTPCRELX` | | `GOT_LOAD` |
| `Page`, `Low` | `adrp`, then `add`, `ldr` or `str` | `ADR_PREL_PG_HI21`, `ADD_ABS_LO12_NC`, `LDST64_ABS_LO12_NC` and so on | `PAGEBASE_REL21`, `PAGEOFFSET_12A`, `PAGEOFFSET_12L` | `PAGE21`, `PAGEOFF12` |
| `TablePage`, `TableLow` | `adrp`, `ldr` | `ADR_GOT_PAGE`, `LD64_GOT_LO12_NC` | | `GOT_LOAD_PAGE21`, `GOT_LOAD_PAGEOFF12` |
| `Number`, `NumberLow`, `NumberHigh` | `mov`, `movz`, `movk` | none | none | none |

The last line is for numbers that only the object file knows: that of a type, and a place in the source. The rows of a function don't say where it begins in its file, so that they stay the same when something above it changes. The object file adds that and writes the number itself.

**Traps** need nothing of their own. Behind the last `ret` of a function stands a call of the runtime for each place that can trap, with its text and its place, and each of the three has a note. An instruction that stops the processor comes last, because whoever looks at the stack expects that a call goes on inside of its function.

**The steps** of a function with `sub rsp, 56`, as in the example above:

| From here on | Step | |
|---|---|---|
| Byte 4 | `Base`, `rsp`, 64 | What belongs to the caller begins 64 bytes above `rsp`. 8 of them are the address to return to |
| Behind `add rsp, 56` | `Gone` | All is as at the start |
| Behind `ret` | `Again` | Only if something follows, such as traps |

`Saved` says where a register of the caller is. Level 0 has that only for the record of the old frame on macOS: `Saved` for `x29` and `x30`, then `Base` from `x29`.

### The object file

[machine_object.tower](../scaffolding/backend/machine_object.tower) first gives everything its place, one after the other. Then several threads copy the code and write the rest, each into places of its own. So the file is the same with every number of threads.

| | ELF | Windows | Mach-O |
|---|---|---|---|
| Code | `.text` | `.text` | `__text` |
| Constants | `.rodata` | `.rdata` | `__const` |
| Data, and constants with addresses in them | `.data` | `.data` | `__data` |
| Data that begins as zeros | `.bss` | `.bss` | `__bss` |
| What the frames look like | `.eh_frame` | `.xdata` | `__eh_frame` |
| All functions, each with its frame | | `.pdata` | `__compact_unwind` |

**What lies in the same file needs no linker.** A call of another function there gets its distance at once. On x64 so does the address of a function. The linker therefore has to keep the code of a file together, and for macOS the file says so.

**On arm64** an instruction has little room for what is added to a symbol, except on Linux. So each part has a symbol of its own every 1 MB, and functions are named by their own symbols.

**The tables** all come from `steps`. Only the one for Windows on arm64 also reads the instructions, because it wants a code for each one from where the function begins to take back its frame up to the `ret`. macOS has a short form. It is used for functions that save nothing, and on arm64 for those that save only the record of the old frame. All others have an entry as on Linux, too. `check compare/machine` asks Clang for the tables of 500 random functions and compares them with ours.

What it refuses, with a text and the symbol: more than 2 GB in one part, a symbol that another file may replace, a frame that the table of Windows can't describe, and a function of 1 MB or more for Windows on arm64. LLVM splits the entry of such a function.

## What arm64 shares

Everything but the instructions: the look back, registers and places, copies, control flow, traps, the frame, notes for the linker, places in the source and all tests. Each processor adds its lines and its functions for rows:

| | x64 | arm64 |
|---|---|---|
| Operands | Two, the first is also the result | Three |
| Operands from memory | Many | Only loads and stores |
| Numbers that don't fit | `mov` with 4 or 8 bytes | Up to four instructions, or a pattern of bits |
| Registers for values | 9, on Windows 7 | 16, `x0` to `x15` |
| Jumps with a condition | Any distance | 1 MB, farther ones go around a plain jump |
| Calls on macOS | | A record of the old frame at the start, and small arguments packed on the stack |

To compare: TPDE, a C++ program of this kind, has 4,505 shared lines and about 2,100 for each processor.

## Levels 1 and 2

The same walk writes the code at every level. At level 0 it decides itself where a value goes, one stretch after the other. Later levels decide earlier, and the walk only asks.

- **Level 1:** values of an innermost loop keep a register through all rounds. They get those that a function has to preserve, so calls don't disturb them.
- **Level 2:** `backend/machine_registers.tower` gives out the registers for the whole function before the walk begins.

### Registers for a whole function

The values are taken in the order of what they would cost in memory: how many rows read and write them, and how often those rows run. Each gets a register that is free for its whole life, or takes it from cheaper ones. If there is none, its life is split and the pieces try again. What is left lives in the frame. LLVM's "greedy" allocator works like this.

| It has to know | From where |
|---|---|
| Which rows a loop has, and which loop lies in which | The rows. A `loop` knows its `end`, and the optimizer leaves no labels |
| How often a row runs | A guess from the form, one number for each `{ }`: a loop runs 8 times, each part of an `if` every second time, a way to a trap never |
| When a value is needed | The look back. At level 2 it keeps every row that reads a value, and not only the last one |
| Which values can share a register | Those that are never needed at the same time. The rows stand in the order of the code, so a life is a few ranges of row numbers, with gaps for the parts of an `if` that don't need the value |
| Which ones should share one | What `next` and `leave` hand over, with the parameter or result that gets it. An argument with its register. The first operand with the result, where an instruction writes over it |
| What a row takes and changes | The table of instructions, and a line for each row that has a function of its own |
| What a value costs in the frame | The same table: some operands can stay in memory, others need a load |
| Where a life can be split | In front of a loop and behind it, around calls, and at the borders of a part that nearly never runs |

### What level 0 does for that

These rules cost level 0 nothing, and without them level 2 would need a walk of its own:

1. **Where a value is, is a question with a row in it.** One function answers it. Nothing else in the walk remembers a register from one row to the next, or takes for granted that a value was stored.
2. **What a row needs is known before it is written**, also for `div`, `switch`, `copy` and calls: fixed registers, changed ones, how many in between. Level 0 frees its registers by the same lines.
3. **There is a place for moves on every way**: in front of each row, and on each way out of a `{ }`, also if that is a jump with a condition. Level 0 uses it for results and parameters.
4. **A part can stand elsewhere.** The walk gets a list of ranges of rows. At level 0 that is the whole function in its order, at level 2 the parts that nearly never run come last.
5. **Rows keep their numbers** from the look back to the last byte. Moves are a list beside them.
6. **The registers to preserve are a set**, which is empty at level 0. The start and the end of the function and its unwind table are written from it.

The rest of the way to fast code: the optimizer turns variables into values and puts the tests at the end of loops. The walk then takes more forms, such as `lea` for a sum of three parts, and loads that move down to their only use if nothing writes in between. A last step shortens jumps.

## Tests

- **Functions of rows**, with every operation, every type and the numbers at the ends of each type, and random ones that can run, from `tests/operation_random.tower`. What they do has to be the same as in `operation_meaning.tower`: what is printed, the message and its place, the result and every byte of memory.
- **A processor in Tower runs them**, [x64_run.tower](../scaffolding/tests/x64_run.tower), one instruction after the other. It is as simple as possible and looks closer than a real one. What nobody promises is garbage there: registers at the start of a function and behind a call, the upper half of a number of 32 bits, and the stack behind a call. It stops where the code reads something that nobody has written, leaves its part of the stack, or can't find its caller by the steps of the frame. So a wrong register is found where it is read, and that on every computer.
- **347 programs of the tests** are compiled, linked and run, for Windows and for Linux. Each has to print the same as in the interpreter, and to end in the same way. [The list](../scaffolding/tests/native_programs.txt) says which ones are missing and why.
- The same bytes with 1, 2, 4 and 8 threads, and on every computer.

## What counts as done

**Level 0 on x64:** all native tests pass with `--backend tower`, and the compiler that this writer makes writes the same bytes as the one that LLVM makes. A small function takes at most 10 µs from rows to bytes. Programs are at least as fast as LLVM's without optimization.

**Level 2 on x64:** the compiler itself needs at most 1.1 times the time of the one that LLVM makes, for the same input. `llc` can write the same compiler with LLVM's simple allocator, or without splitting. This trial comes first and shows how much of that tenth the registers may cost. A small function may take 90 µs at level 2, later 60. [The optimizer](optimizer.md#h-what-it-costs) needs about 30 of them.

**The compiler itself** also asks the processor what it can do. `cpuid`, `xgetbv` and system calls become one row for operations of the processor with a number, in a table beside the instructions.

**Not part of this:** vectors, until there are rows for them. 32-bit x86, ARMv7 and `--sanitize` stay with LLVM.

The order from here: registers for a whole function; the rows of the optimizer; macOS; arm64.

## Open

- **Forward or backward.** A writer that goes from the last row to the first needs no look back, and Zig has one for arm64. This page takes the look back and a walk forward, because the bytes come in their order, bytecode works the same way, and TPDE, the best measured one, goes forward, too.
- **One look back for bytecode and machine code.** Both look for the same things with other limits. As soon as this writer needs it, the common part moves out of `bytecode_write.tower`.

## Sources

- LLVM 23.1.8: `X86FastISel.cpp` and `AArch64FastISel.cpp` for instructions, `RegAllocFast.cpp` for registers in one block, `RegAllocGreedy.cpp` and `SplitKit.cpp` for a whole function, `X86FrameLowering.cpp` and `X86CallingConv.td` for frames and calls.
- TPDE, [A Fast Adaptable Compiler Back-End Framework](https://arxiv.org/abs/2505.22610), and its `CompilerBase.hpp`.
- System V ABI for AMD64, Microsoft's x64 calling convention, Arm's AAPCS64, Apple's page on arm64.
