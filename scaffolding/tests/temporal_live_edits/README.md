# Temporal live edits on Linux x86-64

Use a native compiler that supports the borrowed LLVM frame profile and an
installed resource directory containing the ordinary temporal libraries.
From the checkout root, set up a private working directory. The host links
libc for the fixture and exports the history hooks for the loaded guests.

```bash
set -euo pipefail
c=$(realpath build/native/towerc)
resources=$(dirname "$c")/share/tower
tests=$PWD/scaffolding/tests/temporal_live_edits
profile=$PWD/scaffolding/tests/temporal_frame/execution.profile
w=$(mktemp -d)
cd "$w"
clang-19 -c "$resources/runtime-host-linux-x64.ll" -o host.o
for fixture in live_edits native_reload; do
    "$c" "$tests/$fixture.tower" --jobs 1 --emit object -o "$fixture.o"
    clang-19 -Wl,--export-dynamic "$fixture.o" host.o -ldl -o "$fixture"
done
```

## Source editing

One `TemporalFile` lives for the entire sequence. Each callback reads one
eight-byte word and mirrors it through a recorded store. The fixture checks
the repaired source, zero padding, exact changed-byte and rerun counts after
every edit. The last column is the source reconstructed by the callbacks.
The second column gives the independently specified result or rejection.
This example submits that source at a stable path to both CLI interpreters.

```bash
./live_edits > revisions.tsv
while IFS=$'\t' read -r label wanted changed reruns source; do
    printf '%s' "$source" > entry.tower
    for engine in interpret interpret-fast; do
        rc=0
        "$c" entry.tower --jobs 1 "--$engine" > "$engine.out" 2> "$engine.err" || rc=$?
        if [[ $wanted == error ]]; then
            [[ $rc == 1 && -s $engine.err && ! -s $engine.out ]]
        else
            [[ $rc == 0 ]]
            printf '%s\n' "$wanted" | cmp - "$engine.out"
        fi
    done
    cmp interpret.err interpret-fast.err
done < revisions.tsv
```

The corpus includes precedence, function extraction, a signature edit with
a stale caller and repair, loop cardinality and early exits, branch selection,
array and field addresses, a grammar replacement and its removal and restoration.
Consumers can feed the same revisions to a retained compiler. The CLI loop
starts a fresh compiler per request. Its result checks do not measure
incremental parsing or lowering.

## Native guest code editing

Build the ordinary and framed versions from exactly the same edited file. The
test loads each module in one controller process with the same initial data.
The controller gives each code generation a fresh recording, then changes
and restores each of four words in that history. It checks the return, both
output words, all inputs and the precise callback count against the ordinary
guest and the expected read set. The branch case also exercises rollback
after a provisional store and a subsequent successful retry.

```bash
TOWER_EDIT_SOURCES=1 ./native_reload > guests.tsv
while IFS=$'\t' read -r module source; do
    printf '%s' "$source" > guest.tower
    "$c" guest.tower --library --jobs 1 --emit object -o ordinary.o
    "$c" guest.tower --library --jobs 1 --emit object --execution-profile "$profile" \
        --raw-ir "$module.ll" -o framed.o
    clang-19 -shared ordinary.o framed.o -o "$module"
done < guests.tsv
./native_reload
```

The final generation returns to the original module. Constant inputs can
yield the same result after a store changes destination or disappears. Both
output words are checked even in those cases. The loader closes each history
before unloading its captured code. Migrating an existing recording to a
changed guest body needs a separate code-identity and invalidation test.

For a negative control, load the previous library under the next generation's
name inside a second scratch directory. The return and the set of input
reads agree for this pair. The expected output address differs.

```bash
mkdir wrong
cp ./*.so wrong/
cp load.so wrong/store.so
if (cd wrong && ../native_reload); then exit 1; fi
./native_reload
```

## Retained bindings across guest edits

On Linux x86-64, build the guests directly from [project.tower](project.tower).
Run these commands from the repository root. The project writes into its
working directory and replaces files with the same names.

```bash
export TOWERC="$PWD/bootstrap/linux-x64/towerc"
out=$(mktemp -d)
"$TOWERC" scaffolding/tests/temporal_live_edits/project.tower -o "$out/live-edit-project"
(cd "$out" && CC=clang-19 ./live-edit-project)
```

[plain.tower](plain.tower) and [framed.tower](framed.tower) import the same
[variant](variant.tower) with `UseFrame` set to `false` and `true` respectively.
For each revision in [program_inputs.tower](program_inputs.tower), the project
writes the guest source, both raw IR files, both objects and a shared library
containing both entry points. Each invocation rebuilds all 13 revisions.
The project uses `TOWERC` and `CC` for the compiler and linker driver, with
`towerc` and `clang` as defaults.

On Linux x86-64, configure the native build with `-DTOWER_EXECUTION_TESTS=ON`.
Build the driver and the temporal entry fixture, then run the three program checks.

```bash
cmake --build build/native --target towerc tower-temporal-execution-tests
ctest --test-dir build/native -V --no-tests=error -R '^tower-temporal-entry-(graph|fast|native)-program$'
```

The Tower fixture visits 13 guest sources and undoes the 12 edits in reverse.
Each starts with the same eight input bytes, `02 03 05 07 00 00 00 00`.
The transcript shows the scalar return, previous call regions retired, new
call regions recorded, the plain return after changing input byte 1 to 11,
and the final eight bytes as a little-endian word after restoring it to 3.
Each three-character event gives its kind, offset and width. For example,
`r22w62` reads two bytes at offset 2 and writes two bytes at offset 6.
An overlapping native move emits a source event `s03` and destination
event `d13`. Selective Graph and Fast refuse this operation. Their ordinary
entries execute it and check the complete moved image.

Two code owners remain live across each transition. Graph and Fast keep a
reference to the checked root. Each callback borrows the function it contains.
At this revision Fast prepares its instruction sequence for each invocation.
The native test builds ordinary and frame-profile objects from one file and
keeps their shared library loaded until its history closes. The fixture's
lookup checks the requested root or captured frame entry at this boundary.
A byte edit against the old owner with identical inputs schedules zero calls
and still returns the previous result. A write handle from that owner is
rejected by the new history.

Every accepted record, repair and undo is compared with both a fresh recording
and an ordinary entry. The checks cover all eight visible bytes and the ordered
read and write bytes, including overwritten values. Branch and loop input
edits also exercise fixed-shape refusal. A fresh recording can take the new
path. Repair of the earlier path traps, keeps its committed return and image,
and accepts a subsequent shape-preserving input edit. Code edits create a new
history. The per-row discard count excludes final teardown and auxiliary
oracle histories.
