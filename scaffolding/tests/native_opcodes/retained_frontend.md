# Run the Tower frontend under Temporal

The [ordinary guest](frontend_guest.tower) and [Stronghold guest](stronghold_guest.tower)
use the [same frontend request](frontend_request.tower). It calls
`execution_session_compile_sources_world`, runs the selected admission check
and formats an admitted program as Foundation. Its single input contains
the five language files, a producer named `dep.tower` and the entry named
`main.tower`. The guest creates and disposes the compiler world and module
environment. Only the opcode session survives between revisions. There
is no file cache, AST cache or compiler-specific rule for skipping work.

[The host](retained_frontend.tower) computes one byte splice, proposes it to
`tw_native_splice` and materializes the accepted writes. A compiler diagnostic
goes to stream 2 followed by its zero-based byte offset as a Linux x64
`usize`. The guest resolves that offset in the file that owns the error
through the CLI's source map. If no source maps to the error, the guest
keeps the compiler's original offset.

With `--check`, the host compares the first proposed edit with ordinary
execution before discarding it and retrying. It checks the packet bytes,
read count, final input cursor, whether any read was short and the bytes
on each stream, including diagnostics. The ordinary guest cannot attest
to the boundaries or interleaving of individual writes. Discard must
preserve the accepted digest and storage, invalidate the preview and
reject a late acknowledgement. Before and after discard the host also
checks that the writes cover the selected trace's output buffer in order.
This catches an offset into a different write with identical bytes.
The initial recording and every accepted
revision run an ordinary reference. Each accepted edit also gets an
independent fresh recording. The discard timer excludes the ordinary
comparison. Process time and peak memory include it while the draft is
live. The [shared verifier](compiler_splices.tower) checks
the producer edges, occurrence order, heap requests, digest, retained
storage and broad repair limits. One worker walks the two histories
together, comparing each pair of links while accumulating
each digest independently. The host also compares the indexed store
IDs and allocation births used to restore writers on the next edit.
It extends both digests with their
respective aggregate bytes. The verifier never supplies a result to the
next edit. Omit `--check` to run just the retained compiler.

The host asks the shared serial recorder to index complete calls. On a
single lane after one read, the recorder can reuse consecutive calls
whose arguments, memory producers and observed input bytes still match.
The call site's forward link can find the same invocation even if an
earlier loop gained or lost visits. The recorder can stop at an indexed
child return inside an unfinished caller. It follows call distances past
completed siblings and derives the surviving definitions from operations
in active callers. Allocation births identify which recorded stores still
own live bytes. The next operation can change the remaining path, including
whether those callers ever return.

Each release records the allocation occurrence it consumed. The recorder
keeps the complete request sequence in a matched interval, including
temporary allocations. It uses those birth IDs to avoid inserting a span
into the live address table when the same interval releases it. A release
of an earlier allocation still removes that owner. A later allocation at
the same address has its own birth. The recorder applies first-fit space
accounting in request order, then installs the writers of surviving
objects before the next guest operation.

After a matched interval, the recorder can also reuse later complete
top-level calls. It follows each site's next occurrence and the call's
return distance. If the prefix grew or shrank, the recorder maps links
into the prefix to their current producers. Later links move by the
change in occurrence count. Literal operands can first appear just
before a call. They move with it and cost zero guest dispatches.

For each match, the recorder checks control and operand links across the
intervening work, allocation lifetimes, write locations, call arguments
and the bytes consumed from stdin, moves and reallocations. The draft
keeps the intervening operations and their new results. A changed writer
can reach several later calls. The recorder keeps its identity across
matches and stores offsets into the old and new transfer buffers so that
growing a buffer cannot invalidate a comparison.

A bulk copy before the first call can change even when its destination,
extent and allocation lifetime stay the same. Stop sharing at its first
reader, then keep the writer in the pending list. When a later call uses
that writer, compare the bytes its reads overlap. The
[prefix copy test](serial_callbacks.tower) edits and restores three bytes
from a single copy. One feeds the second call, another feeds the third
and the last feeds neither. The last edit lets both calls reuse their
recorded operations. If the list is full, the first reader stays a limit
on sharing and ordinary validation continues from the current occurrence.

The [linked tests](serial_callbacks.tower) change a byte in a bulk copy
between two calls to the same function. The second call can read from
another location, the changed byte or its unchanged neighbour. Only the
changed byte requires individual validation in that call. A separate
three-call case grows and shrinks a loop before the first call. A store
between the first two calls changes. The second call stays reusable.
The third reads either the store, a copy of its byte after buffer
growth, or the unchanged neighbour. Only the neighbour permits sharing
the third call. Each edit checks the accepted history against a fresh
run, including after cancellation.

Each match allows a gap of up to two indexing strides after the last
matched return. A changed path, an unverified input or a full table of
changed writers leaves ordinary validation at the current operation.
This bounds the gap examined for one match. Checking the call's memory
edges, relocating history blocks and reinstalling producers still take
host time. They do not dispatch guest operations.

This is a manual Linux x64 experiment through Foundation. Code generation
and linking are still separate stages. The standard `tower` command does
not yet retain its frontend. The guest accepts packets shorter than 65,536
bytes and only the supplied module names. A disk access traps. The
single-worker alias fixture uses about 5 GB of live history with
[compressed visit blocks](../../../docs/temporal-opcode.md#serial-validation-of-recorded-intervals).
The [paired measurement](../../../docs/temporal-opcode-research-journal.md#imported-producer-under-stronghold)
separates live bytes, peak draft bytes and peak process memory.
The checked run holds a fresh recording alongside the accepted history.
Allow at least 16 GiB for this fixture and several minutes per checked edit.
A small guest dispatch count can still mean a full scan of the recording.

## Build

Start in the repository root after the native Release lane and the Linux
x64 [opcode tests](README.md) have built the compiler, runtime and support
objects. Set `n` to the absolute CMake build directory for that lane and
`runtime` to its opcode suite's Linux x64 runtime object. Use Bash with the
LLVM 19 bin directory on PATH. The following commands use a new directory
so the two independent products cannot pick up an old object.

```bash
set -euo pipefail
ulimit -s 262144
root=$PWD
n=${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}
runtime=$root/build/native-opcodes/x86_64-pc-linux-gnu/runtime.o
t=$root/scaffolding/tests/native_opcodes
seed=$root/bootstrap/linux-x64/tower
tc=$n/tower
a=x86_64-pc-linux-gnu
d=$(mktemp -d)
echo "$d"
flags=(--jobs 1 --foundation "$root/scaffolding/foundation.tower" --bedrock "$root/scaffolding/bedrock.tower" --target "$a")
"$tc" "$t/frontend_guest.tower" "${flags[@]}" --emit llvm -o "$d/guest.ll"
opt -passes='internalize,globaldce,default<O1>,function(scalarizer)' -vectorize-loops=false -vectorize-slp=false -internalize-public-api-list=tower_main "$d/guest.ll" -o "$d/guest.bc"
units=()
for name in parser semantics; do
    "$seed" "scaffolding/compiler/units/$name.tower" --library --jobs 1 --foundation scaffolding/foundation.tower --emit llvm -o "$d/$name.ll"
    units+=("$d/$name.ll")
done
for unit in compiler/units/entities compiler/utf8 library/bytes compiler/units/interpreter compiler/{frontend_units,parser_presentation,parser_integration} compiler/units/template_build library/graph_components host/{entity_lifecycle,syntax_baseline,legacy,memory} compiler/host_text host/invocation_execution host/work_portable; do
    out="$d/${unit##*/}.ll"
    "$tc" "scaffolding/$unit.tower" --library --emit llvm "${flags[@]}" -o "$out"
    units+=("$out")
done
"$tc" "$t/frontend_transport.tower" --library --emit llvm "${flags[@]}" -o "$d/transport.ll"
"$seed" "$t/control_link.tower" --jobs 1 --library --emit llvm --foundation scaffolding/foundation.tower -o "$d/link.ll"
"$tc" "$t/retained_frontend.tower" "${flags[@]}" --emit object -o "$d/cli.o"
cd "$d"
llvm-link "${units[@]}" -o portable.bc
llvm-link guest.bc --only-needed portable.bc -o merged.bc
llvm-link merged.bc --only-needed transport.ll -o sealed.bc
```

The two products below share the same scalar compiler module. Keep the
tested O1 configuration with vectorization and loop load elimination
disabled. [The bitcode driver](control_link.tower) requests the production
isolated profile after the compiler units have been linked. Its verifier
must succeed before object emission. The second object has the ordinary
entry and redirects its I/O to the [test oracle](oracle.tower).

```bash
pipeline=$(opt -passes='default<O1>' -vectorize-loops=false -vectorize-slp=false -print-pipeline-passes -disable-output /dev/null)
test "${pipeline/,loop-load-elim,/,}" != "$pipeline"
pipeline="${pipeline/,loop-load-elim,/,}"
opt -passes="internalize,globaldce,$pipeline,function(scalarizer),verify" -vectorize-loops=false -vectorize-slp=false -internalize-public-api-list=tower_main sealed.bc -o compiler.bc
opt -passes='internalize,globaldce,default<O1>' -internalize-public-api-list=main,backend_register_targets link.ll -o link.bc
llc -O1 -filetype=obj -relocation-model=pic link.bc -o link.o
clang -fuse-ld=lld -Wl,--export-dynamic-symbol=backend_register_targets link.o "$n"/{runtime-allocate.o,runtime-trap.o,backend_registry_runtime.o,tower-compiler-utf8.o,tower-compiler-bytes.o,libtower-compiler-memory.a} -lLLVM-19 -o link
./link "$a" compiler.bc recorded.bc
llc -O0 -filetype=obj -relocation-model=pic recorded.bc -o guest.o
llc -O1 -filetype=obj -relocation-model=pic compiler.bc -o ordinary.o
llvm-objcopy --redefine-sym=tower_main=fresh_root --redefine-sym=platform_read=fresh_read --redefine-sym=platform_write=fresh_write ordinary.o oracle.o
clang -pie -fuse-ld=lld cli.o guest.o oracle.o "$runtime" -o retained_frontend
ln -s "$root/scaffolding" language
```

## Edit a Stronghold loan

In the build above, compile `stronghold_guest.tower` in place of
`frontend_guest.tower` in a separate build directory. This fixes the
profile before the first recording. The guest runs the driver's
`stronghold_check_program` on the expanded program inside Temporal.
It has no loader for separate scripts, native units or target tools.
The normal CLI remains the independent check on the profile and location.

The [producer](frontend_inputs/loans/dep.tower) copies `x` into `y`
and then writes through `target` while reading through `from_x`.
Changing `&y` to `&x` preserves the numeric output of the ordinary
program, 153. Stronghold must diagnose the conflicting loans in the
imported file. Accepting this revision replaces the Foundation output
with the diagnostic. A subsequent edit repairs the same history.

```bash
loans="$t/frontend_inputs/loans"
sed 's/target: i32\* = \&y/target: i32* = \&x/' "$loans/dep.tower" > conflict.tower
sed 's/n + 23/n + 2/' "$loans/dep.tower" > shorter.tower
./retained_frontend --check \
    "$loans/dep.tower" "$loans/main.tower" base.tower base.err \
    conflict.tower "$loans/main.tower" invalid.tower invalid.err \
    "$loans/dep.tower" "$loans/main.tower" repair.tower repair.err \
    shorter.tower "$loans/main.tower" shrink.tower shrink.err
test -s base.tower && test ! -s base.err
test ! -s invalid.tower
head -c -8 invalid.err | grep -F 'dep.tower: Stronghold cannot write through the first argument'
test "$(tail -c 8 invalid.err | od -An -tu8 | tr -d ' ')" = 298
cmp base.tower repair.tower
test ! -s repair.err
test -s shrink.tower && test ! -s shrink.err
```

For the independent check, copy each input pair as `dep.tower` and
`main.tower` into its own directory. Run `tower main.tower --profile stronghold`
with each of `--interpret`, `--interpret-fast` and `--emit foundation -o clean.tower`
at one and four jobs. Match both valid Foundation files byte for byte.
The shorter program prints 132. The conflict must fail at line 15,
column 5 with the same message, empty stdout and no emitted file.

## Edit an imported producer

Each group of four paths gives a producer, an entry source and two output
paths for Foundation and diagnostics. Use different output paths for each
revision. In the [entry](frontend_inputs/main.tower), `local` calls
`upstream.operand()` and `independent` takes a separate argument. The first
edit changes the imported return value from 2 to 8.

```bash
i=$t/frontend_inputs
./retained_frontend --check \
    "$i/original.tower" "$i/main.tower" one.tower one.err \
    "$i/changed.tower" "$i/main.tower" two.tower two.err
```

Require one recording, equal fresh and accepted digests and row counts,
and zero reported failures. The revision timer excludes both oracles,
input file I/O and output materialization. `executed` counts guest
dispatches and `inspected` counts visits examined individually during
validation. On a match, `shared_ops` counts guest operations whose
individual validation was skipped. `shared_through` is the return ending
the initial interval. `rejoined_ops` counts the part of `shared_ops` in
later calls. `relocated_rows` counts occurrences that
changed logical position, including literal rows. `shared_blocks` and
`shared_rows` count storage retained directly from the previous history,
excluding private copies. Only when all shared blocks moved can you
subtract `shared_rows` from `relocated_rows` to count rows outside the
surviving shared blocks. Those rows include partial blocks and any
blocks copied to patch a link or rebuild a dictionary.
The recorder still visits block headers, translates extended operands
and reinstalls memory producers. The revision timer includes that work.

The `uses` line counts memory producer links, including reads of
initial bytes. The `writers` line counts links from writes to the
allocations they modified. Each line reports complete immutable groups
of 1,024 pairs and their storage in `bytes`, including headers, codes
and any full IDs. Add `directory` and `tail` to include the reserved
space for the index and the remaining pairs. The `rev` line includes
both lists in its history total.

When a matched call moves, the recorder can share complete groups of
memory producer links with the previous revision. It first checks the
mapping of every earlier writer. A group can then carry one displacement
for its readers and for writers at or beyond the cut. Writers before the
cut and initial bytes keep their IDs. The `directory` cost includes these
translations. The `tail` cost includes one short private group where an
insertion or deletion shifted the remaining links off a group boundary.

The first-reader index records the earliest consumer inside the calls
for each preceding writer and each observed input byte. When the first
contiguous match starts at both indexed boundaries, the recorder can
translate its reader IDs by the change in boundary. It uses the verified
writer mapping for the preceding rows and the observation offset for
input bytes. A newly observed byte starts with no reader. Readers beyond
that match are cleared, even if a later call rejoins. The intervening
work may consume the byte first. Without a verified mapping the recorder
builds the index from the ordered memory edges.

In `--check` mode, `incoming_slots_checked` counts slots compared with
a fresh recording, including empty slots. Zero means the indexes had
no comparable domain. The entry boundary and final count of memory
edges must agree. `incoming_edges_scanned` and `fresh_edges_scanned`
count edges visited by the linear pass that fills the two indexes.
They exclude the binary search for the first remaining edge, the slot
translations and the verification pass. These are recorder costs.
Guest dispatches are counted separately in `executed`.

Each aligned group in `writers` can also keep its original bytes. The
recorder checks the mapping of earlier heap and stack allocation IDs
separately. When a group of writes moves, only allocation IDs at or
beyond the cut move with it. Zero still identifies a global. The
recorder applies these offsets when decoding the group, including on
a later edit that preserves the positions. Undo can cancel the offset
entirely.

Two edits may move the cut within a gap between the same producers.
For reader pages, use the ID just after the last stationary writer.
For writer pages, use the ID just after the last stationary allocation
or stack lifetime, even when no store has used that lifetime yet. Keep
the exact cut for the incoming reader index. Zero stays fixed in both
columns. Matching page cuts let the recorder add the offsets, since
neither edit moves an ID across its cut. Equal and opposite offsets
alone are insufficient. Writers 10 and 12 can move to 8 and 10 on
deletion, then to 8 and 12 on insertion between them. Cancelling both
offsets would wrongly reconnect a reader to 10.

A group crossing a private boundary or needing incompatible offsets uses
individual translation. Restoring a write still checks its address and
lifetime. Compare decoded links with the fresh history even when the two
recordings have different physical layouts.

To exercise insertion, syntax error, recovery
and undo in the same session, append groups with the producers
`longer.tower`, `broken.tower`, `longer.tower` and `original.tower`.
Compare the final two streams with the originals. A missing semicolon
must produce a diagnostic and an empty Foundation stream.

## Reproduce a compiler sweep

`--sweep` takes the same four paths per revision as `--check`. The first
group supplies the initial recording. Each later group supplies one
candidate. Keep the input files fixed, use separate output paths and
include at least one candidate. For a short run that exercises an alias,
a cancellation, a syntax error, its correction and an undo, use

```bash
./retained_frontend --sweep \
    "$i/original.tower" "$i/main.tower" base.tower base.err \
    "$i/changed.tower" "$i/main.tower" edit.tower edit.err \
    "$i/longer.tower" "$i/main.tower" grow.tower grow.err \
    "$i/broken.tower" "$i/main.tower" bad.tower bad.err \
    "$i/longer.tower" "$i/main.tower" fix.tower fix.err
```

Check the location independently. Both the retained and ordinary guests
use the same diagnostic transport, so comparing their streams alone
would miss a shared location error. In `broken.tower` the missing
semicolon falls at byte 52 in `dep.tower` (line 3, column 14). Byte 42
is the cursor after the import in `main.tower`.

```bash
test ! -s bad.tower
head -c -8 bad.err | grep -F "dep.tower: Missing ';' before '}'."
test "$(tail -c 8 bad.err | od -An -tu8 | tr -d ' ')" = 52
test ! -s fix.err
cmp grow.tower fix.tower
```

To isolate the effect of changing the number of visits before a call,
start the same sweep at `longer.tower` and use just the last two candidates,
`broken.tower` and `longer.tower`. This deletes and restores the semicolon
in the imported producer. Compare the initial and repaired Foundation
bytes. The cancelled restoration must preserve the diagnostic, and
the parent repeat must report zero operations executed and inspected.
This two-candidate run prints `complete=0`.

The driver uses the [original proposal order](../temporal_slice/session.tower).
Number candidates from one. Before candidates 2, 13, 24 and every eleventh
thereafter, run the same preview checks against the ordinary
guest, discard that proposal, reject a late acknowledgement and
check that repeating the published parent executes and inspects zero
guest operations. After candidates 4, 11, 18 and every seventh thereafter,
undo to candidate 1. The log identifies edits (0), cancellations (1),
parent repeats (2) and undos (3) by action number. The final count omits
the initial recording. Repeats and undos run the full verifier and leave
the original output files intact. Each accepted candidate writes both
streams, including empty ones.

To generate the original mixed and length-changing inputs, run these
commands in the guest build directory using the paths from Build.
The generator shares no state with the retained compiler.

```bash
"$tc" "$root/scaffolding/host/memory.tower" --jobs 1 --library --emit object -o memory.o
"$tc" "$root/scaffolding/tests/temporal_slice/generate.tower" --jobs 1 --library --emit object -o generate.o
clang -fuse-ld=lld generate.o "$n/runtime-allocate.o" "$n/runtime-trap.o" memory.o -o generate
mkdir mixed splices
./generate mixed mixed functions
./generate splices splices functions
./retained_frontend --sweep \
    "$i/original.tower" splices/0000.tower splices/0000.out splices/0000.err \
    "$i/original.tower" splices/0001.tower splices/0001.out splices/0001.err
```

Run a longer prefix by appending groups in file order. Each corpus
contains 321 files. A full run schedules 424 proposals, including 395
accepted revisions and 29 cancellations. `complete=1` identifies that
schedule length. Check the exit status and the per-revision evidence.
An interrupted process or a shorter prefix cannot certify the corpus.
The ordinary `import tower` programs take much more memory than the
alias example. The [first two measured edits](../../../docs/temporal-opcode-research-journal.md#december-25--compiler-sweeps-through-the-shared-recorder)
each required about 149 GiB of peak process memory including verification.
