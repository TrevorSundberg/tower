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
sh .githooks/check "compare/counts in machine code"
sh .githooks/check "compare/counts in arm64 code"
```

The last table has one line for each program: how much of what the last output takes each of the others takes. So LLVM is the measure, and 1.20 is a fifth more. For a few programs, or for other outputs, start the program itself. It is in the `build` folder of your clone below `~/.cache/tower/check`, and on Windows it needs `LLVM-C.dll` in `PATH`.

```sh
build/engines/engines benchmarks scaffolding build/compiler/share/tower /tmp/benchmarks \
    bytecode-0 bytecode-2 llvm-bytecode-2 -- scaffolding/benchmarks/programs/json.tower
```

An output is what the compiler makes and the level at which it optimizes. `llvm-` stands before the outputs that LLVM writes or optimizes. They are the measure for our own, and go when LLVM goes.

| Column | Meaning |
| --- | --- |
| `instructions` | Counted one by one, so they are the same on every computer, busy or not. Copying or filling memory counts one more for every 8 bytes. Those of machine code are counted on every computer in an emulated one for Linux, see [Counted instructions](ci/check.md#counted-instructions) |
| `run ms` | The fastest of five runs, less what the program takes without work. All outputs take turns |
| `check ms` | Reading and checking the program. Every output needs that |
| `make ms` | From the checked program to what can run: bytecode that is ready to start, or a linked program. Bytecode is made anew for each run, so here too the fastest counts |
| `bytes` | How long the module or the program is. Bytecode has none, because nothing writes it into a file |

Behind the table stand the means over all programs, with the best and the worst one. That is how many instructions and how much time the first output takes beside each of the others, and how much longer a higher level takes to check and to build.

## In every check

`engines/benchmarks.tsv` counts the instructions of all programs in Tower's own bytecode at levels 0 and 2, and `engines/the benchmarks take what the list says` compares them with [benchmarks.tsv](../scaffolding/check/benchmarks.tsv). When you change the code that the compiler makes, for better or worse, run `sh .githooks/check --renew` and put the new list into the same commit. Its difference shows what each program has gained.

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

Measured on Windows with a Core Ultra 9 285K and LLVM 19.1.7. The computer had a lot of other work. That changes nothing about the instructions, but the times are only good for a comparison.

Bytecode on 1 January 2027, with the work of `<fast`. Level 1 and 2 are those of [Tower's own optimizer](optimizer.md):

| Program | Level 0 | Level 1 | Level 2 | LLVM, level 2 | Level 2 / LLVM | Level 2, ms | LLVM, ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 273,806,841 | 198,109,151 | 173,625,598 | 586,130,397* | 0.30 | 664 | 2,807* |
| `lzma` | 118,132,198 | 100,181,584 | 87,924,883 | 409,933,646* | 0.21 | 327 | 1,984* |
| `json` | 37,060,905 | 27,744,626 | 22,347,305 | 162,975,219 | 0.14 | 97 | 580 |
| `layout` | 23,043,924 | 14,447,810 | 10,707,839 | 127,252,579* | 0.08 | 49 | 676* |
| `entities` | 24,845,466 | 20,058,954 | 18,719,111 | 314,350,333 | 0.06 | 87 | 1,136 |
| `histogram` | 18,124,448 | 16,453,232 | 16,454,032 | 44,286,093 | 0.37 | 51 | 98 |
| `packets` | 20,541,891 | 9,717,635 | 6,027,635 | 21,280,741 | 0.28 | 34 | 62 |
| `mesh_indices` | 17,233,849 | 13,539,634 | 13,538,134 | 53,477,489 | 0.25 | 49 | 167 |
| `springs` | 21,821,785 | 13,921,534 | 12,537,814 | 50,362,064 | 0.25 | 41 | 137 |
| `spring_scene` | 20,114,770 | 9,312,266 | 4,978,854 | 6,614,822 | 0.75 | 18 | 18 |
| `fixed_columns` | 22,958,941 | 9,503,214 | 4,295,565 | 8,594,747 | 0.50 | 16 | 26 |
| `flocking` | 9,995,145 | 4,272,915 | 1,271,162 | 115,689,789 | 0.01 | 6 | 348 |
| `entity_rows` | 20,031,548 | 16,951,032 | 14,888,532 | 53,878,582 | 0.28 | 58 | 189 |
| `entity_clones` | 19,811,460 | 16,021,232 | 13,924,748 | 29,220,146 | 0.48 | 48 | 88 |
| `entity_slots` | 18,198,874 | 14,468,064 | 12,682,364 | 102,385,442 | 0.12 | 62 | 434 |
| `bots` | 21,153,461 | 11,723,818 | 5,865,076 | 61,145,741 | 0.10 | 17 | 190 |
| `circles` | 21,522,913 | 12,708,541 | 12,372,548 | - | - | 68 | - |
| `collisions` | 16,908,867 | 10,575,701 | 8,244,664 | - | - | 42 | - |

- No program takes more instructions at level 1 or 2 than at level 0. Together they take 725 million at level 0, 520 million at level 1 and 440 million at level 2. In the mean a program takes 0.65 of its instructions at level 1 and 0.48 at level 2, from 0.13 for `flocking` to 0.91 for `histogram`.
- At level 2 the programs take less than a fifth of LLVM's instructions in the mean. Their times are a little older than these counts, and were 0.22 of LLVM's. LLVM does best with `spring_scene` and `fixed_columns`, which multiply numbers of 64 bits with many small functions. A star marks older numbers of LLVM, from the compiler of `dcec25768`.
- LLVM makes no bytecode of `circles` and `collisions`: "LLVM scalar reconstruction cannot preserve type values".

WebAssembly with the work of `<fast`, and the times with that of `<native`, measured before with the compiler of `dcec25768`. LLVM makes both:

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
| `deflate` | 902,925,716 | 860,895,577 | 809,781,477 | 1.06 | 30,052 | 37,486 | 35,885 | 1.04 | 0.96 |
| `lzma` | 282,654,619 | 271,487,206 | 285,009,700 | 0.95 | 23,707 | 30,546 | 30,423 | 1.00 | 1.04 |
| `json` | 85,561,206 | 75,099,383 | 77,028,708 | 0.97 | 23,196 | 26,102 | 30,806 | 0.85 | 1.12 |
| `layout` | 35,111,269 | 27,651,251 | 33,196,686 | 0.83 | 224,883 | 285,476 | 297,150 | 0.96 | 1.22 |
| `entities` | 57,206,503 | 55,854,516 | 62,461,279 | 0.89 | 38,896 | 43,748 | 41,222 | 1.06 | 1.18 |
| `histogram` | 57,481,281 | 55,848,095 | 39,368,899 | 1.42 | 6,055 | 6,144 | 5,778 | 1.06 | 1.20 |
| `packets` | 25,709,363 | 17,960,369 | 10,396,888 | 1.73 | 6,191 | 5,876 | 5,659 | 1.04 | 4.50 |
| `mesh_indices` | 54,122,635 | 54,119,941 | 32,746,170 | 1.65 | 6,695 | 6,749 | 7,958 | 0.85 | 0.58 |
| `springs` | 36,979,893 | 34,027,277 | 25,821,739 | 1.32 | 8,284 | 8,015 | 7,147 | 1.12 | 0.70 |
| `spring_scene` | 26,868,769 | 14,418,657 | 4,431,840 | 3.25 | 7,647 | 7,277 | 5,925 | 1.23 | 1.45 |
| `fixed_columns` | 25,746,125 | 11,836,715 | 10,207,451 | 1.16 | 11,881 | 12,465 | 11,036 | 1.13 | 0.69 |
| `flocking` | 13,762,644 | 4,411,398 | 3,796,557 | 1.16 | 57,475 | 56,487 | 56,174 | 1.01 | 1.06 |
| `entity_rows` | 49,302,581 | 45,688,587 | 43,620,098 | 1.05 | 38,805 | 43,906 | 40,907 | 1.07 | 0.66 |
| `entity_clones` | 44,684,433 | 40,347,998 | 27,296,435 | 1.48 | 14,340 | 14,628 | 10,462 | 1.40 | 1.01 |
| `entity_slots` | 41,386,579 | 37,576,583 | 36,267,871 | 1.04 | 9,401 | 9,312 | 8,340 | 1.12 | 1.02 |
| `bots` | 32,271,419 | 16,063,474 | 10,065,498 | 1.60 | 15,376 | 14,963 | 13,022 | 1.15 | 2.56 |
| `circles` | 49,524,687 | 48,037,882 | 38,575,688 | 1.25 | 65,712 | 71,818 | 61,644 | 1.17 | 1.08 |
| `collisions` | 33,649,812 | 27,010,621 | 26,986,190 | 1.00 | 100,974 | 113,812 | 91,551 | 1.24 | 0.67 |
| in the mean | | | | 1.25 | | | | 1.08 | 1.09 |

- Against LLVM's instructions, level 1 takes 1.62 in the mean and level 2 takes 1.25. The ordinary programs take 0.94 at level 2. The kernels take more, because the optimizer doesn't do everything yet that their loops need.
- The times are older than the counts. They were measured before values that become each other shared a local. After that the computer was too busy: `layout` took 1.59 and then 0.86 of LLVM's time.
- To make a module of level 2 takes LLVM 3 to 12 times as long as Tower, 5.9 times in the mean: 20.3 s against 1.7 s for `layout`. Tower's part was built without the optimizer.

Machine code that Tower writes itself for x64, with `--backend tower`, beside that of LLVM at level 2. The instructions and bytes are those for Linux with the work of `<fast`. The last column compares the processor's cycles for `<native` on Windows, the least of seven runs, because the computer was too busy for times:

| Program | Instructions, level 1 | Level 2 | LLVM | Level 2 / LLVM | Bytes, level 1 | Level 2 | LLVM | Level 2 / LLVM | Cycles, level 2 / LLVM |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 337,205,000 | 297,381,000 | 253,892,000 | 1.17 | 57,712 | 68,432 | 56,840 | 1.20 | 1.21 |
| `lzma` | 170,925,000 | 148,074,000 | 135,411,000 | 1.09 | 50,808 | 60,840 | 45,888 | 1.33 | 1.21 |
| `json` | 55,009,000 | 47,424,000 | 35,683,000 | 1.33 | 48,488 | 55,192 | 44,432 | 1.24 | 1.38 |
| `layout` | 27,225,000 | 21,695,000 | 14,239,000 | 1.52 | 368,984 | 443,256 | 363,808 | 1.22 | 1.93 |
| `entities` | 35,669,000 | 33,082,000 | 24,434,000 | 1.35 | 72,824 | 81,976 | 54,240 | 1.51 | 1.38 |
| `histogram` | 21,388,000 | 21,369,000 | 9,878,000 | 2.16 | 21,752 | 22,088 | 21,200 | 1.04 | 1.64 |
| `packets` | 20,813,000 | 17,978,000 | 2,095,000 | 8.58 | 22,176 | 22,512 | 21,080 | 1.07 | 8.46 |
| `mesh_indices` | 21,561,000 | 21,556,000 | 3,350,000 | 6.43 | 22,864 | 23,296 | 24,304 | 0.96 | 7.06 |
| `springs` | 23,956,000 | 21,795,000 | 11,526,000 | 1.89 | 25,744 | 27,368 | 22,280 | 1.23 | 1.53 |
| `spring_scene` | 10,780,000 | 6,115,000 | 1,893,000 | 3.23 | 24,576 | 24,704 | 21,808 | 1.13 | 4.21 |
| `fixed_columns` | 14,445,000 | 8,361,000 | 5,056,000 | 1.65 | 31,904 | 37,520 | 26,568 | 1.41 | 2.12 |
| `flocking` | 5,482,000 | 2,112,000 | 1,508,000 | 1.40 | 30,712 | 29,336 | 31,392 | 0.93 | 1.35 |
| `entity_rows` | 18,499,000 | 16,433,000 | 10,288,000 | 1.60 | 72,616 | 81,760 | 54,104 | 1.51 | 1.64 |
| `entity_clones` | 22,119,000 | 18,942,000 | 11,370,000 | 1.67 | 33,680 | 35,776 | 25,160 | 1.42 | 1.86 |
| `entity_slots` | 20,368,000 | 18,273,000 | 11,423,000 | 1.60 | 26,592 | 27,864 | 23,976 | 1.16 | 1.37 |
| `bots` | 18,158,000 | 9,122,000 | 4,856,000 | 1.88 | 35,928 | 38,784 | 27,912 | 1.39 | 2.51 |
| `circles` | 23,219,000 | 22,611,000 | 10,413,000 | 2.17 | 119,120 | 142,880 | 74,752 | 1.91 | 2.59 |
| `collisions` | 17,166,000 | 14,451,000 | 9,666,000 | 1.50 | 173,632 | 208,392 | 107,232 | 1.94 | 1.55 |
| in the mean | | | | 1.94 | | | | 1.29 | 2.05 |

- The ordinary programs take 1.29 times LLVM's instructions at level 2 in the mean, and 1.40 times its cycles. The kernels take 2.28 and 2.37. LLVM does several numbers of `packets` and `mesh_indices` at once, and that decides both. `spring_scene` calls a long function with numbers that are known there. In `circles`, structs of 72 bytes move field by field.
- Level 1 takes 2.47 times LLVM's instructions, and 1.17 times its bytes.
- To make a program of level 2 takes LLVM 12 times as long in the mean. Tower's part was built without the optimizer.

What a build of bytecode takes, in ms. `Check` is the same for all, and the rest comes on top:

| Program | Check | Level 0 | Level 1 | Level 2 | LLVM, level 2 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `deflate` | 582 | 6.4 | 11 | 12 | 3,429* |
| `lzma` | 557 | 6.3 | 10 | 14 | 2,624* |
| `json` | 403 | 5.2 | 9.2 | 9.6 | 2,105 |
| `layout` | 1,179 | 71 | 106 | 120 | 24,938* |
| `entities` | 409 | 7.9 | 13 | 13 | 2,217 |
| `histogram` | 302 | 1.1 | 1.5 | 1.7 | 57 |
| `packets` | 280 | 1.0 | 1.6 | 1.6 | 88 |
| `mesh_indices` | 552 | 1.6 | 3.2 | 2.8 | 141 |
| `springs` | 358 | 1.4 | 2.5 | 2.6 | 121 |
| `spring_scene` | 347 | 2.0 | 3.4 | 3.3 | 97 |
| `fixed_columns` | 367 | 2.9 | 3.8 | 4.1 | 306 |
| `flocking` | 350 | 4.7 | 6.1 | 6.9 | 459 |
| `entity_rows` | 415 | 7.3 | 9.9 | 11 | 2,382 |
| `entity_clones` | 328 | 3.1 | 4.4 | 5.3 | 408 |
| `entity_slots` | 313 | 1.8 | 2.4 | 2.6 | 371 |
| `bots` | 599 | 4.6 | 6.4 | 8.0 | 436 |
| `circles` | 1,301 | 24 | 34 | 35 | - |
| `collisions` | 1,092 | 32 | 44 | 63 | - |

- Level 1 may take 10% of `Check` and of level 0 together. It takes at most 3% more than level 0, for `layout`, and 0.7% in the mean. Level 2 takes at most 4% more.

The same for WebAssembly and machine code by LLVM. These times are older than those above:

| Program | Check | WebAssembly, level 2 | Machine code, level 2 | Level 0 |
| --- | ---: | ---: | ---: | ---: |
| `deflate` | 692 | 7,684 | 3,378 | 405 |
| `lzma` | 780 | 6,051 | 3,434 | 508 |
| `json` | 492 | 1,991 | 2,121 | 237 |
| `layout` | 1,987 | 35,484 | 17,783 | 4,139 |
| `entities` | 553 | 1,528 | 1,394 | 350 |
| `histogram` | 215 | 152 | 106 | 46 |
| `packets` | 230 | 119 | 112 | 79 |
| `mesh_indices` | 240 | 376 | 297 | 401 |
| `springs` | 344 | 338 | 352 | 138 |
| `spring_scene` | 223 | 187 | 230 | 174 |
| `fixed_columns` | 288 | 533 | 757 | 179 |
| `flocking` | 314 | 448 | 524 | 315 |
| `entity_rows` | 459 | 1,225 | 2,388 | 449 |
| `entity_clones` | 320 | 598 | 510 | 123 |
| `entity_slots` | 326 | 372 | 269 | 158 |
| `bots` | 414 | 1,090 | 638 | 155 |
| `circles` | 1,253 | 2,317 | 3,968 | 833 |
| `collisions` | 1,529 | 3,896 | 5,455 | 1,655 |

- LLVM needs 18 to 35 s for `layout`.
