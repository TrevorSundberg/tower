# The complete check

One program checks this project. It is written in Tower and does the same on every computer.

```sh
sh .githooks/check
```

This compiles it when it is missing or older than its sources, and starts it. The [first compiler](../../bootstrap/README.md#the-first-compiler) does that, and comes with the first start.

| Command | What it does |
| --- | --- |
| `check` | checks the files as they are now, also new ones that Git does not ignore |
| `check NAME...` | only the steps whose names begin so, and what they need |
| `check release`, `check compare` | what a release needs, and comparisons with tools of others, see [Steps that run only when asked](#steps-that-run-only-when-asked) |
| `check --list` | the names of all steps, or what is wrong with the table |
| `check --times [NAME...]` | how long each step took when it last passed, the sums of the areas, and the longest chain of steps that wait for each other |
| `check --fresh` | the same without results of earlier runs |
| `check --strict` | then once more, where each step sees only the files that its row names |
| `check --no-cards` | as on a computer without a graphics card, see [Graphics, sound and windows](#graphics-sound-and-windows) |
| `check --tree ID` | a tree or commit that Git has, whatever the files are |
| `check --stop` | ends the check that runs in this clone, see [Ending a check](#ending-a-check) |
| `check --minutes N` | ends by itself after that time, see [Ending a check](#ending-a-check) |
| `check --renew` | writes the lists of the code that the compiler makes and of the instructions that it takes, see [When the compiler writes other code](#when-the-compiler-writes-other-code) |
| `check --copy site=FOLDER` | then replaces a folder with one that the steps have made, if all of them passed. It has to be missing, empty or ignored by Git |
| `check --land` | brings the commits of this clone into `main`, see [How a commit gets into main](platform-checks.md#how-a-commit-gets-into-main) |

It works on a copy of the files, so you can go on editing. A second check of the same clone waits for the first. At least every two minutes a line says how far it is, for example `383 of 4021 done, 118 of about 431 minutes of processor time`. What is left counts as much as it took the last time. Exit status 0 means that everything passed, 1 that a test failed, 2 that the check itself could not run, and 3 that it was told to stop or had no more time.

## Ending a check

`sh .githooks/check --stop` lets everything that runs in this clone come to its end, because that still counts the next time. Nothing new starts, and the command waits for the last step. With `--tree ID` it means: this is what I want to check next. Then a step that reads a file with other contents there ends at once, because it has to run again anyway. Ctrl+C ends all steps at once, and what had begun is lost.

`sh .githooks/check --minutes 17` is for a computer on which something else ends the check after a while. Once those minutes are over, nothing runs any more. A step that takes longer than what is left of them doesn't begin. If steps are left, the last line says how many, and the next check goes on from there.

## A step

[steps.tower](../../scaffolding/check/steps.tower) explains all fields. Each area of the project adds its rows in an `area_NAME.tower` next to it. A new test needs a row too. If you forget it for a `*.test.mjs` or `*.spec.mjs` in `playground/tests/`, `check/tables of every system` names the file. If you forget it for a test block in a `.tower` file, `tests/all of them ran` does, the last step of a complete check.

```tower
step(check, {name: "regex/suite", run: "{build}/core/parser-tests{exe} --suite regex", shows: "42 passed", ..default});
```

- **Order.** Nobody writes it down. A step that names a file below `{build}` waits for the step that makes it.
- **Passing.** It must end with the right exit status and also show that it ran: with a file that it makes, or with something that it prints.
- **Surroundings.** It gets an empty folder to run in, an empty home folder, an empty folder for temporary files, no input, and a `PATH` with LLVM and the system. Nothing of your own environment.
- **Its end.** Everything that a step started ends with it.

The rows are a program of their own, [table.tower](../../scaffolding/check/table.tower), so a changed row does not compile the rest of the check again.

Each system has its own table. A mistake can stop the check on one of them alone, for example a program and a folder of the same name, because only Windows adds `.exe`. So the step `check/tables of every system` makes the tables of all five without running anything. It reports what the check would refuse there, files that a row names but that do not exist, steps that only the lists in `parity/` know, and tests in JavaScript that no row runs.

## When a result still counts

A step runs again only when something changed that it depends on: its command, its environment, its program, or the contents of a file that it reads. These are the files that the row names (`run`, `reads`, `with`, `input`) and those that a compiler lists in its `depfile`. Contents decide, not times. After an undone edit the old result counts again, and what the step had made then comes back.

Three more things belong to every step:

- **The check itself.** When the part of it that decides whether something passed or still counts changes, every step runs again. These files are listed in `judges()` in [digests.tower](../../scaffolding/check/digests.tower), and a row fails when one is forgotten there. Of the modules of the library in that list only what these files use counts, see [used_parts.tower](../../scaffolding/check/used_parts.tower). [engine.tower](../../scaffolding/check/engine.tower) is not one of them: it only decides which step runs when, how many run at once and what is printed, so a change there runs no step again. Everything else it asks [judge.tower](../../scaffolding/check/judge.tower). When a line of engine.tower sets something of a step that only the judge may set, such as that it has passed, the table is wrong and no check begins. When it asks the judge too early or in the wrong order, the check ends with an error.
- **The system.** After an update of Windows, of macOS or of Linux and its C library, every step runs again. [values.tower](../../scaffolding/check/values.tower) lists the files that tell.
- **`{check}`**, for the many rows that start it. So its program has few modules, and a row fails when it gets another one.

So a step that reads a file without saying so is wrong: it would pass although that file changed. `check --strict NAME` finds such a step. It runs the step again in a folder in which all other files are missing. Use it for every new row. It does not see what a step reads outside of the project, such as in the system's folders. A step with a `machine` gets only the files that its row names anyway. On Linux, where no machine stands between, `--strict` runs it again like all others, and elsewhere the last line names it.

A program that looks through a folder ("every test below `tests/`") needs that folder in `reads`, or nobody notices a new file. `check --strict` finds this too, with a file `no_row_names_this_test` in each folder that the row does not name as a whole. A row with a `depfile` can give `{repo}` or `{scaffolding}` to its program without depending on all of it, because the depfile names what was read. The same goes for a folder that a step makes, if the row writes it with a `/` at its end: `{build}/site/`. The browser tests do that. Their server writes down which files of the site the pages asked for, so a change of one example does not repeat the tests that never open it.

The site packs the library, the examples and the digests of all its files into a few files, and every page loads them. So the pages also tell which modules, examples and digests they have used, and the list names these, with the names of all modules, because a new one can hide another. If somebody loads such a file and doesn't tell, all of it counts. The output of each step has a line for that: "Parts of builtin-sources.json that this check depends on: 31", or "This check depends on all of …" with the reason. With `--strict` the server makes such a file from the parts that the list names, and every other module has a text that does not compile.

An import of a module looks beside its own file before it looks in the library. So a new file can hide the one that a step used until now. The table lets every compiler name these places too (`--depfile-missing`), and a file that appears there makes the step run again.

For a Tower test, `module_tests` and `native_tests` in [build.tower](../../scaffolding/check/build.tower) get all of that from the compiler, and `with_used` in [used_files.tower](../../scaffolding/check/used_files.tower) finds what a module or a script uses. Most of such a row is the compile of what the test imports. So `joined_tests` runs the tests of several small files as one program. If a row without a `depfile` starts a compiler or Node and forgets a file that another one imports, `check/tables of every system` names both.

A test in Node that gives Tower modules to a compiler would need all of `scaffolding/` that way, and any change there would repeat it. `test_with_files`, beside `with_used`, names only what it uses. The test gets the list in `TOWER_TEST_SOURCES` and gives its compiler nothing else, so it fails if a module is missing there.

A row with `always: true` runs in every check, because it looks at something that is no file, such as the graphics cards. Only when it finds something else do the steps run again that read what it made. If such a row runs only when asked, you see what it prints, for example a table of times.

Tower's own compiler, linkers and archive writer make everything that the check builds. Clang, LLD and LLVM's small programs may only be compared with, or look into a finished file. `programs_of_llvm()` in [systems.tower](../../scaffolding/check/systems.tower) lists the steps that do that, and `check/tables of every system` fails when any other step names one of them. A new step that links uses `program()` or `{build}/core/link`, a shared library comes from `{build}/temporal/link-library`, and an archive from `archive()` or `{build}/core/archive`.

A failure is never kept. If a step writes into the files under test, the whole run fails, the files are restored, and nothing of that run counts.

## Steps that run only when asked

A check leaves out the steps whose names begin with `release/` or `compare/`, and its last line names them.

- `release/` builds and starts what only people get who download Tower, such as the compilers for other systems. `check release` runs all of them, and `check --copy release=FOLDER` copies what they made when they have passed. Jenkins and the program that makes a release use the same word, so nothing is released that was not built and started.
- `compare/` asks a tool of others about something that our own steps test in every check. `check compare` runs all of them. They can need something that not every computer allows. Its rows `compare/benchmarks` are tables of times, see [Benchmarks](../benchmarks.md). `check compare/lean` shows Lean 4.37.0 every text that the proof tests write, and both Lean's kernel and ours read what it exports. That takes about four hours of processor time, up to 5.3 GB of memory for one text, and a download of 1 GB. `TOWER_LEAN_ROOT` names a folder that has Lean already.

The objects and programs that only such steps use have names that begin so, too. The check refuses the name for a step that an ordinary one needs, and for one that stands for an old test in `parity/`.

## Compilers for other systems

The compiler of this tree compiles itself for all five systems, in the same way on every computer. Tower's own linkers make the programs. So nobody needs a Mac, an Arm processor or a compiler of others for that, and every computer makes the same bytes. The steps are in [area_release.tower](../../scaffolding/check/area_release.tower).

| Folder in `{build}` | Contents |
| --- | --- |
| `for/linux-arm64` | the compiler for Linux on Arm, made and tried in every check. Parts that hardly run there aren't optimized. Its folder is `unpacked/tower` |
| `release/for/SYSTEM` | the compiler and the check program for each of the five systems. These and what follows are made by `check release` |
| `release/SYSTEM/tower` | what somebody has who has unpacked a download |
| `release/downloads` | the five archives and `SHA256SUMS` |
| `release/first/SYSTEM.tar.gz` | compiler and check program with the language, for `bootstrap/first.txt` |

- **LLVM** comes as a library that the check downloads for each system, with the libraries that it needs itself. All of them are in the archive, so a download needs nothing but the system. A step reads which libraries each file asks for, and fails if one is neither in the archive nor part of the system. LLVM's library is most of an archive and takes ten minutes to compress. That is a step of its own, `release/for/SYSTEM/llvm.gz`, which runs again only for another LLVM.
- **Older systems.** The programs for Linux are linked with Debian 10's C library, glibc 2.28, and run with exactly that one in the emulator. Those for macOS start from version 11.
- **What runs.** The compilers for Linux run in the emulator. The one for your own system runs too, without LLVM in its `PATH`. Each runs a small program, also with `--backend tower`, and compiles a module of the library. That has to be the same object as the one that the compiler here wrote. The tests of files and of programs that start others run in the emulator as well, because both compiler and check program need that from the system. Programs for macOS run only there. For those, a step looks up every function that they call in the list of what the system has.
- **What people do with it.** [download_checks.tower](../../distribution/download_checks.tower) uses each of these folders as its owner does, with a `PATH` that leads nowhere: it builds and runs programs, libraries and shader modules, edits a module while the program runs, and gives wrong commands. On its own system it does everything, and in the emulator what an old C library can make different. Today's download passes the same checks, with the words of its own messages.
- **The archive itself.** For your own system, [installer_checks.tower](../../distribution/installer_checks.tower) gives the real archive a version, installs it with the installer that people use, and builds a program in a new terminal. Then it compares every file with the folder, so what the other steps found also holds for the archive.

## Results of other clones

What passed in one clone also counts in all others on this computer, if everything named above has the same contents there. The last line of a check says how many results came that way. If two clones want the same step, one runs it, and the other does something else until it is done. Results are shared only after another look at the files under test. If that takes longer than ten seconds, the other one runs the step itself. `--fresh` and `--strict` take nothing from others.

The path of a clone makes no difference, and a depfile gets the path of the clone that takes it. But if another output holds the path of its clone, every clone has to make its own. This happens when a program writes down the names of its files. Then let the step run in `{build}` with short names, and name the files again in `reads`:

```tower
step(check, {name: "a.a", run: "{build}/core/archive{exe} a.a a/one.o a/two.o", folder: "{build}", reads: "{build}/a/one.o {build}/a/two.o", makes: "a.a", ..default});
```

Compilers find what LLVM has made before in `common/llvm`, also in other clones. The check names that folder in `TOWER_STORE`, and [`--store`](../../scaffolding/backend/README.md#results-in-a-store) explains it. What a compiler makes doesn't depend on it. A change of Tower's checker, for example, runs every compile again, but LLVM works only where its input has changed. Steps in `generations/`, `core/backend…`, `release/` and `compare/` don't get the folder, and with `--fresh` or `--strict` no step does.

## When the compiler writes other code

[generated_code.tsv](../../scaffolding/check/generated_code.tsv) lists, for each small program in [tests/engines](../../scaffolding/tests/engines) and for every target, how many bytes the compiler writes without and with optimizing, and their digest. Its last lines are whole programs for macOS and Windows, which Tower's own linkers have made. So a change that you did not expect cannot go unnoticed: `engines/the code is the one in the list` fails, and names the targets and the bytes. If you want the change, one command makes the list anew:

```sh
sh .githooks/check --renew
```

Put the list into the same commit. Then everybody sees which targets your change reaches. When two such commits meet, take either list and make it anew.

The compiler of this tree also compiles itself. If its modules differ from what the checked-in compiler has made of them, a compiler linked from these new modules compiles the three biggest ones once more: `generations/the compiler compiles itself: core/parser` and two others. That result must not depend on who has compiled the compiler. So there is nothing to allow here: a difference is always a fault.

## The same on every engine

Tower runs a program in several ways: the interpreter that can stop after every step, the fast one, bytecode, machine code and WebAssembly. They have to do the same. [engines.tower](../../scaffolding/tests/engines.tower) runs each program in `tests/engines` in all these ways, with pointers of 4 and of 8 bytes, and with and without optimizing. It compares what the program prints, its exit status, and the text and the place of a trap. Machine code runs on this computer, and for Linux x64 and arm64 in an emulator ([engines_linux.tower](../../scaffolding/tests/engines_linux.tower)). WebAssembly runs in Node. Each program also becomes C and BrightScript, directly from Tower's instructions, and so do some random programs. The C runs on Linux x64, elsewhere in an emulator, and the BrightScript in a simulator of a Roku. The judge is a second evaluator, [foundation_meaning.tower](../../scaffolding/compiler/foundation_meaning.tower), which shares no code with the interpreters.

So LLVM is not the judge, and it has faults of its own. Releases 19.1.1 to 23.1.8 turn `x * 2 >> 1` into `x + (x >> 1)` where the product is marked as one that cannot overflow (`visitLShr` and `visitAShr` in `InstCombineShifts.cpp`). Tower sets that mark only for the sizes of array elements, and LLVM itself turns such a product into a shift before it marks it. `idioms.tower` has the expression for every type.

A new program needs two files and no row: `NAME.tower`, and `NAME.expected` with what it has to print. [engine_runs.tower](../../scaffolding/tests/engine_runs.tower) explains what else can stand there. Most programs do the same with every size of pointers. Their `.expected` file begins with a line that says so, and that saves half of the work. Print digests of many results, not every result: compiling takes longer than running, so one program with a thousand cases costs as much as one with a single case.

### Counted instructions

The programs whose names begin with `speed_` are there to count how many instructions they take. A count is the same on every computer, busy or not, so a loss of 2% shows, which no clock can promise. The counts stand in `generated_code.tsv` too, and a change of the compiler that changes them needs the new list in its commit, whether they rise or fall. Otherwise a later loss hides behind an earlier gain. The larger programs of the [benchmarks](../benchmarks.md) have a list of their own, [benchmarks.tsv](../../scaffolding/check/benchmarks.tsv), and `--renew` makes both.

The counts for bytecode and WebAssembly are exact. Each instruction is 1, also one of bytecode that takes up two places. The engine for bytecode knows its own steps only roughly, because a piece without a jump backwards or a call costs it nothing. So [bytecode_count.tower](../../scaffolding/tools/bytecode_count.tower) compiles its loop a second time, with a count. Those for Linux x64 and arm64 come from the clock of an emulator that gives each instruction one nanosecond. A little of what the system does in between is in them. So the list keeps its number as long as the new one is less than 1% or less than 100,000 instructions away. "Bytecode without LLVM" has one package for both levels, but a count for each, because Tower's own optimizer works when the program starts.

A count does not see what one instruction costs: caches, alignment, and instructions that take long. Compare times for that, on a computer that does nothing else.

## Downloads

Nothing has to be installed. The first compiler, LLVM, Node, the browser and everything else that comes from others is a step of its own, which downloads it. [downloads.tower](../../scaffolding/check/downloads.tower) has the address and the SHA-256 of each file, and the name that a row uses for it, such as `{llvm}`. Those of the first compiler are in [first.txt](../../bootstrap/first.txt), for each system. All of them land in `~/.cache/tower/tools/`, once for all clones on a computer. `TOWER_TOOLS` names another folder, and variables such as `TOWER_LLVM_ROOT` name one program that is there already. For a commit, a push or `--land` they count only where a step looks at the version: LLVM, Node, the browser, the shader tools and QEMU. So nobody gets a commit into `main` that passes only with a compiler of their own.

Linux has to have glibc 2.34 or later, so Ubuntu 22.04, Debian 12 or RHEL 9. Microsoft's shader compiler needs that. The browser's folder also has the libraries and fonts of a desktop that it needs, so it runs on a server and in a container too. What the computer has itself comes first, because the driver of a graphics card needs that.

In a container the check uses only the processors and the memory that the container may use, such as with `docker run --cpus 6 --memory 6g`. [build.sh](../../build.sh) starts it so in a small Debian. Keep `~/.cache` in a volume, not in a mounted folder of Windows or macOS, which is many times slower.

Behind a proxy, set `HTTPS_PROXY` as for curl. The steps that download get it, and also `ALL_PROXY`, `NO_PROXY`, `CURL_CA_BUNDLE`, `SSL_CERT_FILE`, `SSL_CERT_DIR` and `NODE_EXTRA_CA_CERTS`. Files in your home folder, such as `.curlrc` and `.npmrc`, don't count.

Beside each download, `.files` lists the size and the time of all its files. If one of them has changed or is gone, its step says which, loads everything again and replaces only that file. A finished folder is never removed, because programs of other clones may run from it.

When the network goes away, a download tries again for three minutes. npm gives up sooner, so its rows start it with `{check} do again`, see [helpers.tower](../../scaffolding/check/helpers.tower). npm also ends with 0 when it could not get an optional package, such as the program of esbuild. [packages_main.tower](../../scaffolding/check/packages_main.tower) looks for all of them.

Node and esbuild look for a package in every folder above a script, so also in your home folder. The row `site/imported packages` therefore fails if a script imports a package that `playground/package-lock.json` does not have.

`LLVM-C.dll`, LLVM's library for Windows, is also in the download of Tower. The one of conda-forge needs three files of Microsoft that we may not pass on, so the check takes another one that needs nothing but Windows, and tests what people get. Only that file and its import library are in an archive of ours:

- File: [tower-llvm-19.1.7-windows-x64.tar.gz](https://github.com/TrevorSundberg/tower/releases/download/llvm_windows_19_1_7/tower-llvm-19.1.7-windows-x64.tar.gz), 34,962,699 bytes, SHA-256 `eb284c053651959fcbf6696a264e1d0d030e5e83cac4bac3f23258392c6e0d13`. Its `SOURCE.txt` says all of this too, and how to make it again.
- Source: [llvm-19.1.7-windows-x64.7z](https://github.com/ldc-developers/llvm-project/releases/download/ldc-v19.1.7/llvm-19.1.7-windows-x64.7z) of the D project, SHA-256 `4f2489f3f724e3b3ccb1439a6bab0b8f92622e360ce8199dbf3dcefb205d6719`. It has LLVM for every target, as GitHub built it with [this recipe](https://github.com/ldc-developers/llvm-project/blob/ldc-v19.1.7/.github/workflows/ldc-release.yml).
- `bin/LLVM-C.dll` has the SHA-256 `088db2e54e4b80adbaadf0aeaabb5d6c0dc033f810535062d74839222b839cf1`.
- The D project changed two things in the library, for the debugger and the profiles of D. Tower uses neither.

We made `{llvm-wasm}` ourselves. That is LLVM as libraries for WebAssembly, which the compiler in web pages contains:

- File: [tower-llvm-wasm-1e57ee22.tar.xz](https://github.com/TrevorSundberg/tower/releases/download/llvm_wasm_1e57ee22/tower-llvm-wasm-1e57ee22.tar.xz), 15,989,780 bytes, SHA-256 `88bbe159e524e2360c69c14d2adefa114ec00cd32d36f83f5d43b6e6a36d36ac`.
- Source: LLVM 20.0.0git, commit `1e57ee22ca274b663eeb279fd86e7010a8441c99`, which `third_party/llvm-project` names. It is `aae5a38e4e5121e340541794404eb62f26e66bf0` of 6 November 2024 with one change, "Get LLVM building in WASI-SDK".
- Compiler: Clang 23.1.0 of WASI SDK 34, with `--target=wasm32-wasip1 -O3 -DNDEBUG -ffunction-sections -fdata-sections -funwind-tables -fvisibility-inlines-hidden -fno-exceptions -fno-rtti -std=c++17`. The settings of LLVM are in [CMakeLists.txt](../../CMakeLists.txt).
- Made by `TOWER_BROWSER_CROSS=ON playground/scripts/build-llvm.sh --reactors-only` in Tower `d9eec2ad215981b8ccb387fd3d052c25579b784e`. Its objects were published with that revision as `compiler/support-cross-0.a.gz` to `support-cross-4.a.gz`. The file has those of LLVM, collected by [archive_wasm.tower](../../scaffolding/tools/archive_wasm.tower).

A new version gets a new file and a new address.

## How long it may take

All steps together may take 150 minutes of processor time in a run that reuses nothing. `check --times` adds up what they took. On 1 January 2027 that was still about 430 minutes, 94 of them in seven steps.

No test goes or gets smaller for that. Compile once and use the result in several steps, put many cases into one program, and run in the native compiler what does not test a browser.

## Slow computers

There are no time limits. A step hangs if it uses far more processor time than its row allows (`limit`, scaled to the speed of the computer), or if it neither computes nor writes anything for five minutes. On a Mac its output then ends with the place where each of its threads waits. Programs in the small Linux machine get 20 seconds in place of 600, times what the machine has measured for its own speed when it started.

The check runs as many steps at once as there are threads and free memory. `TOWER_BUILD_JOBS=4` lets it keep only four threads busy. The step on which the longest chain waits comes first. While it lacks only memory, nothing larger than a 30th of the computer's memory starts, until it fits.

Other programs can take the memory while a step runs. Then it may say that it can't allocate, or end without a word. If a step fails and the computer had less than a 32nd of its memory left meanwhile, the check prints `SHORT OF MEMORY` with what the step wrote, and runs it once more when its memory is free. That try counts. The last line says how many steps ran twice. Without such a shortage no step runs twice.

## Other systems

A row with `machine: "linux-x64"` or `"linux-arm64"` has a program for that system. On another computer it runs in [an emulator](../../scaffolding/check/emulator.tower), with only the files that the row names.

Outside of Linux that is a whole small machine. There is one for each system, and its steps take turns. It takes 0.6 GB of memory for x64 and 1.1 GB for arm64, so it starts only when 3 GB are free, or a quarter of the memory of a small computer. It ends after ten seconds without a step. Windows on Arm translates the check itself from x64, and there the emulator is the one made for Arm. On Linux, QEMU translates only the program, and nothing waits.

## Graphics, sound and windows

No step shows a window, plays a sound or touches your clipboard. The programs under test get a window, a sound device and a clipboard that only the test sees, and the browser runs without a window. Windows' own ones are tested on Windows, without showing them. [What a system leaves out](platform-checks.md#what-a-system-leaves-out) lists what has no test on Linux, on a Mac and on Arm.

What draws has two steps:

- **"... on SwiftShader"** draws on the processor and gives the same result on every computer. SwiftShader comes with the browser of the tests.
- **"... on every graphics card"** runs the same check on each card that the computer has. On a computer without one it says so and passes.

Each of them prints `uses:` and the name of the device. If a program then draws on another one, the step fails.

The step `devices/graphics cards of this computer` runs in every check. It writes the cards and their drivers into `{build}/devices/cards.txt`, and the steps on every graphics card read that file. So they run again after a new driver or on another card. If the system has a card that Vulkan does not list, the end of the check says so, because nothing was tested on it.

`check --no-cards` shows on a computer with a graphics card that the check also passes on one without. Vulkan then finds no driver and the browser no card, so these steps do what they do there, and the end of the check says that the cards were left out. The names of these steps end with `(none)` then, because they take less time and memory than the real ones. What passed with the cards stays valid for the next check without this option. Git's hooks never use it.

Drivers forgive a lot. So the programs that use Vulkan run with [Khronos' validation layer](https://github.com/KhronosGroup/Vulkan-ValidationLayers), which the check downloads. It looks at every call, and a step fails if one of them breaks a rule of Vulkan.

## Where everything is

`~/.cache/tower/check/NAME-ID/` belongs to one clone, and `common/` next to it has what all clones share. `TOWER_CHECK` names another folder for all of them. Each can be deleted when no check runs. Then the next check runs everything again, except for what `common/` still has.

| Folder | Contents |
| --- | --- |
| `files/` | the copy of the files, `{repo}` in a row |
| `build/` | what the steps made, `{build}`. Files that no row makes are removed |
| `steps/` | what a failed step left behind |
| `output/` | what each step printed the last time |
| `store/` | what the steps made for earlier contents of the files, up to 2 GiB. Nothing when less than 15 GiB are free |
| `common/` | results that count in all clones, and what those steps made. When that is more than 6 GiB or an eighth of what is free, those go that save the least processor time for their room, and among equals those that nobody has used for longer. What a clone also has in its own `store/` takes no room here, so it counts for nothing and stays |
| `common/llvm/` | what LLVM has made for compilers: at most 1 GiB, and at most a sixteenth of what is free. The compilers keep that limit themselves |

The same file has several names in `build/`, `store/` and `common/`, so it takes room only once. When a clone is gone and nobody has used its folder for a week, the next check of another one removes it.

The check tests itself with the rows `check/...`.
