# Tower's instructions

Every output of Tower will be written from one list of instructions: bytecode, WebAssembly, machine code, shaders, C and BrightScript. One optimizer works on that list. This page says what an instruction looks like, what every reader can rely on, how the list is made and how it is printed.

**State on 1 January 2027:** the design is agreed, and nothing of it runs yet. [Who builds what](#who-builds-what) has the state of each part. Whoever changes the design changes this page in the same commit.

## Three forms of one program

| Form | For whom | Size of one operation |
|---|---|---:|
| Checked program | The checker makes it. Each operation is an entity with its type, its place in the source and its links. The graph interpreter, `comptime` and the proofs read it | about 590 bytes |
| Rows | The optimizer and all writers read them. A function is one table of numbers | about 24 bytes |
| Foundation text | People, tests and storage. Rows can be printed as Foundation and read back | |

A function is an entity, and its rows are a component of that entity. The checked program decides what a program means. Rows are made from it, like machine code, so they can be thrown away and made again.

## One row

```tower
struct Op { code: OpCode; type: u16; a: u32; b: u32; c: u32; }
```

- The rows of a function stand in the order in which they run. **The number of a row is the name of its value.**
- `code` says what the row does. `type` is the type of its value, or 0 if it has none.
- What `a`, `b` and `c` hold depends on the code: a value, a place in a list, another row or a plain number.
- A value in these fields is the number of an earlier row. If the highest bit is set, it is the number of a constant. A constant needs no row.
- Row 0 is empty, so 0 can stand for "none".
- A loop, an `if` or a `switch` has a row at its start and one at its end, and both know each other's number.

A row has 16 bytes, on computers with 32 and with 64 bits. Its place in the source stands beside it, as one more number.

### An example

```tower
export fn sum(data: u32*, n: usize): u32 {
    var total: u32 = 0;
    for (var i: usize = 0; i < n; i++) { total += data[i]; }
    return total;
}
```

The rows on the left are for level 0. Every variable stays in memory, at the place in the frame that the checker gave it. On the right, the optimizer has turned the variables into values that the loop carries. `#0` and `#1` are the constants 0 as `u32` and as `usize`, `#2` is 1. Fields that are 0 are left out.

```
 1 param  u32*    a=0             data       1 param  u32*    a=0             data
 2 param  usize   a=1             n          2 param  usize   a=1             n
 3 local  u32*    a=16            total      3 loop           a=0 b=2 c=15    list 0, 1: #0 #1
 4 store          a=3 b=#0                   4 param  u32     a=0             total
 5 local  usize*  a=24            i          5 param  usize   a=1             i
 6 store          a=5 b=#1                   6 ge     bool    a=5 b=2
 7 loop           c=24                       7 if             a=6 c=9
 8 load   usize   a=5                        8 leave          a=2 b=1 c=3     list 2: 4
 9 lt     bool    a=8 b=2                    9 end            a=7
10 if             a=9 b=17 c=19             10 index  u32*    a=1 b=5
11 load   u32     a=3                       11 load   u32     a=10
12 load   usize   a=5                       12 add    u32     a=4 b=11
13 index  u32*    a=1 b=12                  13 add    usize   a=5 b=#2
14 load   u32     a=13                      14 next           a=3 b=2 c=3     list 3, 4: 12 13
15 add    u32     a=11 b=14                 15 end    u32     a=3 b=1
16 store          a=3 b=15                  16 return         a=5 b=1         list 5: 15
17 else           a=10 c=19
18 leave          c=7
19 end            a=10
20 load   usize   a=5
21 add    usize   a=20 b=#2
22 store          a=5 b=21
23 next           c=7
24 end            a=7
25 load   u32     a=3
26 return         a=0 b=1         list 0: 25
```

As text, the right side is this. Row 15 is the value of the whole loop.

```tower
export fn sum(data: u32*, n: usize): u32 {
    let v15: u32 = loop (total: u32 = 0, i: usize = 0) {
        let v6 = i >= n;
        if v6 { break(total); }
        let v10 = &data[i];
        let v11 = *v10;
        let v12 = total + v11;
        let v13 = i + 1;
        continue(v12, v13);
    }
    return v15;
}
```

LLVM writes the carried values as `phi` instructions, which say "this value depends on where we came from". Here a loop names them, so no reader has to work out where a jump came from.

## What every reader can rely on

1. A row has at most one value.
2. A value is used behind the row that makes it, in the same `{ }` or in one inside of it. Whatever is needed after a `}` goes out through its `end` row.
3. The parameters of a function are rows 1 to n. Those of a loop or a label stand directly behind its row.
4. If a loop, `if`, `switch`, block or call has one result, its `end` or `call` row is that value. If it has several, `result` rows follow directly, and the row itself has no value. The same holds for an operation of shaders that gives a color.
5. `leave`, `next`, `jump`, `return`, `trap` and `discard` never go on with the next row. Behind them comes an `end`, `else`, `case` or `label`, or nothing. The same holds behind an `end` that no path reaches, such as that of a loop that is never left.
6. Nothing runs into the end of a loop, of a function or of a part that has results, or into a label with parameters. A round of a loop ends with `next`, results leave with `leave`, and `jump` hands a label its values. So the last row of a function is one from rule 5. An end that no path reaches has no results.
7. Where two operands may change places, the smaller number stands first. So a constant stands on the right, and equal work gives equal rows. Sums and products of floats are not among them: from two NaNs, a processor returns the bits of one.
8. A struct or an array is never a value. `copy` moves it. `load` and `store` move single values.
9. A trap is an effect, like a store. No pass removes it, runs it earlier or runs it more often, unless it has proved that the trap can't happen. This rule is about two functions, the one before a pass and the one after it. So the tests run both.
10. Labels stand outside of every `{ }`. Behind a label, only the parameters of the function, its `local` rows and the rows since that label can be used.
11. A reader skips `none` rows. They may stand anywhere but between a row and its `param` or `result` rows. A finished pass leaves none behind.

`compiler/operation_check.tower` tests all of this but rule 9, in a single walk over the rows. It names the function, the row and the rule that is broken. The tests call it after every pass. It also tests what this page says about the columns and the operations. A `call` is not compared with the function that it calls, because that needs a look at the other function.

`tests/operation_random.tower` writes random functions that follow every rule, with every operation in them. Whoever reads rows can try his part on them.

## What a function consists of

All numbers count from the start of the function. So its rows stay the same when something above it in the file changes.

| Column | Bytes | What an entry is |
|---|---:|---|
| rows | 16 | |
| origins | 4 | For each row, the number of its entry in `sources` |
| list | 4 | A value for which a row has no field: arguments, first values of a loop, results, the constants of a `case`. An empty list has the place 0 |
| constants | 16 | A number, a text, a function, a module variable, a type, the size of a type. Equal constants have the same number. A type as a value also says which arithmetic it refuses, because programs can compare types |
| types | 24 | A pointer, struct, array, enum or signature, with its size and alignment. Simple types have fixed numbers below 32 and need no entry. Equal signatures have one entry, also where the checker has made several entities for them |
| accesses | 8 | Alignment, memory order, kind of memory and which accesses never touch each other. Entry 0 is the ordinary access |
| sources | 16 | Start and end in the source, the call that the row was inlined from, and the function that the place belongs to |
| names, text | 8, 1 | The names of values from the source |
| symbols | | The entities behind numbers in the other columns. This is the only column with addresses of the running compiler, so it stands last |

Beside the columns stand the size of the frame, the number of parameters and a digest of 16 bytes. More than 2^31 rows, 2^29 constants, 65,504 types, or 65,535 fields in a struct end with a message.

**While a function is written**, every column grows on its own, in memory that belongs to one worker. **When it is finished**, all columns move into one block of the exact size. The columns with the largest entries come first, so the only gap is in front of the symbols, and it is filled with zeros. Nobody changes that block again. A pass reads finished functions and writes a new one. If it goes over the rows several times, it reads the columns of one writer, fills another, and packs only the last result.

So each function can be one job, and no locks are needed. The coordinator puts the finished blocks in place, in the order of the program. Two builds are equal if the blocks are equal, without the last column. That is how the tests compare 1, 2, 4 and 8 workers.

What a pass wants to know besides, such as how often a value is used or which row must have run before another, it keeps in arrays of its own, by row number.

## Who owns the rows

The rows of a function belong to its entity. A component, `CompilerRows`, holds the finished block, and the root of the program has the rows of the program's own code. A function from outside has none, and neither has one that nothing refers to. There is one set for each function: better rows take the place of the ones before.

| Who | What he does with them |
|---|---|
| The coordinator of a build | He alone puts rows on an entity or exchanges them: after the workers have joined, in the order of the program, and while nobody has a view of the world open |
| `operation_program` | Makes the rows of level 0. Each worker writes one function after the other into memory of its own |
| The optimizer | Reads finished functions and writes new ones, which the coordinator exchanges |
| Bytecode, WebAssembly, machine code, shaders | Read them. `operation_rows(function)` returns a `Body*`, or null |
| The world | Frees the block when the entity goes |

A reader opens a view of the world before his workers start, and closes it when they have joined. Until then nobody can exchange or free rows. A `Body` has the same address for as long as its entity lives. So a list that has the functions in their order, such as `OpProgram.functions`, keeps that address and never looks for the component. A list can also keep its rows to itself. The tests do that, because they make the rows of one program several times and compare them. So does a shader: its rows have operations that other outputs only know as calls, so it makes them from the checked program itself and never puts them on an entity.

**The first reader is the bytecode of level 0.** For `--interpret-fast` and for packages, `bytecode_program` makes the rows of the whole program, writes the bytecode of the same functions in the same order, and frees the rows, because nobody else reads them. A module that was edited while its program runs goes the same way, one list of functions for each version. `--backend tower --no-optimize` means that the program doesn't go through LLVM before. Once the optimizer makes a build of level 2 in the background, the rows go to their entities and stay, and it starts from them. They take 24 bytes for an operation, and the checked program beside them takes 590.

**After an edit**, every compile makes a new checked program today. Its functions are new entities, and the old ones take their rows with them. So rows are never out of date, and nobody has to ask. Once the checker keeps functions that didn't change, the rule is this: rows depend on their own checked function and on everything that their column `symbols` names. Those are the functions that they call or have taken in, types and variables. If one of them gets another entity, size or signature, the coordinator drops the rows. One look at that column of every function finds them all.

What somebody has made from rows can be kept over an edit by their digest. The digest leaves out the symbols, which are addresses, so equal rows can call other functions than before. Whoever takes over an old result binds it to the symbols of the new rows, entry by entry.

## The operations

`scaffolding/compiler/operation_types.tower` defines each operation once. The checker, optimizer, interpreters, writers, disassembler and this table take it from there. The names are those of the rows. The texts are how Foundation writes them.

| Name | Text | What it does | Besides its value |
|---|---|---|---|
| `none` |  | An empty row. Every reader skips it. |  |
| `param` |  | A parameter of the function, loop or label in front of it. `a` counts them from 0. |  |
| `result` |  | One of several results of the end or call in front of it. `a` counts them from 0. |  |
| `local` | `var` | A variable in the memory of this call. The value is its address, `a` its place in the frame. `b` is 1 if the address is used for more than loads and stores. |  |
| `add` | `a + b` | The sum. Integers wrap around. |  |
| `sub` | `a - b` | The difference. Integers wrap around. |  |
| `mul` | `a * b` | The product. Integers wrap around. |  |
| `div` | `a / b` | The quotient. Integers are rounded toward 0. They trap for a divisor of 0, and for the smallest number divided by -1. | traps |
| `rem` | `a % b` | The rest of the division, with the sign of `a`. It traps where the division does. | traps |
| `and` | `a & b` | The bits that both have. |  |
| `or` | `a \| b` | The bits that one of them has. |  |
| `xor` | `a ^ b` | The bits in which they differ. |  |
| `eq` | `a == b` | Whether both are equal. A NaN equals nothing. |  |
| `ne` | `a != b` | Whether they differ. A NaN differs from everything. |  |
| `lt` | `a < b` | Whether `a` is less. With a NaN it is false. |  |
| `le` | `a <= b` | Whether `a` is less or equal. With a NaN it is false. |  |
| `gt` | `a > b` | Whether `a` is greater. With a NaN it is false. |  |
| `ge` | `a >= b` | Whether `a` is greater or equal. With a NaN it is false. |  |
| `shift_left` | `a << b` | `a` moved up by `b` bits. `b` counts modulo the width of `a`. |  |
| `shift_right` | `a >> b` | `a` moved down by `b` bits. Signed numbers keep their sign. `b` counts modulo the width of `a`. |  |
| `select` | `select(a, b, c)` | `b` if `a` is true, else `c`. Both have been computed before. |  |
| `convert` | `convert(T, a)` | The same number in another type. It traps if the number does not fit. As a bool, every number but 0 is true. Floats lose their fraction on the way to an integer, and are rounded on the way to a float. | traps |
| `bits` | `bits(T, a)` | The same bits as another type of the same size. |  |
| `trunc_sat` | `trunc_sat(T, a)` | The float without its fraction as an integer, or the nearest number that the type has. A NaN gives 0. |  |
| `make_type` | `pointer_type(...)` | Makes a type from the values in the list. `c` is 0 for an integer, 1 for a float, 2 for a pointer and 3 for an array. Only the compiler can do this. In a running program the row traps. | traps |
| `field` | `&(*a).b` | The address of a field of the struct at `a`. `b` names the struct and the field, `c` is the offset in bytes. |  |
| `index` | `&a[b]` | The address of element `b`. The type of the row says how large an element is. If `c` is not 0, the row traps unless `b` is less than `c`. | traps |
| `back` | `a - b` | The address `b` elements before `a`. |  |
| `load` | `*a` | The value in memory at `a`. | reads |
| `store` | `*a = b` | Writes `b` into memory at `a`. | writes |
| `copy` | `copy(a, b, c)` | Copies `c` bytes to `a` from `b`. The two may overlap. | reads, writes |
| `fill` | `fill(a, b, c)` | Writes the byte `b` into `c` bytes from `a` on. | writes |
| `alloc` | `alloc(T, a)` | Memory for `a` elements, or null if there is not enough. The type of the row says how large an element is. | allocates |
| `realloc` | `realloc(T, a, b)` | Memory for `b` elements that begins with the contents of `a`. If there is not enough, it is null and `a` stays. | reads, writes, allocates |
| `free` | `free(a)` | Gives the memory at `a` back. Null is allowed. | writes, allocates |
| `call` | `a(...)` | Calls the function `a` with the values in the list. It traps if `a` is null. | reads, writes, allocates, seen outside, traps |
| `print` | `print(a)` | Prints `a` on a line of its own. | seen outside |
| `block` | `name: { ... }` | Rows that can be left early. `c` is the end. |  |
| `loop` | `loop (...) { ... }` | Rows that run again and again. Param rows follow, and the list holds their first values. `c` is the end. |  |
| `if` | `if a { ... }` | Runs the rows behind it if `a` is true, else those behind `b`. `b` is the else, or 0 without one. `c` is the end. |  |
| `else` | `else { ... }` | Begins the second half of the if at `a`. `c` is the end. |  |
| `switch` | `switch a { ... }` | Runs the case that has the value `a`. Its first case follows. `c` is the end. |  |
| `case` | `... => { ... }` | Begins the rows for the constants in the list. The last case has none and stands for all others. `c` is the next case, or the end. |  |
| `label` | `label(...)` | A place to jump to. `a` Param rows follow. |  |
| `end` | `}` | Ends what began at `a`. `b` is the number of its results. |  |
| `leave` | `break(...)` | Leaves the block, loop, if or switch that began at `c`. The values in the list become its results. |  |
| `next` | `continue(...)` | Begins the next round of the loop at `c` with the values in the list. |  |
| `jump` | `jump(...)` | Goes to the label at `c` with the values in the list. |  |
| `return` | `return ...` | Ends the call. The values in the list are the results of the function. |  |
| `trap` | `trap(a, b)` | Ends the program with the text at `a`. `b` is the place in the source. | reads, traps |
| `min` | `min(a, b)` | The smaller number. A number is taken before a NaN, and -0 before 0. |  |
| `max` | `max(a, b)` | The larger number. A number is taken before a NaN, and 0 before -0. |  |
| `abs` | `abs(a)` | The number without its sign. |  |
| `sqrt` | `sqrt(a)` | The square root. |  |
| `floor` | `floor(a)` | The next whole number downwards. |  |
| `ceil` | `ceil(a)` | The next whole number upwards. |  |
| `trunc` | `trunc(a)` | The number without its fraction. |  |
| `nearest` | `nearest(a)` | The nearest whole number. A half goes to the even one. |  |
| `inverse_sqrt` | `inverse_sqrt(a)` | 1 divided by the square root. |  |
| `sin` | `sin(a)` | The sine of an angle in radians. |  |
| `cos` | `cos(a)` | The cosine of an angle in radians. |  |
| `tan` | `tan(a)` | The tangent of an angle in radians. |  |
| `asin` | `asin(a)` | The angle with this sine, in radians. |  |
| `acos` | `acos(a)` | The angle with this cosine, in radians. |  |
| `atan` | `atan(a)` | The angle with this tangent, in radians. |  |
| `atan2` | `atan2(a, b)` | The angle of the point with the height `a` and the width `b`, in radians. |  |
| `exp` | `exp(a)` | e to the power of `a`. |  |
| `exp2` | `exp2(a)` | 2 to the power of `a`. |  |
| `log` | `log(a)` | The natural logarithm. |  |
| `log2` | `log2(a)` | The logarithm to the base 2. |  |
| `pow` | `pow(a, b)` | `a` to the power of `b`. |  |
| `length` | `length(a)` | How many words the buffer at `a` has. |  |
| `sample` | `sample(a, ...)` | The color of the texture `a`. The list holds a sampler and two coordinates from 0 to 1. The level follows from how the coordinates change between neighboring pixels. Four result rows follow. | reads, together |
| `sample_level` | `sample_level(a, ...)` | The color of the texture `a`. The list holds a sampler, two coordinates from 0 to 1 and the level. Four result rows follow. | reads |
| `load_texel` | `load_texel(a, ...)` | The color of one texel of the texture `a`. The list holds its column, its row and the level. Four result rows follow. | reads |
| `store_texel` | `store_texel(a, ...)` | Writes one texel of the image `a`. The list holds its column, its row and the four parts of the color. | writes |
| `texture_size` | `texture_size(a, b, c)` | How many texels the level `b` of the texture `a` has: its width if `c` is 0, its height if `c` is 1. |  |
| `image_size` | `image_size(a, b)` | How many texels the image `a` has: its width if `b` is 0, its height if `b` is 1. |  |
| `discard` | `discard()` | Ends the work on this pixel without a color. | seen outside |
| `barrier` | `barrier()` | Waits until all invocations of the workgroup are here. Each then sees what the others wrote into the memory that they share. | reads, writes, seen outside, together |

"Seen outside" means that somebody else can notice the work of the row, so it keeps its place in the order. "Together" means that all invocations of a group have to reach the row under the same conditions, so it stays in its `{ }`. From `inverse_sqrt` to `pow`, only graphics cards have an instruction, and the last bits differ from card to card. So no pass computes them for constants. Codes from 4096 on belong to one processor or output.

Operations that come later, each group with its tests in one commit: bit counts and byte swaps, rotation, carry and high half of a product, saturation, checked conversion, atomic operations, and vectors with masks. [Rows for graphics cards](shader-rows.md) says who writes the rows for shaders, and what a card does where a processor traps.

### Details

- **`local`** gives the place of a variable in the frame, as the checker laid it out. So addresses are the same as in the graph interpreter. `b` is 0 if every use is the address of a load or store, and then the variable can become a value. `var p = &x; *p = 1;` keeps it at 0, because `p` gets no row of its own.
- **`field`** has the number of the struct's type in the upper half of `b` and the number of the field in the lower half. The offset stands in `c`, so no reader looks up a layout.
- **`index`** is `a + b * size`. The size belongs to the type of the row. `b` is widened by its own sign. Pointer plus number is an `index`, too.
- **`load`, `store`:** `c` is the entry in `accesses`. The ordinary access promises no alignment, because Tower promises none for a pointer.
- **`call`:** the constant in `a` is a function of this program, one from outside, or a slot of `import dynamic`, whose function can be exchanged while the program runs. It names the function's entity and not its number, so a new function elsewhere changes no rows. If `a` is a value, the row traps for null, after its arguments have been computed.
- **A text** is a constant of the row that uses it. So the engine gives it its address when that row runs, and the graph interpreter when it comes to the text. For `f("a", g())`, where `g` uses a text as well, the two lie the other way round. Their addresses may differ [between engines](temporal-opcode.md), and everything else is the same.
- **Types and syntax as values:** a running program can hand on and compare a `type`, a `syntax` value and a node of the checked program. They are numbers of 8 bytes, a `type` is one of 4 bytes.
- **`switch`:** a `case` can have several constants. The last one has none and stands for everything else. No case runs into the next one.
- **Numbers are computed in one place.** The graph interpreter, the fast interpreter and the optimizer use the same function for an operation on constants. The test model `foundation_meaning.tower` has its own, so that a mistake can't hide in both.

## How Foundation writes it

Foundation gets these forms. They are ordinary grammar, so Tower programs can use them as well.

| Form | Text |
|---|---|
| A value that never changes | `let x = a + b;` |
| A loop with carried values and a result | `let last: u32 = loop (state: u32 = first, i: usize = 0) { ... break(state); ... continue(next, i1); }` |
| An `if` with results | `let (low: u32, high: u32) = if swap { yield(b, a); } else { yield(a, b); }` |
| A `switch` | `let width: u32 = switch kind { 0 \| 1 => { yield(1); } _ => { yield(4); } }` |
| A block or loop with a name | `let row: usize = search: { ... break search(y); ... }`, `rows: loop (y: usize = 0) { ... continue rows(y1); ... }` |
| A label with parameters | `label(head, left: u32, total: u32);` and `jump(head, n, 0);` |
| An `if` or `switch` with a name | `done: if a { ... break done(x); ... }`. `yield` hands its values to the innermost one |
| A variable alone, for a `local` row | `var total: u32 place(16);` lies at byte 16 of the frame, and nothing writes to it |
| The size of the frame | `fn sum(data: u32*, n: usize): u32 frame(48) { ... }` |
| A choice without a jump | `select(a, b, c)` |
| An `index` row with a limit | `index(p, i, 10)` |

`let`, `yield` and `switch` become reserved words. No file in the repository uses them as names. Ordinary programs leave out `place` and `frame`, and the checker lays out the frame as before. Rows need both: a `let` takes no room in the frame, so without them every variable would get another address, and the stack would be full at another depth.

**Printing and reading back is a test.** Rows are printed as Foundation, the ordinary compiler reads that text, and the result has to be the same rows. Every test program goes this way. The walk from the checked program leaves out an empty `else`, and of an `if` with a known condition it takes only the side that runs. So a finished pass leaves neither behind.

In the checked program, the forms are few additions to what exists: `let` is a declaration that can't be assigned and has no address. Carried values, results and the values of `break`, `continue` and `jump` use lists that a node has already. New kinds of nodes are only needed for `yield`, `switch` and `case`.

## From the checked program to rows

One walk over a function, in the order of the program. No worker has to wait for another.

- A parameter that the function never changes is a `param` row and nothing else. For the others, `local` and `store` rows follow. All these stores stand together at the start, in the order of the parameters.
- A single variable without a first value gets a `store` of 0. So it reads as 0 at every level. Arrays and structs stay as they are.
- The checker's text has a variable for each step. Those are values here, not variables. A chain such as `var p = &total; ... *p = v;` ends at the `local` row.
- A struct result is a hidden pointer already when the walk begins. The checker does that.
- A `convert` or `bits` that changes neither the class nor the bits of a value, such as from an enum to its number, gets no row. A float that is converted to its own type keeps its row, because that gives every NaN the same bits.
- Some functions of the library are one operation each, such as `sqrtf`, `llvm.sqrt.f32` and everything with the mark `[llvm_intrinsic(...)]`. `compiler/operation_names.tower` lists them. A call of one becomes the row of its operation, so the optimizer knows what it does. Lines with the mark `cards` count only for shaders, because no other output has these operations yet.
- Making a type while the program runs works only in `comptime`. Its `make_type` row traps with today's message, "Type construction requires compile-stage capability", after its operands have been computed. Reading syntax while the program runs is an error of the builder, with its place in the source.

These are the rows of level 0. Bytecode without optimization is written directly from them if `--backend tower --no-optimize` asks for it. Without that, the program still goes through LLVM first.

**How this is tested.** `operation_meaning.tower` runs rows, as slowly and simply as `foundation_meaning.tower` runs the checked program. Each program of the execution suites goes through both, with the same input and the same memory at the start. The result, the output, the message of a trap and its place, the heap and the module variables have to be equal, for 4 and 8 byte pointers. The rows are written with 1, 2, 4 and 8 threads and have to be the same bytes, and the checker of rows looks at every function. A program that only stops because its steps run out can't be compared. Neither can one that reads memory which it never wrote.

The staged aggregate and imported storage tests require a completed comparison both on the original program and on the program read back from formatted Foundation. Forming an address may select the end of an array at the final index. A read, a write or an intermediate index must select an element. To model a Tower call before a module initializer runs, the tests start source scalar variables that retain an explicit initializer at zero. Generated temporaries and unwritten slots still need a write. This setup applies only to execution tests.

The suites run every program once more from its bytecode. `tests/execution_random_rows.tower` also runs 1,204 whole programs of random rows, first in the model and then from their bytecode. They have what no source can say yet: results of `if`, `switch`, blocks and loops, values for labels, loops with several entries, and `min`, `max`, `abs`, `sqrt`, `floor`, `ceil`, `trunc` and `nearest`. What the model can't compute, such as a sine, ends its run with an error.

Two more suites look at what goes wrong or changes while a program runs. `guest-threads` runs programs with threads, signals and gates of their own in the graph interpreter and from bytecode. `refused-memory` refuses memory at each single place where somebody asks for some, while the bytecode is written, starts and runs. Then the program has to end with a message, and everything has to come back.

## Labels become blocks

WebAssembly and shaders accept only blocks and loops. Code with `label` and `jump` exists where somebody wrote it, and `async` functions produce it. One step on the rows turns it into named blocks and loops, once, after `async` functions have been split. It touches only functions that have labels.

1. A part is a label with all rows up to the next one. Loops and conditions inside of it stay whole. Behind the end of one that has a jump in it begins another part, unless the rest needs a value from before.
2. Find for every part the last part that all ways to it go through. `library/flow_graph.tower` computes this.
3. A part that only one jump leads to is written in place of the jump. Every other one stands behind a named block, which begins in the part that step 2 has found. A jump back to a part that all ways go through makes a loop.
4. A circle of parts that can be entered in several places gets one more label in front, with the number of the entry as its value and a `switch` that leads there. This happens once for the whole function, before the other steps, also for circles inside of each other. What a jump hands to an entry waits in variables.
5. The published algorithm leaves some code that follows a loop inside of it. Here it stands behind the loop. Otherwise a shader would have a barrier in a round that not every invocation runs, and WebGPU refuses that.

Barriers need no rule of their own. Whether every invocation reaches one together is a question to the finished blocks, and the number of an entry is an ordinary value there.

Shaders refuse `label` and `jump` so far. What comes out of this step can leave several blocks at once, and a [graphics card](shader-rows.md) can't. So labels in a shader would need one more step.

The time grows with n log n. Blocks can become as deep as there are labels that several jumps lead to, but not `if` and `switch`. They stand in each other at most log n times more often than before. No function of this step calls itself, so a deep program can't fill the stack.

## What the old readers see

About 40 files read the checked program today: checkers, formatters, two interpreters, the old writers. They don't learn the new forms. One step rewrites `let`, results, `switch` and named blocks into variables and loops before they look. It goes away with the last of them.

## Levels

Level 0 writes the rows straight out. Level 1 turns variables into values, simplifies and drops unused work, one walk each. Level 2 adds inlining, loops and vector code. After each pass the function is a finished block again, which can be printed, checked and compiled.

Decided on 1 January 2027:

- A single variable that was never assigned reads as 0 at every level. Arrays keep what the memory held.
- Recursion that goes too deep is treated like running out of memory.
- Functions inside a program hand over values by Tower's own rules.

## Before the rows: shifts and conditions

Two things make today's programs larger than they need to be. They come first, because every output gains, also those that still use LLVM.

**Shifts.** The checker wrote a shift by a constant as a multiplication or a division, and one by a variable as a loop. LLVM's path and both shader paths then looked for these patterns and turned them back.

1. Every reader understands `a << b` and `a >> b` in Foundation. This is done.
2. The checker writes them. This is done.
3. The old loops, patterns and their searchers go. What comes back from LLVM still has its shifts as loops until then.

Both numbers have the same integer type. The count is taken modulo the width. `>>` keeps the sign of a signed number.

**Conditions.** `if a && b` computed a flag and tested it afterwards. Now it jumps as soon as one part decides, if at most an empty block, a `break`, a `continue` or a short `return` has to be written twice. That is so for 15,291 of the 17,687 conditions with `&&` or `||` in the repository. The others wait for named blocks.

## Who builds what

| Part | File | Who | State |
|---|---|---|---|
| Shifts stay shifts | the checker, interpreters and writers | wasm | done but for what comes back from LLVM |
| Conditions jump directly | `compiler/semantic_expression_lowering.tower` | wasm | done but for those that need named blocks |
| The operations and their test | `compiler/operation_types.tower` | wasm | done |
| Columns of a function, how they are written and packed | `compiler/operation_body.tower`, and in `library` `bit_set`, `hash_index` and `ordered_copies` | workers | done |
| Order of blocks, what every way goes through, loops | `library/flow_graph.tower` | workers | done |
| The component that holds the rows, [Who owns the rows](#who-owns-the-rows) | `compiler/operation_rows.tower`, and `operation_rows_owner.tower` for the side that knows the world | workers | done |
| How often and how long a value is used | `compiler/operation_uses.tower` | temporal | done |
| Checker of rows, and random functions for the tests | `compiler/operation_check.tower`, `tests/operation_random.tower` | proofs | done |
| Checked program to rows | `compiler/operation_build.tower`, and `operation_program.tower` for a whole program and many threads | wasm | done for everything that programs can say today. The new forms follow with the grammar |
| A model that runs rows for the tests | `compiler/operation_meaning.tower` | wasm | done |
| Bytecode of level 0 from rows | `compiler/bytecode_types.tower` has the instructions, `bytecode_write.tower` writes one function, `bytecode_program.tower` a whole program with many threads, `bytecode_run.tower` runs it, and `bytecode_fast.tower` is its loop | temporal | done. It gives the same results as the graph interpreter in all execution suites, and the same as the model for random rows. `--interpret-fast`, packages and edited modules run with it |
| The optimizer, [the design](optimizer.md) | its table of modules names them | optimizer, later several | designed and tried |
| Rows that a graphics card can run, [Rows for graphics cards](shader-rows.md) | `backend/device_fit.tower` | threads | done |
| SPIR-V from rows | `backend/spirv_writer.tower`, and `device_program.tower` for a whole entry | threads | done for level 0. No compiler uses it yet |
| WebAssembly from rows, [the design](webassembly-rows.md) | `backend/wasm_places.tower`, `wasm_code.tower`, `wasm_rules.tower`, `wasm_object_write.tower` | wasm | designed |
| Labels to blocks | `compiler/operation_blocks.tower` | site | done |
| The new forms in Foundation | `foundation_syntax.tower` and the checker | wasm | after the tables of the language are saved on disk |
| Printing and reading back | | proofs | |
| Machine code from rows, [the design](machine-code-rows.md) | `backend/machine_look.tower`, `machine_code.tower`, `x64_code.tower`, `arm64_code.tower`, `machine_object.tower` | linkers | designed |
| Instructions of the processors, and the disassembler | `backend/isa.tower`, `isa_x64.tower`, `isa_arm64.tower`, each with its rows | linkers | x64 and arm64 are done, without AVX-512 and without the vectors of arm64. No compiler links it yet |

Each line is one or more small commits. The new files change no output until a writer reads rows.

## Numbers behind the decisions

| What | Measured |
|---|---|
| `scaffolding/check/check.tower` as rows of level 0, 1,055 functions with 98,412 operations | 23.7 bytes for each operation, with all columns. 1.11 rows for each operation. Half of the functions have at most 40 operations, the largest has 2,580 |
| The same with blocks and constants as rows of their own | 29.0 bytes |
| Processor time of `print(42)` with the new forms in the grammar | 2.59 to 2.88 s instead of 2.28 s, median of 7 runs, at three different places in the grammar. That is why they wait for saved tables |

## Open

- The checker allows 128 nested blocks. A function with many labels can become deeper than that. The limit has to rise, and it stays a limit with a clear message.
- The table is a function that asks for one code after the other. No compiler of ours takes a filled array with texts in a module, and `comptime` can build one only with the Windows compiler in Git, not with the one for Linux. Readers copy what they need into an array once. When both take a table, it becomes one.

## Sources

- Labels to blocks: N. Ramsey, "Beyond Relooper: recursive translation of unstructured control flow to structured control flow", ICFP 2022, doi 10.1145/3547621. Circles with several entries: R. Tarjan, "Fast algorithms for solving path problems", 1981, and LLVM's `WebAssemblyFixIrreducibleControlFlow.cpp`.
- One table for every fact about an operation: MLIR's operation definitions.
- Values that a loop, `if` or block hands on, in place of `phi`: MLIR's `scf` dialect and WebAssembly's blocks with results.
