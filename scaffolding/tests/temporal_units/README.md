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

The retained driver and the instrumented integer client use the Linux imports
in [platform_linux_x64.tower](platform_linux_x64.tower). That object supplies
the five temporal frame ABI functions to both clients.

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

Set `TOWER_FUNCTION_EDITS=shared-leaf` to run the eight-request same-unit
corpus. Use a fresh working directory per width and run `direct`, `retained`
and `body` in that order with `TOWER_UNIT_JOBS=1` or `4`. The guest prints
the changed consumer, the stable consumer, its downstream caller and the
conditional consumer on separate lines. Changing one byte in the leaf
moves the first line from 6 to 9. The others stay at 4, 5 and 7. Taking
the branch moves the fourth line to 32. Zero trips restore 7. A broken
leaf withdraws all four products. Repair and an identical save exercise
the restored unit.

Use `TOWER_FUNCTION_EDITS=shared-leaf-owner` with the same direct and
retained clients to exercise the downstream caller. After the one-byte
edit, multiplying by three changes the stable and downstream lines to
6 and 7. Restoring the square and routing argument 2 through
`branch(0) - 3` leaves both lines at 4 and 5. Changing only the branch
initializer then moves them to 5 and 6. The final saves check diagnostic
withdrawal and restoration of the original products.

In a build with the live graph probe, `TOWER_REQUIRE_EXECUTABLE_READ=1`
requires a path from the evaluation to the executable query for each
observed call. A body dependency alone can leave the selected executable
unobserved. The ordinary client runs the corpus without the probe.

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
The seven requests rebind a call between two exports, rename a parameter, change
the argument, introduce an unknown callee, recover and undo. On x64 the call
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

## One native library object

The `library-edge` mode accepts the resource root, source path and build-owned
object path. It runs the optimized Linux x64 library profile
(`--jobs 1 --library --target x86_64-pc-linux-gnu`). Use absolute paths and
freeze the ABI, Bedrock and Foundation files for the session. For a compiler
build with explicit source grammars, the resource root is the source
`scaffolding` directory. The object and its adjacent `.d` file belong in a
dedicated build directory.

```bash
printf b | TOWER_UNIT_TRACE=1 "$TOWER_NATIVE_BUILD/tower-retained-units" \
    library-edge "$PWD/scaffolding" "$TOWER_NATIVE_BUILD/tower_compiler_host.tower" \
    "$TOWER_NATIVE_BUILD/tower-compiler-host.o"
```

An editing client can keep this process open. Send one `b` after each save and
wait for the flushed reply. A successful request writes the object and its
ordinary Make depfile before replying. A failed compilation or write withdraws
both outputs and exits with status 1. Each unit retains import histories and
the previous verified LLVM text and object. A changed import triggers a full
frontend check. Exact equality of the newly lowered LLVM text can reuse the
previous object. Archiving and executable linking belong to the build system.

For a comparison with a bootstrap-built object, also match the producer's
backend source. The native test target links the checkout's backend. On
`d022b637` this matched the published bootstrap for the host-services object
but produced a different interpreter object. Building the test client's
backend provider with the bootstrap manifest's `backend/lowering.tower`
from `841e48e5` reproduced both objects. The compiler executable under test
continued to link the ordinary CMake providers.

With both `TOWER_LAYOUT_EDITS=1` and `TOWER_LOWER_INPUT_EDITS=1`, the
controller appends nine saves after the full undo. A size-only consumer
prints 12, 16 and 12 across an imported record edit. Moving an imported
division nine bytes keeps the public Foundation identical and changes the
caller object. The normal guest still prints 12 and 24. A paired ABI edit
changes the caller and exported narrow argument and result from i8 to u8.
Passing the same eight bits prints -1 and 255. The final save restores both
units and the original import.

Set both `TOWER_SIGNATURE_EDITS=1` and `TOWER_CALLABLE_EDITS=1` to run 30
requests in the same client. Two functions share the importing file. Only
`bill` takes the qualified function as a value. Editing the result alias in
the provider rejects its original caller. A caller with an explicit conversion
accepts both signatures. The guest prints 5, 6 and 106 in order for both.
The corpus also renames the export, repairs the reference and introduces an
invalid provider signature while the importer uses only its independent body.

The same controller accepts `TOWER_EDIT_MODE=bytes` after the direct reference
run. This selects the disk client's byte-buffer snapshots for the two units.
The controller commits the same file pair in all three modes. Evidence packet
`77ee1b0e-b50b-4b20-8172-a639fe5d0740` includes a separate checker probe
and commands for the live work graph, retained owners and cold CLI comparison.

## Retained imported-unit trial

Run `tower-retained-units import-probe RESOURCE_ROOT ENTRY OBJECT.o` with
`TOWER_UNIT_JOBS=1` or `4`. Send one `b` after freezing the files and read
through the flushed `reply=` line before the next edit. A failed request
withdraws the object and depfile and accepts a repair on the same connection.
EOF returns the status of the last request.

The client holds the successful unit and its resolver inputs as byte
snapshots. An exact content and resolver-status hit reuses the unit. A changed
import rebuilds once. The unit lacks a complete record of which siblings
executed the old callee during staging, so the client declines sibling transfer
before opening a projected frontend. `TOWER_UNIT_TRACE=1` reports the fallback,
the full build's peak frontend charge and the actual kernel and backend counts.

`input_snapshot_checks.tower` exercises the disk reader with both input
representations. Link its object in place of the native client's driver
object and run it in a writable scratch directory. The checks cover an empty
file, a missing resolver candidate, changes in length and equal-length edits,
and restoration of the last observed bytes after two failed comparisons.

## Conversion trap locations across edits

The ten-request conversion sequence moves an imported narrowing conversion,
undoes the move, edits a sibling, then moves the second of two conversions.
It also changes a helper while both locations stay equal. For each revision
the controller checks the linked program output. For the two-site move it
links an alternate neighbor that makes the second conversion fail and a
trap wrapper that prints the offset passed by the compiled caller. It checks
the diagnostic, exit status, seven-byte advance, and restoration on undo.
Retained runs also compare the actual trap output with the fresh run.

Use the Linux harness setup in “Consecutive grammar and program edits”.
Before entering the fresh working directory, compile the control object.

```sh
export TOWER_EDIT_TRAP_CONTROL="$w/conversion_trap_control.o"
"$b/towerc" scaffolding/tests/temporal_units/conversion_trap_control.tower \
    --jobs 1 --library --emit object -o "$TOWER_EDIT_TRAP_CONTROL"
```

In the fresh directory run the controller first with fresh compilation and
then with retained native products. Repeat in a second fresh directory with
`TOWER_UNIT_JOBS=4` for four-lane coverage.

```sh
export TOWER_CONVERSION_EDITS=1 TOWER_UNIT_JOBS=1
TOWER_EDIT_MODE=direct ./test
TOWER_EDIT_MODE=products ./test
```

Each mode records the trap output in `dual/trap.stdout`,
`dual_move/trap.stdout` and `dual_undo/trap.stdout`. Absolute offsets
include the installed language sources. The test checks the relative move.

## Linked edits in the Linux x64 build

From a frozen checkout with Debian LLVM 19, open the normal self-build entry
in a new session directory. Use the same producer and backend revision when
comparing object bytes. The executable in the linked trial's second-generation
distribution is one such producer for its source tree.

```sh
bash playground/scripts/build_linux_x64.sh --edit retained \
  compiler/units/host_linux_driver.tower "$PWD/build/host_edits"
```

Wait for `ready`. Save an input private to this unit, send one byte `b`
on stdin, and read stdout through the flushed `reply=` line. The caller
keeps every input frozen and readers paused from the byte to the reply.
The session owns the output directory. On `ok=1` the selected object and
depfile, `host.a`, `package/towerc` and both installed script archives
belong to the same save. A rejected source gives `ok=0 links=0`. Rejection
and a failed link withdraw all six paths, including the archives installed
during setup on a rejected first save. The previous complete archives stay
private for retry. At EOF the command exits with 0 after success or 1 after
rejection. An archive publication failure or a fresh service that cannot
start withdraws the outputs and terminates the session with code 2. Start a
new session directory after a terminal failure. The ordinary one-shot
invocation installs its new distribution atomically.

The session owns one checkout library unit from the recipe. Other objects,
the generated registry, runtime, toolchain, installed resources and link
options are frozen at setup. Edits to shared imports, grammar resources or
other units require a new build. Each request uses one compiler worker.
`ordinary` invokes the one-shot object compiler. `fresh` executes a new
instance of the disk service. `retained` keeps its checked frontend, resolver
observations and verified products. All three use the builder's link arguments
and update a selected archive member before linking. `TOWER_UNIT_TRACE=1`
reports service kernel and backend counts. A changed imported snapshot triggers
a full unit check while the executed consumer set is incomplete. An identical
snapshot can reuse the object. Every successful request still links the ELF.
The Linux usage counters cover the edit process and its waited-for children.
RSS fields are separate lifetime high-water marks.

For the host-unit fixture, `linux_edit_oracle.tower` checks the listed object,
depfile, all three archives, executable, diagnostic, version and guest streams against a direct
compile and an independent full one-shot build at the same revision. Its
four arguments are the valid/invalid expectation, cold directory, live
session directory and captured stream directory. The assignment packet
includes the edit inputs, transport, timings and independent CLI observer.

At `60ad4083`, building the compiler with the pinned Tower compiler took
38.25 s. Building it again with that output took 37.73 s and reproduced
all 69 package files. Opening the retained edit session took 41.48 s once.
The following wall times measure one save in an open session. They are
medians of three warm Linux x64 trials on the same host. The ordinary
column recompiles the selected unit and links the compiler on each save.

| Save | Ordinary | Retained | Retained body checks / lowerings / object emissions |
| --- | ---: | ---: | ---: |
| Change the compiler version expression | 1,083 ms | 1,127 ms | 156 / 129 / 1 |
| Edit a comment in the same import | 1,034 ms | 1,096 ms | 156 / 129 / 1 |
| Save a file outside the selected imports | 1,027 ms | 111 ms | 0 / 0 / 0 |
| Repeat the same save after undo | 1,055 ms | 113 ms | 0 / 0 / 0 |

The comment edit produced the same compiler executable as the preceding
expression edit. The entry counts show where work still ran. The worker
also compared the depfile, diagnostics and guest output with independent
cold runs. [Measurements and link experiment](../../../docs/temporal-opcode-research-journal.md#host-11-resident-linux-linker-trial)

## An ordinary import shadowed between native requests

`shadow_edits.tower` supplies eleven ordered saves for `import rates;`.
Its `list` command prints the case names. In a private directory containing
`project/` and a writable `resources/` with the five grammar/type files,
`apply CASE` writes the next save. Start with no project or library
`rates.tower`. Send a build byte to the products client after each save
and wait for its reply. In the request's capture directory, `check CASE`
checks the diagnostic or the two expected lines from the linked guest.
`warm-probes CASE` and `cold-probes CASE` check the corresponding driver
reply and Linux open trace. For a hidden edit or an identical atomic save,
the warm check also requires zero body checks, lowerings and emissions for
both units. The coordinator packet for `3af700ab` includes
the compiled fixture, driver, inputs and a complete `replay.sh NEW_DIRECTORY`
invocation for both arms. See the [case results and measurements](../../../docs/temporal-opcode-research-journal.md#host-12-ordinary-import-shadowing-across-retained-native-requests).

To build the fixture from the checkout root on Linux x64 with LLVM 19,
compile its exported C `main` in library mode. The host runtime supplies
allocation and traps. Renaming the runtime's own entry lets the linker use
the fixture's entry and discard the unused runtime startup code.

```sh
w=$(mktemp -d)
pin="$PWD/bootstrap/linux-x64"
"$pin/towerc" scaffolding/tests/temporal_units/shadow_edits.tower \
  --foundation "$PWD/scaffolding/foundation.tower" --jobs 1 --library -o "$w/edits.o"
clang-19 -O2 -ffunction-sections -fdata-sections -c \
  "$pin/share/tower/runtime-host-linux-x64.ll" -o "$w/host.o"
llvm-objcopy-19 --redefine-sym main=tower_host_unused_main "$w/host.o" "$w/host-library.o"
clang-19 -Wl,--gc-sections "$w/edits.o" "$w/host-library.o" -o "$w/shadow-edits"
"$w/shadow-edits" list
```

## Two edits that preserve parameter lookup

The four Tower files in `binding_cases/` are inputs for the ordinary Linux
`import-probe` client. Copy `root.tower` and `guest.tower` into a private
directory. The root imports `prices.tower`. The guest links the object
built from the root and prints the result of calling each export.

Start one retained client from that directory, substituting the checkout's
absolute scaffolding path for `RESOURCE_ROOT`.

```sh
TOWER_UNIT_JOBS=1 TOWER_UNIT_TRACE=1 "$TOWER_NATIVE_BUILD/tower-retained-units" \
  import-probe "$RESOURCE_ROOT" "$PWD/root.tower" "$PWD/unit.o"
```

For each row below, write the indicated provider to `prices.tower`, send a
single byte `b` to the same process and wait for its successful `reply=`
line. Link the guest with the matching Linux SDK and run it before the next
save. Close stdin after the last reply. Pipe the commands one byte at a time
when automating this protocol.

| Provider and edit | Expected result from `independent(5)` (second output line) |
| --- | --- |
| Copy `type_alias.tower`, padding `= u8;` to `=  u8;` | 0 |
| Replace `=  u8;` with `= u16;`, keeping the file length fixed | 256 |
| Undo the alias edit | 0 |
| Copy `position.tower` | Save the reported source offset |
| Replace `return x + 2;` with `return x + 240;` in `price` | Saved offset plus two |
| Undo the position edit | Original offset |

```sh
"$TOWER_NATIVE_BUILD/towerc" "$PWD/guest.tower" --jobs 1 \
  --link "$PWD/unit.o" -o "$PWD/guest"
./guest
```

For a cold comparison, save the retained object and depfile, then compile
the same root to the same paths with the same resources, target and worker
count. Compare both files and the linked guest output. The arithmetic case
changes the bound parameter's type. The position case moves a value read by
an unchanged function. In both cases the parameter still resolves to the
same declaration within its function. [Worker and publisher measurements](../../../docs/temporal-opcode-research-journal.md#checked-sibling-reuse-after-an-imported-edit)

## Value lookup before an indirect call

The `scope_cases` fixtures exercise the value probe in `sem_call_uses_value`.
Use the root and guest from `binding_cases`. Copy `scope_cases/near.tower` to
`prices.tower` and `scope_cases/callable.tower` to `widths.tower`. Compile
the root as a library and link the guest as above. With the local `print`
declaration, the first line is 105. Remove that declaration and the first
line is 5. Restore it and replace only `widths.tower` with `scalar.tower`.
The call now reports `Call requires a function value` at the use in
`independent`. Restoring the callable alias repairs it.

To exercise import visibility, remove the local declaration, use the callable
alias, and copy `imported.tower` to `choices.tower`. Add `import choices as
other;` to `prices.tower`. The first line is 5. Changing the import to
`import choices;` makes the module's callable visible and prints 105.
The [scope lookup experiment](../../../docs/temporal-opcode-research-journal.md#owned-scope-reads-inside-sem_call_uses_value)
records the live-process results for those edits and for a second spelling.

The same local binding can keep its function type tag and require a new call
check. Keep `scope_cases/near.tower` as `prices.tower`. Replace only
`widths.tower` with `scope_cases/two_parameters.tower`. The call at line 7,
column 5 now reports `Wrong argument count for function value`. Restoring
`callable.tower` restores the output 105.

For the builtin's argument, use `scope_cases/operand.tower` as `prices.tower`.
With `scalar.tower` as `widths.tower`, the first guest line is 7. Replacing
it with `callable.tower` produces a diagnostic on the argument at line 6,
column 11. In both cases the callee name still resolves to the builtin.
[Completed-call measurements](../../../docs/temporal-opcode-research-journal.md#checking-the-completed-call-after-a-sibling-edit)

Run the five callback binding edits through the live-edits controller above
with `TOWER_SIGNATURE_EDITS=callback`. Run direct then retained in the same
fresh directory. The equal-length operand switch changes stdout from 15 to
25. Exposing both declarations rejects the call. Hiding the first module
selects the second callback and prints 35. Undo restores the original products.

## Configured imports across edits

[configured_left.tower](configured_left.tower) and
[configured_right.tower](configured_right.tower) build the same dependency
through different importers. In a disposable checkout, give each entry its
own `products` session and output directory. For the library argument, use
`scaffolding/compiler/semantic_module_cases/configured_request/stock/shared.tower`.
Use the checkout's absolute `scaffolding` path as the resource root. Set
`TOWER_UNIT_JOBS=1 TOWER_UNIT_TRACE=1` and send one `b` to each session.

The entries initially print 7 and 15. Change only the left importer's
`Setting.value` from 3 to 5. Build right first, then left. The right trace
should show zero body checks, lowers and emits. The left should print 11.
For each importer, a `direct` run on the edited source should reproduce
`entry.o`, `entry.foundation`, `neighbor.o` and `neighbor.foundation` exactly.
Restoring the setting should restore all four files. The combined
[main](../../compiler/semantic_module_cases/configured/main.tower) and
[reversed](../../compiler/semantic_module_cases/configured/reversed.tower)
entries both print 7 then 15 on the original source.

The trace records each module file that a request reads. These examples use
executable entries because the native library backend rejects the top-level
aggregate initializer for `Setting` in a library object.
