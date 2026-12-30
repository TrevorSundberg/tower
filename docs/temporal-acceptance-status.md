# Temporal opcode acceptance status

### Acceptance criteria from December 21

[General re-execution](temporal-opcode.md#direction-general-re-execution)
applies to every edit. Report **wrong results, refusals and fallbacks**
as three separate counts. Any nonzero count fails. Earlier refusals are
open failures, including the 31 in the 393-of-424 mixed run and the 18
still present with the later optional optimization. The 21 full builds
in the linked comparison also fail the fallback criterion.

Check each revision in the mixed, message, import, numeric and function
sweeps and in new insertion, deletion and length-changing sweeps. Use a
separate fresh execution as the oracle. Keep cancellation and undo checks
and verify the accepted parent after cancellation.

- Compare results across interpreters and compiled engines, including
  observed heap addresses and thread limits. A trap or recording limit is
  valid only when the fresh run reaches it too. Stop a trapped history at
  the trap.
- Compare live occurrences and the semantic digest with the fresh history.
  Bound live bytes by `9/8 × fresh history bytes + 4096`.
- When repair executes at least 90% of the fresh run, require repair time
  at most `1.5 × fresh time + 0.5 ms` and peak memory at most the accepted
  history plus one fresh history. Count violations of each limit separately.
  Each mismatch or limit violation fails acceptance.

### December 29 · Allocation lifetimes in shifted calls

An insertion in the imported Stronghold operand moved three reusable
call intervals by 12 rows. [Sharing the aligned writer pages](temporal-opcode-research-journal.md#december-29--allocation-lifetimes-in-shifted-temporal-calls)
saved 86.6 MB of private repair storage on insertion and 86.9 MB on
deletion in the first comparison. The live history grew by about
167 KB on insertion. All four edits matched a fresh recording down to
each writer and its allocation. Repair still inspected more than
31 million operations per edit and took longer than ordinary compilation
through Foundation. The full compiler sweeps remain open.

The merged callback passed 64 cold Wasm launches. Two extended runs
each accepted 10,339 edits per target. Each run had zero wrong results,
refusals, fallbacks, history errors and excess peaks on both targets.
Native timing passed. Wasm missed two deadlines per run, first in
recursion and source growth, then twice in the import scan. Both runs
fail timing acceptance.
Separate cold Wasm follow-ups had seven timing misses across 48
launches and seven more in 20 default source growth launches. The
paired eager compilation run is diagnostic only.

### December 29 · Following an incoming value through arithmetic

In a [linked interval](temporal-opcode-research-journal.md#december-29--following-an-incoming-value-through-arithmetic)
with an unchanged input packet, the host inspected only the affected
load, add and store on each of 2,048 edits. Previously it inspected 71
visits on x64 and 72 on Wasm. Each version executed three operations.
Every accepted result matched a fresh history. The extra reader index
and packet cache increased retained bytes on this example. None of the
four measured Intgine corrections inspected fewer visits. The compiler
and game still need cheaper handling of changes that reach control flow.

The callback, recursive, source and import splice checks passed 468 edits
per target in a focused run. A separate baseline Wasm import scan missed
the deadline on revision 9. Treat that as an open timing failure.

### December 29 · Consecutive loads and scalars

The [shared validator](temporal-opcode-research-journal.md#december-29--validating-consecutive-loads-and-scalars-in-the-same-lane)
reduced dispatches into the visitor by 35% during an Intgine movement
correction. The guest executed the same operations. All three measured
corrections still exceeded a 45 Hz tick. The Stronghold insertion and undo
matched fresh histories and clean builds. Each repair executed about
32 thousand operations but inspected 31 million and still took about
9 seconds versus 1.6 seconds for ordinary compilation through Foundation.
Changing the imported operand from 23 to 24 reran 526 operations.
The final writers of all 71 bytes of the later independent function's
Foundation stayed reusable. Inserting a digit moved that output by one
byte and reran all 32 writes to it. Both edits still inspected over
31 million operations.

Native x64 and Wasm each accepted 11,950 edits in the extended suites.
Wrong results, refusals, fallbacks, history failures, slow repairs and
excess peaks were each zero there. In a separate series of cold Wasm
processes, three import scan repairs missed the deadline at revision 9.
A separate Wasm bulk expression check missed once at revision 129.
After merging byte recovery, a standalone Wasm callback check missed
once at revision 2. After a compiler update, nine further standalone
misses covered callback and import scan.
Another refresh missed import scan revision 9. In the next 256 processes
there were two more misses on that edit and one on callback. On the
06a2cbc64 base callback missed twice more. On 170dc5181 it missed
three more times. The full gate also missed Wasm literal scan revision
36, bringing the count to 24 timing failures. That edit ran 487 of 534
operations in 3.312 ms against a 0.695 ms limit. The following 64
isolated launches passed. The cause of the outlier remains open.
Four additional misses with phase timers and one with Wasm compilation
tracing are separate. The full compiler sweeps remain open.

The linked host now measures preview storage even when no load observes
an incoming edit. The seven-byte test charged 192 bytes on x64 and 128
on Wasm, falling by 64 bytes on retry after discard reused the inbox.

### December 28 · Shifting links in the compiler's history

In the [Stronghold insertion and undo](temporal-opcode-research-journal.md#december-28--sharing-memory-dependencies-across-shifted-calls),
sharing immutable memory links reduced peak private draft storage by
443 MB on insertion and 444 MB on undo. The insertion kept an extra
0.89 MB live. Both histories matched fresh recordings, and the clean
and repaired native artifacts matched. Repair still took over 9 s
versus about 1.6 s for ordinary compilation through Foundation.

The extended sweeps passed 11,279 edits per target on native x64 and
Wasm. In a separate timing series, Wasm import scan missed twice,
including the 1,000-byte undo from Jenkins #1326. Both misses fail
acceptance. The shared runtime and the full compiler sweeps remain open.

### December 27 · Compiled callbacks before a changed decision

After integrating the incoming word index, the [two-read and
linked-history checks](temporal-opcode-research-journal.md#december-27--preserve-the-first-read-across-linked-intervals)
passed on x64 and Wasm. On the updated gameplay build the no-aim
input took 2.43 ms through projection and skipped all guest work
in the next 189 ticks. One aimed shot took 345 ms. Its 23,851
executions still required inspecting 4,240,045 occurrences.
These separate runs include intervening gameplay and recorder
changes. The expensive case remains open.

The [linked heap audit](temporal-opcode-research-journal.md#december-27--choose-the-repair-path-before-dispatch)
found 120 repeated compiled callbacks across five 190-tick Intgine
corrections. Checking packet dependencies before dispatch removed
all 120 in those cases. A native and Wasm sweep each checked 3,072
accepted edits against fresh histories with zero wrong results,
refusals or full recordings during repair. There were no broad edits
in that sweep. Sustained fire still took 432 ms through projection
and a single fire input without aim inspected 4.38 million occurrences
to execute 1,307. These measurements precede the repeated incoming
word index in `6efc92909`. Both targets also passed the combined
discard and retry check after integration. The correction deadline
remains open.

### December 27 · Changes a linked interval never read

On the [linked heap test](temporal-opcode-research-journal.md#december-27--unread-bytes-between-linked-intervals),
768 of 1,024 corrections per target changed only unread inputs. The
receiving interval dispatched and inspected zero guest instructions
in those cases. Later removing an overwrite exposed the corrected input.
The other 256 edits reached a load and used ordinary repair. The test
passed on x64 and Wasm, including a follow-up edit after the incoming
byte and the covering store changed together. On the frozen game
fixture, a 190-tick unused flag correction took 0.74 ms through
projection. An aimed shot still took 358 ms and inspected 4,395,649
operations. Some short Wasm timings regressed.

### December 27 · Memory links in indexed calls

The [retained compiler comparison](temporal-opcode-research-journal.md#december-27--compress-the-compilers-memory-dependencies)
reduced grouped memory links from 720.4 MB to 467.7 MB on the
Stronghold imported alias edit. Live history fell from 4.97 GB to
4.72 GB. All 626,779,058 occurrences and the semantic digest matched
the fresh history. The single accepted repair took 7.93 s versus
7.04 s previously and 1.71 s for ordinary compilation. This change
saves memory. Compiler latency, broad edits and linked gameplay
validation remain open.

### December 26 · Packed compiler history

On the [Stronghold alias edit](temporal-opcode-research-journal.md#imported-producer-under-stronghold)
the serial LLVM host kept 4,971,225,475 bytes live, down 6.71% from
the previous byte indices and 60.86% from the same host with visit
packing disabled. Each layout matched its own fresh digest and all
626,779,058 occurrences. The new layout took 7.22 s to repair and
1.67 s for ordinary compilation through Foundation. Inspecting
31.1 million rows for 4,173 dispatches still costs too much. This
single edit leaves broad compiler timing and the full sweeps open.

### December 26 · Forward distances in the compiler's history

On the [Stronghold import edit](temporal-opcode-research-journal.md#december-26--repeated-forward-distances)
the shared LLVM host retained 5.33 GB after repair, down from 5.91 GB
on the same compiler objects. Both runs dispatched 4,173 operations
and inspected 31.1 million. All 626,776,113 occurrences and the semantic
digest matched each fresh recording. The compressed run took 7.14 s
to repair versus 1.64 s for an ordinary compile. This covers one pair
through Foundation. Compiler latency, broader edits and the remaining
backend stages are open. The Wasm timing failures remain open too.

### December 26 · First Wasm edits

Jenkins 1176, 1177 and 1181 missed the broad edit time limit.
The [small binding table measurements](temporal-opcode-research-journal.md#december-26--small-binding-tables-and-first-wasm-edits)
show lower median worst-case recursion time across 200 pairs. The
source scan took about the same time. Both targets passed the five
extended sweeps locally with the final change. The intermittent
timing failures remain open pending independent qualification.

### December 26 · Memory producers across retained compiler calls

The [Stronghold alias edit](temporal-opcode-research-journal.md#december-26--share-the-memory-producers-of-retained-calls)
retained 5.91 GB, down from 6.18 GB. The [repeat with corrected peak sampling](temporal-opcode-research-journal.md#corrected-stronghold-compiler-measurement)
measured 1.28 GB of draft storage, down from 2.24 GB. The compiler dispatched 4,173 guest
operations and inspected 31.1 million. All 626,774,591 rows matched
the fresh history, including producer links. Both targets also passed
8,639 accepted revisions each in the five extended guest sweeps.
In the repeat the compiler edit took 7.85 s versus 1.82 s for ordinary compilation.
The full compiler sweeps and a latency advantage remain open.

### December 26 · A shifted call and a Stronghold alias edit

The [recursive allocation fixture](../scaffolding/tests/native_opcodes/recursive_slots.tower)
checks which resize produced the byte read by the caller after the old
address was reused. Both native LLVM and Wasm passed 8,639 accepted
revisions each across the extended heap, recursion, trap and callback
sweeps. Wrong results, refusals, fallbacks, history failures, slow edits
and excess peaks were each zero on those runs. Intermittent deadline
misses in other runs remain open.

In a separate [retained compiler measurement](temporal-opcode-research-journal.md#december-26--bound-allocation-tracking-to-each-reused-call),
changing an imported Stronghold pointer from `&x` to `&n` changed the
guest output from 96 to 119. The compiler dispatched 4,173 operations
and matched the fresh history, Foundation, diagnostics and native products.
It still inspected 31.1 million operations, retained 6.18 GB and took
7.60 s against 1.68 s for ordinary compilation. The smaller allocation
bitmap saves temporary space inside a reused call. Compiler latency,
live storage and instruction-level reuse inside LLVM remain open.

### December 26 · Heap lifetimes in the retained Tower frontend

Changing an imported operand from 2 to 23 through an alias dispatched
8,270 of 624,998,869 guest operations. The [serial recorder](../scaffolding/host/native_opcode_serial.tower)
kept every release linked to the allocation it consumed. A temporary
object born and released inside a reused call required no live table
entry. The checked edit matched the fresh digest, all 624,999,830
recorded rows, Foundation and diagnostics. Repeating the input executed
and inspected zero operations.

The [measurement](temporal-opcode-research-journal.md#december-26--release-the-right-allocation-at-a-reused-call)
includes cancellation and a rejected late acknowledgement. The edited
compiler took 10.38 s to repair versus 1.66 s for ordinary compilation
and retained 6.19 GB. Memory and latency remain open. This is the
single-worker frontend through Foundation. The backend and normal CLI
still need retained execution.

### December 26 · Stronghold in the retained Tower frontend

In the [loan fixture](../scaffolding/tests/native_opcodes/retained_frontend.md#edit-a-stronghold-loan),
changing a pointer from `&y` to `&x` leaves the ordinary output at 153.
The retained compiler accepted the edit, reported a Stronghold conflict
at byte 298 in the imported file and emitted no Foundation. Undo restored
the original Foundation bytes. Deleting one digit then produced 132.
Both valid programs matched the independently built objects and executables.

All three edits matched fresh histories and storage bounds. Wrong results,
refusals and fallbacks were each zero. No edit exercised the broad repair
limits. [Repair took 10.81 to 17.31 seconds](temporal-opcode-research-journal.md#december-26--stronghold-admission-inside-the-retained-compiler)
against 1.73 to 2.06 seconds for ordinary execution. This covers the
single-worker source guest through Foundation. The CLI, backend, full
compiler sweeps and latency target remain open.

### December 26 · Reusing later calls after a length change

On the [retained compiler](../scaffolding/tests/native_opcodes/retained_frontend.md),
changing the imported value from 2 to 23 shifted later operations.
The shared serial host reused 50,533,473 more operations without checking
them individually. Both runs executed 8,258 compiler operations.
The change reduced individual inspections from 79,477,355 to 28,943,882.
Repair took 15.677 s after the change and 21.072 s before. Ordinary
compilation through Foundation took 1.700 s.

The [six-update run](temporal-opcode-research-journal.md#december-26--rejoining-top-level-calls-after-a-shifted-return)
included cancellation, an identical input, a syntax error, correction
and undo. All six accepted updates matched fresh histories within the
live storage bound. Wrong results, refusals and fallbacks were each zero.
No edit reached the 90% threshold. This run leaves the full compiler
sweeps, instruction-level evidence for independent functions, retained
code generation and the end-to-end latency goal open.

### December 26 · Moving extended operands across an imported edit

The [retained Tower frontend](../scaffolding/tests/native_opcodes/retained_frontend.md)
changed an imported producer from 2 to 23. The shared serial recorder
kept storage for 480,278,272 of 545,298,958 shifted visits. The old
recorder kept 81,132,288. Both dispatched 8,258 compiler operations.
Repair fell from 47.700 s to 21.903 s and peak draft bytes fell from
10,983,760,751 to 3,699,892,427. Live bytes rose by 10,631,276.
The ordinary frontend still finished in 1.754 s.

The local operand edit, repeat after cancellation and imported edit
all matched fresh histories. No wrong results, refusals or fallbacks
occurred in this small run. See the [measurements and timing failures](temporal-opcode-research-journal.md#december-26--moving-extended-operands-with-a-shared-block).
The full retained compiler sweeps remain open.

### December 25 · Reusing a later compiler call

The [serial host experiment](temporal-opcode-research-journal.md#december-25--reusing-a-later-call-in-the-retained-tower-frontend)
edited a local operand in Tower's own frontend. Individual validation
fell from 79,466,532 to 30,475,824 operations. Both runs dispatched
1,094 compiler operations. The new host reused a second call after
checking the bytes its readers consumed from changed copies. The
local repair took 10.163 s against 18.892 s in the paired baseline.
Ordinary compilation took 1.817 s.

The next edit grew an imported operand. It used the existing shifted
interval and dispatched 8,258 operations. Both repaired histories
matched the fresh digests and visit counts. The full compiler sweeps
and the end-to-end rebuild speed target remain open.

### December 25 · Streaming compression in the shared serial recorder

The [Tower compiler experiment](temporal-opcode-research-journal.md#december-25--streaming-compression-for-serial-temporal-history)
now retains about 6.15 GB after each of two edits, down 52.3% from
12.90 GB. Both edits matched their ordinary output and fresh history.
The local operand took 15.564 s and a longer imported operand took
20.315 s, compared with 1.665 s and 1.647 s for ordinary compilation.
Both edits had zero wrong results, refusals, fallbacks, history
mismatches and storage violations. Neither was broad.

On smaller guests, the x64 and Wasm sweeps each accepted 17,061
edits with 3,813 cancelled proposals. Each had zero wrong results,
refusals, fallbacks, history or storage violations, and zero time or
peak violations among 1,398 broad edits. A separate storage regression
exercises compression in both targets. The full compiler schedules
and broad compiler repairs remain open.

### December 25 · Compiler edits on the serial LLVM host

The [retained compiler driver](../scaffolding/tests/native_opcodes/retained_frontend.md#reproduce-a-compiler-sweep)
can submit the original 424 proposals in each of the mixed and splice
sweeps. All 642 generated files match the archived inputs. A smaller
guest checked the complete schedules, including cancellation and undo.

The actual Tower frontend ran the first replacement and first insertion
in separate sessions, plus an imported operand edit. Across those three
edits there were zero wrong results, zero refusals, zero fallbacks and
zero history or storage violations. None qualified as broad. Each repair
took longer than an ordinary compile. The [measurements](temporal-opcode-research-journal.md#december-25--compiler-sweeps-through-the-shared-recorder)
end at Foundation. Code generation and linking were checked separately.
The remaining proposals and earlier failures are open.

The [imported syntax error and repair](temporal-opcode-research-journal.md#december-25--shifted-calls-in-the-retained-compiler)
also exercise a change in loop length before an unchanged call. Removing
and restoring a semicolon each skipped individual validation of 545,298,241
guest operations. Rewriting the shifted history still touched 545,298,938
rows per change. The comparison includes cancellation, late publication
and a zero-dispatch repeat. It covers the frontend through Foundation.
The normal CLI and the backend still need retained execution.

The [shared block experiment](temporal-opcode-research-journal.md#december-25--sharing-shifted-history-blocks-in-the-retained-compiler)
kept storage for 480,377,344 of those shifted rows on each edit. With
the same compiler objects, deletion fell from 40.796 to 20.218 seconds
and restoration from 42.737 to 25.904 seconds. Peak RSS fell 32.8% and
live history grew slightly. A separate checked run found zero wrong
results, refusals, fallbacks, history discrepancies or storage violations
across deletion, the parent repeat and restoration. Ordinary compilation
still took under two seconds on each of these inputs. Both full compiler
sweeps and the earlier refusal cases remain open.

An additional seven-proposal session on `f7be51a29` exposed one wrong
diagnostic offset shared by the ordinary and retained guests. Both
reported the caller's import cursor. The [corrected guest](temporal-opcode-research-journal.md#december-25--diagnostic-offsets-in-the-retained-compiler)
now reports the file-local byte. In a separate run, shrinking `return 23`
to `return 3` with the semicolon still missing moved the offset from 52
to 51. That edit had zero wrong results, refusals, fallbacks, history
mismatches and storage violations. The recorder examined 604,360,341
operations to dispatch 4,237. Repair took 101.16 seconds against 1.67
seconds for the ordinary guest. Fast compiler rebuilds remain open.

A [live compression experiment](temporal-opcode-research-journal.md#december-25--compressing-live-compiler-history)
cut retained history after two edits from about 12.90 GB to 6.14 GB.
The local edit dispatched 1,094 operations and the longer import 8,258.
Both matched fresh ordinary output and fresh instrumented history.
Wrong results, refusals, fallbacks, history mismatches and live storage
violations each totaled zero. Neither edit met the broad threshold.
The prototype took 17.744 and 28.353 seconds against 15.048 and 19.479
seconds for the existing recorder. It remains experimental.

### December 23 · Explicit diagnostics on serial LLVM and Wasm

The [parser and parity checks](../scaffolding/tests/native_opcodes/serial_traps.tower)
exercise the same compiled objects on two hosts. Counts apply separately
to Linux x64 and Wasm. Each serial edit also discarded one preview.

| Serial guest | Accepted | Trapped | Wrong | Refused | Fallbacks | History mismatches | Over live byte limit | ≥90% repairs | Over time | Over peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Bulk expression | 79 | 40 | 0 | 0 | 0 | 0 | 0 | 31 | 0 | 0 |
| Parity | 16 | 7 | 0 | 0 | 0 | 0 | 0 | 6 | 0 | 0 |

The older sparse host used by the Playground **failed acceptance** on
both targets. It refused the invalid digit in each fixture, two refusals
per target. Its transactional checks verify the diagnostic and keep the
old output intact. A separate probe at the Playground guest API refused
all four invalid digit edits per target across image and splice requests.
The next valid edit succeeded from the previous revision in each case.
Publication of a trapped revision and repair from it remain open there.
The serial results cover private, nonescaping diagnostic strings and
constant offsets. Mutable messages still need temporal byte dependencies.

### December 22 · Compiler routines on the serial LLVM host

The [splice sweeps](../scaffolding/tests/native_opcodes/README.md#compiler-splices-on-the-serial-llvm-host)
ran the same sequences on native x64 and Wasm. Counts below apply to
each target separately. Each guest kept its first recording through
edits, identical revisions, cancellations and undo.

| Guest | Accepted | Discarded previews | Wrong | Refused | Fallbacks | History mismatches | Over live byte limit | ≥90% repairs | Over time | Over peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Enum lookup | 1,000 | 29 | 0 | 0 | 0 | 0 | 0 | 0 | — | — |
| Source NUL scan | 1,200 | 68 | 0 | 0 | 0 | 0 | 0 | 12 | 0 | 0 |
| Import UTF-8 scan | 1,200 | 68 | 0 | 0 | 0 | 0 | 0 | 24 | 0 | 0 |
| Integer magnitude | 1,200 | 60 | 0 | 0 | 0 | 0 | 0 | 100 | 0 | 0 |
| Name equality | 1,000 | 50 | 0 | 0 | 0 | 0 | 0 | 0 | — | — |
| Checked conversion, two sessions | 1,003 | 1,003 | 0 | 0 | 0 | 0 | 0 | 400 | 0 | 0 |

Each check compared a separate fresh recording. For guest traps the
test also checked the specified conversion error and the prefix written
before it. All other outcomes were checked against ordinary output.
The time reference was the fresh recording. Peak covers the serial
host's owned storage for these single-lane guests.
The enum edits moved later reads without changing their order. Matching
one such read by ordinal takes constant time before byte comparison.
In a separate test, a single-lane loop read 96 fixed-size frames. A new
frame that left the carried value unchanged executed only the inserted
iteration. Its deletion executed zero guest operations. One read ran on
insertion and none on deletion. Both targets passed 16 edits and eight
cancellations each, including cases that changed the carried value.
The host still inspects the selected path. Skipping validation of entire
reusable stretches remains open.

These are five compiler routines and a separate conversion fixture.
The whole retained compiler still
fails acceptance, including the mixed sweep above. See the
[measurements and limitations](temporal-opcode-research-journal.md#december-22--ordered-reads-across-compiler-splices).

### Historical measurements

This page lists the acceptance tests, the backends they cover and the
remaining gaps. Dates refer to local runs on this machine. The
[research journal](temporal-opcode-research-journal.md) records the
measurements.

### December 21 · An earlier return retires the last read

The [two return paths](../scaffolding/tests/temporal_slice/README.md#when-the-last-read-becomes-unreachable)
bring the separate mixed test to 404 clean matches in 424 proposals.
There were 376 publications, including 46 undos and 29 parent checks
with zero guest operations, and 28 checked cancellations. The two new
repairs also matched fresh Linux executables and stdout. Thirteen scan
order changes and seven lookup guards still refused repair. The timed
320-edit comparison below predates this change.

### December 21 · Linked compiler output across 320 edits

One retained compiler history [processed 320 consecutive edits](../scaffolding/tests/temporal_slice/README.md#measuring-linked-executables-from-one-compiler-history)
to a 357-byte program with three functions. It repaired 299 through
Foundation and needed 21 full builds. All 321 native executables,
including the starting program, matched separate CLI builds byte for
byte and printed the independently calculated output. Every repair
also matched clean Foundation. No additional histories were recorded.

On a single CPU, compiling from source took 373.91 s for the edits.
The retained run took 184.63 s including attempts, all 21 full builds,
verification and execution. Initial recording and setup took 36.79 s
before producing the first executable. Frozen history occupied
17,960,727 of 65,590,795 bytes. Peak RSS for the paired process was
282,120 KiB. Every successful edit still ran the ordinary native
backend and linker. The workload covers fixed-width edits and the
cost of a guard failure remains close to a full compile.

The separate cancellation and undo run repaired 402 of 424 proposals,
up from 393. It published 374 including 46 undos and 29 repeats with
zero guest operations, checked 28 cancellations and refused 22.
The [moving read test](../scaffolding/tests/temporal_slice/README.md#when-both-the-read-and-the-writer-move)
includes a changed comparison that must refuse the old result.
Thirteen refusals involve reordered scan visits. Nine involve other
lookup guards. General compiler replay, including syntax changes,
and instruction-level reuse inside the backend remain open.

### December 21 · Two stores move in the same search

The retained compiler now handles 393 of 424 mixed proposals. Seven
more changes and two more cancelled candidates matched the clean
builds. In [the two-store case](../scaffolding/tests/temporal_slice/README.md#finding-the-same-item-after-two-stores-move)
an item takes the place of a second writer. The search can still
return the original result if the byte producers and comparison
outcomes establish the shorter path. The binary control also tests
the opposite outcome, where the new occupant matches first.

The mixed run published 366 revisions including 29 repeats without
guest work and 46 undos. It checked 27 cancellations and refused
31 proposals. Frozen history occupied 17,880,500 of 65,279,515 bytes.
Across mixed, message and imported-source inputs, 2,814 of 2,845
proposals matched clean Foundation. The native executable and stdout
checks for the 393 mixed candidates still use separate backend runs.
These tests do not establish arbitrary compiler edits or incremental
native code generation.

### December 20 · Following the original item from a new lookup position

The retained compiler now handles 39 of 50 renames and eight of 20
combined edits in the mixed suite. When changing `loc_1000` to
`loc_1012`, the lookup starts at byte 64, passes another writer and
finds the original item at byte 72. [The recorded comparisons](../scaffolding/tests/temporal_slice/README.md#when-a-successful-lookup-changes-its-starting-slot)
allow both operands to change while their comparison and termination
tests converge. A different producer, changed comparison or missing
intermediate writer cannot establish that path.

Of 424 mixed proposals, 384 matched fresh Foundation, Linux x64
executables and stdout. All 29 parent checks ran zero guest operations.
The message and import suites still matched all 2,048 and 373 proposals,
respectively. Across these suites 2,805 of 2,845 proposals succeeded.
The remaining 40 refused before publication. Frozen mixed history grew
from 17,302,802 to about 17,847,000 bytes, still 72.6% below the size
of its mutable recording. This evidence covers fixed-width edits through
Foundation. Native emission and linking run separately for comparison.

### December 20 · Renaming a local across fixed table entries

The [fixed-store checks](../scaffolding/tests/temporal_slice/README.md#when-an-empty-lookup-moves-onto-a-fixed-store)
let the instrumented compiler follow an indexed read from an empty
word onto a fixed store when the actual comparisons still return zero.
Changing `loc_1000` to `loc_1001` from the initial revision took 327
operations in 192 blocks and changed two output bytes. A real match
and a path that writes a flag before returning zero both refused in the
binary control and left the prior result reusable.

The mixed suite matched fresh Foundation, Linux x64 executables and stdout
on 371 of 424 proposals, up from 333. This includes 28 of 50 renames and
seven of 20 combined edits. Four independent recordings agreed on every
decision, operation count and candidate. Messages and imports retained
their prior coverage, for 2,792 of 2,845 proposals across the three suites.
The remaining 53 refusals involve moving writers and lookup order.
This measures compiler repair through Foundation. The native oracle
still emits and links whole artifacts separately.

### December 20 · Import edits with a fixed first probe

The [retained compiler](../scaffolding/tests/temporal_slice/README.md#reusing-a-lookup-that-returns-an-item)
now repairs all 281 direct changes in the two-file alias suite through
Foundation. All 26 cancelled candidates and 40 undos also produced the
clean output. All 26 parent checks executed zero guest operations.
For input 0178 the compiler ran 409 operations in 250 blocks and changed
six bytes. The first insertion has a fixed starting slot but can meet a
different writer when the order changes. Keeping that dependency lets
the lookup follow the new order.

Across the three compiler suites, 2,754 of 2,845 proposals matched
clean builds. The 91 refusals remain in the mixed suite, including all
renames and combined edits. Frozen history for the import suite grew from
8,414,456 to 9,043,447 bytes with the extra alternatives. Native code
generation and linking still run separately for verification.

### December 20 · All 2,048 fixed-width compiler messages

The [retained compiler](../scaffolding/tests/temporal_slice/README.md#comparing-all-supported-candidates)
repaired all 2,048 changes to a five-digit string literal through
Foundation, including 186 cancelled candidates. The mixed suite repaired
237 of 320 direct edits and the alias suite repaired 279 of 281.
Across all three suites, 2,751 supported proposals matched fresh
Foundation, Linux x64 executables and stdout. All 86 undos succeeded.
All 55 parent checks ran zero guest operations.
The 94 refused proposals include every rename and combined edit.

Message repair and publication took a median 0.270 ms inside the
retained session. The initial recording took 24.22 s. Across 41 sampled
messages a fresh single-worker compiler process took a median 834 ms
through Foundation, including startup and writing the file. Native
compilation and linking were fresh comparisons. Full incremental native
builds and syntax error recovery remain open.

Frozen history used 13,857,513 of 51,513,888 estimated recording bytes
on the message workload. The extra proofs cost 1,136,001 frozen bytes
over the prior run. A separate mixed run used six bytes per dependency
in place of eight and saved about 1.89 MB. Seven binary workloads
matched 19,005 proposals with single-step and generated repair.

### December 20 · Filtered loops and retained lookup results

The [filtered traversal](../scaffolding/tests/temporal_slice/README.md#filtered-scans-with-an-indirect-array-owner)
matched 2,715 proposals, including 187 cancellations. Single-step
and generated repair executed 32,198 guest operations and 5,035 output
writes each. Grouping reduced dispatches to 9,809. Reversing the order
or merging the two occupied slots correctly blocked reuse. Frozen history
used 5,472 of 11,736 estimated recording bytes.

The retained compiler repaired 1,986 of 2,048 fixed-width messages
(1,806 published and 180 cancelled). It handled 235 of 320 direct mixed
edits and 275 of 281 direct edits of an imported producer. All 50 renames
and 20 combined changes in the mixed workload remain unsupported.
Across the latter two workloads, all 55 parent checks after cancellation
executed zero operations and all 86 undos succeeded. Counts can vary
between recordings. All supported proposals in these runs matched clean
Foundation, Linux x64 executable bytes and stdout. Frozen history shrank
by 73–74% compared with the estimated recorder size. Peak RSS ranged
from 235 to 252 MiB.

Those figures apply through Foundation. Native code generation and linking
ran in full for verification. The new [line view](../scaffolding/tests/temporal_slice/README.md#reusing-a-lookup-that-returns-an-item)
separates work exclusive to one line from shared dependencies. Zero
exclusive dispatches do not imply that no shared work ran.

### December 20 · A writer moves to a retained read

In [proposal 42](../scaffolding/tests/temporal_slice/README.md#when-a-writer-reaches-a-retained-read)
the lookup stayed at byte 696. An earlier store moved there from 976.
Four checked byte dependencies, a failed comparison and an empty slot
at 704 established the same null return. Repair changed one output
byte in 187 operations across 148 blocks. The inspector links both
the changed store and the retained read to their history.

The compiler produced 1,918 matching Foundation candidates in 2,048
fixed-width message edits. It published 1,741 and cancelled 177.
All 14 new candidates matched fresh Linux x64 executable bytes and
stdout. The 130 refused edits include 34 that would change the writer
of an occupied read. Frozen history used 11,255,772 of 43,942,812
estimated recording bytes. The native backend still ran in full.

### December 20 · Dynamic probes that start on occupied words

The [scan checks](../scaffolding/tests/temporal_slice/README.md#checking-the-order-of-two-scan-visits)
cover a chain of six insertions, collisions, wraparound and cancellation.
The compiler repaired 1,904 of 2,048 message proposals through Foundation.
It published 1,728 and discarded 176 after checking them. The 20 new
candidates matched fresh Foundation, executable bytes and stdout, as
did the previous 1,884. The remaining 144 proposals stopped before
publication. Native generation and linking still ran in full.

Frozen history used 11,197,252 of 43,749,540 estimated recording bytes,
a 74.4% reduction. Checking stationary visits against just the writers
that could have moved reduced mean supported repair time from 197.87
to 184.08 microseconds in a paired run. These measurements exclude
recording, publication, native generation and linking.

### December 20 · Repair in edited scan order

The [scan test](../scaffolding/tests/temporal_slice/README.md#checking-the-order-of-two-scan-visits)
now handles a writer moving ahead of a previously earlier visit.
The compiler repaired 1,884 of 2,048 fixed-width message proposals,
including 174 checked and cancelled before publication. All matched
clean Foundation, Linux x64 executable bytes and stdout. There were
158 newly supported proposals and no losses. The other 164 stopped
at a memory, order or lookup check. Native generation and linking
still ran in full. This test covers repair through Foundation.

Edit 8 changed one output byte in 112 operations across 79 blocks.
The probe at byte 616 now sees a store from source byte 616 before
source byte 648 and stops at byte 624. Follow the store in the
inspector to see its destination move from 1,216 to 616. Frozen
history used 11,109,676 of the estimated 43,450,580 recording bytes
(74.4% less). The audited process peaked at 248,440 KiB.

### December 20 · Earlier vacancies during a scan

The [compiler message sweep](../scaffolding/tests/temporal_slice/README.md#rejoining-a-later-visit-of-a-lookup)
repaired 1,726 of 2,048 proposals, including 159 cancelled before
publication. All 1,726 matched clean Foundation, native Linux x64
executable bytes and stdout. This run kept all 1,552 previously
supported proposals.
The 322 refusals include 195 cases where a writer would have to run
before an earlier visit. The inspector identifies the affected slot
and links the two source positions. None of the refusals count as
successful rebuilds.

The 612,910 retained edges used six bytes each plus 49,062 bytes
of tables and padding and one spare record. Frozen history fell from
12,272,576 to 11,095,816 bytes on the same dependency graph. This is
74.4% below the 43,409,228-byte recording and 1,023,248 bytes more
than the preceding 1,552-proposal run. Median successful repair through
Foundation was 210.16 µs. The initial recording took 25.19 s. Native
generation and linking still require full runs.

### December 20 · Repair a lookup that still returns null

The [message sweep](../scaffolding/tests/temporal_slice/README.md#rejoining-a-later-visit-of-a-lookup)
now accepts 1,552 of 2,048 proposals, including 138 cancelled candidates.
All matched clean Foundation, Linux executable bytes and stdout. Another
496 stopped before publication. The new checks let the lookup rejoin a
later read when its address and live values agree. In revision 14 the
changed writer reaches byte 240 and the loop resumes at byte 248.

Frozen history held 10,072,568 of 39,319,116 recorded bytes, down 74.4%
from the recording and up 382,688 bytes from the preceding trial.
Supported edits used 163,286 operations in 115,129 blocks. Median repair
through Foundation was 158.42 µs. Native generation and linking still
run in full. This fixed-width edit workload leaves general compiler
edits, diagnostic recovery and end-to-end incremental builds open.

### December 20 · Rejoin the next lookup visit

The compiler repaired 1,495 of 2,048 message proposals, up 41 with no
previous success lost. All 1,360 publications and 135 cancelled
candidates matched clean Foundation, native executable bytes and stdout.
The other 553 were refused. The inspector shows where the changed
loop path reaches the next recorded read with identical live inputs.
See [revision 51](../scaffolding/tests/temporal_slice/README.md#rejoining-a-later-visit-of-a-lookup).

The audited run retained 9,689,880 of 38,539,964 history bytes, a 74.9%
reduction. This costs 763,260 additional retained bytes compared with
the previous trial. Median supported repair took 146.26 µs through
Foundation. Initial recording took 25.16 s. Native generation and
linking still ran from scratch. This leaves general edits, diagnostics
and end-to-end incremental code generation open.

### December 20 · Fixed destinations in a changing scan

The recorder now tracks the source visit for invariant nonzero
destinations. In 1,024 fixed-destination trials, 512 proposals were
published, 128 cancelled and 384 refused because the visit order
changed. A second run with a movable destination gave the same counts.
In compiler proposal 8 the source of the occupied word moves to byte
648, after the visit at 616. The inspector links to the producer that
prevents reuse. The compiler still supports 1,454 of 2,048 proposals.

### December 20 · Lookup continues after a second writer moves

The retained compiler evaluated 1,454 of 2,048 fixed-width message
edits through Foundation. The new lookup checks preserved all 1,305
previous successes and admitted 149 more. The 1,321 publications and
133 cancelled candidates matched fresh Foundation, native Linux x64
executables and stdout. The remaining 594 proposals stopped at 394
store guards, 151 growth probes, 32 indexed reads and 17 branch
checks. Native emission and linking ran separately for each comparison.

The audited recording took 26.20 seconds. The frozen history occupied
8,927,604 of 35,372,252 bytes, down 74.8% from the recording and up
1,526,184 bytes from the earlier frozen representation. Peak RSS was
245,820 KiB. For supported candidates, median repair through Foundation
took 119.56 µs and p95 took 190.09 µs. This experiment trades memory
and repair time for coverage. See the [displaced writer
example](../scaffolding/tests/temporal_slice/README.md#following-a-displaced-writer-during-a-miss).

### December 20 · Probe loops with more than 62 prior writes

The private compiler session evaluated 1,305 of 2,048 fixed-width
message edits. All 1,186 publications and 119 cancelled candidates
matched fresh Foundation, native Linux x64 executables and stdout.
The 61 extra repairs preserved every previous success. The other 743
proposals stopped at a store (560), a growth probe (134) or another
lookup (49). Revision 41 now follows 80 inputs to a probe and repairs
two bytes in 161 operations. Revision 136 follows 74 inputs and repairs
one byte in 76 operations.

The audited recording took 25.02 seconds and retained 7,401,420 of
33,095,108 bytes after freezing, a 77.6% reduction. The additional
dependencies increased absolute retention by 317,663 bytes. Peak RSS
was 243,360 KiB. Median supported repair took 97.55 µs and p95
161.83 µs through Foundation. These measurements include the audit
run's environment. Native compilation remains a separate full build.
The six binary fixtures retained 54–60% less history after freezing.
Generated and single-step replay agreed on all 16,290 proposals.

### December 20 · Longer read-only loops and writer dependencies

The retained compiler processed 1,244 of 2,048 message edits. All
1,128 publications and 116 cancelled candidates matched clean
Foundation, native Linux x64 executables and stdout. The longer loop
proof admitted 22 additional edits. Tracking up to 16 writer positions
admitted another 18. The original 1,204 all stayed supported.

Proposal 342 exercised nine additional indexed stores and four byte
dependencies in one guard. The lookup starting at byte 192 still
returned null at byte 288. Proposal 12 remained blocked. Its report
links the contested read at site 37019 to the later store at byte 840.
The replay refused 804 proposals in total, including 621 at store
guards, 134 at a growth probe and 49 at other lookup guards.

The audited recording took 38.58 s and retained 7,083,757 of 31,772,444
bytes after freezing, a 77.7% reduction. Peak RSS was 242,204 KiB.
Median supported replay took 83.7 µs, p95 119.8 µs. Native generation
still runs separately for each oracle comparison. These timings cover
the retained compiler through Foundation on the fixed-width message
workload. General source edits and incremental native code generation
remain open.

### December 20 · Scan order during a changed insertion

The compiler repaired 1,204 of 2,048 message proposals. That includes
1,091 published edits and 113 cancelled candidates. All 1,204 agreed
with fresh Foundation, native Linux x64 executables and stdout. The
scan order check added 63 repairs and preserved every previous one.
Proposal 31 now checks that the write from source byte 24 occurs before
the visit at byte 40. The latter finds its first vacancy at byte 32.
It changes two Foundation bytes in 138 operations and 91 blocks.

The final run retained 6,973,376 of 31,506,476 recording bytes, a 77.9%
reduction. The audit process peaked at 242,100 KiB. One recording took
29.50 seconds. Median successful repair took 87.6 microseconds before
code generation. The additional dependencies increased the absolute
history size. The native backend still runs separately in full.

844 proposals still refused reuse. Of these, 625 stopped at a store,
113 at a probe in the growing table and 106 at a lookup. These results
cover a constrained message workload in the private compiler session.
General compiler editing, diagnostics and incremental native code
generation remain open.

### December 20 · Reusing a successful lookup after a collision

The compiler repaired 1,141 of 2,048 message proposals. The 1,034
publications and 107 cancelled candidates agreed with clean Foundation,
native Linux x64 binaries and stdout. The other 907 were refused.
In proposal 2 store 94243 took byte 608 and store 98749 moved to byte
648. The lookup checked two byte dependencies, found the same item and
stopped propagation. The edit changed one Foundation byte in 112
operations and 84 blocks.

Frozen history occupied 6,829,450 of 29,359,348 recording bytes, a
76.7% reduction. Supporting more edits grew absolute retained memory
compared with December 19. Recording took 26.64 s. The median supported
repair took 82.70 µs, with p95 of 136.31 µs. These measurements end at
Foundation. The native builds are independent correctness checks.
General compiler edits and incremental native code generation remain open.

### December 19 · Recovering a displaced value from a watched page

This compiler message run evaluated 1,001 of 2,048 proposals.
All 902 publications and 99 cancelled candidates matched ordinary
Foundation, fresh native Linux x64 executables and stdout. The 29 new
cases relative to the 972 below previously stopped at a missing
observation at instruction 105. Proposal 360 shows store 98348 moving
from byte 456 to 952 and the lookup finding an empty slot at 984.
One Foundation byte changed in 69 operations.

The recording took 25.11 s. Frozen history consumed 5,358,716 of
24,089,860 bytes (77.8% less), with peak process memory of 230,056 KiB.
Supported repairs had a median of 46.50 µs. Native code generation
still runs in full and is excluded from repair timing. Store and load
guards refused 1,047 proposals. The experiment remains short of
general minimal compiler rebuilds.

### December 19 · Fields reached through a second lookup entry

The compiler experiment can follow a moved entry to another entry whose
position is fixed. Proposal 24 in that message recording moved the
store from byte 448 to 120. The comparison still failed and the lookup
reached an empty slot at 136. The inspector links the reader to store
98345. Temporal ran 73 operations and changed one output byte.

All 875 published and 97 cancelled candidates matched ordinary Foundation,
fresh Linux x64 executables and stdout. This recording covered the earlier
918 candidates and 54 more. Another 1,076 proposals were refused. Different
address layouts still affect the set that can be evaluated. A control on
the same recording isolated 579 branch proofs that needed fields saved
from fixed stores. These are proof counts, separate from edit counts.

Frozen history used 5,346,010 of 24,064,524 bytes (77.8% less). Peak
process memory was 229,600 KiB. The 44.65 µs median for supported repairs
excludes the initial 22.70 s recording and native compilation. Incremental
compilation still ends at Foundation.

### December 19 · Loop read limits and longer comparisons

The compiler experiment now checks whether a read overlaps any location
the stores in a group can reach, including the original locations. It
also preserves up to 36 byte producers through a comparison. Open the
inspector on message proposal 9 to see scan 13, its permitted range
[0, 1024) and the 14 byte dependencies of the comparison. Proposal 462
checks 16 byte dependencies and cancels before publication.

In that 2,048-proposal recording, 829 published and 89 cancelled
candidates matched ordinary Foundation, native Linux x64 executables
and stdout. Of 1,130 refusals, 958 stopped at store guards and 172 at
load guards. The retained history was 5,329,181 of 24,040,084 bytes
(77.8% less). Peak process memory was 227,668 KiB. The 42.06 µs median
for supported repairs excludes the initial 25.30 s recording and fresh
native code generation. General compiler repair remains open.

### December 19 · Distinct loop traversals

The compiler recorder now preserves a separate number for each scan.
The inspector displays that number and the eligible byte range on a
reused visit or proposed move. In the initial 2,048-message recording,
scan 13 permitted the first proposal's move within [0, 1024). A later
read at site 37019 blocked the second proposal's destination at byte 608.
The first repair ran 252 operations across 148 blocks and changed five
bytes. All 822 published and 86 cancelled proposals matched fresh
Foundation, Linux x64 executables and stdout. The other 1,140 stopped
at guards. A separate recording supported 898. Independent recordings
can have different address layouts and proof coverage.

That recording retained 5,322,248 of 24,028,108 bytes (77.8% less).
Peak process memory was 231,280 KiB. The retained part of compilation
ends at Foundation. Neither the native backend nor rejected syntax
changes have general incremental repair.

### December 19 · Conditional reads in the compiler experiment

In the [lookup experiment](../scaffolding/tests/temporal_slice/README.md#repairing-a-lookup-that-encounters-a-new-writer),
814 published and 86 cancelled message edits matched independently built
Foundation, Linux x64 executables and stdout. The other 1,148 proposals
were refused. An edit that changes a miss to a match still needs a new
continuation. Native code generation still runs afresh for each image.

The session retained 5,775,356 of 24,061,788 recording bytes,
a 76.0% reduction. Peak process memory was 231,732 KiB. Initial recording
took 29.17 s. The first edit dispatched 252 operations in 148 blocks
and changed five bytes in 161 µs. Across the 900 supported proposals,
median repair time was 36.66 µs and p95 was 56.02 µs. These times omit
native generation. During recording,
two temporary tables of 224 KiB each preserved observations for branches
and indirect reads. A third table of 96 KiB preserved fixed words tied
to their original allocation and fill. Auditing the same 12,542 branch
attempts against the direct table alone confirmed all 7,379 original
proofs and recovered 4,638 more. Of these, 3,308 used field observations.
Multiple attempts can concern the same edit.

Coverage varied between recordings. The three-function workload published
only 19 changed sources, plus 29 repeats that ran zero guest operations.
It also checked two cancellations and refused 374 proposals.
This remains an experimental session.

The five binary lookup workloads each passed 2,715 proposals in both
single-step and generated modes. A separate test traverses two occupied
cells, refuses a real match or a moved second writer, and verifies the
published input still needs zero work. The inspector identifies the
failed dependency and links its proposed value to the recorded producer.

### December 19 update on compiler replay

The experimental Linux x64 session repairs both earlier and later exits in
a fixed-start probe. Two binary corpora passed 5,430 proposals against
ordinary execution in both single-step and generated modes, including 374
cancellations per mode. With later exits enabled, the generated runs kept
6,992 and 6,896 bytes of 17,456 recording bytes each. This measures frozen
history and excludes JIT code, recording scratch and guest memory.
The later-exit option remains off by default. It adds dispatches when
the earlier exit alone suffices. See the
[session guide](../scaffolding/tests/temporal_slice/README.md#a-fixed-starting-index-with-a-moving-loop-exit).

The compiler still refuses many edits. It published five changed sources
out of 320 edits to a three-function program. Counting cancellation
attempts, repeats and undo gives 424 proposals, 390 refusals and 34
publications. All 29 repeats of the last published parent executed zero
guest instructions. All 34 results matched ordinary Foundation output.
The session retained 5,282,974 of 23,281,207 bytes. Recording and all
proposals together took 21.49 s and peaked at 227,128 KiB RSS.
The refusal count excludes those cases from any speedup claim. General
compiler repair and consistent behavior across the production execution
engines remain open.

On 2,048 diagnostic string proposals, 166 publications and 26 cancelled
candidates matched fresh Foundation output. The compiler refused 1,856.
With the later-exit option and in-session reports, the inspector identified
a read of the proposed store destination on 974 of those refusals. Of
these reads, 763 saw zero fill and 211 saw a previous store. Different
recordings may stop at different guards. These counts describe one sweep.
Freezing reduced recorded history from 9,931,909 to 2,097,788 bytes.
The [inspector guide](../scaffolding/tests/temporal_slice/README.md#explain-a-blocked-store-destination)
describes the difference between an observed destination and a pinned
original address.

The original diagnostic guest prints a pointer on Linux. A separate
[message guest](../scaffolding/tests/temporal_slice/README.md#exact-message-output-on-linux-x64)
writes string bytes directly. On 2,048 edits from one compiler recording,
161 publications and 21 cancelled candidates matched fresh Foundation,
native executables and the expected stdout. The other 1,866 edits were
refused. The session retained 4,394,835 of 20,582,716 recorded bytes.
Building executables from repaired Foundation still invokes LLVM.

With two tracked modules, changing the producer reached through an alias
changed six output bytes. The compiler ran 212 rows dependent only on the
edited line and 57 shared rows. All 21,200 rows exclusive to the later
function stayed reusable in this recording. A separate native replay
checked edit, repeat, undo and redo. Repeating the same edit ran no guest
operations. The final executable and stdout matched a clean build.

## Required acceptance tests

| Test | Fixture | Graph | Fast | LLVM x64 | LLVM Wasm | Open |
| --- | --- | --- | --- | --- | --- | --- |
| Parser with one bulk read, edit left then right | `whole_program_bulk_expression_fixture.tower` through `temporal_opcode_graph_test.tower` (Graph, Fast) and `native_opcodes/check.tower parser 41 83 1` (compiled) | pass | pass | pass | pass | |
| Convergence (parity 3 to 5) | `whole_program_parity_fixture.tower`, same drivers | pass | pass | pass | pass | |
| Blank-project Base64 and ROT13 | Browser: `whole-program-temporal.spec.mjs`, `checked_graph_editor.spec.mjs`, `stdout-edits.spec.mjs`, `repair-source-trace.spec.mjs`; compiled: `whole_program_rot13_fixture.tower` (`extension`, `restore-write`), `whole_program_digest_fixture.tower` | pass (browser) | pass (browser) | pass | pass | browser cases cover identical input, insertion, deletion, EOF and undo on the shipped site; helper rename and inlining are exercised by the editor cases, not by a dedicated fixture |
| Heap, control flow and effects | `whole_program_heap_move_fixture.tower` (overlapping copies both directions), `heap_regions`, `heap_entry` (address reuse), `retained_resize`, `local_resize`, `branch_arms` (branch flip removing a write), `repair_regions` | pass (heap oracle) | pass (heap oracle) | pass | pass | |
| Compiler self-application | `tests/compiler_source_repair` (Graph decoder in the compiler), `tests/temporal_units` (retained units), `tests/temporal_slice` (sliced LLVM recording of the whole compiler) | partial | n/a | partial | n/a | see below |

## Graph and Fast evidence, 2026-12-19

`tower-execution-tests <scaffolding> temporal-opcodes` on the native build of
4a048f9ed runs the bulk-read parser and the parity fixture through the Graph
interpreter and the Fast interpreter at guest width 4, with the Graph
checkpoint path as the baseline on the same inputs. Each revision compares
output, entry result and every guest byte with a fresh run of the same
fixture. Counts are dynamic occurrences dispatched in the repair; the left
and right columns count occurrences inside `evaluate_left` and
`evaluate_right` for the parser and inside `parity` and `format_parity` for
the convergence fixture.

| Engine | Fixture | Revision | Left | Right | Dispatched | Cold |
| --- | --- | --- | --- | --- | --- | --- |
| Graph | parser `(2+3)*(7-4)` to `(2+8)*(7-4)` | 2 | 4 | 0 | 65 | 1,241 |
| Graph | parser, identical input | 3 | 0 | 0 | 0 | |
| Graph | parser `(2+3)*(9-4)` | 5 | 0 | 4 | 65 | |
| Graph checkpoint baseline | parser, same edits | 1, 2 | | | 451, 434 | |
| Graph | parity `3` to `5` | 2 | 3 | 0 | 19 | 155 |
| Graph | parity, identical input | 3 | 0 | 0 | 0 | |
| Graph checkpoint baseline | parity, same edits | 1, 2 | | | 83, 66 | |
| Fast | parser `(2+8)*(7-4)` | 2 | 4 | 0 | 65 | 997 |
| Fast | parser `(2+3)*(9-4)` | 5 | 0 | 4 | 65 | |
| Fast | parity `3` to `5` | 2 | 3 | 0 | 19 | 127 |

Left-edit repairs also dispatched 7 `parse_digit`, 4 to 5 `parse_group` and
3 `evaluate_product` occurrences; the right subtree executed zero evaluation
instructions after a left edit and the left subtree zero after a right edit.
The parity edit reevaluated `parity` to the same result and dispatched zero
`format_parity` occurrences. The checkpoint baseline replayed 434 and 66
suffix steps for the same edits. Retained index bytes: 324,648 for the parser
history on Graph (1,750 rows), 349,448 on Fast (1,806 rows); 36,312 and
38,312 for parity. The eight CTest cases
`tower-temporal-oracles-{interpret,interpret-fast}` and
`tower-temporal-heap-{opcodes,retirement,fast,fast-retirement,checkpoint,checkpoint-retirement}`
passed in 1.5 to 2.7 s each. Log: build/logs/acceptance/graph-fast-temporal-opcodes.log.

## Compiled evidence, 2026-12-19

`scaffolding/tests/native_opcodes/run.sh` builds every whole-program fixture
twice, plain and instrumented, links both with the recorder and runs the
differential checks; the recipe runs it for x86_64-pc-linux-gnu and
wasm32-unknown-unknown. For the parser and parity fixtures `check.tower`
asserts per revision that the changed site dispatched exactly once, that the
independent site dispatched zero times, that an identical image dispatched
nothing and marked nothing, and that compensating operand edits (revisions
11 to 14) converged before the product and the print. It also rejects a
changed branch (`(2+!)*(7-4)`), refuses to publish a stale or rejected
candidate, and rejects a recorder with false SSA provenance. Guest counts
are compiled occurrences, so they are far smaller than Graph's.

x86_64, `bulk_expression.trace` (retained 22,576 bytes, 29 recorder rows):

| Revision | Input | Guest dispatched | Edges | Changed memory bytes |
| --- | --- | --- | --- | --- |
| cold | `(2+3)*(7-4)` | 64 | 95 | |
| 1 | `(2+8)*(7-4)` | 13 | 16 | 3 |
| 2 | identical | 0 | 0 | 0 |
| 4 | `(2+3)*(9-4)` | 11 | 11 | 2 |
| 6 | `(8+9)*(6-2)` | 35 | 41 | 9 |
| 11 to 14 | compensating edits | 15 to 30 | 16 to 32 | product 0, writes 0 |
| 8 | identical after rejections | 0 | 0 | 0 |

x86_64, `parity.trace` (retained 7,120 bytes, 12 recorder rows): cold 13
guest dispatches; `3` to `5` dispatched 4 with the format call reusable;
identical 0; `4` (parity 0) dispatched 6; identical 0.

wasm32, same checks: `bulk_expression` cold 64 guest dispatches, revision 1
(`(2+8)*(7-4)`) 13, identical 0, revision 4 (`(2+3)*(9-4)`) 11, compensating
edits converged with product 0 and writes 0, retained 13,728 bytes;
`parity` cold 13, `3` to `5` dispatched 4, identical 0, retained 4,432 bytes.
The complete wasm32 suite passed in 167 s wall (log:
build/logs/acceptance/native-wasm32.log); x86_64 in
build/logs/acceptance/native-x86_64.log.

Heap, control flow and effects on both targets: `heap_move` reported
"Overlapping moves, realloc and renewed heap lifetimes matched both fresh
streams" (overlapping copies in both directions, a realloc, an aliased
16-bit store, a free, and a new allocation reusing the address, with stdout
and stderr compared against fresh execution); `branch_arms` reported
"Inactive select, stream change and undo matched fresh ordered writes" (a
branch flip that removes a prior write and moves a write between streams);
`heap_branches`, `heap_regions`, `heap_entry`, `retained_resize` and
`local_resize` passed their revision sequences; `rot13` passed its
extension receipt and `rot13_unoptimized` restored five writes
(`restored_write_edits=5`) after reopening an arm.

Browser evidence for the blank-project cases comes from the complete release
suite run alone on the packaged site of 4a048f9ed on 2026-12-19 (239 passed,
one configured skip): "regular Graph execution repairs stdin and preserves
guest state", "blank project attributes short and clipped Base64 removals to
the previous writes in every pane", "blank editor checked Base64", "blank
editor repairs only the affected bulk expression subtree", "Fast repairs the
rolling hash across EOF, a top-level return and bulk digest with a trailing
newline", "automatic stdin edits highlight the changed stdout bytes in all
three panes", "Graph shows disjoint removals at their previous display
coordinates" and "a retained script shows Graph operations from the current
input repair". Log: build/logs/temporal-publish/browser-w6.log.

## Definitions and instrumentation

Every engine records which dynamic occurrence produced each consumed value,
byte version, address and control decision in the shared
`TemporalOpcodeHistory` (`scaffolding/compiler/temporal_opcode_types.tower`),
and the repair queue reevaluates consumers of changed producers until
results converge (`temporal_opcode_repair.tower`). Instrumentation is an
ordinary compiler request: `temporal_opcode_request` binds the checked
top-level entry; the Playground's whole-program switch issues it for the
project entry (`playground/src/app.mjs`, `execution-worker.mjs`), and the
compiled profile `tower.temporal.opcodes.v1` emits
`tower_native_record_v1` for LLVM targets (`scaffolding/backend/native_opcodes.tower`).
The differential checks above count recorder work (`recorder_rows`,
`edges`, `validated`) separately from guest dispatches and require zero
guest dispatches for an identical input.

## Compiler self-application

Three clients exist and none yet meets the criterion in full.

- `scaffolding/tests/compiler_source_repair`: the compiler's UTF-8 decoder
  and two checked Graph entries (root scan and import validator) run as
  temporal guests inside a native compiler session; operand edits converge,
  a NUL replacement retries after cancellation, undo restores. Its separate
  `minimal` control still fails: the compiler rechecks and lowers an
  independent body after an operand edit.
- `scaffolding/tests/temporal_units`: two retained native units with
  temporal file histories; a one-digit edit in a library of single-line
  exported functions is repaired by body admission. Other shapes recompile
  the unit.
- `scaffolding/tests/temporal_slice`: the whole compiler linked as one LLVM
  guest with a dynamic slice recorder. Fixed-width literal edits replay in
  microseconds with exact Foundation and object matches; string, length and
  mixed edits are refused when a tainted branch changes and need a 12 to
  18 s re-recording. The journal entries of 2026-12-17 to 19 give the
  sweeps (for example 166 of 2,048 string edits accepted from one history,
  2,046 of 2,048 fixed-width edits with 24 histories) and the store
  statistics that show why retaining a separate large record for every
  store is expensive (1.3×10^8 scalar stores per small compile).
  In a later message sweep, one recording supported 900 of 2,048
  proposals through Foundation emission, including 86 cancelled
  candidates. The other 1,148 stopped at memory guards. A longer
  read-only lookup can now prove that a different search still returns
  null, provided every dependent byte, writer and vacancy is valid.
  Native code generation still runs separately in full.
  `SLICE_ACTIVATIONS=1` adds the actual call tree to the HTML inspector.
  The 181-byte diagnostic fixture attributed 288 dispatches to compiler
  calls and another five to output writes. The repeat had zero dispatches.
  The history retained 2,493,706 bytes including the call index, down
  from 10,200,133 bytes before freezing.
  In the two-module alias fixture the imported producer and its caller's
  folded value both changed. Of 269 dispatches, 212 depended exclusively
  on the edited line and 57 on several lines. None of the 21,192 rows
  exclusive to the later function's line ran. A sweep with just the
  producer tracked handled only 270 of 65,536 consecutive operand changes.
  Those 270 sources matched clean Foundation, executables and stdout.
  Tracking both files for the selected edits gave 335 publications and
  25 cancellations with no refusals. The HTML report distinguishes
  shared input dependencies from those exclusive to a single line.
  Repeating that selection 32 times in one recording exercised 11,489
  proposals including 789 cancellations and 800 identical inputs.
  The results matched the independent Foundation references. The
  inspector shows which later read prevents moving a recorded store.
  Two different guard failures remain on the first two consecutive
  operand changes. The first now stops at the read before insertion
  at offset 320. A later fixed read pins the earlier writer there.
  The second cannot vacate
  offset 1896 because a later lookup reads it. The larger count
  measures repeated use of the same 270 supported edits.

Open work includes following a changed branch inside the compiler without
re-recording the whole run, resolving the remaining cross-file guard
refusals, and comparing syntax error, repair and undo sequences with
clean builds at each revision.

## Performance and completion

Measured on this machine (Xeon Gold 6130, 15.36-CPU quota, LLVM 19):

- Graph and Fast parser repair: 65 dispatches against a 1,241 (Graph) or
  997 (Fast) cold run and 434 for the checkpoint baseline's suffix replay;
  parity 19 against 155 cold and 66 checkpoint.
- Compiled parser repair: 11 to 13 guest dispatches, 0.1 to 0.17 ms wall on
  x86_64 (first wasm32 edit 2.5 ms, later edits 10 to 21 µs), 22,576 bytes
  retained (13,728 on wasm32).
- Compiler harness: 79% history compression on text-small (7,467,930 to
  1,498,980 bytes), replay median 3.35 µs per accepted proposal, recording
  17.9 s per source.
- The two-module compiler recording retained 3,058,257 of 14,243,747
  bytes including the call index. The recorder verified every packed
  dependency and all 5,360 calls before releasing the original arrays.
  Peak process memory still reached 205,252 KiB in the repeated test.
  Rejecting reads of pinned slots earlier saved 1,841 operations over
  280 refused proposals. It did not increase the number of supported edits.
- The [vacated word fixture](../scaffolding/tests/temporal_slice/README.md#a-store-moves-away-from-an-indexed-read)
  reduced refusals from 1,587 to zero on 2,715 binary proposals.
  All candidates matched independent native executions. Repeating
  the compiler alias sweep still supported only 270 of 65,536 edits.
- Signed arithmetic and returned records matched fresh runs over 2,715
  binary proposals in all three scheduling modes. Grouping cut repair
  time from 9.237 to 7.845 ms, but generating the helpers took 6.537 ms.
  Whole-process time was 0.11 s in each mode.
- Selected alias edits with native emission and linking took 212.97 s
  including the initial recording against 411.58 s for 310 clean builds.
  Peak RSS was 203,452 versus 108,272 KiB. The comparison covers supported
  fixed-width changes on Linux x64. LLVM reran on each changed image.

Not yet measured as the criterion asks: worker overlap during repair, a
representative compiler edit end to end against a clean build including
object emission and linking, and peak memory across repeated edit and undo
cycles on the production engines.
