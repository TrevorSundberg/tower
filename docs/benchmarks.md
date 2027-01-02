# Benchmarks

The programs in [benchmarks/programs](../scaffolding/benchmarks/programs) show how good the code is that the compiler makes. What one of them has to do is set by its input. It prints a number that comes out of all its work, so a wrong result never looks like a fast one. [tests/benchmarks.tower](../scaffolding/tests/benchmarks.tower) runs them and prints one table.

## Run them

```sh
sh .githooks/check "compare/benchmarks in bytecode"
sh .githooks/check "compare/benchmarks in WebAssembly"
sh .githooks/check "compare/benchmarks in machine code"
```

They measure times, so they run only when asked, and each time. Let the computer do nothing else meanwhile. Whoever changes the compiler mostly needs only how many instructions and bytes it makes. These rows are faster, and right on a busy computer too:

```sh
sh .githooks/check "compare/counts in bytecode"
sh .githooks/check "compare/counts in WebAssembly"
```

The last table has one line for each program: how much of what the last output takes each of the others takes. So LLVM is the measure, and 1.20 is a fifth more. For a few programs, or for other outputs, start the program itself. It is in the `build` folder of your clone below `~/.cache/tower/check`, and on Windows it needs `LLVM-C.dll` in `PATH`.

```sh
build/engines/engines benchmarks scaffolding build/compiler/share/tower /tmp/benchmarks \
    bytecode-0 llvm-bytecode-2 -- scaffolding/benchmarks/programs/json.tower
```

An output is what the compiler makes and the level at which it optimizes. `llvm-` stands before the outputs that LLVM writes or optimizes. They are the measure for our own, and go when LLVM goes.

| Column | Meaning |
| --- | --- |
| `instructions` | Counted one by one, so they are the same on every computer, busy or not. Copying or filling memory counts one more for every 8 bytes. Those of a processor can't be counted here, see [Counted instructions](ci/check.md#counted-instructions) |
| `run ms` | The fastest of five runs, less what the program takes without work. All outputs take turns |
| `check ms` | Reading and checking the program. Every output needs that |
| `make ms` | From the checked program to what can run: bytecode that is ready to start, or a linked program |
| `bytes` | How long the module or the program is. Bytecode has none, because nothing writes it into a file |

## In every check

`engines/benchmarks.tsv` counts the instructions of all programs in Tower's own bytecode, and `engines/the benchmarks take what the list says` compares them with [benchmarks.tsv](../scaffolding/check/benchmarks.tsv). When you change the code that the compiler makes, for better or worse, run `sh .githooks/check --renew` and put the new list into the same commit. Its difference shows what each program has gained.

## What they have to show

| For | Programs | Goal | Compared with |
| --- | --- | --- | --- |
| Bytecode at level 2 | all | no slower | `llvm-bytecode-2` |
| Bytecode at level 1 | all | `check ms` and `make ms` together at most 10% more | `bytecode-0` |
| WebAssembly at level 2 | the ordinary ones, and the compiler | at most 1.2 times the time, and no larger | `llvm-wasm32-2` |
| Machine code at level 2 | the ordinary ones, and the compiler | at most 1.2 times the time | `llvm-native-2` |
| The same, before LLVM leaves | the kernels | within 5% | `llvm-native-2`, and Burst where a pair exists |
| The same, before LLVM leaves | the compiler | at most 1.1 times the time | the compiler that LLVM has built |

`check ms` is the run time of the compiler itself. So to compare two compilers, run the table once with each.

## The programs

The ordinary programs are those of the audit for our own compiler. They allocate, call and decide a lot, as most programs do.

| Program | What it does |
| --- | --- |
| `deflate` | Packs a text of 20,000 bytes as small as Deflate can, and unpacks it |
| `lzma` | Packs a text of 60,000 bytes with LZMA, and unpacks it |
| `json` | Writes a JSON text of 1,500 objects, reads it, counts its names in a hash table, sorts its values and writes it again |
| `layout` | Places 1,641 boxes as a page with flexible rows does |
| `entities` | Makes 600 of the entities in which the compiler keeps a program, asks for those with a component, and gives them back |

The kernels are loops over numbers. Most of them have a twin for Unity's Burst compiler, or one in C#, with the same results.

| Program | What it does | Twin |
| --- | --- | --- |
| `histogram` | Counts how often each of six numbers is among 4,097 | [C#](../scaffolding/benchmarks/intgine/indexed_updates/README.md) |
| `packets` | Writes 1,025 records of 7 bytes and reads them again | [Burst](../scaffolding/benchmarks/intgine/packet_codec/README.md) |
| `mesh_indices` | Checks and moves 4,097 indices of 16 and of 32 bits | [Burst](../scaffolding/benchmarks/intgine/mesh_indices/README.md) |
| `springs` | 1,025 bodies pull each other, in whole numbers. Then finds the pairs that are near each other | [Burst](../scaffolding/benchmarks/intgine/physics/README.md) |
| `spring_scene` | 1,024 bodies on springs, with coordinates of 64 bits | [Burst](../scaffolding/benchmarks/intgine/spring_burst_windows/README.md) |
| `fixed_columns` | Columns of 1,025 numbers of 64 bits: products, rounding, limits, vectors | [C#](../scaffolding/benchmarks/intgine/fixed_point/README.md) |
| `flocking` | 2,048 birds that fly with their neighbors: a hash table and vectors of `f32` | [Burst](../scaffolding/benchmarks/boids/README.md) |
| `entity_rows` | A query moves 1,025 entities with three components | [Burst](../scaffolding/benchmarks/intgine/entity_iteration/README.md) |
| `entity_clones` | Copies a tree of 257 entities and removes the copy | C# |
| `entity_slots` | Makes and removes 1,984 entities, in several orders | C# |
| `bots` | Moves the sticks and buttons of 64 computer players | C# |
| `circles` | Finds which of 256 circles touch one of 256 obstacles | C# |
| `collisions` | Sorts 512 bodies with four shapes by their place, and finds all that touch | C# |

The twins without a link are in [crude_port](../scaffolding/benchmarks/intgine/crude_port/README.md).

To add a program, write `NAME.tower` and `NAME.expected`. The first run in `NAME.expected` has the input 0 and so no work. `<fast N` is for bytecode and the counts: take an N with which `bytecode-0` needs about 20 million instructions, so that the check stays cheap. `<native N` is for the times of WebAssembly and machine code, and should take about 0.3 s at level 2. No row is needed.

## What is not among them

- **The thirteen kernels that were compared with Burst in December**, such as the replay encoder, the calendar, turbulence and the conversion of quaternions, and the five of the second suite. Their sources were never in this repository. They are on the computer that has Unity, in `%LOCALAPPDATA%/KinmenWorker/evidence/burst-parity-452379f75`. Before vector code leaves LLVM, they need twins here that are written from nothing.
- `benchmarks/*_bench.tower` and `integer_mask.tower` compare a routine of the library with the loop that it has replaced. The library's side is counted in `tests/engines/speed_text.tower`.
- `benchmarks/interpreter_*.tower` are for `playground/scripts/benchmark-interpreters.mjs`, which compares the engines in a browser. `tests/engines/speed_*.tower` count the same kinds of work.
- `benchmarks/row_*.tower` measure what the checks of Stronghold cost with several threads, and `intgine/prediction` measures Temporal.
- `playground/scripts/profile-*.mjs` and `benchmark-semantics.mjs` measure the site and the compiler in it.

## Today

Measured on 1 January 2027 with the compiler of `dcec25768` and LLVM 19.1.7, on Windows with a Core Ultra 9 285K. The computer had a lot of other work. That changes nothing about the instructions, but the times are only good for a comparison.

Bytecode, with the work of `<fast`:

| Program | Tower, level 0 | LLVM, level 2 | Tower / LLVM | Tower, ms | LLVM, ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 278,373,560 | 586,130,397 | 0.47 | 1,506 | 2,807 |
| `lzma` | 118,637,565 | 409,933,646 | 0.29 | 664 | 1,984 |
| `json` | 37,394,164 | 164,515,144 | 0.23 | 154 | 605 |
| `layout` | 22,569,985 | 127,252,579 | 0.18 | 154 | 676 |
| `entities` | 27,599,559 | 378,249,339 | 0.07 | 216 | 1,593 |
| `histogram` | 21,406,848 | 45,927,695 | 0.47 | 70 | 171 |
| `packets` | 20,541,891 | 22,018,743 | 0.93 | 103 | 95 |
| `mesh_indices` | 20,921,149 | 53,478,391 | 0.39 | 96 | 236 |
| `springs` | 24,107,695 | 50,862,760 | 0.47 | 119 | 242 |
| `spring_scene` | 20,114,770 | 6,737,803 | 2.99 | 111 | 35 |
| `fixed_columns` | 22,991,741 | 11,647,675 | 1.97 | 117 | 66 |
| `flocking` | 36,556,905 | 127,042,990 | 0.29 | 265 | 609 |
| `entity_rows` | 20,031,548 | 53,880,584 | 0.37 | 106 | 169 |
| `entity_clones` | 20,762,010 | 29,886,017 | 0.69 | 120 | 140 |
| `entity_slots` | 18,238,554 | 105,916,645 | 0.17 | 97 | 446 |
| `bots` | 21,153,461 | 75,759,580 | 0.28 | 109 | 365 |
| `circles` | 21,527,161 | - | - | 156 | - |
| `collisions` | 18,195,864 | - | - | 92 | - |

- At level 0 Tower's own bytecode takes a fifth of the instructions that LLVM's level 2 takes for the ordinary programs, and about half for the kernels. LLVM keeps each value that a loop carries in memory there. So "no slower than today" is easy to reach. What our optimizer is worth shows only the comparison with `bytecode-0`.
- LLVM is better with `spring_scene` and `fixed_columns`, which multiply numbers of 64 bits with many small functions.
- LLVM makes no bytecode of `circles` and `collisions`: "LLVM scalar reconstruction cannot preserve type values".

WebAssembly with the work of `<fast`, and the times with that of `<native`. LLVM makes both:

| Program | WebAssembly, level 0 | Level 2 | Level 2, ms | Machine code, level 0, ms | Level 2, ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 7,567,911,356 | 793,639,873 | 490 | 2,524 | 329 |
| `lzma` | 3,153,515,320 | 275,454,698 | 568 | 3,455 | 356 |
| `json` | 1,019,756,244 | 66,580,826 | 417 | 4,514 | 321 |
| `layout` | 567,184,115 | 32,009,150 | 470 | 3,691 | 272 |
| `entities` | 679,938,790 | 66,384,802 | 468 | 3,186 | 371 |
| `histogram` | 541,373,964 | 39,368,899 | 429 | 3,493 | 322 |
| `packets` | 592,155,840 | 10,396,887 | 1,084 | 46,748 | 269 |
| `mesh_indices` | 626,217,126 | 32,746,170 | 2,872 | 36,774 | 236 |
| `springs` | 579,043,771 | 25,821,744 | 302 | 1,467 | 174 |
| `spring_scene` | 594,448,228 | 4,431,840 | 1,280 | 96,903 | 428 |
| `fixed_columns` | 610,692,986 | 10,207,451 | 754 | 28,697 | 290 |
| `flocking` | 256,804,956 | 3,796,557 | 434 | 25,182 | 326 |
| `entity_rows` | 466,811,664 | 43,620,098 | 974 | 10,853 | 396 |
| `entity_clones` | 489,958,269 | 27,296,748 | 806 | 6,416 | 352 |
| `entity_slots` | 442,111,831 | 36,387,271 | 322 | 2,583 | 282 |
| `bots` | 540,206,816 | 10,065,498 | 429 | 23,670 | 305 |
| `circles` | 677,319,576 | 38,224,188 | 890 | 3,674 | 65 |
| `collisions` | 495,934,790 | 26,052,500 | 599 | 7,776 | 455 |

- At level 0 LLVM's WebAssembly takes 12 times as many instructions as at level 2 for the ordinary programs, and 28 times as many for the kernels. Machine code takes 10 and 42 times as long. Every value is written into memory and read again. `histogram` needs 330 instructions of WebAssembly for each number, and 13 of our bytecode.

WebAssembly that Tower writes itself, with `--backend tower`, beside that of LLVM at level 2. The instructions are those of `<fast`, and the last column compares the times of `<native` at level 2:

| Program | Instructions, level 1 | Level 2 | LLVM | Level 2 / LLVM | Bytes, level 1 | Level 2 | LLVM | Level 2 / LLVM | Time, level 2 / LLVM |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 957,070,408 | 922,556,216 | 809,781,477 | 1.14 | 32,687 | 39,573 | 35,885 | 1.10 | 0.96 |
| `lzma` | 315,864,195 | 301,166,541 | 285,009,700 | 1.06 | 25,569 | 32,906 | 30,423 | 1.08 | 1.04 |
| `json` | 91,573,214 | 81,210,077 | 77,028,708 | 1.05 | 24,590 | 27,103 | 30,806 | 0.88 | 1.12 |
| `layout` | 38,118,968 | 30,407,128 | 32,688,092 | 0.93 | 245,676 | 302,553 | 289,137 | 1.05 | 1.22 |
| `entities` | 60,413,508 | 58,812,956 | 62,461,279 | 0.94 | 42,399 | 47,662 | 41,222 | 1.16 | 1.18 |
| `histogram` | 62,400,895 | 60,770,511 | 39,368,899 | 1.54 | 6,108 | 6,217 | 5,778 | 1.08 | 1.20 |
| `packets` | 43,913,616 | 39,485,622 | 10,396,888 | 3.80 | 6,287 | 6,139 | 5,659 | 1.08 | 4.50 |
| `mesh_indices` | 63,956,049 | 63,952,907 | 32,746,170 | 1.95 | 6,847 | 6,905 | 7,958 | 0.87 | 0.58 |
| `springs` | 45,328,274 | 42,114,224 | 25,821,739 | 1.63 | 8,604 | 8,414 | 7,147 | 1.18 | 0.70 |
| `spring_scene` | 27,995,236 | 14,971,684 | 4,431,840 | 3.38 | 7,791 | 7,376 | 5,925 | 1.24 | 1.45 |
| `fixed_columns` | 31,141,605 | 17,650,395 | 10,207,451 | 1.73 | 12,567 | 16,179 | 11,036 | 1.47 | 0.69 |
| `flocking` | 14,407,658 | 4,544,904 | 3,796,557 | 1.20 | 57,761 | 56,717 | 56,174 | 1.01 | 1.06 |
| `entity_rows` | 49,816,595 | 46,202,601 | 43,620,098 | 1.06 | 42,362 | 47,885 | 40,907 | 1.17 | 0.66 |
| `entity_clones` | 47,040,056 | 42,704,706 | 27,296,435 | 1.56 | 14,812 | 15,103 | 10,462 | 1.44 | 1.01 |
| `entity_slots` | 42,735,454 | 38,806,560 | 36,267,871 | 1.07 | 9,647 | 9,558 | 8,340 | 1.15 | 1.02 |
| `bots` | 34,343,671 | 18,074,119 | 10,065,498 | 1.80 | 16,197 | 15,797 | 13,022 | 1.21 | 2.56 |
| `circles` | 51,586,133 | 50,634,940 | 38,575,688 | 1.31 | 72,034 | 82,686 | 61,644 | 1.34 | 1.08 |
| `collisions` | 36,725,843 | 30,437,978 | 26,986,190 | 1.13 | 111,682 | 129,402 | 91,551 | 1.41 | 0.67 |
| in the mean | | | | 1.44 | | | | 1.15 | 1.09 |

- Against LLVM's instructions, level 1 takes 1.81 in the mean and level 2 takes 1.44. The ordinary programs take 1.02 at level 2. The kernels take more, because the optimizer doesn't do everything yet that their loops need.
- To make a module of level 2 takes LLVM 3 to 12 times as long as Tower, 5.9 times in the mean: 20.3 s against 1.7 s for `layout`. Tower's part was built without the optimizer.

What a build takes, in ms. `Check` is the same for all, and the rest comes on top:

| Program | Check | Bytecode by Tower, level 0 | Bytecode by LLVM, level 2 | WebAssembly, level 2 | Machine code, level 2 | Level 0 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 692 | 11 | 3,429 | 7,684 | 3,378 | 405 |
| `lzma` | 780 | 11 | 2,624 | 6,051 | 3,434 | 508 |
| `json` | 492 | 4.2 | 2,205 | 1,991 | 2,121 | 237 |
| `layout` | 1,987 | 132 | 24,938 | 35,484 | 17,783 | 4,139 |
| `entities` | 553 | 12 | 2,412 | 1,528 | 1,394 | 350 |
| `histogram` | 215 | 1.2 | 92 | 152 | 106 | 46 |
| `packets` | 230 | 1.2 | 101 | 119 | 112 | 79 |
| `mesh_indices` | 240 | 1.7 | 202 | 376 | 297 | 401 |
| `springs` | 344 | 3.5 | 268 | 338 | 352 | 138 |
| `spring_scene` | 223 | 2.8 | 138 | 187 | 230 | 174 |
| `fixed_columns` | 288 | 5.7 | 477 | 533 | 757 | 179 |
| `flocking` | 314 | 5.3 | 704 | 448 | 524 | 315 |
| `entity_rows` | 459 | 12 | 3,648 | 1,225 | 2,388 | 449 |
| `entity_clones` | 320 | 4.3 | 924 | 598 | 510 | 123 |
| `entity_slots` | 326 | 2.4 | 430 | 372 | 269 | 158 |
| `bots` | 414 | 6.4 | 1,104 | 1,090 | 638 | 155 |
| `circles` | 1,253 | 24 | - | 2,317 | 3,968 | 833 |
| `collisions` | 1,529 | 87 | - | 3,896 | 5,455 | 1,655 |

- Level 1 may take 10% of `Check` and of making bytecode at level 0, so 22 to 210 ms, depending on the program. Making the bytecode of level 0 takes 1 to 130 ms.
- LLVM needs 18 to 35 s for `layout`.
