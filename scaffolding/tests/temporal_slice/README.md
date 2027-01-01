# Temporal compiler recording experiment

The Linux x64 tests run compiler routines as LLVM guests. The default
[`--compiler`](#compile-to-foundation-on-the-generic-llvm-host) build uses
the shared host and fresh Foundation comparison. The older experiment
under [Run locally](#run-locally) requires `--legacy` and still has
fixed-width and path restrictions.

## Direction

This experiment must [accept every edit](../../../docs/temporal-opcode.md#direction-general-re-execution)
through the shared Temporal engine. The fixed-width inputs and refusals
described below are limitations of earlier experiments. Do not extend the
list of lookup, probe or scan patterns to decide whether to accept an edit.

On a changed decision, execute the affected region to its immediate
post-dominator using recorded producers. Compare the live-ins and the union
of written bytes there. Transfer readers even when the value converges.
Reuse shifted occurrences only while their inputs match. A failed shortcut
continues through ordinary execution at the affected occurrence, without
restarting the compiler or replaying the rest of the run.

Run compiler guests on the generic LLVM host. Retire redundant special
cases as the shared engine covers them. The [serial LLVM host](../native_opcodes/retained_frontend.md#reproduce-a-compiler-sweep)
also runs the compiler. Its `--sweep` driver accepts the original mixed
corpus and the `generate DIR splices functions` corpus, including
insertions, deletions and unequal replacements. Compare each publication
with an independent fresh execution outside repair.
Report the [acceptance checks](../../../docs/temporal-acceptance-status.md#acceptance-criteria-from-december-21)
for every edit, including changes in length. A correct artifact from a full
rebuild still counts as a fallback.

## Compile to Foundation on the generic LLVM host

Use LLVM 19 and a Release native build with `TOWER_EXECUTION_TESTS=ON`.
From the repository root, run the following in a new output directory.

```bash
n=$PWD/build/native
p=$PWD/build/slice-compiler
cmake --build "$n" --target tower tower-execution-services
bash scaffolding/tests/temporal_slice/build.sh "$p" "$n" --compiler resize resize-loop diagnostics mixed
bash scaffolding/tests/temporal_slice/run.sh --compiler "$p" \
    resize-operand-body operand-body resize-operand-call operand-call \
    resize-number-small number-small resize-alias-producer alias-producer \
    resize-messages messages undo-operand-call undo-alias-producer held-out-decimal
```

With just the output directory and the native build, `build.sh` runs
`--compiler resize`. Add `--compiler` without a corpus name to run both
`resize` and all 424 `mixed` proposals. Both commands build the same guest.
[`run.sh`](run.sh) runs each named series against that guest, using
`--check-peak` when the build includes the allocation meter.

To measure whole-process memory separately, run
`bash scaffolding/tests/temporal_slice/build.sh "$p" "$n" --compiler --check-process regrow`
with a new output directory. The reference selects each action by work.
The owner measures the process and checks its byte counts using the same
pinned compiler inputs. A late repair still fails the run. After all
comparisons finish, status 3 and a matching `process_time_misses` count
allow the runner to collect the owner report despite that failure.
Incomplete references cannot select an owner. Inspect the
`*.owner.*.process` files beside the executable for peak verdicts.

The [host](parse_host.tower) loads the checked-in language modules and pins
the selected syntax sessions until the last checker closes. Single-source
fixtures use `import tower;` or `import foundation_syntax;`. The imported
project has both Tower and Foundation available.
The input header borrows the immutable lexicon, LR runtime, grammar,
replacement templates and names from those language modules. An import-only
request identifies the original [type declarations](resource_selection.tower)
that the compiler retains. The imported vocabulary keeps spellings and
counts visible function declarations on either side of the retained
source boundary. The compiler assigns control names in function bodies
before pruning unused imports. The `resize-loop` sequence isolates
`step01` from the 24-function corpus to check those names on each edit.
The function-body and call fixtures declare their own types.

`undo-operand-call` checks the two transitions in [operands.sh](operands.sh)
from revision 1 to 2 and from 1 to 6. Each starts its own session and
includes a cancelled proposal, a parent repeat, publication and undo.
`undo-alias-producer` checks the original dependency sequence, including
the change from 281 to 1 that the old driver refused. `held-out-decimal`
uses revision 0 as the initial input and submits revisions 321 through
2368 from [held-out.sh](held-out.sh) in order.

The compiler-only `diagnostics` series opens with an extra semicolon
after a function. It cancels a fix, accepts the deletion and inserts
the token again. Later edits remove a delimiter, change the unexpected
token, preview an unresolved name, publish two semantic errors and
restore the valid operand. Invalid images must write the ordinary
compiler's exact diagnostic to stderr. Valid inputs must write Foundation
to stdout. A resource failure or guest trap fails the test.

The [diagnostic reader](parse_diagnostic.tower) lends the live parser
stack to the compiler's bounded lookahead probe before releasing the
forest. The host pins grammar descriptions, token names, LR contexts
and hints for the session. The guest selects the diagnostic using the
current source and the compiler's formatter. It reads no output from
the reference compiler. The parser-only guest keeps its binary summary.

For a single source, those declarations precede the editable source.
For `alias-producer`, the [module guest](compile_modules.tower) reads
the unchanged main file and dependency-ordered module sources. It binds
`import dep as origin` and evaluates `comptime(origin.plus(7))` in
the consumer while edits change only the implementation in `dep.tower`.
After an import the guest looks up the resolved dependency in the pinned
language list. A match selects the lexicon, parser table, replacements
and diagnostics for following declarations in that module. Ordinary
dependencies leave the caller's grammar unchanged.

The compiler's `resize-alias-producer` series switches only the language
import in `dep.tower` to Foundation. It cancels and publishes the diagnostic
for a binary expression in a return, introduces a local for the operand
and restores Tower. It also previews, publishes and removes a stray token.
With a multibyte comment before the declaration, it renames `plus` to
`plus2` in the dependency, cancels and then publishes the missing-name
diagnostic in the unchanged caller. Restoring `plus` and changing its
coefficient checks that the caller observes the restored producer.
The fixtures use fixed language modules, explicit conversions and
template replacements. Computed grammar bodies and edits to the
language modules themselves are outside this guest's coverage.

The [reader](parse_reader.tower) creates the mutable world and constructs
the original parser entities. It builds used templates in the guest's
world and calls the compiler's syntax expander, including for nested
replacements. The [guest](emit_foundation.tower) runs
semantic checking, attaches source comments and emits ordinary Foundation.
The checker uses a separate world to compile the original source with its
imports and compare all emitted bytes. It also compares the plain LLVM
module and a separate fresh recording. Only the checker runs the oracles.
The edited session records once. The counter advances at the guest entry
inside the recorder. The host diagnoses any attempt to open the recorder
again on the same live session before it can clear that history. Compiler
runs set the same 16,777,216-row limit before either recording. Allow
several GiB of memory for both histories.

Run `"$p/compiler/check" --check-time limit-functions --compiler` to
exercise the recording boundary. The original 24-function source and a
coefficient edit must stop at row 16,777,217 with no writes. Deleting
23 functions must yield ordinary Foundation. Restoring them in a preview
must hit the same stop and cancellation must recover the short program.
Check the terminal row in both the pending and collected preview. It
must carry the fault and step-limit flags and have no memory access.
Only this named series and `growth` expect a step limit. The plain module still compiles
each large image to completion for comparison with the reference compiler.
Its output never enters the edited history.

The compiler-only `growth` series reaches the high-work bounds, which the
`import tower;` corpora cannot because of their fixed prelude work. It
starts from a small `import foundation_syntax;` program and grows it by
generated functions, each with a counted loop and two branches. It cancels
the growth, publishes it, shrinks it, grows it again and replaces every
function with another variant. Inserting one function at the top moves
all the others. A stray token must give the ordinary compiler's diagnostic.
After restoring the small program it cancels and publishes a growth past
the recording limit. Both must stop at the same row as a fresh recording.
It then previews the small program and cancels that successful shrink.
The restored history must end at the same stop before and after acceptance
of the inverse edit. Publishing the shrink must finish normally.
The two function counts in
[corpus.tower](corpus.tower) were chosen once from fresh occurrence counts.

The compiler-only `regrow` series reuses that generator for 18 edits in
one session. It alternates growth and contraction below the recording
limit. Revision 13 reduces seven functions to one. Revision 14 grows that
survivor to five, exercising retirement and insertion with the earlier
storage still in play. Run both `--check-time` and `--check-peak` on the
whole series so that the two edits have the same history in each run.
For attribution, add `--cost-clock` before the corpus name. This enables
the same retirement, join, display, reclamation, sweep, trim and dense
compaction timers as the standalone checker. Trim includes compactions
it starts. Use separate runs without the extra clock reads for timing.

For process memory use a separate Linux x64 build with the same native
compiler. For example, from the repository root with `n` as above, run

```bash
bash scaffolding/tests/temporal_slice/build.sh "$PWD/build/process-growth" "$n" --compiler --check-process growth
```

The same switch works after `--parser`. Keep allocator and phase clocks
in separate runs. The first process selects the high-work actions by
occurrence and execution counts. The owner measures the repairs before
it makes any fresh recordings. After all edited sessions close, it runs
the full differential on the same pinned grammar. This matters because
the byte index uses native grammar addresses and its page count can vary
between processes. Each action must match its kind, revision, work,
prior history and retained bytes. Only this comparison supplies the
fresh bytes in the process limit.

Inspect `check.owner.*.process` beside the checker. `owner matched`
confirms the comparison. The process verdict is separate. For each
eligible action the maximum working-set growth since the baseline
before setup must fit the prior plus fresh histories. The linked check
fails for an excess or an unresolved bound after any required counter
retry. The optional no-trim estimate cannot establish a pass.

The checker buffers report fields in 16 KiB blocks. A live trace can
therefore lag the running edit. Check the exit status and the final
receipt after the process closes. Process owners write their own
measurements directly. The check and parser hosts build as libraries,
so their entry adapters require statically initialized defaults.

Each corpus uses the [same source generator](corpus.tower) as the retained
experiment. Check the trace for proposal, publication and cancellation
counts. A cancelled preview is compared before discard and after
reclamation. Its parent must match again after the inverse edit. The
`discard_revision` lines distinguish pending bytes, which include
retired parent rows, from retained bytes in the collected history.
The peak measurement includes preparation and collection. The
`restore_revision` line checks the inverse edit separately against a
fresh recording of the parent. The final `generic` line keeps publication
counts separate from the `discard_*` and `restore_*` timing counts.
Each `resize-*` sequence puts a UTF-8 comment before the field,
inserts a digit, cancels a shorter replacement,
deletes the inserted digit, shortens the field, repeats that edit and
restores the original. These runs end at Foundation. C emission, object
generation and linking need separate checks.

### Check each proposal with the command-line compiler

Use the `--compiler` build above and a new result directory per run.
The following short sweeps include a discarded preview at proposal 11
and a publication at 12.

```bash
t=scaffolding/tests/temporal_slice
bash "$t/sweep.sh" "$p" "$n/tower" "$p/numeric" small 12
bash "$t/diagnostics.sh" --compiler "$p" "$n/tower" "$p/decimal" 12
bash "$t/sweep.sh" "$p" "$n/tower" "$p/lengths" resize 12
bash "$t/sweep.sh" "$p" "$n/tower" "$p/alias-lengths" resize-alias 12
bash "$t/sweep.sh" "$p" "$n/tower" "$p/function-lengths" resize-functions 12
```

`small` changes the coefficient in one function. `decimal` finds all
whole occurrences of the field in the original Tower source and replaces
them together, starting with the supplied number. `resize` cycles through
the mixed edits after a UTF-8 comment. It grows a string, shortens two
numbers, renames a local and its use, combines the changes and undoes them.

`resize-alias` edits only `dep.tower`. It shortens and grows the operand
of `plus`, introduces a forward call to a new function and undoes both.
Each CLI process compiles the unchanged `main.tower` beside the proposed
dependency in a separate directory under `src/`. Proposal 11 previews
the helper and proposal 12 restores the original producer.

`resize-functions` inserts and removes `step01` and its call alongside
`step00` from the original generator. Proposal 11 previews the removal.
Proposal 12 restores the initial file. The full 24-function cases remain
separate.

The host keeps the accepted input and one proposal. Every eleventh
proposal is cancelled. The next edit starts from the surviving parent.
The host writes each user source and the edited guest's settled Foundation
bytes to `out/`, including cancelled previews. The script checks both
file counts, compiles each source with a separate `tower` process and
compares the resulting `.cold` file with `.repaired`. The initial pair
is `0000.cold` and `main.foundation`. Allow disk space for these files
when increasing the count.

The 24-function `large` and `distinct` sources can exceed the row budget.
When both histories stop on the first excess row with no writes, the
script reports `initial_limit` or counts the proposal in `recording_limits`.
Only the independent unbounded module has Foundation to compare with the
CLI. Its output goes to a separate `.limit-plain` file. No `.repaired`
file is written for a stop. Use `limit-functions` to test recovery from
the limit. A failed compiler sweep exits with an error. If
`compiler/check` is missing or cannot execute, the sweep fails even
when the build directory contains an older `session`.
The script checks the publication and cancellation totals and appends
the counts of repaired and stopped proposals to `session.log`. A linked
compiler run reports missed deadlines for publications, discarded
previews and parent restorations in `over_time`, `discard_over_time`
and `restore_over_time`. A nonzero total makes the run fail in both
timing and peak modes. The script checks all three totals independently.
For a separate `--compiler --check-peak` build it detects the allocator
probe in `compiler/peak.ll` and requires a complete measurement receipt.
Each short sweep above requires `initial_limit=0 repaired=12 recording_limits=0`.
Only `large` and `distinct` accept matching recording limits. The other
compiler sweeps still compare the exported files with the CLI and exit
nonzero if any image stopped before emitting Foundation.

### Check message executables after a compiler sweep

Use the same compiler build and a fresh output directory. Run from the
repository root with LLVM 19 on `PATH`. Set `count=2048` for the full run.

```bash
count=12
bash "$t/sweep.sh" "$p" "$n/tower" "$p/messages" decimal "$count" "$t/message_guest.tower" 55296 20000
"$n/tower" "$t/check_messages.tower" --library --jobs 1 --emit object -o "$p/check_messages.o"
llc -filetype=obj -relocation-model=pic "$p/memory.ll" -o "$p/memory.o"
clang -fuse-ld=lld "$p/check_messages.o" "$n/"{runtime-allocate,runtime-trap}.o "$p/memory.o" -o "$p/check_messages"
(cd "$p/messages/out" && "$p/check_messages" "$n/tower" ../session.log 4 "$count")
```

The final two arguments select four workers and the expected proposal
count. The checker reconciles every publication, discard and restoration
and checks each step's timing result against the required zero totals
before building each proposal from its source and repaired Foundation.
Both executables must match byte for byte and print the exact message,
including `diagnostic 20010` without a newline for cancelled proposal 11.
These ordinary backend builds run after the retained compiler session.

## Parse mixed source on the generic LLVM host

For a shorter test, use the same native build and a separate directory.

```bash
p=$PWD/build/slice-parser
bash scaffolding/tests/temporal_slice/build.sh "$p" "$n" --parser resize mixed
"$p/parse/check" --check-time messages --parser
```

The [binding guest](parse.tower) uses the same scanner and syntax trees.
It runs the production source binding query and checks every producer.
Each result includes the tree digest, source position, binding count and
number of immutable bindings. The two assignment controls in `resize`
change a local assignment target and remove a module-level increment.
The checker compares the output with the plain module and compares the
live history with a separate fresh recording after publication and
after each cancellation. The edited session records once.

Read `$p/parse/mixed.trace` for the 424 proposals and
`$p/parse/resize.trace` for the 16 resize proposals. Both use the
[same source generator](corpus.tower) and batch order as the retained
compiler. This mode stops at the binding proof.

## Measure peak host allocations

Pass `--check-peak` after `--compiler`, `--parser` or `--pattern` in a separate build.
For the full generic fixtures, pass it after the target in the
[generic runner](../native_generic/run.sh). Use a new directory per run.

```bash
bash scaffolding/tests/native_generic/run.sh "$n/tower" "$PWD/build/peak-linux" x86_64-pc-linux-gnu --check-peak
bash scaffolding/tests/native_generic/run.sh "$n/tower" "$PWD/build/peak-wasm" wasm32-unknown-unknown --check-peak
```

Wasm needs the WASI SDK 34 `WASI_LIBC` archive. Each `peak_revision` line
compares the host's maximum requested payload during preparation and
publication with the sum of the prior and fresh histories. This includes
scratch retained from earlier edits and both payloads of a moving resize.
It excludes the measurement headers, allocator metadata, page rounding,
stacks, the fixed session handle and the independent oracles. The
checker fails for any excess at or above 90% re-execution. Run the
time check separately without the allocation probe. For the generic
fixtures, use `--check-time` in place of `--check-peak` and a new output
directory. Without either flag the runner completes the differential
checks and reports timing misses in `over_time`. Any nonzero count
fails temporal acceptance, even if the differential checks pass.

The `rot13_unoptimized.sparse.*.trace` cases insert an uppercase letter
before a lowercase run and then undo the edit. The only other uppercase
letters are at the far end of the input. The checker limits the number
of read index chunks examined during the search and verifies that the
final write keeps its occurrence. Quadrupling the lowercase run must
leave both probe counts unchanged.

The `rot13.prefixes.trace` fixture alternates byte-zero splices and
complete input images. It changes a repeated prefix while preserving
the same binary trailer. Check for 117 publications and 11 discarded
previews. The native and Wasm runs should agree on every input length,
including the initial image.

## Compile a token pattern on the generic LLVM host

The Linux x64 [pattern guest](pattern.tower) creates a one-worker compiler
world, reads the entire pattern, invokes the production parser and regex
lowering, then matches the generated lexer table against `12345abc_65`.
Its output is a native `usize` match length or the compiler diagnostic.
The world and the allocator execute inside the instrumented module.

With LLVM 19 and a Release build configured with `TOWER_EXECUTION_TESTS=ON`,
use a new output directory for the initial build.

```bash
n=$PWD/build/native
p=$PWD/build/slice-pattern
cmake --build "$n" --target tower tower-execution-services
bash scaffolding/tests/temporal_slice/build.sh "$p" "$n" --pattern
```

The [linked module entry](../native_generic/linked.tower) instruments the
same optimized bitcode used for the ordinary oracle. The shared checker
compares each edit and restored discard with fresh history. The series
includes insertion, deletion, undo, a repeat, invalid syntax, Unicode and
invalid UTF-8. Read the receipts in `$p/pattern/guest.trace`. Run further
images on the same executable with, for example,
`"$p/pattern/check" --check-time revisions '[0-9]+' '[0-2]+' '[0-9]+'`.

This guest exercises one compiler entry. Use the Foundation guest above
to exercise the compiler with an imported grammar.

## Run locally

The following historical controls use a separate build. Select it with
`--legacy` after both paths in `build.sh` and before the paths in
`sweep.sh`. Only these controls support direct C output.

Use a Release native build with `tower`, the sibling objects and its `share` directory. Each output directory must be new. LLVM 19 tools, clang, lld and GNU time are required.

```bash
t=scaffolding/tests/temporal_slice
n=$PWD/build/native
p=$PWD/build/slice-test
bash "$t/build.sh" "$p" "$n" --legacy
bash "$t/sweep.sh" --legacy "$p" "$n/tower" "$p/numeric" small 64000
bash "$t/sweep.sh" --legacy "$p" "$n/tower" "$p/functions" distinct 100000
bash "$t/operands.sh" "$p" "$n/tower" "$p/operands"
```

### Retired drivers and guests

The legacy recorder remains only for the native object experiments
(`objects.sh`, `compiler-unit.sh` and `paired.sh`) and the drivers that
supply or vary their inputs (`operands.sh`, `held-out.sh`, `online.sh`,
`paths.sh` and `page-filter.sh`). The generic LLVM host does not yet
record native lowering, so these have no replacement.

The remaining legacy drivers and guests were removed on 28 December 2026.
Commit `a189a0b5b` has their last committed versions, for example
`git show a189a0b5b:scaffolding/tests/temporal_slice/words.sh`. The last
legacy versions of `run.sh` and `diagnostics.sh` are at `c36889fe3`.
The current launchers require `--compiler`. The historical invocations
below refer to the retired recorder.

| Removed | Covered | Retained check |
| --- | --- | --- |
| `generate DIR binary displaced` | Two earlier writers displacing a third into slot zero, a lost landing, an occupied landing and a changed comparison byte | [`enum_images`](../native_generic/check.tower) exercises the compiler's four-slot table across a wrap, a miss, restoration and undo |
| Legacy `run.sh` | 321 generated comment and numeric images per family through the refusing recorder | `--compiler` series `messages`, `number-small` and `mixed`, and `sweep.sh` `small` and `distinct` |
| `resize.sh`, `splices.sh`, `prefixes.sh` | Length changes, full images against byte splices, combined edits that move a loop's first mismatch | `resize*` series, `sweep.sh` `resize` and `resize-functions`, and the generic `splice`, `rot13.prefixes` and `source_resize` cases |
| `imports.sh` | Edits to an imported dependency | `alias-producer`, `resize-alias-producer`, `undo-alias-producer` and `sweep.sh` `resize-alias` |
| `composition.sh`, `mixed.sh` | Combined and alternating edit shapes in one session | the `mixed` series |
| Legacy `diagnostics.sh` | A changed diagnostic string with fixed lookups | the `diagnostics` series and the `diagnostic_guest` and `message_guest` decimal sweeps |
| `native.sh` | Native code built from repaired Foundation | `check_messages` and the Foundation differential of every series |
| `words.sh`, `aggregates.sh`, `arrays.sh`, `searches.sh`, `window.sh`, `schedules.sh`, `probes.sh`, `record_guest.sh` and the `word`, `aggregate`, `array`, `wide_array`, `search`, `window`, `probe`, `branch`, `shift`, `signed`, `route`, `later`, `filtered`, `fixed_probe`, `fixed_word` and `zero_exit` guests with `branch_lookup.tower`, `check_binary.tower` and `check_workloads.tower` | Word lanes, aggregate copies, computed indexes, scans, rolling windows, probes and lookups with displaced or moving writers under pattern-specific proofs | the [generic fixtures](../native_generic/run.sh), which repair the same access patterns without refusals |

`sweep.sh --legacy` reports accepted, cancelled and refused proposals separately.
It compares every saved candidate with a fresh uninstrumented process.
Wrong output, a failed oracle, zero publications or **any refusal** fails
the sweep. Exit 3 means some proposals were refused and the saved
samples passed their comparisons. The diagnostic and paired drivers
finish checking those samples and propagate the failure.

The `large` workload reuses one numeric spelling throughout and currently fails this check. The `distinct` workload has the same 24 functions with different literals. The deterministic generator draws eight digits from 2 through 9 to exercise edits away from the leading-zero lexer transition. It never consults replay results.

Set `SLICE_REFUSALS=1` to trace the first failed check for each refused sweep proposal. Reason 0 indicates a local guard. Reasons 1, 2 and 3 indicate a collision, lost writer or changed ordering with the listed peer. For indexed empty-slot checks, the next line gives the recorded and proposed byte offsets, scan, fill region and writer stamp. A zero stamp identifies a read.

To inspect a single edit, use a recorded base and a proposed source and fresh output from the numeric sweep. The HTML links each changed operand to its producer. A failed guard gets its own row.

The last column shows changed operands with their previous and proposed values after byte projection. A rejected edit labels tentative writes as discarded. For an indexed guard the report lists up to sixteen offsets allowed by the local proof before checking other accesses. When two candidate accesses conflict, follow both record links to compare the writer and reader, including a retained peer. Loop bounds and offsets count bytes from the recorded base.

```bash
d=$p/numeric
SLICE_INSPECT="$p/replay.html" "$p/session" "$d/src/0000.tower" "$p/replay.foundation" \
    "$d/out/0000078.tower" "$d/out/0000078.cold"
```

### Inspecting individual calls

Set `SLICE_ACTIVATIONS=1` alongside `SLICE_INSPECT` in the example above.
Open **Dynamic calls** to see distinct invocations, including recursive calls
at the same instruction. Follow a caller number up the stack or a nonzero
dispatch count to the first operation. The link on each operation leads back
to its call. A failed guard links directly to the check that prevented reuse.

The recorder keeps calls that created located rows and their ancestors.
Inputs, constants and output bytes have no call number. Dispatch and
convergence counts belong to the individual call. Store and allocation
counts include its children up to publication, including bulk writes.
On a refused proposal zero dispatches can mean the queue stopped early.
Use `SLICE_REFUSALS=1` with `SLICE_ACTIVATIONS=1` for equivalent caller
information in a sweep. `SLICE_STATS=1` separately samples store locations
using Linux process mappings and counts at most 4,096 words per bulk write.
These optional measurements add recording costs. Neither authorizes reuse.

### Inspecting call storage and blocked moves

Closing the recording stores the function name pointer, parent call
number and counter offset in a fixed header per call. Thirteen unsigned
counters follow in a shared byte array. The low seven bits of each byte
hold data and the high bit indicates that another byte follows. The
inspector decodes one requested call without scanning earlier calls.
Instruction intervals still use the original call numbers. If the buffer
would exceed the 32-bit offset range, cost more than the full records,
or fail to allocate, the session keeps the original records and charges
their full capacity. The recording stack is released before repair.

Set `SLICE_ACTIVATIONS=1 SLICE_AUDIT=1` for the import example below.
Before freeing the recording, the audit compares every header and
counter to its original value in that same session. The reported
`frozen_call_bytes` includes the instruction intervals. The peak during
compression includes both layouts until the comparison finishes.

Run `SLICE_PINNED_REPORT="$p/pinned.html" "$p/session" --check-memory`
to see why a partial read at site 4 prevents the preceding eight-byte
store from moving from offset 24 to 40. The inspector identifies the
original zero fill, recorded and proposed offsets, and a known reader
site when available. If an earlier indexed store in this fill wrote to
the proposed slot, follow the link to that record. The report also
shows whether a later fixed reader pins that earlier store. Missing
evidence alone cannot establish that the slot holds a nonzero value.

## Ownership and measurements

The transform owns the LLVM context and borrows instructions from the linked module. It emits producer IDs in parallel SSA. Each executed call copies argument IDs into the next activation. Phi nodes forward the ID on the incoming edge. A byte starts as a source observation. Guest stores and bulk transfers carry its producer and lane through temporary shadow pages. A load gathers those producers, and arithmetic, checks and output writes acquire ordinary Temporal rows and use edges. Example 78 changes the first digit at byte 98. Its paths include the lexer, semantic numeric conversion and the formatter. By the time of replay all guest stack activations, shadow pages and the allocation map have been released. Names and switch tables borrow the linked module.

The session freezes the remaining scalar rows and forward uses into exact-sized arrays. On Linux x64 each row uses 24 bytes. Below 512 rows and 1,024 uses, a four-byte dependency packs a nine-bit producer, four lane bits, a nine-bit consumer and a ten-bit next link. Below 65,536 rows and 1,048,576 uses, the next layout packs the operand, consumer and next link in 20, 16 and 20 bits. Below 131,072 rows and 262,144 uses, the same seven bytes hold 21, 17 and 18 bits. Both layouts store each dependency contiguously. The little-endian x64 reader masks off the extra byte it fetches from the following record. The last dependency has an initialized padding byte in the spare record. Link rewrites store exactly seven bytes. A remaining trace with fewer than 1,048,576 rows and fewer than 1,048,576 uses stores each dependency in eight bytes. The producer, consumer and next use each occupy 20 bits, with four bits for the projected byte lane. Up to 4,194,303 rows and 16,777,215 uses, larger traces use nine bytes per dependency. An aligned word holds the 26-bit operand, 22-bit consumer and low 16 bits of the next link. The upper eight bits of each link follow the word array in the same allocation. Larger traces keep the 12-byte representation. All five layouts allow fanout planning to reverse the use list. The 32-bit metadata field holds the byte offset for an input or output. Other operations use it to index a shared 24-byte site containing the function name pointer, guard payload, instruction number and operation detail. All four must agree before sharing. A byte packs operand count and scheduling flags. The 16-bit generated helper index reserves zero for scalar execution and 65535 for a group member. If all other indices are used, planning stops and remaining rows retain ordinary scheduling. The accounting includes allocated capacity for this table. The comparison uses `opcode_index_bytes` after recording scratch is trimmed, includes spare capacity, the session, output and any optional read proofs on both sides, and excludes the module, transient candidates and allocator headers. Peak RSS also includes recording and both representations while freezing. A fixed graph can omit reverse unlink fields and mutable control metadata. The result does not measure mutable history in other backends.

The coordinator uses Temporal’s sparse candidate queue with the frozen occurrence ID as priority. Single-input consumers and planned groups have one possible wakeup, so they enter the heap directly. Joins still use the edit table to suppress duplicate wakeups. It follows single-use edges immediately when all other operands are constant. A changed lane wakes only its readers, and equal results stop propagation. Candidates publish only after the queue drains. Refusal and cancellation leave the accepted bytes and row values untouched. The timer includes the equal-length byte scan, candidate output copy, dispatches and publication. It excludes trace construction, file I/O, HTML rendering, fresh processes and candidate disposal. Queue pops and executed operations are reported separately.

## Boundaries

By default the entry file supplies the editable bytes. The multi-file mode
also tracks named imports, as in the alias example below. Options,
environment, target and resources stay fixed. The experiment checks
Foundation, direct C emission or verified object reuse. It does not replay
foreign LLVM object generation, linking, file metadata, diagnostic side
effects or arbitrary host callbacks. A worker launch is forbidden. A single
frozen history refuses length changes, unsupported scalar operations,
changed branch destinations, changes of selected arm without retained
producers and most address changes. This experimental link assumes the
recorded host interfaces and has no general proof of completeness for
indirect calls or external memory effects. Always verify against fresh
execution.

## Reading a tracked array

With `SLICE_ARRAY_READS=1`, a 32-bit integer load may select a different
element from a tracked allocation of two through 62 words. The index
and all candidate producers fit in 63 operands. Two bits of the flags
byte identify chains and groups. The other six encode counts through
62 directly. The value 63 indicates that the next row's starting edge
minus this row's starting edge gives the count. The row remains 24 bytes
on Linux x64.
Every use of the address must be a 32-bit load. Each load records the
producers reaching it at that instant, including after an overwrite.
Each word needs all four consecutive low lanes of a single producer.
A missing or mixed writer keeps the original address guard. Replay uses
the recorded values and rejects misaligned or out-of-range byte offsets.

Only the selected producer and the index wake the load. A change to an
equal-valued element changes the subscription on publication. The inspector
links each executed read to the selected producer. Run `arrays.sh` for
a dependent pair of reads and a later overwrite, and `--check-memory`
for a page crossing, partial writes, free, cancellation and invalid offsets.

## Searching copied tables

Set `SLICE_SEARCH=1` for serial guests with fully defined copied word
tables. The transform recognizes the unsigned upper-bound loop by its
LLVM operations, backedge and escaping result. One row depends on the
key. Replay runs the original interval arithmetic over an owned copy,
so it may take a different number of iterations. A later indexed read
can use the same snapshot. An out-of-range or unaligned offset refuses
the proposal.

At recording time a contiguous bulk write starts or extends a prefix
of a tracked allocation. A resize preserves at most the surviving prefix.
Every candidate snapshot must be within that prefix, at most 4096 words
and free of input-dependent byte bindings. The recorder observes the
whole range for conflicts with earlier movable stores. It shares equal
snapshots by contents and charges them to retained bytes. Bulk copying
alone cannot prove that the source had no uninitialized padding. Use this
option only for guests meeting that precondition.

Run `bash scaffolding/tests/temporal_slice/searches.sh PRIVATE NATIVE NEW`
with the private build, native build and a new result directory. The test
covers two dependent searches, duplicate values, a dependent array read,
a disabled control, cancellation and undo. Open `NEW/search.html` to
inspect which operations replayed.

## Switching between two recorded stores

`words.sh` uses the compiler recording transform on a second Tower guest. The guest allocates an array, stores two 64-bit words, reads through a third index and writes a four-field struct. The second field uses a conditional mask. The transform retains both literal integer arms of an LLVM select and subscribes the result to its condition. Open `words/select.html` for the arm change. The guest gets five binary bytes from a file. A native copy supplies independent results for all 2,048 inputs. The driver also checks undo, cancellation and repeat. Open `words/switch.html` to see a writer change that leaves all 32 output bytes intact. The negative control must refuse this edit when writer selection is disabled.

Enable `SLICE_INDEXED=1 SLICE_REBIND=1 SLICE_LIVE_ARMS=1` for this experiment. An eligible read retains two full-width writers from one zero fill, their current address producers, and its own address producer. The address check must find exactly one writer. A partial overwrite, reset or different base disqualifies a writer at record time. The frozen graph has both value edges. Only its active edge schedules the read. A new selection always schedules it too. Updating the selector is part of publishing the candidate even if the word is unchanged. The `--check-memory` test checks that the displaced writer stops waking the read. The option is off by default. It adds work and did not increase the verified compiler sweep count.

The session frees its mutable recorder after freezing. A temporary empty order map supplies the identity order to the common priority queue during a proposal. Retained bytes include the recorder before freezing and the generated helper directory afterward. Recording scratch, per-proposal scratch and generated machine code are measured separately from retained history.

## Indexed memory and loop visits

### A store moves away from an indexed read

An indexed read that observed zero can move to a store's old slot when
that store has moved away. The recorder requires the same fill and the
same whole-word writer up to the read. A single intervening byte write
breaks the proof. The recorder adds the slot to the read's existing
permission bitmap. A fixed read can pin a store before or after this
point. Once all observations are known, the recorder removes borrowed
slots whose writers cannot move. Store destinations keep their original restrictions.
After propagation the session checks the final addresses of every
earlier writer against that read, including changes to the writer alone.
The inspector links the vacated word to the recorded store.

Run `"$p/session" --check-memory` to check simultaneous moves, an
unchanged reader, partial and complete overwrites, a second zero fill,
fixed readers on either side of the indexed read and allocation reuse.
For an independent native comparison
use the ordinary heap-backed word guest with a fresh output directory.

```bash
guest=word_guest corpus=vacancies bash -c '
    source "$0"
    export SLICE_LIVE_ARMS=1
    SLICE_INSPECT="$d/vacated.html" ./session 0000.bin initial.out 0001.bin 0001.cold > inspect.log
    cmp initial.out 0000.cold
    grep -qF "vacated this slot" vacated.html
    BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > replay.log
    cmp initial.out 0000.cold
    grep -Fx "proposals=2715 accepted=2528 cancelled=187 refused=0 noops=188 changed=2527" replay.log
' "$t/record_guest.sh" "$p" "$n" "$p/vacancies-run"
```

### Indexed accesses and scans

`SLICE_INDEXED=1` allows an aligned 64-bit access through a single-use pointer to move within one observed zero fill. Each fill has a fresh identity. During recording, a sparse page directory tracks reaching stores and later reads. Partial overwrites invalidate a whole slot. The recorder intersects the allowed destinations with those still untouched at each dependent load. Before publishing, the session checks both changed and unchanged addresses against the final candidate. A read must follow its original writer or continue to see a zero slot. A proved zero read can vacate its slot for an earlier moving store when the final addresses differ. A collision, another fixed reader, or a change to the writer seen by a read can block the move. Equal data alone never authorize a change of producer.

With `SLICE_SCANS=1` as well, the transform recognizes a counted 64-bit array scan whose zero edge goes straight to the latch. The index has no uses outside the address and loop recurrence. The loaded value can escape the header only through the nonzero edge. The recorder tracks consecutive visits, owner and bound addresses and reads of the array. A store may move a nonempty visit into a neighboring empty slot only if the loop reaches the next header, the original order of nonempty visits is preserved and the other access checks succeed. The body then sees the same value via the same producer. This is a restricted form of loop repair. It does not handle a new live element, reordering of live elements or a change in the number of probes.

With `SLICE_COMMUTE=1` a counted scan may also exchange nonempty visits.
The transform first checks the nonempty path for calls, allocations and
unsupported stores. Recording requires exactly one empty probe and one
nonzero constant store at the same offset in a separate destination array.
The recorder checks up to 64 other reads per visit for overlap. Across
the group it keeps the earliest read in the destination array and the
end of the writable prefix, including each original store and all slots
its mask permits. A later store reaching an earlier read, or a later
read reaching an earlier store, ends the group. A read starting exactly
at the end of the prefix is disjoint. A second empty probe or an
unconfirmed return also ends the group.
Only the relative order inside such a group can change. The usual
zero-fill, collision, reader and writer checks still apply to both arrays.
The private harness enables this option explicitly in the call regression.

With `SLICE_PROBE_GROUPS=1` and `SLICE_COMMUTE=1`, a visit can first
probe occupied words of the same array. The recorder remembers which
slots the visit read and where earlier visits wrote. When both source
positions have proofs from one zero fill, both can move. The final
address check preserves the relative order of all such dependent visits
in the group. Unrelated visits may cross them. A missing source proof
or a different fill keeps the affected positions pinned. This
extension is disabled when rebinding is enabled. The slot map and read
set are recording scratch. By default, an order flag keeps the
participating visits in sequence. Add `SLICE_VISIT_PAIRS=1` to keep
only the direct writer dependencies within each group. The recorder
stores the row IDs at the reader. Once the proposal queue drains,
the final address check rejects a writer crossing its reader, even
when the reader stayed put. Other visits can cross if they also pass
the address, lifetime and collision checks. The inspector links each
**Must follow** entry to its writer. Run `--check-memory` for allowed crossings, reversed
dependencies, destination collisions and cancelled proposals. Set
`SLICE_ORDERED_REPORT` and `SLICE_REVERSED_REPORT` to separate HTML file
paths to inspect the accepted move and the reversed pair. Run
`compiler-unit.sh` for native compiler relinking and execution.

These features default to off. The transform uses the guest instructions and recorded memory effects. It has no rules keyed to compiler function names, source spellings, hashes or particular slot numbers. `SLICE_READERS=1` prints blocked stores and recorded visit intervals. The guest's memory is no longer present during repair.

With `SLICE_NULL_EXITS=1` and indexed memory enabled, the transform
recognizes an indexed load followed by a null test whose empty edge
returns a constant null through a phi. The empty test may also select
zero and pass it through an integer phi before the exit test. The
transform checks that the load and comparison have no other users,
that the select feeds only that phi and that control reaches the phi
directly. The function must have a single pointer return, no stores
or allocations and no calls on returning paths. When a fixed probe
reads a nonzero constant from a movable writer, the recorder defers
distinct observations in a vector. Repeated reads share an entry.
Each entry holds the writer, site, instruction plan and the live
inputs needed to check a continuation. If growth fails, the read
uses ordinary tracking. The table is released when recording closes.
The recorder checks the result on
return. If the result is an invariant null, vacating
the slot can end the search early. Earlier writers lose permission
to take the slot. Another reader, a non-null return, a dynamic result
or an unfinished call still pins the writer. This option is experimental.

To sweep a decimal field in a private copy of an existing source, use
the following command from the repository root. Set the paths from
the build instructions above.

```bash
SLICE_PAGE_FILTER=1 SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_COMMUTE=1 \
SLICE_PROBES=1 SLICE_RESTART=1 SLICE_SKIP_PREFIX=1 SLICE_EARLY_EXIT=1 \
SLICE_PREFIXES=1 SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 \
SLICE_NULL_EXITS=1 bash "$t/sweep.sh" --legacy "$p" "$n/tower" "$p/bounds" \
    decimal 600 scaffolding/compiler/utf8.tower 55296 55400
```

This test replaces every matching run of decimal digits in the original
bytes, including matches in comments or strings. The replacements have
the same width, start at 55400 and advance by one per proposal. The
session always uses the original offsets, even after cancellation. The
source must be self-contained and remain valid under the substitutions.
The original value counts as a proposal if it falls inside the range.
The independent compiler checks both published and cancelled repairs.

`operands.sh` generates 321 source files in each of six shapes using Foundation syntax. It runs the ordinary compiler for every source and compares the experimental output on every supported edit, including cancelled candidates. The script checks the memory callbacks on 8,192 binary proposals, then requires one specific change in a function with a caller to reuse a visit. It also measures all six shapes starting at revision zero, then runs all 321 inputs from each of eight further starting points for four shapes. The full matrix includes refusals. Only its measurement calls set `SLICE_COVERAGE=1`, which assigns a separate exit code 3 to a completed comparison with refusals and at least one verified changed result. Missing inputs, wrong answers, failed guards in the mandatory regression, and zero changed results in a partial comparison remain failures.

For a single required edit after the matrix, open the generated HTML and
find “Reused loop visit” to inspect the changed slot and its operands.
The scan number identifies one traversal within this recording. Its
half-open byte range is relative to the original table base. A destination
inside the range must still pass the read, writer and ordering checks.
A second traversal of the same address keeps the first visit's stamp.
With `SLICE_READERS=1`, match the report to the `visit=` row and the
`n=` scan number in the recording log.

```bash
d=$p/operands/call
SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_REQUIRE_VISIT=1 SLICE_INSPECT="$p/visit.html" \
    "$p/session" "$d/0001.tower" "$p/visit.foundation" "$d/0002.tower" "$d/0002.cold"
```

## Generated blocks

At freeze time the session collects eligible single-use chains with a ready first instruction and constant side operands on later instructions. It compiles each distinct sequence of typed operations once with LLVM MCJIT. The caller passes current inputs, side operands, old values and private result slots. Each instruction tests its result against the last accepted value before entering its successor. The return count tells the coordinator which values to publish into the candidate overlay. One chain can contain up to sixteen instructions. The check-memory fixture records and replays a twelve-operation value-preserving chain, while the ordinary compiler samples also exercise shorter chains.

An integer select can follow its predicate in the same helper when both arms are immutable. Both words come from the occurrence at invocation. Memory choices retain their distinct writer checks. Logical shifts require a constant count less than the operand width. Unsigned division and remainder require a nonzero constant divisor representable at that width. All other cases retain checked scalar evaluation. The memory harness checks planner exclusions and a comparison, select, two shifts and twelve XORs in one helper across 2,048 edits including cancellation and convergence.

Each of the two side operands has a separate region of `RepairWidth`
words. At width 16 the second arm of select 0 occupies word 16. The
first operand of operation 8 occupies word 8. A checked table operation
uses the same layout for its immutable data pointer and its length.

Generated chains check signed and unsigned no-wrap addition, subtraction,
multiplication, left shift and truncation. They compare the full result with the
extended wrapped result at twice the input width. Exact signed or unsigned
division and right shifts reconstruct the input by multiplication or left
shift and reject a mismatch. Zero extension can
check a nonnegative source and disjoint OR checks for overlapping bits.
These checks precede convergence. A failure returns the offending index
and wrapped candidate without publishing any part of the proposal.
A chain uses the occurrence
IDs collected during argument setup to apply intermediate results and
resumes ordinary scheduling at its boundary.

A fanout helper can start with a one-byte load, a supported integer
operation or an integer select with constant arms. A checked producer
refuses before any user runs. The parallel users must still be free of
checks because another ready operation can precede them. A select can also
consume the shared input alongside arithmetic and comparisons. Its two
arm values are arguments from the recorded occurrence. Live arms and
memory choices still use ordinary scheduling. The helper checks the
producer for convergence before running its users and preserves every
occurrence ID. Two 4,096-proposal tests cover a select in a 16-operation
group and a select feeding 14 users after a two-input mask. Both audit
intermediate values, a later join, cancellation and convergence.

Run `SLICE_CHECKED_REPORT="$p/checked.html" "$p/session" --check-memory`
to save an inspector example of unsigned subtraction underflow. The test
compares 22,528 proposals across 22 chains and 22 groups with
scalar evaluation.
It checks dispatch order, refusal location, tentative value and output.

Signed division and remainder require a fixed nonzero divisor in the
generated block. A divisor of -1 stays on the scalar path so that the
minimum signed integer can be rejected before evaluation. Arithmetic
right shifts require a fixed count below the integer width. The memory
checks include every pair of signed byte operands and all eight valid
shift counts for each byte, plus 64-bit boundary cases.

The signed guest returns four fields in one struct. The driver checks
2,048 binary inputs and 2,715 proposals with both scalar and generated
execution, including cancellations, undo and unchanged input. Run in
a fresh directory after building the session and setting t, n and p as
above. The subshell uses the existing Linux guest link and corpus setup.

```bash
"$n/tower" "$t/check_binary.tower" --library --jobs 1 --emit object -o "$p/check_binary.o"
clang -fuse-ld=lld "$p/check_binary.o" "$n/"{runtime-allocate,runtime-trap}.o "$p/memory.o" -o "$p/check_binary"
guest=signed_guest corpus=words bash -c '
    source "$(dirname "$0")/record_guest.sh"
    "$p/check_binary" signed
' "$t/record_guest.sh" "$p" "$n" "$p/signed"
```

Set `SLICE_LLVM=/path/to/chains.ll` for the generated module or `SLICE_AUDIT=1` to check each executed intermediate value against the scalar evaluator. `SLICE_SCALAR=1` keeps direct traversal and disables code generation. The retained history count includes the chain directory. Generated code and LLVM's own heap are separate from this count and contribute to process RSS. Generation time is reported separately.

Enable `SLICE_GROUPS=1` to compile two through sixteen independent operations on one changed word together. Eligible operations include integer comparisons, conversions, add, subtract, multiply and bitwise logic. A binary operation needs a constant second input on either side. When an eligible producer fits in the sixteen slots and is free of other helpers, the group starts there and exits early on an unchanged result. Otherwise it starts at the earliest consumer. Both cases keep results available for intervening joins. Each result has its own subscribers and convergence check. The report counts grouped calls and operations separately. Single-step and verbose modes disable grouping. The `--check-memory` test exercises six operations with and without a leading load, a join, both operand orders, signed and unsigned comparisons, wrapping arithmetic, cancellation and repeats over 4,096 proposals per mode.

```bash
SLICE_GROUPS=1 bash "$t/operands.sh" "$p" "$n/tower" "$p/grouped"
SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_AUDIT=1 SLICE_GROUPS=1 \
    bash "$t/sweep.sh" --legacy "$p" "$n/tower" "$p/grouped-functions" distinct 100000
```

The fixtures test repeatable workloads under the serial Linux ABI. A sweep is a comparison of the supported portion of the edit space. Measure the refusal rate before interpreting latency. For example, in the initial distinct-literal run only 191 of 100000 proposals reached an output, including 19 cancelled candidates.

## Resuming a linear probe

With `SLICE_PROBES=1`, the transform recognizes a single-block loop that tests a 64-bit word for zero and increments its index modulo a fixed capacity. The induction variable is private to the loop. The final byte offset may escape. The guard stores the capacity, original starting slot and number of recorded visits. After one or more occupied slots it admits a new start only inside the original circular interval, including its empty endpoint. For an immediately empty slot the guard forwards the new remainder to ordinary address checks. Loaded words and their branch checks remain active, so a newly empty slot can still stop replay. Repeated publications never move the bounds of the proof.

`probes.sh` starts at slot 5 in a seven-element array, crosses slot 0 and stops at slot 2. It checks the result and a separate edited output byte against fresh executions. It also checks cancellation, undo, the original unoptimized refusal and four proposals that must still fail. The mode is opt-in because it adds one guard per eligible probe and can constrain relocation of longer probes.

With `SLICE_PROBES=1 SLICE_INDEXED=1 SLICE_RESTART=1`, a start outside the original interval can move directly to another proven empty slot. The exit depends on the new start and the recorded last remainder. Earlier visits retain their original checks. A separate candidate-wide check rejects a simultaneous store into that slot. The probe guest uses seven slots in a zeroed allocation of sixteen words. The tests compare individual moves, a conflicting pair, cancellation, undo, and the unchanged repeat with ordinary executions.

## Aggregates and output dependencies

`aggregates.sh` grows an array of nested records from three to six entries. It passes records by value, copies an embedded array and carries a changing scalar through a loop phi. Each of 2,048 inputs has a fresh native oracle for the complete 288-byte result. The batch includes cancellation, undo and repeats. Both modes run with `SLICE_AUDIT=1`, which checks every retained output occurrence against its original offset, source projection, candidate value and change flag.

With `SLICE_BATCH_WRITES=1`, changed edges to terminal single-source bytes are collected during propagation. The session drains them in recorded order after computation. This avoids heap scheduling while retaining a separate edit and dispatch entry for every changed byte. Verbose and single-step runs use ordinary scheduling. Timing varies by workload, so batching is optional.

Open `aggregates/aggregate.html` to inspect the recording and follow the links between retained values and changed operations. Memory by component shows row storage, edge storage and other retained data. The complete dependency table is limited to 4,096 occurrences per standalone report. Larger traces show all affected operations and their direct inputs, including unchanged values reused from earlier work. Click an operation to see its operands and follow the activity link to return. Memory totals include the entire trace.

## Executable C results

Foundation remains the default. For a second compiler output, run the same generator and replay engine with direct Tower C emission.

```bash
SLICE_EMIT=c SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 \
    SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 \
    bash "$t/sweep.sh" --legacy "$p" "$n/tower" "$p/c-functions" distinct 100000
```

For every successful candidate, including cancellations, the harness compares the full repaired C file to a fresh `tower --jobs 1 --emit c --no-optimize` result. It compiles the repaired C with Clang and compares the program's stdout with a fresh Tower interpreter run. These verification processes run outside the replay timer. The test programs are generated locally and take no input.

Optimized C and bytecode currently round-trip through an external LLVM backend. Producer IDs do not follow that replacement graph. A changed constant in the source can leave stale output through this path. The session selects `--no-optimize` for C and rejects unsupported emit modes. Keep the fresh-output and execution checks when extending the boundary.

## Moving the first unequal byte

Run `bash "$t/prefixes.sh" "$p" "$n/tower" "$p/prefixes"` to compare the original branch guard with `SLICE_PREFIXES=1`. The test edits two functions independently, then together, including cancellation and undo. Both combined inputs require comparing additional bytes before leaving the loop.

The transform recognizes a pair of adjacent byte loads followed by an equality test and a zero-terminated comparison loop. The mismatch edges must share an exit with no phi, and the loop index, byte values and tests must have no escaping uses. When the initial comparison failed, the recorder can retain up to four byte pairs in one eight-operand guard. It needs consecutive source producers within a tracked allocation on each side. It registers the extra reads with the memory tracker and never dereferences additional guest addresses. Repair stops at the first different byte. Equal zero bytes or exhaustion of the retained pairs require a new recording. A comparison that originally matched keeps its ordinary guard.

## Combining independent edits

After the 100,000-proposal distinct sweep above, run

```bash
bash "$t/composition.sh" "$p" "$n/tower" "$p/c-functions" "$p/combinations"
```

The Tower generator takes the single-function changes that survived the sweep and samples them without replacement by function within each revision. It writes 128 unique programs for each of 2, 3, 4, 6, 8, 12, 16 and 24 changed functions relative to the original. The number of changes between consecutive revisions can differ. All 1,024 programs are fixed before recording starts. Each must match a fresh full C emission. A refusal fails the test. Including the original, cancellations, repeats and undo, the session checks 1,359 proposals. This measures composition of supported changes. Use the sweep refusal counts separately to assess coverage of arbitrary literals.

## Computed integer selects

With `SLICE_LIVE_ARMS=1`, the LLVM transform passes producer IDs for the two computed arms of an integer select up to 64 bits wide. A literal may supply one arm. The callback reads recorded values through the IDs and never evaluates an untaken guest instruction. Missing producers keep the original guard. A change to the condition wakes the select even when both values match. Changes to an inactive arm stay local until it becomes active. Generated select helpers still require two immutable arms. This experiment assumes defined recorded integer values.

The third and fourth fields of the word guest cover a pair of live producers and a literal paired with a live producer. The two controls in `words.sh` isolate writer selection and computed selection. The decimal group in `operands.sh` includes zero and one inside each eight-digit literal's alphabet. The first digit is nonzero. Both modes run the same 321 sources from each of five base recordings.

## Reusing multiple execution histories

Run `bash "$t/paths.sh" "$p" "$p/operands/decimal" "$p/paths" wide` after the operand corpus. Omit `wide` for the one- and five-recording checks. Use a fresh output directory.

With `SLICE_PATHS=N` the first N argument pairs are recording inputs and guest output destinations. The remaining pairs are proposals and fresh reference files. N ranges from one to 96. Use one program, target, resource set and execution environment with a serial guest that supports repeated invocation. This mode does not support sweep, single-step, trace, inspector or LLVM dump options.

Each recording owns its values, queue topology, proofs and generated code. Try the last accepted history first, then the rest in circular order. An incompatible length or failed guard can advance to another history. The first successful repair must match the fresh result or the run fails. Only a verified, uncancelled proposal advances the active history. No compiler stage runs during that search. Each recording retains private write IDs. The log separates writes relative to that recording from bytes visibly different from the last accepted output. It does not establish identity across histories.

The wide comparison excludes all sixteen recording inputs from every run. The test measures total repair time including unsuccessful paths, output comparison with the prior revision and publication. It excludes fresh reference I/O, the separate attribution audit and recording. Each recording adds startup cost and retained memory, even if never selected. A proposal incompatible with every history is still a refusal.

## Recording on refusal

Run `bash "$t/held-out.sh" "$p" "$n/tower" "$p/operands/decimal" "$p/held-out"` after the operand corpus. An optional fifth argument supplies a previously generated directory of 2,048 held-out sources and matching fresh Foundation outputs. The test compares recording the first sixteen inputs with recording on refusal. Both use the same held-out sequence. The generator checks eight-digit decimal changes to one assignment. These are separate sources from the first 321 decimal examples.

With `SLICE_TRAIN=M`, `SLICE_PATHS=N` and `SLICE_LEARN_DIR` pointing to a fresh directory, the first M argument pairs are source and fresh reference files. Supply at least N such pairs. The first source is recorded. For each subsequent source the runtime tries the existing traces without publishing. A refusal across all traces triggers another recording. A reference mismatch fails the run. Selection stops when N recordings exist or the prefix is exhausted. Guest outputs go to the specified directory. No selection input contributes to the reported evaluation totals, including unused samples after the cap is reached.

The remainder of the argument list is replay-only. In the log, evaluation starts at the `paths=` line. The test lists gains and losses by one-based position in that sequence. This policy uses only Temporal's ordinary repair result. It has no knowledge of the compiler's parser, semantic tables, names or source syntax. It can still spend substantial time recording new histories and trying incompatible ones.

### Rejecting incompatible histories early

In multi-history mode set `SLICE_FILTER=1` to remember the last failed
guard on each history. The runtime follows its operand edges back to the
inputs and retains a postorder list of at most 256 row IDs with a traversal
depth limit of 128. It reads the current recording on every check. The
list contains no cached candidate values. Re-evaluation uses a private
overlay, the ordinary lane projections, select arms and scalar and guard
semantics. A failed guard skips this history. All other outcomes fall
through to the usual repair, including unsupported producers and excessive
depth. Address conflicts between two accesses never seed a plan.

`SLICE_FILTER_AUDIT=1` with filtering enabled also runs ordinary repair
on each predicted refusal and fails if it succeeds. The extra attempts do
not update the plans. `held-out.sh` runs both modes and compares captures,
selected paths, cancellations, visible byte counts and write counts against
ordinary replay. Each accepted result is separately compared to fresh
compiler output. The summary counts ordinary dispatches in `ops` and
additional filter evaluations in `evaluated`. Both exclude the training
prefix. The timed search includes planning. `final_retained` includes plan
structures and allocated row capacity after evaluation, excluding JIT code
and temporary overlays as for the other history measurements.

Set `SLICE_EXTENDED=1` for an additional held-out comparison using all
321 training sources and a limit of 64 histories. This checks that at
least 2046 unseen edits succeed, no previously accepted edit regresses
and the audited and filtered results agree. It also checks uniqueness
across the whole corpus before training.

### Growing the history set during edits

Run `bash "$t/online.sh" "$p" "$p/operands/decimal" "$p/online" "$p/held-out/fresh"`
using the generated directories above. Omit the last argument for just
the cancellation, undo, exhausted budget and reference mismatch cases.
The long run starts from one recorded input and processes the other
2048 sources twice. The second pass must use existing histories on every
edit. It measures reuse on previously encountered inputs. The separate
held-out test keeps its history set fixed during evaluation.

Set `SLICE_ONLINE=1` with `SLICE_TRAIN`, `SLICE_LEARN_DIR` and
`SLICE_PATHS` for this policy. The initial sample count can be smaller
than the history budget. Only after every history refuses a committed
edit can the runtime invoke the whole instrumented guest again. The
new output must pass its reference check before becoming current. A
cancelled miss consumes no history. A failed comparison terminates the
session. At capacity a miss remains unresolved. Each history handles
one input length, so changing length may require a recording. The host
still needs a valid source and a fresh output file for every proposal.

`accepted` counts successful repairs. `refused` includes all failed
searches, even those subsequently recorded or cancelled. `unresolved`
counts the committed edits left over. `recording_ns` includes guest
execution, freezing, helper generation and reference validation for the
additional recordings. Initial recording is separate. `total_ns` still
measures the searches and publication, excluding recording and file I/O.

For an in-process control run
`bash "$t/ordinary.sh" "$p" "$n" "$p/held-out/fresh" "$p/ordinary"`.
This uses the same compiler module before instrumentation and the same
LLVM object emission options. It invokes the full serial compiler driver
2048 times and compares every result against the fresh files. Its timing
includes guest input and output file operations and excludes reference
validation. Warm repair timing uses in-memory inputs and outputs. Compare
these as two workload measurements with different I/O costs.

Set `SLICE_ORDINARY="$n/tower"` when running `online.sh` to include
function bodies, calls and multiple print statements. That sequence
changes source and result lengths and returns to the initial assignment.
The last ten proposals must find existing histories.

With online recording, `SLICE_RECYCLE=1` can reuse a slot when the
history set fills. Choose in circular order, skipping the active slot
and the first accepted edit's undo slot. If all slots are protected,
the miss remains unresolved. A replacement is recorded in a temporary
frame and checked before swapping ownership. The old JIT, graph,
proofs and guard list are released when the temporary frame returns.
Peak memory can include one additional recording. Capture filenames
identify slots and can be overwritten. A new recording starts a new
write identity domain even when the slot number repeats. Small budgets
can cause repeated full recordings. The optional mixed test also runs
a four-slot stress sequence with cancellation and undo.

### Recording cost and history replacement

Set `SLICE_INLINE=1` on the `--legacy` build to inline checks for missing producers
at scalar and guard sites. The worker sentinel still calls the host even
with a zero argument. The build keeps the regular runtime object for
separately linked guests. Inlining makes the compiler object larger and
increases build time. Compare guest recording time on the same source
with the unmodified build. The emitted repair helpers are independent
of this choice.

Generated chains can cross a single-use edge into a one-byte load from
any of eight byte positions. The helper compares the observed byte before
entering the load. An edit changing only other bytes still updates the
producer. It leaves the load and its users untouched. The memory check
compares each executed step with scalar evaluation over 1024 proposals
per byte position.

Run `bash "$t/mixed.sh" "$p" "$p/operands" "$p/mixed"` for an alternating
1283-edit session with a 64-history budget. Repeat in a new directory
with `SLICE_FREQUENCY=1` to favor histories that repaired recent edits.
Each successful committed proposal adds eight points to the selected
history. Scores halve every 64 proposals at this budget. This gives a
single hit a nonzero score through three halvings. New recordings start
at zero. Equal scores follow the circular order. Active and undo slots
are excluded in both modes. An artificially injected cancellation, repeat
or undo adds no points. Use the reported recording count and total time
alongside replay time to assess the cost of eviction.

### Repairing changed probe exits

With `SLICE_PROBES=1`, add `SLICE_SKIP_PREFIX=1` to check each
nonterminal predicate against the candidate starting position. A visit
before the new start can no longer determine the result. The predicate
and the start both remain dependencies. Returning to that slot therefore
rechecks the branch even if the predicate hasn't changed. The inspector
labels skipped slots and explains a refusal on a newly reachable slot.

Set `SLICE_EARLY_EXIT=1` with probes enabled to also select an earlier
exit within the retained sequence. A one-based slot number flows between
dynamic tests, with zero meaning no earlier exit. The first reachable
empty slot wins. Its byte offset feeds users after the loop. The recorded
address computation still feeds each original load. The transform only
recognizes the single-block, side-effect-free linear probe described
above. Terminal loads, address proofs, alias checks and guard failures
still apply. By default an occupied terminal stops replay. The
inspector shows which slot won and the byte offset it selected.

The `probes.sh` suite compares 2048 binary edits with and without
prefix skipping. It separately exercises two changing occupied slots,
wraparound, a restart outside the interval, cancellation, undo, repeat
and collisions with a moved store. Rebuild both the transform and the
runtime together to use the new exit callback.

When an earlier empty slot wins, the recorded terminal can become
occupied. Its predicate stays attached to the selected exit so that
removing the earlier exit rechecks the terminal even when the load
itself did not change. A missing exit refuses replay. See terminal.html
and restore.log from probes.sh. Address and alias checks remain active.

With `SLICE_EXTEND=1` and the preceding options enabled, a changing
terminal can continue one slot past the recorded loop, including across
wraparound. The guard also supports restarting at another proven empty
slot. It retains a mask of words from the same zero fill, the original
interval, and the addresses of earlier movable stores. The original
loads stay at their recorded offsets. Only the result after the loop
can select a different offset. A store entering the selected word
refuses repair even if no branch predicate changed. The proof requires
a fixed modulus of at most 64 and at most 59 earlier writers in that
region. Unsupported cases keep the existing guards. See extend.html,
outside.html and blocked.log from probes.sh.

With `SLICE_WALK=1` as well, the loop may pass an earlier store whose
destination moved if it wrote a full, invariant nonzero word. Every such
offset is an operand. The walk stops at the first proven hole and refuses
at an unknown slot, a possible zero, or after one circuit. The new index
still goes through the ordinary checks on downstream loads and stores.
No guest pointer is dereferenced during the walk. Run `session --check-memory`
for the disabled control, the wraparound case, variable and zero values,
and an intervening partial overwrite. `generate DIR binary walk` creates
2,048 input files for the ordinary and instrumented probe guests.

### Avoiding lookups on untracked loads and stores

Set `SLICE_PAGE_FILTER=1` when running the session. During recording, a
32 KiB byte array tracks which 512-byte pages may have a producer or a
watched read. Registering a 4 KiB watch marks all eight subpages. Bits
only accumulate until the recording ends. A hash collision triggers
the usual lookup. Loads and stores spanning two pages take the full path.

Fixed stores without a producer can skip clearing absent bindings and
skip invalidation on pages without watches, zero fills or scan headers.
A third bit in each byte covers the latter two kinds of evidence. A scan
tags both ends of its owner and limit fields because unaligned fields
can extend onto another page outside the watched array.
The recorder frees the array before retaining the history.

Run `bash "$t/page-filter.sh" "$p" "$decimal" "$fresh" "$out"` with
the decimal and held-out directories used by online.sh. Choose an empty
output path. Compare recording_ns and total_ns separately. The script
checks both memory tests, every path decision and every captured output
across the two runs. Use the same CPU affinity for both runs and repeat
before drawing conclusions about small timing differences.

### Accounting for history replacement

Set `SLICE_MIXED_PATHS=72` or `SLICE_MIXED_PATHS=96` on mixed.sh to
compare different history counts with the default of 64. A count
limits the number of histories. It does not guarantee a byte budget.
Compare the printed recording and repair times with the retained bytes
and maximum resident set size in the time file.

The retention tool reads a completed online run with guard plans. It
reconstructs the resident histories from each capture and replacement
and checks the final total against the runtime. The initial figure sums
the first occupants. The final and peak figures cover resident history
bytes after each installation. These three figures exclude guard plans.
The runtime reports plan bytes separately and includes them in
`final_retained`. Peak RSS also covers temporary recording memory, the
guest and its generated machine code. The recycling and mixed tests
invoke the checker built with `--legacy`.

Once recording and helper generation finish, the session trims unused
capacity in the table of blocked destinations, instruction sites and
generated entries. The rows keep indices into these tables. The session
prints `released_table_bytes` when it releases space. Frozen bytes already
include the savings. If shrinking an allocation fails, the session keeps
the old table and counts its full capacity. The memory meters count
retained storage in the session, separate from process peak RSS.

### Sharing immutable literals

During recording the session keeps a 16 KiB table of constant occurrence
IDs. Only an operand without a live producer can use it. A hit must match
the complete word. The consumer still records its own edge, lane and
operation type. Equal words from different live producers retain distinct
identities and can change independently. A hash collision can cause another
constant row to be recorded. The table is freed when recording closes.

The inspector's memory view reports reused literals and the corresponding
bytes of occurrence rows avoided. Both sides of the freezing comparison
already share literals. To measure the incremental saving, compare frozen
bytes with the previous runtime on the same input and budget. Occurrence
numbers are local to one recording. Use output bytes, operation counts,
write counts and path decisions when comparing two builds.

### Edits that change source length

Run `bash scaffolding/tests/temporal_slice/resize.sh BUILD TOWER OUT`
with a private `--legacy` build, an ordinary compiler and a new
directory. The generator varies the first literal from five to eight
digits in 1,024 programs, moving two subsequent statements. Each file
is compiled independently to Foundation. The recorded compiler sees
the first file and two passes over the other 1,023 files. A cancellation
is followed by a repeat of the accepted source. Undo revisits the first
edit. Every successful repair and new recording must match the ordinary
compiler byte for byte. The second pass must need zero new recordings.

The script enables SLICE_RECENT_LENGTH. On length changes the runtime
tries the last published slot for that length first. Undo tries the
pinned slot first. A 64-byte table stores one-based slot numbers and
can collide. A replaced slot is also possible. All candidates still
need matching input length and must pass the regular dependency checks.
The circular search visits every remaining slot on failure. A cancelled
proposal cannot update the hint. Use SLICE_FILTER_AUDIT=1 to replay even
the histories predicted to fail by the guard filter.

A new length still needs a recording. Length and the trailing sentinel
are fixed within one recording. Report recording time separately from
replay time. The latter includes failed searches and publication but
excludes file reads and oracle comparisons. The table belongs to the
session controller and is outside the frozen history totals.

### Source edits in a compiler session

With SLICE_PATHS set, SLICE_SPLICE=1 opens one accepted source image
using the shared Temporal stdin API. The file watcher adapter finds a
common prefix and suffix and submits one byte replacement. A caller
with known coordinates can use source_edit directly. The base identity
must equal the accepted revision. Each publication advances it by one.
A cancelled candidate borrows the prior bytes and cannot publish them.

Each history tracks how many bytes still match the accepted prefix and
suffix. After publication, take the smaller of each previous bound and
the corresponding unchanged length in the splice. The suffix counts
from EOF, so a resize does not shift its meaning. Only the newly
published slot resets both bounds to the full input length. Cancellation
leaves all bounds untouched. Training slots start with no known overlap.

When a history has the right length, seed repairs only between its
matching ends. SLICE_AUDIT checks every skipped byte against the full
image. Guard plans still read the candidate. A new length requires
a fresh recording. The bounds cost 16 bytes per slot on x64, with
96 slots reserved per controller. The controller_bytes counter excludes
dynamically allocated image buffers.

Run `bash "$t/splices.sh" "$p" "$composition" "$out"` with the corpus
from composition.sh. It compares full-image and splice decisions, writes
and dispatch counts for every C emission. resize.sh also exercises
splices across source lengths. The examined counter counts input positions
checked to seed attempted repairs. It excludes the file watcher scan,
guard prechecks and fresh recordings. Source image buffers belong to
the session controller and are outside frozen history totals.

### Repeated instructions and rolling state

Run `bash "$t/window.sh" "$p" "$n" "$p/window"` to trace a 512-byte
rolling calculation. The guest carries a nested record through the loop
and grows its output allocation seven times. The allocation schedule is
fixed. Every output record includes the current eight-byte word, the
previous word, their XOR and the previous XOR. A single changed byte
can therefore affect at most ten records. The runtime has no knowledge
of this bound.

The test compares 2,048 input files with fresh executions, repeats the
batch with output collection enabled, then edits and undoes every input
position individually. It checks the dispatch and write counts for
interior edits and the last byte. The inspector in window.html shows an
edit at offset four. Follow the first convergence link for the shift
to see the input change that produced the same shifted word.

In the inspector, repeated instructions are grouped by recorded site,
including its operation detail and guard payload. Visits are one-based
within that group. Calls can repeat a site too. The first 32 repeated
sites with completed replay work appear in recording order. Counts
exclude a refused operation. The report builds this table on demand.

### Editing the allocation schedule

Run `bash "$t/schedules.sh" "$p" "$n" "$p/schedules"`. A selector byte
before the rolling input sets an initial capacity between four and
eleven records. The doubling loop now reallocates at different points
in the input. All eight schedules must produce identical output for the same
payload. The remaining proposals also change arbitrary payload bytes.
Each proposal is compared with a separate ordinary execution. The audit
reruns the stream with every guard rejection checked.

The runtime uses the same guarded history selection as compiler replay.
It records a new schedule on a committed miss. Returning to a schedule
can reuse its own history. It does not rewrite allocation calls inside
an existing recording. During recording, a successful move transfers
the preserved prefix before clearing old shadow bindings. An in-place
shrink clears the removed tail, a free clears the full range and a
failed nonzero resize leaves the previous allocation intact.

### Editing an imported source

Run `bash "$t/imports.sh" "$p" "$n/tower" "$p/combinations" "$p/imports"`
with the third argument pointing to the 1025 files from composition.sh.
The generator splits the functions and callers into dep.tower and
main.tower. Each directory is compiled separately for comparison.
The traced compiler reads the baseline project once per mode and
repairs the emitted C for changes to dep.tower. Compare the entire output
on each proposal and the two modes' work and write counts.

`SLICE_ENTRY` selects the fixed root. Pass the absolute path of the
tracked module as the first argument. `SLICE_TRACE_FILES=1` lists the
paths seen at the two read boundaries. The resolver validates module
bytes before recording, so replay repeats the UTF-8 and NUL check.
In single-module mode only one file changes. Keep the entry, other imports, module resolution
and compiler settings fixed. To change them, record again.

For variable lengths run

```bash
bash "$t/imports.sh" "$p" "$n/tower" "$p/combinations" "$p/revisions" revisions
```

The generator alternates the original body, an extra arithmetic statement
and a conditional inside an imported function. The session makes two passes
over all projects and injects cancellations, repeats and undo. It records
on a committed miss. Each recording resolves the original absolute module
path. The reader transfers the validated replacement vector to the guest,
which now owns it. The session releases the displaced vector on return.
No project file is overwritten. A cancelled miss cannot install a history.
Each history still has a fixed input length. A length change can reuse
a previous history, but an unseen length needs a new recording.

### Editing multiple imported sources

Run the three-file comparison and open the resulting source.html.

```bash
bash "$t/imports.sh" "$p" "$n/tower" "$p/combinations" "$p/modules" modules
```

Set `SLICE_ENTRY` to the fixed main program and `SLICE_MODULES` to a
colon-separated list of relative import paths, such as
`other.tower:dep.tower`. The first source argument is the absolute
directory containing the original imports. Each proposal supplies a
directory with a new copy of every listed file. Unlisted sources and
the resolution of imports must stay fixed. Each listed source must be
nonempty, valid UTF-8 without NULs and read exactly once by the guest.

The session reserves all input rows in list order before guest execution.
Each resolved read binds its own range. The inspector names the file
and shows zero-based byte offsets relative to it. The splice controller
works on the concatenation. A history also checks each file length, so
moving code between files cannot reuse a recording with the wrong
boundaries even when the combined length matches. Changing a boundary
can select a previously recorded layout or require another guest run.

### Following a constant through an import alias

The generator writes consecutive changes to an operand inside `dep.plus`.
The caller imports `dep as origin` and uses `comptime(origin.plus(7))`.
Changing the producer must also change the folded result in the caller.
The later function has independent source bytes. The following Linux
commands use the compiler, session and absolute paths from the setup above.

```bash
mkdir -p "$p/alias"/{0000..0281}
"$p/generate" "$p/alias" aliases operand
cd "$p/alias"
for i in 0000 0001 0281; do
    "$n/tower" "$i/main.tower" --jobs 1 --emit foundation -o "$i/main.foundation"
done
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_SEARCH=1 SLICE_ARRAY_READS=1
export SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1 SLICE_LIVE_ARMS=1 SLICE_NULL_EXITS=1
export SLICE_REFUSALS=1 SLICE_EXTEND=1 SLICE_WALK=1 SLICE_ACTIVATIONS=1
export SLICE_MODULES=dep.tower:main.tower SLICE_ENTRY="$PWD/0000/main.tower"
SLICE_INSPECT="$PWD/cross.html" "$p/session" "$PWD/0000" cross.foundation 0281 0281/main.foundation
cmp 0000/main.foundation cross.foundation
status=0
BATCH_SLICE=1 SLICE_COVERAGE=1 "$p/session" "$PWD/0000" verify.foundation \
    0000 0000/main.foundation 0281 0281/main.foundation 0001 0001/main.foundation \
    0281 0281/main.foundation 0281 0281/main.foundation > verify.log || status=$?
test "$status" = 3
grep '^proposals=8 accepted=6 cancelled=1 refused=1 noops=3 changed=4$' verify.log
cmp 0000/main.foundation verify.foundation
```

This last command sequence checks a known mixed result. Exit 3 reports
partial coverage. The guard on the first consecutive change (0001) refuses
the edit. The session checks the next repeat against the previous accepted
state. The other proposals exercise cancellation, publication, undo and
reapplication of the first supported change (0281). Result paths on the
command line are clean oracles. The file written by the session holds
the initial recording.

In **Dependencies by input line**, follow a nonzero count to its first
dispatch. Shared rows have recorded edges from multiple lines, including
alternative select inputs. Zero dispatches in a line's exclusive rows
give no guarantee about its shared rows. This view describes input
dependencies in the recorded program, not compiler instruction locations.

### Optimized native output and a private compiler rebuild

Run the following in a Linux x86-64 checkout with the LLVM 19 Release
build. Supply new output directories. The first command consumes the
three-file projects from the modules run above.

```bash
bash "$t/native.sh" "$p" "$n/tower" "$p/modules" "$p/native-check"
bash "$t/compiler-unit.sh" "$p" "$n" "$p/compiler-check"
```

The session repairs Foundation, then invokes the ordinary Tower compiler
on those exact bytes. The backend is opaque. A changed image runs a full
native compile, including another parse of Foundation. An unchanged image
reuses only the last published artifact. Cancellations do neither. The
test compares every proposed publication with a direct build from the
original sources before replacing the accepted executable or object.
`native_ns` includes subprocess startup, file I/O and binary verification.
It excludes the private compiler relink in the second test. Repair timers
exclude the native stage. Do not use repair timing as total rebuild time.

`SLICE_NATIVE` takes the absolute compiler path. It requires online mode,
one training example and the default Foundation emission. Set
`SLICE_LIBRARY=1` to request a library object. Supply the direct binary
beside each Foundation reference with suffix .exe or .o. Run only in a
new private directory because the harness owns fixed candidate and
accepted filenames. Compiler settings, resources and toolchain stay fixed.

The second test mutates private copies of the UTF-8 decoder, rebuilds
one actual compiler object and links the full compiler with the other
objects from the native build. It verifies the unmodified link first.
One mutation changes a lexical boundary and needs a second recording.
Two more mutations are selected from a baseline sweep of 600 values, of which
598 were refused on the initial recording. They exercise a changed
object, undo and repeat without recapture. These mutations deliberately
change language behavior. Never install the test executables. This test
does not track an entire build or the internals of LLVM and the linker.

A further pass enables both independent visits and null exits. It checks
eleven selected mutations from the same sweep, including the first two,
against direct objects with a single history, then repeats the link and
smoke test. The separate decimal sweep reports the full refusal count.

The last pass enables occupied probes as well. It exercises ten more
mutations from that sweep and checks the final relink and smoke output.
The sample is deliberately selected for successful repair. Measure
coverage separately on the entire sweep.

### Generated table operations

With search recording enabled, sequential repair helpers can include
the upper-bound loop, dependent integer arithmetic and a checked indexed
read. Each invocation gets its own immutable data address and length in
the side-operand array. Code can therefore be shared across snapshots.
A converged rank returns before the arithmetic. A changed offset must
be aligned and in bounds before the generated code loads the word.
Only sequential chains admit these operations because a parallel group
has a different refusal protocol.

Use `SLICE_LLVM=chains.ll` on a compiler session to inspect the generated
blocks. The `--check-memory` suite includes two 2048-proposal runs against
a linear rank oracle, with shorter destination tables, misalignment,
out-of-bounds reads, repeated keys and cancelled proposals.

### Loads from one recorded word

A load of two through eight consecutive bytes from one producer uses one
edge. The shared load site stores the first byte in its low eight bits
and the byte count in the next eight. The recording checks the producer
and lane for every byte, including across shadow page boundaries. A gap,
overwrite from another source or lane wrap retains individual edges.

The scalar scheduler and generated chains both compare just the selected
bytes before waking the load. The inspector shows half-open byte ranges
relative to the producer. Run `--check-memory` for all 28 multi-byte
intervals, each with scalar and generated replay. Run `aggregates.sh`
for the dynamic array of nested records and its HTML report.

## Recording through native object emission

On Linux x64 use the same private build and ordinary compiler as above.

```bash
bash "$t/objects.sh" "$p" "$n/tower" "$p/objects"
bash "$t/compiler-unit.sh" "$p" "$n" "$p/unit-object" object
```

The private build links the Tower native backend into the guest before
instrumentation. The driver calls it in process. External LLVM routines
still own their internal state and the final object buffer. Recording
copies that buffer as an indivisible result. Attaching individual output
bytes to shadow writes at recycled addresses would invent dependencies.

Use `SLICE_EMIT=object` with online training from one sample and provide
a fresh object for every source. Use `SLICE_LIBRARY=1` for library units.
A guard miss can trigger another full recording up to the path limit.
Temporal chooses a history before reading the proposal's reference.
A mismatch aborts the test. A successful run writes the final verified
object to `accepted.o` in the private working directory.

The 257 revisions vary a comment and cycle through four printed literals.
This measures replay on changed source, cancellation, undo and switches
between previously recorded objects. First encounters can be expensive.
The compiler-unit test changes a UTF-8 boundary, returns to the original,
reapplies the edit and repeats it. It relinks the final object into a
private compiler, compares the binary with a clean relink and checks
both a diagnostic and a working executable. Linking remains external.
Neither test establishes incremental machine code generation for unseen
values or complete tracking of foreign memory effects.

## Measuring new native objects with one history

Run `bash "$t/paired.sh" "$p" "$n" "$p/paired"` with the private and
ordinary builds above. This serial Linux experiment uses the real UTF-8
compiler unit as input. Each edit changes both occurrences of a numeric
boundary. The two trials answer different questions.

* The first trial takes the first 256 supported edits from 2,048 proposals.
  The sweep reports all refusals. The trial requires 257 distinct native
  object hashes including the initial source and exactly one history.
* The second trial submits 64 consecutive values without filtering. It
  first exercises a guard miss and undo. The test requires a verified
  full build on every miss. The retained history stays at the most recent
  successful repair. Returning to it must restore its object even if the
  source matches that history and replay dispatches zero instructions.

`SLICE_WORKER` points to a private shared library built from the ordinary
compiler before instrumentation. A single process runs both the direct
source build and the build from repaired Foundation. Each result must
match the independent object from the native CLI. The reference never
chooses a history. On a guard miss the direct run supplies the verified
fallback and its time is charged to both alternatives. The worker assumes
a fixed environment and one source with no changing imports.

For each run compare `source_ns` with the sum of `foundation_ns`, `full_ns`
and replay `total_ns`. The former includes a direct compilation for each
published object. The latter includes writing the repaired Foundation file
and compiling it with ordinary LLVM code generation, plus full builds on
misses. Both include the initial object. Report the initial trace capture
and helper generation separately. These component timings exclude test
oracle reads, source diff setup, final rename and linking. Wall time in
`run.time` includes both alternatives and verification. Avoid adding
`native_ns` to the totals because it overlaps the paired control.

### Diagnostic string edits

Run `bash "$t/diagnostics.sh" "$p" "$n" "$p/diagnostics"` to compare a
fixed lookup with the null-exit proof. The original fixture passes the
string pointer to `print`, which prints an address in the Linux executable.
Use it to check compiler output. The regression requires the 55296 to 20017
edit to fail without the proof, then checks cancellation, undo, repeat,
loop reuse and fresh Foundation bytes. The full sweep tries every value
from 20000 through 22047 and reports all refusals.

For native object comparison, pass the ordinary worker shared library
from `paired.sh` as a fourth argument. This sets `SLICE_PROGRAM_OBJECT=1`
instead of `SLICE_LIBRARY=1` so the compiler keeps the program entry
point. The worker compares every supported edit with an independent
object and reports the paired times. This second pass measures a selected
subset. LLVM still generates machine code for each changed image.

### Exact message output on Linux x64

`message_guest.tower` measures the string length and writes the bytes to
stdout. In a clean shell, use absolute paths for the private build `p`
and native build `n`. Set `t=scaffolding/tests/temporal_slice` at the
repository root. Use the memory object from the signed guest test.

```sh
"$n/tower" "$t/check_messages.tower" --library --jobs 1 --emit object -o "$p/check_messages.o"
clang -fuse-ld=lld "$p/check_messages.o" "$n/"{runtime-allocate,runtime-trap}.o "$p/memory.o" -o "$p/check_messages"
(
    export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
    export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
    export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_SEARCH=1 SLICE_ARRAY_READS=1
    export SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1 SLICE_LIVE_ARMS=1 SLICE_NULL_EXITS=1
    export SLICE_EXTEND=1 SLICE_WALK=1 SLICE_REFUSALS=1 SLICE_REPORTS=1,6,18,19,66,154
    bash "$t/sweep.sh" --legacy "$p" "$n/tower" "$p/messages" decimal 2048 "$t/message_guest.tower" 55296 20000
)
(cd "$p/messages/out" && "$p/check_messages" "$n/tower" ../session.log 4)
```

The sweep checks the initial compile and saves a fresh Foundation reference
for every successful proposal, including cancelled ones. The Tower checker
reads those revision numbers from the session log and reconciles the
counts with its summary. For each revision it compares Foundation bytes,
builds one executable from the source and another from the repaired image,
and compares both executables byte for byte. Each program must print
`diagnostic ` followed by 19999 plus the revision number, without a newline.
Revision 18 must print `diagnostic 20017`. This test checks downstream
behavior. Both builds invoke the ordinary native backend.
The optional last argument selects 1 to 16 processes for the independent
native checks. It defaults to one. The checker reads the completed log
after the retained session exits. No compiler or history is shared between
the independent oracles.

### Lookup history memory

Each indexed access initially owns its mask of proven empty slots. Reads
that must follow a particular writer need no mask. Once scan and read
checks finish, the recorder drops trailing zero words. An empty mask
needs no allocation. A failed allocation keeps the full mask. Identical
masks can share one immutable allocation within the session. Cache
collisions require equal lengths and equal contents. Every omitted
bit in the original 1,024-bit mask is zero.
The operation, original offset, reaching writer and scan constraints
remain distinct. The inspector shows lookup storage separately, including
table snapshots. Its sharing count measures duplicate mask payloads only.
The separate trimming total counts omitted bytes in unique masks.
Run `session --check-memory` to check every length from zero through
16 words and every byte offset through the 8,192-byte boundary.

### A fixed starting index with a moving loop exit

Enable `SLICE_INDEXED=1 SLICE_PROBES=1 SLICE_FIXED_PROBES=1` in this
experimental session. A pure linear probe that starts at an invariant
index may stop earlier if an indexed store moves. Each eligible occupied
visit consumes the offsets of the reaching writer and possible replacement
writers. An unchanged occupancy stops propagation. An earlier vacancy feeds
the selected byte offset to the terminal load and the following store.
The low bit in the recorded visit distinguishes a preceding choice operand.
The result uses offset plus one so the wrapped first slot is distinct from
no vacancy. By default the probe cannot advance past the recorded exit.

Use the build paths above with a new output directory. The ordinary and
instrumented binaries are compiled from the same Tower guest. The first
two edits vacate bytes 40 and 48. Replacements keep both positions occupied
on revisions 5 and 6. `session --check-memory` also exercises partial writes,
reads on either side of the loop, allocation reuse and changing stored values.

```bash
bash -c '
  guest=fixed_probe_guest
  corpus=fixed-probes
  source "$0" "$@"
  export SLICE_PROBES=1 SLICE_FIXED_PROBES=1 SLICE_GROUPS=1 SLICE_BATCH_WRITES=1
  BATCH_SLICE=1 SLICE_COVERAGE=1 ./session 0000.bin initial.out "${args[@]}"
  cmp initial.out 0000.cold
  SLICE_INSPECT=exit.html ./session 0000.bin initial.out 0001.bin 0001.cold
' "$t/record_guest.sh" "$p" "$n" "$p/fixed"
```

To exercise a later exit, use `corpus=fixed-suffix`, a fresh output
directory, and add `export SLICE_FIXED_EXTEND=1` after sourcing the
driver above. The start stays at slot 5. Edits 1, 3 and 7 occupy one,
two and three consecutive slots in the seven-slot loop. The exit moves
to byte 48, then wraps to byte 0 and advances to byte 8. With extension
disabled the first edit is refused. The inspector shows the selected exit.

For the differential test, build `check_binary` as in the signed guest
example. In each directory prepared by `record_guest.sh`, run
`"$p/check_binary" fixed-probes` or `"$p/check_binary" fixed-suffix` with
the corresponding corpus. The driver compares single-step and generated
decisions, occurrence counts and changed bytes on every proposal. It
requires fewer dispatches and 187 zero-work parent checks in each mode.
The suffix case also disables extension and checks two cancellations
in a 19-proposal sequence with a refused first edit and refused undos.

The recorder follows consecutive untouched eight-byte words from the
original exit in one zero-fill lifetime. It stops on an unknown byte,
even across wraparound. The table is bounded to 1,024 slots with up to
62 earlier movable writers. Repair reads candidate offsets through the
first empty slot. Passing an occupied slot requires a known nonzero
writer. An earlier vacancy takes precedence. A writer moving outside
the observed prefix leaves the exit reusable when both its old and new
offsets are outside. A change to that prefix wakes the guard and checks
all writers again. Publication still checks for conflicts and for
other reads that would see a different producer. `session --check-memory`
covers partial overwrites, collisions, variable or zero values, later
reads, cancellation and undo.

For the compiler, `"$p/generate" DIR mixed functions` writes a base program
and 320 equal-width source variants into an existing directory. The corpus
changes two operands, a string and a local name, leaving a later function
alone. The historical `run.sh --legacy` driver takes `mixed-functions` and includes the
base in its proposal list. To exercise a refused first edit, omit that
first pair. Here is the 424-proposal coverage run with 320 input changes.
The base and the ordinary references are created before recording.

Use `"$p/generate" DIR mixed resize` to generate the separate resize
series or pass `mixed-resize` to `run.sh --legacy`. After a UTF-8 comment it inserts
a byte into the string, replaces eight digits with two, extends both
uses of a name and deletes three digits in the second function. Each
edit has an undo. The combined edit shifts the intermediate bytes while
preserving total size. It is followed by a no-op and an undo. The
generic LLVM suite also feeds these images to the compiler's source and
UTF-8 checks. Those two checks cover only the input scans. The full
compiler still needs a passing run on the same images.

```bash
(
  set -eu
  d="$p/mixed-functions"
  mkdir "$d"
  "$p/generate" "$d" mixed functions
  for file in "$d"/*.tower; do
    "$n/tower" "$file" --jobs 1 --emit foundation -o "${file%.tower}.cold"
  done
  export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
  export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
  export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_SEARCH=1 SLICE_ARRAY_READS=1
  export SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1 SLICE_LIVE_ARMS=1 SLICE_NULL_EXITS=1
  export SLICE_EXTEND=1 SLICE_WALK=1 SLICE_FIXED_PROBES=1 SLICE_FIXED_EXTEND=1
  export SLICE_ACTIVATIONS=1 SLICE_COVERAGE=1 BATCH_SLICE=1
  status=0
  "$p/session" "$d/0000.tower" "$d/base.foundation" \
      "$d/"{0001..0320}.{tower,cold} > "$d/session.log" || status=$?
  cmp "$d/base.foundation" "$d/0000.cold"
  grep -Fx 'parent_repeats=29' "$d/session.log"
  grep '^proposals=424 ' "$d/session.log"
  exit "$status"
)
```

Exit 3 reports partial coverage. Read `changed` separately from
`accepted` because a repeated input also counts as a publication.
After each cancellation attempt the session resubmits the last accepted
input. Before any proposal succeeds this is the original recording.
Every seventh step the batch tries to undo to its first requested pair.
A refused undo leaves the last accepted parent in place.

### Explain a blocked store destination

Use `SLICE_INSPECT=report.html` on a single proposal. Open **Memory by
component** to see how much the explanations cost. In the guard panel,
the recorded offset is where the store wrote during recording. A read
there can prevent every move. A read at the proposed offset can prevent
that particular move by changing which store supplies the read.

For a decimal sweep, use `SLICE_REFUSALS=1 SLICE_DESTINATIONS=1`. A
`blocked` line names the store row, proposed byte offset and reader site.
Zero means the offset failed the loop visit check. The value 4294967295
means a read without an individual site, such as a bulk transfer. The
index holds at most 65,536 destinations excluded when the recording
closes. An absent line gives no information about reuse. Repair always
checks the full permission mask and any conflicts independently.

An `observed=fill` line means the recorded read still saw an untouched
zero-filled word. An `observed=store` line gives the row of the indexed
store that reached that read. The inspector links to this row even in
large histories where it lies outside the repair. An occupied word
can also block a replacement when a read-only call returns null.
Its producer may be later than the proposed writer. Set
`SLICE_REPLACEMENT_REPORT=blocked.html` during `session --check-memory`
to inspect this case. Partial writes and
other cases with uncertain provenance leave the source unspecified.
The source describes the recorded read. It cannot predict what a new
lookup will return.

For an exact view of a sweep, set `SLICE_REPORTS=1,3,6,8,18,19,66,154`
on the session invocation with `SLICE_SWEEP` set. The list takes strictly
increasing one-based proposal numbers up to the sweep count. It includes
refusals and cancellations. For example, the sixth report is
`0000006.html` in the sweep output directory. The session writes each
requested report after the attempt and before publishing or discarding
changes. The replay timer excludes report generation. Use a fresh
directory for each sweep so old reports cannot obscure the result.

### Repairing a lookup that encounters a new writer

Use a fresh private build with `SLICE_BRANCHES=1 bash "$t/build.sh" "$p" "$n" --legacy`.
The transform emits the checked load's continuation, successor edges, phi
inputs and live values. During recording, the runtime explores the
read-only path from that load using observed words and their producers.
It never dereferences an alternate guest pointer. An unsupported operation,
a missing observation, a real match or an exhausted bound stops the proof.
Each proof can follow 1,024 dynamic steps, 16 further occupied writers
and 36 input-dependent bytes. The 256 static register slots can be reused
on each loop visit. The recorder counts trials beyond 256 steps and
reports how many converged and the longest successful proof in this group.
The guard holds the first four expected
bytes inline. For longer comparisons each additional group of up to eight
uses one interned constant operand. Each comparison byte still has its own
producer edge. A 37th byte ends the proof. The inspector shows the number
of byte dependencies checked when a guard proves a null return. Index loads
and constant operands do not contribute to this count.

`session --check-memory` tests each length from zero through 36, including
a zero word and a page crossing. For each byte it changes only that producer,
checks that only the active guard wakes, then moves the other read onto
its writer and requires it to detect the same change. Moving that read
without a byte change must still allow reuse. At 36 bytes the same test
moves each of 16 writer positions separately, repeats each read and
checks that a seventeenth writer stops the proof. A phi loop crosses
a page boundary and tests a late match, missing byte, successful null
return at 1,022 steps and refusal at the 1,024-step limit.

The recorder indexes observations in
65,536 slots and keeps a second table of 4,096 words consulted by the
branch evaluator. A collision in the first table can leave a needed
word available in the second.

A movable store with an invariant nonzero value can bring a reader to
an object it did not visit before. The recorder treats the stored bits
as a possible key into its own observation tables. It retains up to four
previously observed aligned words starting there. For each invariant word
it also looks up the words covering the first 16 bytes at that value.
This bounds the search to two levels. The search never reads guest memory.
These fields use a separate eight-way table allocated on first use with
8,192 entries (448 KiB on Linux x64). A redirected lookup can also pass
the moved entry and read a second, fixed entry. For a tagged fixed
store to a page already watched by a movable store, the recorder runs
the same bounded search. It keeps those fields in a second table of
the same size so they cannot evict a movable store's fields. Page
membership determines which observations to keep. A hit still needs
the normal lifetime and producer checks.

Each hit must match the address, epoch and all requested byte lanes
in one entry. The normal writer and byte-producer checks still apply.
An overlapping write retires every copy of a word even when it covers
one byte. A bulk write of at least 64 KiB retires the first two tables
and keeps only disjoint words in both field tables. Epoch rollover or
address overflow invalidates all four observation tables.

With `SLICE_ROUTES=1`, an aligned, invariant nonzero store over a
known zero word also leaves its address, value and tagged fill serial
in up to 4,096 entries (96 KiB on Linux x64). A missing aligned
eight-byte observation can use this value only if the current word tag
and address still match and no earlier movable store could have written
the word. A partial write retires the tag. A new fill gets a new serial,
even if it reuses the same address. A collision can displace the value
from this table. When a watch page already covers the store, its exact
slot also holds the word. An overlapping write clears that slot and
any reaching writer together. Reuse requires the fixed occupancy tag,
an observed nonzero value and no current movable writer at that slot.
A later watch cannot supply a value from the tag alone. All five tables
and the watch pages are released when recording closes.

With `SLICE_AUDIT=1`, each branch trial first runs with only the direct
table. The audit requires every successful direct proof to survive and
checks the comparison, its result, the complete list of byte producers
and writers, and the terminal vacancy. `direct_proofs` counts successes
on that control. `recovered_proofs` counts additional successful trials.
`field_proofs` is the subset that used either field table. When the
direct lookup fails and fixed fields are available, a second control
runs on the same recording with just those fields disabled. Successful
controls must have identical writers and byte dependencies in the full
proof. `watched_fixed` counts eligible fixed stores on watched pages.
`fixed_field_proofs` counts trials that succeeded only after enabling
their fields. Neither control can insert entries in the evidence table.
`extra_proofs` counts successful trials using the fixed store table.
`watched_recoveries` counts trials that recovered a displaced word
from a watch page and `watched_proofs` counts the successful subset.
The counters can overlap.
Several proofs may be needed for one edit.
The reported `recorder_steps` excludes the audit evaluations.

Enable `SLICE_BRANCHES=1 SLICE_CONTACTS=1 SLICE_ROUTES=1 SLICE_FIXED_PROBES=1 SLICE_FIXED_EXTEND=1`
in addition to the message sweep settings above. The route check tests
the occupied prefix and the first empty word, including wraparound.
The branch checks are conditional on a writer reaching the read. When
active, they consume the comparison bytes, offsets of subsequent writers
and the particular vacancy reached by this arm. A separate reader can
still disallow the move. A proof of a null return stops propagation to
its consumers. The inspector links a failed condition to the operand
and shows both required and proposed values. When a moving reader collides
with a writer for which no proof succeeded, the inspector also shows
the failed local instruction and reason if the recorder tested that
reader and writer at that exact offset. These explanations share the
bounded diagnostic table. Dropping an explanation never permits reuse.

With `check_binary` built as for the signed example, run the binary
checks in separate directories. The two moving-reader variants also
exercise a real match. The previous null result must be refused, and
repeating the published input after the refusal must dispatch nothing.

```bash
for mode in routes branches contacts occupied-branches occupied-contacts displaced; do
    corpus=${mode#occupied-}
    guest=branch_guest
    if [ "$corpus" = routes ]; then guest=route_guest; fi
    if [ "$mode" != "$corpus" ]; then guest=fixed_word_guest; fi
    if [ "$mode" = displaced ]; then guest=later_guest; fi
    SLICE_BRANCHES=1 guest=$guest corpus=$corpus mode=$mode bash -c '
        source "$(dirname "$0")/record_guest.sh"
        "$p/check_binary" "$mode"
    ' "$t/record_guest.sh" "$p" "$n" "$p/$mode"
done
```

Each batch compares 2,715 proposals with ordinary executions, then checks
identical guest operation and changed-byte counts under single-step and
generated repair. The separate `second.log` sequences in `branches` and
`contacts` first accept a path through two occupied cells. Changing the
second comparison to a match must block reuse. With earlier exits
disabled, moving that second writer must also block reuse even when
the output stays equal. Each refusal is
followed by a zero-operation repeat of the accepted input. Leaving the
path permits the comparison bytes and writer to change again.

For a fixed read, `short.log` repeats the sequence with
`SLICE_EARLY_HOLES=1`. When the last occupied word moves away, the
lookup can instead finish at the vacated position. Guard 158 checks
the arriving writer, the final writer's proposed position and the
occupancy of the selected exit. The original comparisons still have
to hold. The real match must still refuse. Both leaving the second
slot empty and restoring its writer must run a check and change zero
output bytes. An earlier exit is available only if the actual guest
instructions on that path return the same null value.

The two occupied variants write the owners into a zeroed heap array
before allocating an unrelated 64 KiB buffer. Their controls require
both edits to refuse without the tagged words and both to succeed with
them. The same real-match and moved-writer refusals must still hold.

### Following an item displaced by an earlier writer

In `displaced` either of two writers can reach the final slot before
the writer the lookup needs. The third writer then wraps to slot zero.
The lookup must still return that exact item. Check `lost.log` for a
missing result, `occupied.log` for a different landing slot and
`changed.log` for a changed comparison byte. Each sequence repeats
the published input after refusal and switches the incoming writer.

With branch instrumentation and null-exit tracking enabled, the recorder
can defer a fixed nonempty load to the unique return of a read-only call.
The return, load and reaching full-word store must agree. For each
candidate replacement it evaluates the generated continuation against
recorded observations. The path must find the original item at an
eligible position and return it. Alternatives with the same obligations
can share a check. During repair the check selects the actual incoming
store, verifies the displaced store's position and checks every other
required writer and comparison byte. A separate guard rejects a missing
item. Follow both store links in the inspector to see where the value
went. These checks remain subject to the normal alias and order guards.

With `SLICE_ROUTES=1 SLICE_FIXED_PROBES=1 SLICE_FIXED_EXTEND=1`, a
fixed-start insertion first checks its recorded occupied prefix. An
earlier vacancy wins immediately. Otherwise it resumes at the old
terminal, checking the recorded fill, complete stores and proposed
positions up to the first vacancy. A partial overwrite cuts off this
proof. `--check-memory` exercises each case with and without wraparound.

Inside a scan, enable `SLICE_SCANS=1 SLICE_COMMUTE=1 SLICE_PROBE_GROUPS=1`
as well. A fixed start can still have a moving exit. For each occupied
word the recorder checks that its complete nonzero store came from an
earlier visit in the same scan. At the first vacancy it records the
start, the fill and the earlier writers with their source positions.
Replay walks these positions in the proposed revision. A writer that
now runs too late cannot establish occupancy. An incomplete prefix
keeps its ordinary read dependencies. The store at the new exit still
needs a disjoint destination.

The inspector labels this check **Follow probe from fixed slot**.
Set `SLICE_SCAN_FIXED_START=move.html SLICE_SCAN_FIXED_REFUSAL=order.html`
when running `session --check-memory` to compare a moved exit with a
refused crossing. The tests also move each of two occupied words in
turn, wrap through offset zero and repeat the last published proposal
after rejection.

### Compact compiler history

For traces with at most 466,033 rows and fewer than 2,097,152 edges, the
recorder can pack a dependency into six bytes plus a shared table.
Each group of edges gets a 32-bit consumer base. A 22-bit operand
includes the producer and lane. Below 262,144 rows the low four bits
give the lane. At or above that threshold the operand is
`9 * (producer - 1) + lane`, with lanes 0–7 for the bytes and lane 8
for the entire word. Larger edge counts trade offset bits for link bits.

| Edges | Edges per group | Consumer offset bits | Next link bits |
| --- | ---: | ---: | ---: |
| 64–524,287 | 64 | 7 | 19 |
| 524,288–1,048,575 | 64 | 6 | 20 |
| 1,048,576–2,097,151 | 32 | 5 | 21 |

Groups with a larger span store their full consumer IDs separately.
The recorder counts these
IDs, bases, padding and the spare record before selecting the smaller
layout. The inspector includes the same costs in retained bytes.

For 65,536 through 174,762 rows, the frozen trace can also use seven bytes per
dependency up to 524,287 edges. The dense layout uses the fact that each
producer precedes its consumer. Reflecting both IDs for producers above
87,381 reverses their order and frees one bit for the mutable next link.
The ordered pair and lane fit in 37 bits and the link in 19. Smaller
graphs can use the simpler layouts. Larger traces retain wider indices.
Run the session with `--check-memory` to exercise all
nine projections, check adjacent sentinels and check that a second
pass over the same writer masks removes no edges.

Add `SLICE_SEAL=1` to a branch-enabled session to prune impossible
writer destinations after recording. A writer's original destination
remains eligible even when its mask permits no moves. On a compiler
sweep, combine `SLICE_SEAL=1 SLICE_AUDIT=1` with `SLICE_SWEEP` to freeze a
second copy before pruning. Each proposal then checks both histories
for matching outcomes, refused dependencies and changed values. The
extra reference copy is temporary verification memory. Disable the
audit for timing and process memory measurements.

### Checking the order of two scan visits

When a loop scans one array and inserts into another, moving an earlier
input can change which destination words the next visit sees. With
`SLICE_SCANS=1 SLICE_COMMUTE=1 SLICE_PROBE_GROUPS=1 SLICE_PROBES=1 SLICE_ROUTES=1`,
the recorder can pair each eligible destination with the source position
that produced it. For a probe that originally found an empty word on
its first read, repair now follows the changed start through earlier
nonzero writes. It stops at the first proven empty word. The destination
guards and final collision checks still apply.

With `SLICE_RESTART=1`, a dynamic start can also cross words that
were occupied during recording. The recorder checks that the offset
is the shift of this visit's remainder and that each nonzero word
comes from an earlier visit in the same scan. If any word or the
terminal vacancy fails that check, the original address guard and
read dependencies remain in force. The repair path uses the first
offset and the candidate writers to find the new exit.

Only a preceding visit in the same traversal and source allocation can
supply a crossed write. The recorder groups up to 128 consecutive
visits when each probe has just its terminal read and nonzero store
as consumers. All starts must be available before any outside reader
can observe a store. The last probe's dependency list identifies the
group without another retained array.

An edit can change the order inside such a group. Repair sorts the
current source offsets in scratch space and checks the old and new
prefixes. A store that leaves a path can matter as much as one that
enters it. A probe with the same start and an unaffected path stays
idle. If its exit converges, neither the terminal read nor the store
has to run. The inspector links the slot to the supplying occurrence
even if the store originally ran later.

For a stationary visit, only writers that moved in source order or
changed destination can affect its path. Repair adds a writer to this
list as soon as its exit changes. A moving visit still checks every
peer. With `SLICE_AUDIT=1`, each filtered decision must agree with
checking the complete group.

Equal positions, an unproved crossing outside the group, a fixed
word without an order proof, two writers at one slot or an unknown
word prevent reuse. Each eligible scan route takes one pair for the current visit
and one pair for each earlier writer. An ordinary route needs only one
position per writer. The recorder verifies the base of each writer
before emitting any of these edges and retains the original guard if
the list exceeds 1,024 writers.
When sealing lookup edges, the comparison and landing checks stay live
until the last possible replacement writer has been ruled out.

Run the following with the private compiler session built above.

```sh
SLICE_ROUTE_REPORT="$p/visit.html" SLICE_ROUTE_STOP_REPORT="$p/late.html" \
SLICE_FIXED_ORDER="$p/fixed.html" SLICE_FIXED_STOP="$p/refused.html" \
  "$p/session" --check-memory
```

The `scan_reorder` check runs 1,024 proposals with 128 cancellations
for each of two starting states, empty and occupied. One key becomes
available after the first store.
It checks collisions that wrap to zero and moves across a disjoint
probe that must stay idle. An intervening observer prevents grouping.
Two identical source positions must refuse, and repeating the accepted
input afterwards must dispatch zero operations.

The `scan_cascade` check starts six insertions at the last slot in
a seven-word table. It compares 4,096 edits with fresh insertion in
source order, including 512 cancellations followed by repeats. A
different fill at the vacancy or a different producer of an equal
offset must keep the original read dependencies. For the compiler
example, include 303 in `SLICE_REPORTS` in the message sweep. The
probe from source byte 56 now visits bytes 1,048 and 1,056 before
stopping at 1,064. Follow the first store back to source byte 40.

In `fixed.html` the destination stays at byte 48. Store 4 supplies its
source at byte 8, before the probing visit at byte 24. Changing that
source position to 40 invalidates the order, as shown in `refused.html`.
The recorder can only pair the visits while the same full nonzero word
survives in the same allocation. A partial overwrite, a new zero fill
followed by identical bits, or another scan all break that association.

In `visit.html`, store 8 from source byte 8 precedes the probe from
byte 24. The probe starts at destination byte 48 and wraps to byte 0.
In `late.html`, moving just that source from byte 8 to 40 makes
the original order invalid. Follow the link from the stopped probe to
store 8. The test checks that the refusal leaves the published output
intact. For an example from the compiler, include 31 in `SLICE_REPORTS`
in the message sweep with routes and branch checks enabled.

### Inspecting a lookup with many earlier writers

The recorder walks the immutable list again to emit the operands in
order. Freezing checks the end of every wide slice against the next
row. A single extra row contains the final edge offset, so even the
last instruction can have a wide operand list. The inspector and the
retention counter include the extra 24 bytes. The marker has no
occurrence ID and never dispatches.

Run `"$p/session" --check-memory` for 1,024 proposals apiece at 61,
62, 63, 64 and 257 writers. Each run moves the last writer in the
operand list, checks the final row, cancels a candidate and refuses a
collision. Moving a writer outside the prefix must leave the guard
idle. Include 41 and 136 in `SLICE_REPORTS` for the compiler message
workload. Follow the final indexed store link from each changed probe.

### Following a displaced writer during a miss

The compiler message sweep with branches and routes enabled exercises
this case at revision 4. The original lookup missed. A different writer
now reaches its first slot. The displaced writer reaches byte 1360.
The lookup must check that entry as well before it can return null at
byte 1368. Include 4 in `SLICE_REPORTS` and follow the writer and
comparison links in the lookup row.

The recorder evaluates the read-only continuation using both recorded
words at their prospective addresses. An alternative stores only the
dependencies that its parent has yet to check. Each prefix comparison
must match both the original producer and the expected byte. Repair
chooses the vacancy check or the continuation from the current writer
position. A change of position that switches arms checks the newly
selected inputs, even if their producers last changed while inactive.
The ordinary collision and lifetime checks still apply.

Run `"$p/session" --check-memory` to exercise both prior selections,
movement, a changed comparison byte, and conflicting writes in both
slots. On failure the inspector links to the failed comparison or
vacancy within the selected arm. The same check also fills one set in
each field table and overwrites one byte of a single observed word.

### Rejoining a later visit of a lookup

For the [Linux message sweep](#exact-message-output-on-linux-x64), build
with `SLICE_BRANCHES=1`. Before invoking `sweep.sh --legacy` add these settings
after its other exports.

```sh
export SLICE_BRANCHES=1 SLICE_CONTACTS=1 SLICE_ROUTES=1
export SLICE_FIXED_PROBES=1 SLICE_FIXED_EXTEND=1 SLICE_SEAL=1
export SLICE_REPORTS=4,8,12,14,47,51,110,127,157,243,271
```

Follow **Rejoin next loop visit** in `out/0000051.html`. The new writer
reaches byte 840. The comparison still misses, and the continuation
computes byte 848 with the same live values as the next dynamic load.
That load checks its own dependencies. A different lookup reaches 840
and finds the displaced item at 848. The recorded guards track both
writer positions and the bytes used in each comparison. The first
intervening position can be a valid endpoint only when the recorded
instructions actually read the displaced word there and return the
required result. A move to an unproven endpoint refuses the proposal.

Run `"$p/session" --check-memory` for the six continuation cases and the
24 endpoint transitions. The latter exercise an unchanged input, undo,
a changed comparison byte, a position-only change and moves beyond both
validated alternatives. The compiler sweep still refuses some edits.
The native checker runs the ordinary backend for both builds.

In `out/0000014.html`, follow the writer at byte 240 to the next read at
248. The original lookup returned null after several occupied entries.
The recorder first proves the final comparison, then tries each preceding
one. A replacement can take the recorded edge into an already checked
load only when the address, width and every live value at that load agree.
The two loads can be different instructions in the same read-only call.
Their plans must use the same instructions, constants and register numbers.
If this check fails, a separate path to the same null result can still
succeed by tracking each load it consumed. A true match blocks that path.
An unproved prefix still excludes replacements. In `out/0000127.html`
the recorded writer at byte 648 has moved to 632 and that proof stops.

`--check-memory` also checks 24 proposals covering a successful handoff,
a real match, missing instructions and disagreement on a live value. The
last case needs a later writer to remain in place. Changing only that
writer must invalidate the check. With `SLICE_AUDIT=1` and `SLICE_SEAL=1`
the sweep checks the queue against the unpruned history. A dormant
two-position guard runs when both positions match. An active guard
still runs when either position moves away.

### When a writer reaches a retained read

Run the message sweep with the settings above and
`SLICE_REPORTS=42,58,151`. In `out/0000042.html`, find the entry
that reaches byte 696. Follow **Read** to the retained offset and
**Store** to the earlier writer. Follow the changed operand to see
the store move from 976. The lookup checks four byte dependencies
and finds the next vacancy at 704. The null return still holds.

An indexed read can move to the writer's original position, or the
writer can move to the read's original position. Each continuation
checks both addresses, the same allocation lifetime and the operands
used by that specific path. The two positions can give different
answers. Neither proof covers an untested third position.

In the reports for 58 and 151, the lookup needs the value of a specific
earlier store. The collision panel links its address and its recorded
writer. A different nonzero word alone cannot prove that lookup valid.

The `contacts` and `occupied-contacts` binary checks exercise both
directions, undo, a real match and a repeat after refusal in `pair.log`.
The separate `incoming.html` control identifies the non-null return
that prevents reuse. In `third.html` both operands moved. No trial at
that position means there is no comparison result to report.

### Reusing a lookup that returns an item

Set `SLICE_RETURNS=1` with the branch, contact, seal and route checks
above. This is an experiment on the instrumented compiler guest. A
read-only call can still return the same item when its first occupied
slot changes. The replacement must execute the recorded comparisons
to a verified return or reach another verified read. A loop entry and
a backedge can use distinct load instructions. In that case both plans
must have identical instructions and constants. The destination address,
width and live register values must agree before the second read checks
its own producer. An earlier true match cannot masquerade as a miss.

A moving read and its writer are separate inputs. A replacement path
has to use the proposed position of the right writer, the observed
bytes and the actual next position. A vacant position can yield null
only under a recorded fill and an eligible null exit. Sealing discards
impossible paths after the last reader has constrained writer positions.
A changed dependency can still refuse the edit. The previous revision
then stays published. See `session --check-memory` for loop-entry,
replacement, duplicate-destination, cancellation and undo controls.

With `SLICE_RETURN_PREFIXES=1`, a matching writer can also arrive at
an intermediate position in a chain of up to 16 occupied words. The
recorder runs the guest comparison plan at each eligible position
and checks the earlier writers, the compared bytes and the exact
returned value. Alternatives with the same obligations share a guard.
Each guard has room for up to 62 position operands, less space for
the other writers and comparison inputs. A visit can use several guards.
The recorder releases the temporary alternatives after each visit. If no
proof covers the proposed destination, the session refuses the edit.
Use this together with `SLICE_EARLY_HOLES=1 SLICE_VISIT_PAIRS=1` in
the compiler workloads below to exercise all three changes.

With `SLICE_FIRST_FIXED=1`, a scan can retain the first insertion's
probe even when its starting slot has no input dependency. A change to
the source order can put another writer there first. The scan computes
the exit in the proposed order, using the recorded capacity, memory
versions and occupied prefix. An intervening observer still prevents
reordering. Run `session --check-memory` to exercise this case, wraparound,
duplicate destinations and a lookup with 100 earlier writers.

For a single file, **Dependencies by input line** uses the consecutive
input-byte records. For several files it also uses the module offsets.
Rows with transitive inputs on several lines stay in **Shared**. A zero
count for a function's lines says only that the work exclusive to those
lines stayed idle. The report does not assign shared work to that function.

#### Comparing all supported candidates

Use the absolute build paths from the setup and `memory.o` from the
signed guest test. Create the base inputs and references in the mixed
and alias examples above. For the aliases, emit a reference for **every**
directory from `0000` through `0281`. Run in a new results directory.
Use the same environment as the mixed example including
`BATCH_SLICE=1`, `SLICE_COVERAGE=1` and `SLICE_AUDIT=1`. Keep
`SLICE_MODULES` and `SLICE_ENTRY` unset outside the alias run.

```bash
"$n/tower" "$t/check_workloads.tower" --library --jobs 1 --emit object -o "$p/check_workloads.o"
clang -fuse-ld=lld "$p/check_workloads.o" "$n/"{runtime-allocate,runtime-trap}.o "$p/memory.o" -o "$p/check_workloads"
export SLICE_BRANCHES=1 SLICE_CONTACTS=1 SLICE_ROUTES=1 SLICE_SEAL=1 SLICE_RETURNS=1
export SLICE_EARLY_HOLES=1 SLICE_RETURN_PREFIXES=1 SLICE_VISIT_PAIRS=1
export SLICE_FIRST_FIXED=1
export SLICE_READERS=1 SLICE_FIXED_PROBES=1 SLICE_FIXED_EXTEND=1
(
    set -eu
    d="$p/mixed-functions"
    export SLICE_CANDIDATES="$d/candidates"
    mkdir "$SLICE_CANDIDATES"
    status=0
    "$p/session" "$d/0000.tower" "$d/initial.foundation" \
        "$d/"{0001..0320}.{tower,cold} > "$d/check.log" || status=$?
    test "$status" = 3 || test "$status" = 0
    cmp "$d/0000.cold" "$d/initial.foundation"
    "$p/check_workloads" mixed "$d/check.log" "$n/tower" "$d" "$SLICE_CANDIDATES" 4
)
(
    set -eu
    cd "$p/alias"
    export SLICE_MODULES=dep.tower:main.tower SLICE_ENTRY="$PWD/0000/main.tower"
    export SLICE_CANDIDATES="$PWD/candidates"
    mkdir "$SLICE_CANDIDATES"
    pairs=()
    for i in {0001..0281}; do pairs+=("$i" "$i/main.foundation"); done
    status=0
    "$p/session" "$PWD/0000" initial.foundation "${pairs[@]}" >check.log || status=$?
    test "$status" = 3 || test "$status" = 0
    cmp 0000/main.foundation initial.foundation
    "$p/check_workloads" aliases check.log "$n/tower" "$PWD" "$SLICE_CANDIDATES" 4
)
```

The last argument is the number of verification processes (1 to 16).
The checker follows the proposal log, including cancelled candidates
and repeats. Each successful proposal must have a matching Foundation
file named by its one-based proposal number. Native verification builds
a clean executable from the source and a second executable from the
repair, compares their bytes and runs both against the expected stdout.
Native emission and linking run in full. The checker also accepts just
the workload name and log to report counts without native verification.
Compare the direct edits by family separately from cancellations, parent
checks and undo. Exit 3 from the session indicates partial coverage.

### Filtered scans with an indirect array owner

Build the transform and the runtime together. The private scan callback
now takes the address of the pointer that supplied the array owner as
its ninth argument. Regenerate any instrumented guest objects built
against the eight-argument callback.

For a fresh `p`, set `SLICE_BRANCHES=1 SLICE_FILTERED_SCANS=1` when
running `bash "$t/build.sh" "$p" "$n" --legacy`. Build `check_binary` as in the
signed guest test. Then run the following in the repository root.

```bash
SLICE_FILTERED_SCANS=1 SLICE_BRANCHES=1 SLICE_PAGE_FILTER=1 \
guest=filtered_guest corpus=fixed-probes bash -c '
    source "$(dirname "$0")/record_guest.sh"
    "$p/check_binary" filtered
' "$t/record_guest.sh" "$p" "$n" "$p/filtered"
```

The guest loads an array through a containing object. A zero slot takes
two conditional branches to the increment. The transform follows the
empty edge through phis and comparisons against zero, rejecting other
operations. Only the array address calculation and increment may use
the induction variable. The loop must load the owner from the same
address on entry and on the backedge. Writes touching that pointer,
the array field or the bound interrupt the proof. The next iteration
confirms the previous visit. During repair, visits may move over proved
empty slots while preserving order. This path never exchanges visits
with effects. The 1,024 destination indices used for independent visits
are allocated on demand and freed when recording closes.

In `0000.bin`, records at slots 5 and 6 supply bytes 0 and 255.
In `0001.bin`, the first record moves to slot 4 and the payloads become
63 and 150. The output still has two records. A control with slots 13
and 3 reverses the bytes, and a control with both records at 5 keeps
only the second byte. Each control must refuse the old order and then
repeat `0001.bin` with zero dispatched operations. The checker compares
the generated and single-step counts for all 2,715 proposals and
requires at least one changed visit. The session compares every
candidate, including cancellations, with its ordinary output.

To exercise this path in the compiler, use the same build settings and
set `SLICE_SCANS=1` when running the mixed and alias workloads. Set
`SLICE_RETURNS=1` to check the recorded comparisons on a replacement
lookup. Keep scan and lookup coverage separate. A later fixed read, a
different visit order, or a real change in lookup result can still
require refusal.

### When an empty lookup moves onto a fixed store

Set `SLICE_ZERO_PATHS=1` alongside `SLICE_BRANCHES=1 SLICE_FILTERED_SCANS=1`
when building the instrumented compiler. Set `SLICE_FIXED_READS=1` in
addition to the options under [Comparing all supported candidates](#comparing-all-supported-candidates)
when running it. These options require a new recording.

If an indexed load first read zero, the recorder can follow an alternate
path through a fixed word from the same fill. It evaluates instructions
from the guest, including a switch with up to 64 cases and the incoming
edge of the return phi. For integer results the original empty edge must
return zero directly. The alternate path must return the same value
within 1,024 instructions without an unsupported operation. A call or
store stops this proof even if the return value could match.

The recorder checks the fill serial and address on each candidate word.
It keeps three extra positions per bucket for collisions and releases
them when recording ends. The frozen guard keeps the comparison bytes
and their producers. On a later edit, selecting the same position with
different comparison bytes can still invalidate the guard. In the
inspector follow **Fixed store comparison** from the moving read to the
comparison operands and the next empty slot.

Build `check_binary` as in the signed guest test. Run from the repository
root with absolute paths and an unused destination.

```bash
SLICE_ZERO_PATHS=1 SLICE_BRANCHES=1 guest=zero_exit_guest corpus=contacts bash -ec '
    source "$(dirname "$0")/record_guest.sh"
    "$p/check_binary" zero-exit
' "$t/record_guest.sh" "$p" "$n" "$p/zero-exit"
```

The test checks 2,715 proposals against ordinary execution and compares
single-step and generated repairs. In `fixed.html`, the read at byte 88
compares two unequal bytes, reaches the empty slot at 96 and returns zero.
Making the pair equal must stop at guard 159. Moving to byte 104 would
set a flag before returning zero. This path must stop at guard 129 and
`effect.html` must identify the unsupported instruction. Both refusals
leave the accepted parent reusable with zero guest operations.

### When a successful lookup changes its starting slot

Set `SLICE_MOVED_STARTS=1` alongside `SLICE_RETURNS=1` and the
fixed-store options above. Start a new recording. The session uses
the same instrumented guest. For a load that read a known nonzero word
and returned it, the recorder tries each earlier occupied slot in the
same fill. It substitutes the candidate index in the live inputs and
follows the guest instructions until they return the original word.
Guard 160 retains the starting read, its new occupant, the original
writer's required position and the intermediate dependencies. Guard 157
requires a complete path when the read no longer follows its writer.
The final collision check still compares the selected store identity.

If an alternate path tests a byte for equality or inequality, it can
depend on a previously recorded comparison with exactly the same opcode,
widths, producer IDs, constants and result. The recorder follows byte
sources through phis, freeze and the selected operand of a select.
An address use, a returned byte, or another unproved use keeps the exact
byte. Both an equality test and its terminating-zero test must hold.

In the mixed suite, inspect input `0212.tower` from `0000.tower`. The
read starts at byte 64 and finds the original item at byte 72. Two
bytes compare equal after both change. The inspector links the read
to both writers and the comparison dependencies. Run
`"$p/session" --check-memory` for the 96 position and index combinations,
the five comparison controls and the ten proposals in `verify_moved_start`.
These include cancellation, divergence of either comparison, a moved
intervening store, undo and three repeats that execute zero operations.

### Finding the same item after two stores move

Set `SLICE_SHIFTED_EXITS=1` in addition to `SLICE_EARLY_HOLES=1`,
`SLICE_RETURN_PREFIXES=1`, `SLICE_RETURNS=1`, `SLICE_MOVED_STARTS=1`
and the preceding fixed-store options. Start a fresh recording.
For example, in the mixed suite change `0000.tower` to `0007.tower`.
In the inspector, lookup 108669 finds the same item after writer
106892 moves from byte 520 to 536 and writer 100554 takes its place.
The sought item moves from 536 to 560.

The recorder follows the alternate guest instructions with the
replacement word in the vacated slot. It requires the same dynamic
byte producers and comparison operands, in order, for the prefix it
reuses. Both stores retain position dependencies. The old slot of
the second store must be empty for a miss or contain the original
item for a hit. The final collision check still applies. The inspector
shows both stores on the shifted miss (161) and hit (154).

Build `check_binary` as in the signed guest example. Set `guest=shift_guest`
and follow the compilation and linking steps in `record_guest.sh`
through `cd "$d"`. In this directory the checker generates the inputs
and runs the ordinary executable itself.

```bash
SLICE_BRANCHES=1 SLICE_ROUTES=1 SLICE_PROBES=1 SLICE_FIXED_PROBES=1 \
SLICE_INDEXED=1 SLICE_AUDIT=1 SLICE_NULL_EXITS=1 SLICE_BATCH_WRITES=1 \
SLICE_REFUSALS=1 SLICE_CONTACTS=1 SLICE_EARLY_HOLES=1 SLICE_SHIFTED_EXITS=1 \
"$p/check_binary" shift
```

Seven input bytes give an initial miss. An eighth installs an item at
the start of the search. In both runs, moving a store into slot 12
extends the search around the end of the table. Moving the first two
stores then shortens it. Changing the labels so that the replacement
matches first must refuse reuse. Repeating the published input after
that refusal must execute zero operations. The checker also reruns the
hit with the optimization disabled and checks for two more refusals.

### When both the read and the writer move

Add `SLICE_CONTACT_EXITS=1` to the preceding settings. The new guard
(162) tracks the read position, the incoming store, the unscaled
element index when present, and the writer that can shorten the search.
If the read encounters the store, check the comparisons and the vacancy
selected by the last writer. A change to the other vacancy can stay
idle. Two indices that wrap to the same byte address still need to
agree as indices. The inspector shows the selected vacancy and links
to the operand that blocks a proposed repair.

An occupied read can also meet a different writer on the next edit.
To reuse a miss after this displacement, check the arriving word and
the displaced word at its new slot, then prove the later slot is empty.
The original producer must belong to the same allocation and offset.
A newly successful comparison or a collision blocks publication.

Run the `contacts` and `occupied-contacts` commands above in new
directories with `SLICE_CONTACT_EXITS=1 SLICE_EARLY_HOLES=1` exported.
In each directory check `short.log` (one rejection in six proposals)
and `moved-chain.log` (two in eight). The second sequence checks both
rejections and a zero-operation repeat after each. The checker also
verifies that disabling the new proof refuses the displaced miss.
Run `"$p/session" --check-memory` for the selector, index overflow,
position exchanges and inactive-vacancy dependency tests.

### Measuring linked executables from one compiler history

Use a private Linux x64 build and the generated, trusted mixed corpus.
The opt-in `SLICE_EXECUTE` mode **runs the linked programs**. Use a new
working directory. This example assumes absolute `p`, `n` and `t` as
above, the compiler guest built with `SLICE_FILTERED_SCANS=1`,
`SLICE_ZERO_PATHS=1` and `SLICE_BRANCHES=1`, and a built
`check_workloads`. Generate the 321 mixed sources and their `.cold`
Foundation files as in the mixed example. Before measuring, make a
native CLI reference and an independently calculated stdout file for
each source.

```bash
set -euo pipefail
d="$p/linked"
mkdir "$d"
cp "$p/mixed-functions/"{0000..0320}.{tower,cold} "$d/"
bash "$t/ordinary.sh" "$p" "$n" "$d" "$d/worker" worker
"$p/check_workloads" mixed-stdout "$d"
cd "$d"
for file in {0000..0320}.tower; do
    stem=${file%.tower}
    "$n/tower" "$file" --jobs 1 --emit exe -o "$stem.cold.exe"
    "./$stem.cold.exe" | cmp - "$stem.cold.stdout"
done
```

In that directory submit every revision in order, including those
that require a full build. The worker uses the same uninstrumented
compiler and a single job for both sides of the comparison.

```bash
export LC_ALL=C
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_SEARCH=1 SLICE_ARRAY_READS=1
export SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1 SLICE_LIVE_ARMS=1 SLICE_NULL_EXITS=1
export SLICE_EXTEND=1 SLICE_WALK=1 SLICE_FIXED_PROBES=1 SLICE_FIXED_EXTEND=1
export SLICE_ACTIVATIONS=1 SLICE_READERS=1 SLICE_REFUSALS=1
export SLICE_BRANCHES=1 SLICE_CONTACTS=1 SLICE_ROUTES=1 SLICE_SEAL=1 SLICE_RETURNS=1
export SLICE_EARLY_HOLES=1 SLICE_RETURN_PREFIXES=1 SLICE_VISIT_PAIRS=1 SLICE_FIRST_FIXED=1
export SLICE_FIXED_READS=1 SLICE_MOVED_STARTS=1 SLICE_SHIFTED_EXITS=1 SLICE_CONTACT_EXITS=1
unset BATCH_SLICE SLICE_COVERAGE SLICE_ENTRY SLICE_MODULES SLICE_RECYCLE SLICE_LIBRARY SLICE_PROGRAM_OBJECT
export SLICE_NATIVE="$n/tower" SLICE_EXECUTE=1 SLICE_WORKER="$d/worker/guest.so"
export SLICE_PATHS=1 SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_SPLICE=1 SLICE_LEARN_DIR="$d"
/usr/bin/time -v -o run.time "$p/session" {0000..0320}.{tower,cold} > run.log
"$p/check_workloads" linked run.log
cmp accepted.exe 0320.cold.exe
cmp candidate.stdout 0320.cold.stdout
```

The checker requires 320 ordered trials and 321 stdout matches. It
reconciles accepted edits and guard misses with operation, timing,
backend and source counters. On success the candidate must match
clean Foundation, the independent executable and the direct build.
On a guard miss the direct compiler supplies the executable. In both
cases execution must succeed and stdout must match before rename.
The old history remains usable after a full build. A return to that
history may require relinking even if zero opcodes run.

Compare the checker's `direct_ns` and `with_checks_ns` for edits alone.
The former covers compilation from source. The latter includes source
input, repair attempts, verification, backend work, execution and
publication. Subtract the direct compilation only on a successful
repair. Charge the whole fallback on a miss. The session's summary
`source_ns` also includes the initial compilation. Report `setup_ns`
and the initial executable separately. The external timer covers both
sides together. The backend and linker remain opaque.

## When the last read becomes unreachable

Run `session --check-memory` to exercise `verify_earlier_return`. The
original search misses at byte 24 and returns at 32. A replacement
writer can now arrive at 32 while the matching item moves to 24 or
40. In the first case a successful comparison at 24 ends the search.
In the second case the search must continue past the replacement.
An arrival at 32 alone cannot prove either outcome.

The `replaced_last=13` checks run with and without a matching earlier
comparison. They count dispatches at both reads, cancel and retry the
edits, undo the move and check identical input. A gap before the match
or two writes to the same destination must still block reuse.

## When another writer occupies the exit

Use the mixed corpus in **Comparing all supported candidates**. Build
the guest with `SLICE_BRANCHES=1 SLICE_ZERO_PATHS=1 SLICE_FILTERED_SCANS=1`.
Use the lookup settings through `SLICE_CONTACT_EXITS` from **Measuring
linked executables from one compiler history**, including
`SLICE_EARLY_HOLES=1` and `SLICE_SEAL=1`. Keep the batch settings
`BATCH_SLICE=1 SLICE_COVERAGE=1` for this test. Add the following
before recording in a fresh candidate directory.

```bash
export SLICE_FILLED_EXITS=1
export SLICE_AUDIT_FILLS=1
```

The first option allows a previously empty slot to have a new writer
when a read-only lookup can still prove the same null result. Each
alternative checks the incoming writer's position, additional bytes,
intervening producers and the new vacancy. The original search still
checks its own prefix. An earlier return can make the extension idle.
Guard 163 identifies a proven alternative. Guard 164 blocks an occupied
exit when no alternative holds. A changed match or conflicting store
must still stop publication.

The second option checks the recorder's continuation against interpreting
the complete alternate arm. It adds recording work. Unset it for timing.
The temporary continuation holds at most 16 live scalar inputs at the
load. It is used only while constructing the guards for this read. A
write that could change a previously read byte precludes that join.
The recorder then checks the complete arm. The inspector links both
writers and names the vacancy that ends the lookup.

Run `"$p/session" --check-memory` for the matching and nonmatching
cases, partial overlap, a change to a live input, cancellation, retry,
undo and no-op checks. To inspect the first recovered path
from the initial source, run the following with the same lookup settings.

```bash
(
    unset BATCH_SLICE SLICE_COVERAGE SLICE_CANDIDATES
    d="$p/mixed-functions"
    SLICE_INSPECT="$d/filled-exit.html" "$p/session" \
        "$d/0000.tower" "$d/filled-exit.foundation" "$d/0192.tower" "$d/0192.cold"
    cmp "$d/0000.cold" "$d/filled-exit.foundation"
)
```

For this edit, follow the store at byte 1736 through the new occupant
at 1760 to the empty slot at 1776. Dynamic row numbers can vary by
recording. The extra alternatives increase recording time and retained
memory. Leave `SLICE_FILLED_EXITS` unset to measure the control.
