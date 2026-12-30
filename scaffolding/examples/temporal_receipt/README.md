# Fare meter

Enter two digits. The first is the number of passengers and the second is the price of one car. A car holds four passengers. The example records three computations in Tower and accepts a complete new input on every edit. The car-count and price callbacks each read one input byte. The total callback reads the two results.

| Input | Cars | Price | Total | Entries in cars, price, total |
| --- | ---: | ---: | ---: | --- |
| 63 | 2 | $3 | $6 | 1, 1, 1 |
| 73 | 2 | $3 | $6 | 1, 0, 0 |
| 73 again | 2 | $3 | $6 | 0, 0, 0 |
| 74 | 2 | $4 | $8 | 0, 1, 1 |
| 48 | 1 | $8 | $8 | 1, 1, 1 |

Six passengers and seven both need two cars. On the first change, the car-count callback executes and writes the same byte. The total callback sleeps. On the last change, the two intermediate results change and the total callback executes, even though its answer stays $8. Comparing the printed totals would miss both distinctions.

Each row has an entry counter incremented at the callback boundary. The calculator and scheduler never consult the counters. After a successful repair the controller checks their sum against the runtime's invocation count. The counter storage belongs to the demo and has the same lifetime as the recording. The calculation reads and writes its persistent values through the history frame.

## In a browser

Try the live meter by replacing `63` with `73`. The fare stays at $6 and
only **Cars needed** runs. **Replay same input** shows zero entries on
all three rows. [Open the fare meter](https://tower-lang.org/temporal_receipt/)

For offline use, save the linked file as `temporal_fare_meter.html` and
open it in your browser. The HTML includes the Tower Wasm module. The
same trip edits work with networking disabled. [Download the standalone HTML from GitHub](https://raw.githubusercontent.com/TrevorSundberg/tower/98dcddcbee158d34038c46895d02f64759b0ac2d/downloads/temporal_fare_meter.html)

Build the example from the repository root on Linux or WSL with the checked-in bootstrap and the project's WASI SDK or LLVM 19 tools.

```sh
bash playground/scripts/build-temporal-receipt.sh build/fare-site
python3 -m http.server --directory build/fare-site 8000
```

Open `http://localhost:8000/`. Type or paste two digits in **Trip input**. Each complete edit submits one snapshot to the same Tower Wasm session. Partial or invalid text leaves the last accepted trip on screen. Select the whole field and replace `74` with `48` to change both input bytes together. All three calculations run once and the total stays at $8. **Replay same input** submits the identical snapshot again. **Run from scratch** opens a second, temporary history and shows that run's entry counts. The next edit resumes the original history. The flash marks execution, including equal-value writes. The table keeps the counts visible with reduced motion.

## On the terminal

With the Linux x64 bootstrap, build the standard-input example from the repository root. The program supplies a C entry point for its command-line options. Give the runtime's default entry point local linkage when using the bootstrap's combined host runtime object.

```sh
c=bootstrap/linux-x64/towerc
example=scaffolding/examples/temporal_receipt
work=$(mktemp -d)
"$c" "$example/main.tower" --emit object -o "$work/fare.o"
clang-19 -c bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$work/host.o"
objcopy --localize-symbol=main "$work/host.o"
clang-19 "$work/fare.o" "$work/host.o" -o "$work/fare"
printf '63\n73\n73\n74\n48\n' | "$work/fare"
printf '63\n73\n73\n74\n48\n' | "$work/fare" --fresh
"$c" "$example/checks.tower" --cc clang-19 --emit exe -o "$work/checks"
"$work/checks"
```

The controller writes a receipt to stdout after each accepted snapshot. Invalid input produces a diagnostic on stderr, preserves the previous valid history, and sets the final exit status to 2. The test compares each retained receipt with a fresh execution and checks each row against an independently specified fare and entry count.

Use `--executed` to print one line per calculation that actually ran on an accepted edit. Each line contains the calculation, its value and its callback entry count. After the initial recording, changing `63` to `73` prints just the cars line, even though its value stays at two. Submitting `73` again prints nothing. Add `--fresh` to print all three lines on every submission. A pipe can read the lines as soon as the edit commits, while stdin is still open.

```sh
printf '63\n73\n73\n' | ./fare --executed
printf '63\n73\n73\n' | ./fare --fresh --executed
```

The controller performs these stdout writes after successful repair, in table order. A rejected snapshot writes only to stderr. This lets you observe selective execution without putting an irreversible effect inside the recording.

## Output and compiler edits

A terminal cannot retract a line that a process already wrote. The recording API requires deterministic callbacks and the instrumented LLVM profile rejects ordinary external I/O such as `printf`. In this example each callback publishes a value in owned memory. The controller can display those values in fixed rows or append a receipt after commit. The only untracked writes inside the callback are the measurement counters.

Editing the trip input exercises an already running application. To exercise a source edit in an already running **compiler**, use the [retained compiler trial](../../tests/temporal_units/README.md). Its receipts include real checks, lowering and object emission. The [native code-edit trial](../../tests/temporal_live_edits/README.md) exercises changes to guest instructions as well. This fare meter keeps its callback code fixed.

## Changing the code on Linux x86-64

The native code-edit controller loads three ordinary Tower functions compiled both as native code and with LLVM frame instrumentation. It keeps their shared libraries and one history alive. A recorded input selects the code revision. The edited callback reads that selector, enters the selected machine code and writes one result. An independent callback reads a different input. A downstream callback reads the edited result. The controller checks each receipt against a separate ordinary call, an expected numeric answer and entry counters.

| Edit | Committed result | Edited function | Independent sibling | Downstream reader |
| --- | ---: | ---: | ---: | ---: |
| Record addition at 2, 2 | 4 | 1 | 1 | 1 |
| Replace addition with multiplication | 4 | 1 | 0 | 0 |
| Submit the same revision and inputs | 4 | 0 | 0 | 0 |
| Change the inputs to 2, 3 | 6 | 1 | 0 | 1 |
| Request a different read address and change 3 to 9 | 6 | 1 | 0 | 0 |
| Change 3 to 4 using the last accepted multiplication | 8 | 1 | 0 | 1 |
| Restore addition at 2, 4 | 6 | 1 | 0 | 1 |

The different-address edit exceeds the fixed access shape. Both the data change and the revision change roll back. The last two rows check that the previous code still works and that an undo reaches the downstream reader when its input changes.

In a native test build with execution tests enabled, run the following from the repository root. CTest builds the ordinary and instrumented modules from the existing program-edit corpus. To rerun the controller alone, run the second command from the build's `temporal-program` directory with absolute paths.

```sh
ctest --test-dir "$TOWER_NATIVE_BUILD" -R '^tower-temporal-native-code-edit-receipts$' --output-on-failure -V
bash "$REPO/scaffolding/examples/temporal_receipt/run_native_code_edits.sh" "$TOWER_NATIVE_BUILD/towerc" clang-19
```

This example preloads its code revisions. Source discovery, compiling an edited dependency on demand and replacing the revision through a language-level dynamic import need a loader. The revision input here isolates what the history does once the loader has supplied executable code.

For a terminal you can edit yourself, use the [resident compiler example](compiler_edits/README.md). It prints the compiler's check and emission counts, then runs the native guest with its normal stdout.
