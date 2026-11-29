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
