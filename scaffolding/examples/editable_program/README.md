# Editable program

`main.tower` is the program. It imports `dynamic scripts.score`, calls an
ordinary function with an integer argument and prints its result. The host,
score loop and editable points helper run together. The top-level startup
write, score call and final print own separate regions of the ordered output.

On Linux, build the program itself. The build installs `scripts/score.tower`,
`scripts/points.tower` and the language sources they use beside the
executable, and links the runtime that reloads them.

```sh
mkdir -p build/installed_match
towerc scaffolding/examples/editable_program/main.tower -o build/installed_match/match
build/installed_match/match
```

The program prints `1`, `20`, `4` and `99` and exits. Edit the installed
`build/installed_match/scripts/points.tower` and run it again: when an installed
file differs from the build, the program compiles it before its first call.
A program that keeps running reloads an edit at once; see
[`dynamic_reload`](../dynamic_reload/README.md).

In the playground, each engine updates its existing output rows. Hover over a
row for its function-entry receipt. With **Record ordinary script calls**
enabled in Targets, the checked import selects the recorder. Clear it to
execute the same source with ordinary stdin and mutable state.

Recording admits isolated scalar top-level effects, direct function calls,
scalar locals, structured loops and conditionals, `print` and literal bounded
`platform_write(1, ...)`. The normalized Foundation formatter registers
checked code identities. A row records the functions actually entered during
execution. Changes to a row or one of its recorded functions rerun it. Changed
declaration positions or type/ABI declarations can invalidate additional rows.
Mutable state shared between rows, indirect calls, heap effects and general
foreign I/O require additional dependency tracking. The compiler reports
unsupported operations before publication. The committed output limit is
64 KiB, subject to individual engine limits.
