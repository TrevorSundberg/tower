# Editable program

`main.tower` is the program. It imports `script scripts.score`, calls an ordinary
function with an integer argument and prints its result. The host, score loop
and editable points helper run together. The top-level startup write, score
call and final print own separate regions of the ordered output.

On Linux x64, use a development compiler built with
`playground/scripts/build_linux_x64.sh`. Create an empty install directory and
compile the loader into it. Supply the compiler's usual `--sysroot` if needed.

```sh
mkdir -p build/installed_match
towerc scaffolding/examples/editable_program/linux.tower -o build/installed_match/match
build/installed_match/match
TOWER_WATCH=1 build/installed_match/match
```

Edit `build/installed_match/scripts/points.tower` while the watch is running.
The terminal receives a complete ordered snapshot after each accepted change.
In the playground, each engine updates its existing output rows. Hover over a
row for its function-entry receipt.

The Linux loader uses the existing `script import "main.tower" as program;`
descriptor. The compiler packages the script service when the executable
uses `library.script_application`. It installs the checked source closure,
language resources and a verified Fast package for recordable programs beside
the executable. Packaged input hashes include absent siblings that could shadow
an import. On a match, startup reconstructs and verifies the Foundation in
the package. A changed input triggers a source compile. Set `TOWER_PLAIN=1`
for ordinary execution: first use compiles, subsequent uses of the same
application reuse its checked program and execute the whole root. Both modes
resolve files relative to the installed executable.

A coordinator calls `script_application_begin` to start a compiler worker,
then `script_application_finish` to join, run and publish. The last successful
generation stays readable during the build. Row bytes are borrowed until the
next successful publication or close. A failed check or execution discards
candidate output. Closing an application drains an outstanding worker.

Recording admits isolated scalar top-level effects, direct function calls,
scalar locals, structured loops and conditionals, `print` and literal bounded
`platform_write(1, ...)`. The normalized Foundation formatter registers
checked code identities. A row records the functions actually entered during
execution. Changes to a row or one of its recorded functions rerun it. Changed
declaration positions or type/ABI declarations can invalidate additional rows.
The host checks a changed import closure as a program. Mutable state shared
between rows, indirect calls, heap effects and general foreign I/O require
additional dependency tracking. The compiler reports unsupported operations
before publication. The committed output limit is 64 KiB, subject to individual
engine limits. Ordinary Linux execution uses the interpreter's existing foreign
bindings and execution limits.

The host imports `script scripts.score` and calls `score.score(rounds)`. In the playground, the checked import selects the recorder when **Record ordinary script calls** is enabled in Targets. Clear it to execute the same source with ordinary stdin and mutable state.
