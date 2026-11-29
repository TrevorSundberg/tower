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

Use `body-products` to enable the same output cache with library body repair. A successful full join or checked in-place repair records the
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
both surrounding definitions. To require selective checking, run
the body sequence with `TOWER_REQUIRE_FUNCTION_REPLAY=1`. The gate fails at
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

## Variable-length leaf edits

In the same build and test environment, run these commands in a fresh
directory containing the fixture executable.

```sh
export TOWER_LEAF_EDITS=1 TOWER_LEAF_LOCATIONS=1
TOWER_EDIT_MODE=direct ./test
TOWER_EDIT_MODE=body-products ./test
```

The controller compares every canonical formatter span's output interval,
source path, local offset, line and column on the actual joined program.
The trace also records the declaration, parameter and body entity identities.
Use `TOWER_EDIT_LARGE=1` and omit the location trace for the 258-function
workload. In another directory replace `TOWER_LEAF_EDITS` with
`TOWER_LEAF_REFUSAL=1` and keep the location trace to exercise late rejection
and the immediate full rebuild. Its large following body exceeds the bounded
transfer index. The old joined world must still format to the same bytes and
spans before it closes.

Both body modes additionally admit a change within one line in a stock
library of closed unary i32 definitions. Byte comparison proves the headers
and all other lines unchanged. The frontend checks the edited line with
padded sibling signatures at their original positions. The source filter
admits local arithmetic, grouped expressions and counted loops. Calls and
staging use the existing full rebuild outside the earlier digit contract.
The checked graph must contain only supported Foundation operations, closed
bindings and types with no record references. The temporary index holds at
most 512 nodes for the edited definition and each following definition whose
locations need to move.

The coordinator copies operations and locals into a private owner in the
retained store and rebinds the parameter. It compares canonical function
bytes and span offsets before publishing. The function declaration keeps
its identity. Following definitions keep their bodies and receive updated
Foundation offsets and a current final-module source map. Parser documents
retain their immutable original syntax. The client serves native emission
and formatter locations only. Editor queries, interpreter continuations
and concurrent readers require separate admission and lifetime contracts.

## Reached scalar results on the next request

The `staged-check` mode recomputes explicit i32 evaluations and compares
their reached declarations and values with the preceding successful
library request. The `staged` mode can consume a matching result for a
direct i32 literal call to a simple arithmetic leaf, including through
one forwarding function. The validator follows the fresh executable's
bindings. Other forms use the ordinary interpreter. A hit still needs the
current prepared executable queries. It skips the remaining interpreter
slice. Function-value selections are recorded after execution.

Using the same controller, runtime and fresh-directory setup above, run
`TOWER_SCALAR_EDITS=1` with `TOWER_EDIT_MODE=direct`, then
`staged-check` and `staged`. Repeat in a new directory with
`TOWER_UNIT_JOBS=4` for the four-lane budget. The default is one lane.
The scalar controller also sends `p` to toggle the session profile for
the current build and `c` to cancel a library request at the poll/join
boundary. Profile changes keep the native output target fixed.
`TOWER_UNIT_NO_RECEIPT_MEMORY=1` sets the optional receipt budget to zero.
The trace reports Evaluation kernels, maximum dispatch lanes, live receipt
charge and the selected declarations. EOF closes both worlds and checks
that the receipt ledger has no live reservations.

For multiline return edits, use the same fixture environment in a fresh
directory. Set `TOWER_MULTILINE_EDITS=1` and run `direct` followed by
`body-products`. Set `TOWER_LEAF_LOCATIONS=1` for formatter spans and
entity identities or `TOWER_EDIT_LARGE=1` for 256 additional definitions.

The optional client can check a changed decimal digit at the end of an
ordinary i32 return expression in a multiline export. The CoreExport and
CoreBlock matches belong to the existing declaration. They locate the
signature, sibling bodies and returned token even when the same expression
appears in comments or another definition. All definitions must have the
supported unary signature and return a parameter or direct unary call
combined with a decimal operand. The client checks the resolved call target,
the operand's absolute checked range and the function's canonical text.
This path is only for equal-width edits on a source whose function ranges
have retained their original positions. Nested control, staging and grammar
declarations fall back to checking the unit.

Use `TOWER_MULTILINE_REFUSAL=1 TOWER_LEAF_LOCATIONS=1` in another fresh
directory for a trailing comment that attaches to the following declaration.
The projection loses that metadata. The comparison must restore the old
value and spans before rebuilding. An identical request then hits the cache.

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
