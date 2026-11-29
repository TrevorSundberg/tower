# Retaining two native compilation units

On Linux x64, build the opt-in client with the published bootstrap and the
native LLVM 19 toolchain. Run these commands from the checkout root.

```sh
export TOWER_NATIVE_BUILD="$PWD/build/retained"
bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
cmake --build "$TOWER_NATIVE_BUILD" --target tower-retained-units
```

Pass the installed resource directory, the two absolute source paths in
entry/library order, and an existing directory dedicated to these outputs.
This sends two unchanged requests to one process.

```sh
mkdir -p "$PWD/out"
printf bb | "$TOWER_NATIVE_BUILD/tower-retained-units" retained \
    "$TOWER_NATIVE_BUILD/share/tower" "$PWD/entry.tower" "$PWD/neighbor.tower" "$PWD/out"
```

For an editing client, keep stdin and stdout open. Freeze the input files,
send the single byte `b`, and read lines up to `reply=...`. Inspect the
`ok` field before using the files. Then edit the project and send another
request. EOF closes the session. Use `direct` for the fresh-owner control.
`TOWER_UNIT_TRACE=1` reports resolved paths including failed candidates,
file identities, cumulative batch creations and per-request kernel counts.

Success writes `entry.foundation`, `entry.o`, `neighbor.foundation` and
`neighbor.o`. A source failure reports the compiler diagnostic on stderr
and withdraws all four paths before replying. The resource directory,
initial Bedrock/Foundation texts, target (optimized Linux x64), options,
entry paths and one-worker budget belong to the session. Each unit owns its
world and joined program until invalidation or EOF. By default each successful request
formats both programs and emits both objects.

The client observes native resolver probes, including an absent sibling
that could later shadow a library module. It rechecks those probes using
the same filesystem reader. Each reachable source image has a path and a
unit-local TemporalFile identity. Growing beyond a history's storage opens
a new identity. Recompilation drops paths that the compiler stopped reading.
The host must serialize edits with requests and wait for the reply before
reading output. The earlier fixed-input admission remains in `checks.tower`.

The `bytes` mode uses the same resolver and compares immutable byte copies
on each request. The `body` mode uses the temporal file histories. It can
repair a one-digit edit in a library of single-line exported i32 functions.
The selected function returns its parameter, or a sibling call on that
parameter, combined with a decimal literal by addition, subtraction or
multiplication. Unchanged functions must pass the closed-body admission
check. The experiment checks the five installed grammar/type inputs against
the b7524317 profile. Other input shapes go through whole-unit compilation.

On admission, one temporary frontend receives the changed definition and
the sibling signatures in declaration order. After the join, the coordinator
compares the selected function's canonical Foundation with the retained
function carrying the newly checked integer. It restores the old bits if
the comparison fails. Only the formatter and native backend can consume
the retained program. Its source document and retired semantic context
are unsuitable for further editor or semantic queries. All diagnostics for
a full retry use a fresh batch and the actual source.

The trace gives distinct definitions from the entry path in each successful
program, including reuse on whole-unit hits. Kernel counts include imported
definitions, the type prelude and work attempted on failed builds. The
`body_controls` fixtures exercise a staged call, an untaken division by
zero, a local rename and stale use, and two successive edits in the middle
of a library.

## Consecutive grammar and program edits

Build the optional native client above. The Tower regression starts one
client per mode and keeps its command stream open across every edit. Run
both modes in the same fresh working directory so error paths compare
exactly. These commands assume Linux x86-64, the LLVM 19 tools and Bash.

```bash
set -eu
export PATH="$(llvm-config-19 --bindir):$PATH"
b=$(realpath "$TOWER_NATIVE_BUILD")
w=$(mktemp -d)
export TOWER_EDIT_DRIVER="$b/tower-retained-units"
export TOWER_EDIT_RESOURCES="$b/share/tower"
export TOWER_EDIT_RUNTIME="$w/runtime.o"
"$b/towerc" scaffolding/tests/temporal_units/live_edits.tower --jobs 1 --emit object -o "$w/test.o"
clang -c "$TOWER_EDIT_RESOURCES/runtime-host-linux-x64.ll" -o "$w/host.o"
clang "$w/test.o" "$w/host.o" -o "$w/test"
clang -O2 -c "$TOWER_EDIT_RESOURCES/runtime-linux-x64.ll" -o "$TOWER_EDIT_RUNTIME"
cd "$w"
TOWER_EDIT_MODE=direct ./test
TOWER_EDIT_MODE=retained ./test
```

Each labeled directory holds the three source snapshots, driver reply,
Linux process identity and diagnostic bytes for that request. Success adds
both units' canonical Foundation and objects, a linked guest and its output.
The test checks the literal output, owner creations, semantic reuse and
withdrawal on failure. It compares retained products and diagnostics with
the direct run and restored revisions with their earlier snapshots. The
grammar import case changes only the provider while the same process serves
the consumer. The sibling unit exercises the same spelling outside that scope.

## Retaining formatted text and native objects

Use `products` with the same arguments as `retained`. Both modes use one
compiler lane and the same file observations. In `products`, each of the
two unit slots owns its most recent Foundation bytes, object bytes and raw
LLVM module text. Each slot records the request revision of its most recent successful semantic
publication. An unchanged revision skips the output formatter and backend.
A changed revision runs the shared formatter and lowers the program with the ordinary
backend, including its current source bindings, reflected types and layout.
If the complete verified raw LLVM text matches the previous text in that
slot, the driver keeps its object and publishes the newly formatted text.
A comment edit exercises different Foundation text with equal LLVM input.

The cache lives within one process. Its namespace fixes the entry and
library paths and roles, Bedrock/Foundation seeds, resource root, frontend
options and native LLVM library. Code generation uses the ordinary execution
profile, x86_64-pc-linux-gnu, 8-byte pointers, generic CPU, default codegen,
PIC, strict default numerics, O2 passes and object output. A new session
starts empty. The existing resolver checks observed source and grammar
inputs, including absent candidates, before the revision check.
Only byte buffers survive an owner's retirement.

Use `body-products` to enable the same output cache with fixed-shape library
body repair. A successful full join or checked in-place repair records the
current request revision in the unit. An unchanged unit keeps its revision.
After a repair, the coordinator formats and lowers the full joined program.
The old object is eligible for reuse only if the verified raw LLVM bytes
match. The temporary projection uses the remaining frontend budget while
the owner stays live. The separate `body` control still emits both units
on each successful request.

Every successful reply rewrites four files. On a write error the driver
withdraws the partial publication and keeps any complete in-memory products.
With tracing enabled, `formats`, `backend_lowers` and `emits` count calls,
`equal_ir` counts verified module matches across generations, `writes`
counts successful writes and `product_bytes` sums the three owned buffer
capacities per slot. `content_hits` counts shortcuts on the recorded revision.
`repair_formats` counts the separate function comparisons during admission
(two formatter calls per candidate literal transfer). Charged frontend and input history bytes remain
separate.

To run the extended test, build the client and Tower fixture as above. In
a fresh directory with the same driver/resource/runtime environment, run

```sh
export TOWER_EDIT_PRODUCTS=1
for mode in direct retained products; do TOWER_EDIT_MODE="$mode" ./test || exit 1; done
```

This runs the 34 edits followed by a comment, an identical save with one
missing and one damaged product, a failed sibling write after both entry
files were published, and a retry. The Linux test uses `prlimit` on its
own client process and requires an unlimited hard file-size limit. For the
large sibling repeat in a fresh directory with `TOWER_EDIT_LARGE=1`.
For the four-request control where both units change code every time,
use `TOWER_EDIT_ZERO=1` in a third directory.

For the fixed-shape sequence, use a fresh directory with the same driver,
runtime and resource variables. The entry prints both library results.

```sh
export TOWER_EDIT_BODY_PRODUCTS=1
for mode in direct body products body-products; do TOWER_EDIT_MODE="$mode" ./test || exit 1; done
```

Repeat with `TOWER_EDIT_LARGE=1` for the 256 extra exports. The failed
write occurs on a repaired revision. Its retry exercises both cached slots.

## Edits to function bodies and staged calls

Set `TOWER_FUNCTION_EDITS=1` for the 15-request function corpus. In one
fresh working directory run `direct`, `retained`, then `body` using the
same executable and source paths. Use the absolute canonical resource
directory for the digit-repair profile. The longer expression preserves
both surrounding definitions. For a red test of selective checking run
the body sequence with `TOWER_REQUIRE_FUNCTION_REPLAY=1`. It fails at
the first longer expression if the library checks either sibling again.
The staged subset has two reached evaluations of one leaf through different
call chains and a third evaluation with an untaken call. The host 4
evidence packet includes the additional interpreter and live-query observer
used to identify the missing dependency before the joined result returns.

The same corpus also accepts `TOWER_EDIT_MODE=products` after the
direct run. For the strict body check, start a fresh working directory,
run the direct sequence there to create its reference files, then run
body with `TOWER_REQUIRE_FUNCTION_REPLAY=1`. The separate graph probe
uses `observer.patch` and `scripts/require_edge.sh` from worker evidence
`e8b5880f-6cf6-45bd-b4ee-dbad3b8aa726`.

## Imported struct layout edits

Build the client and live-edits test as above. Set `TOWER_LAYOUT_EDITS=1`
and run `direct` followed by `retained` in a fresh working directory per
width. `TOWER_UNIT_JOBS=1` (the default) and `TOWER_UNIT_JOBS=4` select
the native frontend budget for each unit. The controller checks the two
units in sequence. At four jobs the kernel observer synchronizes its counters.

The entry initializes two imported i32 fields to 17 and 53 by name. It
prints the type size, both offsets within the same local value, the first
field plus one via a separately compiled function, and the second field.
Reordering preserves size 8 and reverses offsets 0/4 to 4/0. Inserting a
middle i32 moves the first named field to offset 8. Renaming it diagnoses
the unchanged initializer until the entry is repaired. Another entry
imports the same provider and uses only the independent function. Its
provider edit exercises conservative invalidation. Real identical saves
rewrite the provider on disk, including after a failed build and a full undo.

The 18-save sequence also repeats the same three-field reorder with two
different consumers. One reads `Alias.second` over initialized words 11, 22
and 33. Its linked result moves from 23 to 34. The other reads no field and
prints 20 both times. Run `products` after `direct` to check that this unused
edit changes the public Foundation, preserves the entire entry object and
reuses it after raw LLVM IR comparison. Restoring the alias consumer and
undoing the entire sequence must reproduce their respective earlier products.


## Rebinding an external call

Set `TOWER_RELOCATION_EDITS=1` when running the controller above, first with
`TOWER_EDIT_MODE=direct` and then with `TOWER_EDIT_MODE=products` in the same
fresh output directory. Keep the LLVM tools directory on PATH for `llvm-objcopy`.
The requests rebind a call between two exports, rename a parameter, change
the argument and control flow, switch optimization off and on, fail, recover
and undo. A final pair of coordinated changes modifies both units. On x64 the call
instructions remain identical across the rebind. The caller object changes,
the provider object stays identical, and the linked output changes from 6 to 15.
The argument edit prints 21. The controller checks all four compiler products
and the diagnostic against the direct run and compares both restorations.

## Coordinated exported signature edits

Use the live-edits build above with `TOWER_SIGNATURE_EDITS=1`. In a fresh
working directory run direct then retained at each of `TOWER_UNIT_JOBS=1`
and `4`. Each client serves 17 committed pairs. The producer and entry
files have distinct identities in one TemporalFilePair. The fixture reads
both frozen paths after the saves, commits both images with one repair
and checks them against the disk reads before sending one build byte. The neighbor keeps its
own compiler unit. The result-type edit changes i32 to f64 and updates the
consumer through its callable alias. An uncalled function still has to
type-check. Failed replies must withdraw all four products and a fresh link
against those paths must fail. Executables in labeled request directories
are historical evidence. For equivalent-input timing, repeat in a fresh
directory with `TOWER_EDIT_UNTRACED=1` to disable the native kernel and
resolver trace output. The fixture still checks snapshots, diagnostics,
published files and guest results.

## Publishing optimized LLVM input to the object emitter

On Linux x64 with LLVM 19.1.7, build the driver and controller above.
In a fresh directory with the same absolute source paths throughout, run

```sh
export TOWER_RELOCATION_EDITS=1 TOWER_UNIT_JOBS=4
for mode in direct emission-control emission; do
    TOWER_EDIT_MODE="$mode" ./test || exit 1
done
```

Repeat with one frontend lane, and with `TOWER_EDIT_LARGE=1` for 256
additional provider definitions. Set `TOWER_EDIT_CLI` to the absolute path
of an independent towerc for clean object, raw IR, optimized IR, diagnostic
and linked guest comparisons on every edit in the two emission modes.
Use a fresh directory for each combination. The corpus has 14 requests,
including a repeated save, rename undo, control flow, a code-generation flag
change and two paired edits. The build command byte `n` selects the CLI's
`--no-optimize` pass and machine policy for that request. The next `b`
selects the optimized profile again.

Both emission modes lower and format each changed unit on the coordinator.
Each ready LLVM job exclusively owns its context, machine, module and
scratch until the pool drains. Only then can the coordinator read its
serialization, schedule emission or retire the frontend world. The first
successful optimized build runs on the caller to initialize LLVM's shared
timer and backend state. Later eligible pairs use the caller and one pool
worker, within the frontend width. The two-unit client never needs more
than two LLVM lanes. Each pool stays live until EOF.

In `emission`, the optimizer serializes the verified module to LLVM bitcode.
The session owns a separate TemporalHistory for each unit. Its two writes
contain the emission policy and every bitcode byte. The receipt subscribes
to both ranges with ordinary temporal loads. A repair that runs the receipt
makes the emitter ready. An equal image leaves it clean. A changed extent
requires a fresh receipt. Ready work parses the bitcode in a new context,
creates a fresh generic PIC Linux x64 machine and invokes the ordinary
object emitter. This makes the serialized input sufficient even when an
earlier pass retained private LLVM state. The bitcode is private to this
LLVM process. The canonical Foundation, raw IR and optimized text have
separate ownership. The two emission modes expose the latter views as
`{entry,neighbor}.{raw,opt}.ll`. Failure withdraws all eight files.

The control emits from the ordinary optimized context. Both modes share
the revision and complete raw-IR checks under a fixed profile. The
unoptimized request discards previous products and runs the ordinary
emitter without registering a receipt. An unsupported LLVM version rejects
the emission client at startup. The host freezes sources and options
between the command byte and its reply. No worker has a reference to the
history or authority to publish a path.

Trace rows report the actual pass-manager and object-emitter calls,
serialized length, serialization and receipt wall time, private history
allocation capacities, process CPU and peak RSS. Optimizer and emitter
intervals include worker identity. History bytes exclude LLVM arenas,
allocator overhead and the separate formatted, raw, optimized and object
buffers. The process peak includes those costs.

### Measuring one immutable emission image

On the frozen Linux ELF trial, add `emission-owned` to the modes above.
Use the same working directory as the `direct` reference and the same
14 relocation edits. Select `emission-control` for the retained driver
which emits directly from the optimizer's backend. All three test modes
accept the independent `TOWER_EDIT_CLI` comparison. The owned mode also
serializes unoptimized modules and reconstructs their no-codegen-optimization
machine. This allows the pass policy and machine change to cross the same
publication boundary used by O2.

The coordinator freezes a unit's complete module bytes, target and pinned
machine policy after optimizer drain. A pure temporal callback reads a
word-sized revision. The emission job borrows the image and carries the
callback's result as its ticket. The trace records input, actual emitter
and cached-object revisions. `receipt_capacity` includes the history
capacity, embedded publication descriptor and cached ticket word.
`image_bytes` counts the owned allocation separately. An identical save
can skip the optimizer, while the parameter rename reaches it and checks
the whole serialization. Compare `serialize_ns + receipt_ns` for each
unit when measuring construction and comparison.

For the additional ownership checks set `TOWER_EMISSION_FAULTS=1` on the
owned run. After the pair undo the controller edits both units, commands a
second-unit payload allocation refusal, retries, then cancels a second
paired edit after emission drain and retries again. It checks the two
actual LLVM counters, both revision slots, all eight public paths, each
new diagnostic and the relinked retry results. These four requests are
outside the measured 14-edit sequence. The standalone
`emission_policy_test.tower` also exercises changed policy on identical
bytes and a length change on an identical prefix.
