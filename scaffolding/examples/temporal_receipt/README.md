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

Build the example from the repository root on Linux or WSL with the checked-in bootstrap and the project's WASI SDK or LLVM 19 tools.

```sh
bash playground/scripts/build-temporal-receipt.sh build/fare-site
python3 -m http.server --directory build/fare-site 8000
```

Open `http://localhost:8000/`. Each valid edit submits both current input bytes to the same Tower Wasm session. **Replay same input** submits the identical snapshot again. **Run from scratch** opens a second, temporary history and shows that run's entry counts. The next edit resumes the original history. The flash marks execution, including equal-value writes. The table keeps the counts visible with reduced motion.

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

## Output and compiler edits

A terminal cannot retract a line that a process already wrote. The recording API requires deterministic callbacks and the instrumented LLVM profile rejects ordinary external I/O such as `printf`. In this example each callback publishes a value in owned memory. The controller can display those values in fixed rows or append a receipt after commit. The only untracked writes inside the callback are the measurement counters.

Editing the trip input exercises an already running application. To exercise a source edit in an already running **compiler**, use the [retained compiler trial](../../tests/temporal_units/README.md). Its receipts include real checks, lowering and object emission. The [native code-edit trial](../../tests/temporal_live_edits/README.md) exercises changes to guest instructions as well. This fare meter keeps its callback code fixed.
