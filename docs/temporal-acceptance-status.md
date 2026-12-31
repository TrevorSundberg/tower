# Temporal opcode acceptance status

### Acceptance criteria from December 21

[General re-execution](temporal-opcode.md#direction-general-re-execution)
applies to every edit. Report **wrong results, refusals and fallbacks**
as three separate counts. Any nonzero count fails. The 31 refusals in
the 393-of-424 mixed run and the 18 after the optional optimization
failed this criterion. The 21 full builds in the linked comparison
also failed the fallback criterion.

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

### December 27 · What the passing comparisons establish

The [Windows runs](temporal-opcode-research-journal.md#december-27--scope-of-the-generic-compiler-evidence-and-release-costs)
check specific programs and edits. Two restrictions still matter
even without a time limit.

- The older [opcode host](../scaffolding/host/native_opcode_session.tower)
  rejects a change of semaphore in the
  [frame-guard test](../scaffolding/tests/native_opcodes/extension_receipt.tower).
  Revision 14 changes the header from 65 to 66. The test checks that
  the prior output survives the rejection. The
  [serial host](../scaffolding/host/native_opcode_serial.tower)
  separately checks synchronization sites and inputs.
- The [generic interval host](../scaffolding/host/native_generic_intervals.tower)
  requires the surviving heap regions to retain their addresses and
  sizes when it projects a correction into the next interval.

For the generic LLVM host on `020ae06b42`, 6,978 Wasm actions per
mode had zero wrong results, zero refusals, zero fallbacks and zero
live history violations. All 543 eligible allocator peaks fit.
There were 55 ordinary and 54 metered timing misses. Process
memory remains a separate unresolved requirement.

All 6,278 compiler proposals passed with the earlier `016b532792`
host and `8ddf70a8ce` guest objects. The first eight groups on the
rebuilt `020ae06b42` guest passed 76 proposals including 41 published
length changes. Neither sample reached 90% re-execution. Keep both
results separate from the compiler changes in `6bf1f3d4e`.

### December 27 · Testing schedule eligibility at the callers

[Windows results](temporal-opcode-research-journal.md#december-27--first-use-code-for-an-unmatched-schedule)
for `208f098bcc` include the new allocation lookup.
Two unmatched signal cases avoided first-use compilation
of the schedule search. Across all comparisons wrong
results, refusals, fallbacks and live history violations
were zero.

| Target | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 36 | 39 |
| Windows x64 subset | 2,311 | 304/304 | 12 | 12 |

In six paired comparisons with `f8a5653f79`, ordinary
misses fell 115 to 111 and metered misses 118 to 106.
Total metered repair time rose by a paired median of
1.82 ms per 96 eligible actions. Process bounds still
exceeded the allowance on 297 ordinary and 302 metered
actions out of 304. One per mode remains unresolved.
The 42 focused compiler proposals used the earlier
compiler inputs. Timing, process memory, full sweeps
and Linux qualification remain open.

### December 27 · Searching older owners after an address has been reused

[Windows results](temporal-opcode-research-journal.md#december-27--searching-older-owners-after-an-address-has-been-reused)
for `f8a5653f79` cover the revised allocation lookup
and tests for three owners of the same address. Both
targets had zero wrong results, zero refusals, zero
fallbacks and zero live history violations.

| Target | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 47 | 43 |
| Windows x64 subset | 2,311 | 304/304 | 15 | 12 |

The direct search was faster for the newest owner.
Whole-edit timings were mixed. With identical tests,
ordinary misses rose from 213 to 228 in 1,152 paired
Wasm observations. Metered misses stayed at 228.
Windows process memory exceeded the bound on 297
ordinary and 302 metered actions out of 304 per mode.
One action per mode was unresolved.

All 42 focused compiler proposals passed. The 6,278
proposals across 18 completed groups belong to an
earlier tree, `8ddf70a8ce`. No compiler action in
either sample reached 90% work. The current full
sweep, timing, process memory and Linux qualification
remain open.

### December 27 · Checking allocation lifetime once per access

[Windows results](temporal-opcode-research-journal.md#december-27--checking-allocation-lifetime-once-per-access)
for `9a315fbcb7` cover the shared allocation lookup and the
new lifetime boundary checks. Both targets recorded zero
wrong results, zero refusals, zero fallbacks and zero live
history violations. Timing results were mixed across pairs.

| Target | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 51 | 54 |
| Windows x64 subset | 2,311 | 304/304 | 14 | 15 |

[Process memory](temporal-opcode-research-journal.md#december-27--windows-heap-release-after-contraction)
exceeded the budget on 297 ordinary and 302 metered actions
out of 304 per mode. One action per mode remains unresolved.
All 42 focused compiler proposals passed. None met the 90%
work threshold. Timing, process memory, full compiler sweeps
and Linux qualification remain open.

### December 27 · Retiring a large displaced schedule at its end

[Windows results](temporal-opcode-research-journal.md#december-27--retiring-a-large-displaced-schedule-at-its-end)
for `c5d61ba46c` cover replacing a schedule after earlier
dispatches. In 12 alternating x64 pairs, the large signal undo
saved a median 524.5 µs ordinary and 615 µs metered. Smaller
edits showed mixed results. Both suites recorded zero wrong
results, zero refusals, zero fallbacks and zero live history
violations.

| Target | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 38 | 44 |
| Windows x64 subset | 2,311 | 304/304 | 14 | 13 |

Process memory exceeded the limit on 297 ordinary and 302
metered actions out of 304 per mode. One action per mode
remains unresolved. Timing, process memory, compiler sweeps
and Linux qualification remain open.

### December 27 · Finding the previous read before insertion

[Windows results](temporal-opcode-research-journal.md#december-27--finding-the-previous-read-before-insertion)
for `6888cd5a0e` show that finding the preceding read before
indexing an append removed 45,638 chunk comparisons over 8,192
reads. Both targets had zero wrong results, zero refusals,
zero fallbacks and zero live history violations.

| Target | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 39 | 41 |
| Windows x64 subset | 2,311 | 304/304 | 13 | 11 |

Paired timings were mixed. Process memory still fails on
297 ordinary and 302 metered actions, with one unresolved in
each mode. All 42 focused compiler proposals passed. The
subsequent native EOF fault check passed in both modes.
Main then changed compiler inputs. Full sweeps on the combined
tree and Linux qualification remain open.

### December 27 · Shared site marks

[Windows runs](temporal-opcode-research-journal.md#december-27--shared-site-marks-on-the-windows-suites)
on tree `3011390dab` checked a shared table for splice, retirement
and join, plus a shorter path for small retirements. Each generic
suite had zero wrong results, zero refusals, zero fallbacks and
zero live history violations.

| Target | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 37 | 39 |
| Windows x64 subset | 2,311 | 304/304 | 6 | 7 |

Timing and process memory still fail. Wasm payload peaks fell
on 396 eligible actions and none rose. The timing results do
not establish an overall speedup. The separate native probe
found 297 ordinary and 302 metered resident growth violations
in 304 actions per mode. One action per mode was unresolved.
A repeat confirmed an ordinary excess. The first 36 compiler
proposals passed. Full sweeps and Linux qualification remain open.

### December 27 · Indexed schedule retirement

[Windows runs](temporal-opcode-research-journal.md#december-27--retiring-a-scheduled-interval-by-its-existing-indexes)
checked a change to remove complete scheduled intervals through
the existing site and byte indexes. New regressions cover a
reader moving to an equal byte and inserting and removing a
signal. Wrong results 0, refusals 0, fallbacks 0 and live
history violations 0 in the generic suites below.

| Target and tree | Actions per mode | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 `1dc002013b` | 6,978 | 543/543 | 35 | 41 |
| Windows x64 subset `1dc002013b` | 2,311 | 304/304 | 15 | 12 |
| Rebuilt Wasm32 `205404ed2f` | 6,978 | 543/543 | 35 | 38 |

Timing and process memory fail. The separate Windows x64 probe
found resident growth over budget for 298 ordinary and 303
metered actions out of 304 per mode. Executable pages alone
exceeded the bound on 215 actions per mode. Four focused
compiler checks passed 42 proposals including repeated undo.
Full sweeps and exact-tree Linux qualification remain open.

### December 27 · Scheduled input observations

[Windows measurements](temporal-opcode-research-journal.md#december-27--scheduled-input-observations-on-windows)
show that deferring later reads cut the queue peak on the large
removal undo from 1,283 to four. Packing pending posts also saved
storage. Wrong results 0, refusals 0, fallbacks 0 and live-history
overruns 0 in the generic tests. Timing and process memory fail.

| Checks on `cac5c7a1ec` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 44 | 45 |
| Experimental native x64 subset | 2,311 | 304/304 | 14 | 7 |

The separate native process probe found 295 ordinary and 303
metered resident growth violations in 304 eligible actions per
lane. Paired timings were mixed. Compiler sweeps on this host,
cross-engine checks and exact-tree qualification are incomplete.

### December 26 · Replacement appends and reader rebuilding

[Windows results](temporal-opcode-research-journal.md#december-26--replacement-and-reader-results-on-windows)
cover denser replacement chunks and a reader rebuild that appends
edges one page at a time. Wrong results 0, refusals 0, fallbacks 0
and live-history overruns 0. Timing and process memory still fail.

| Checks on `138aeec02b` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 31 | 33 |
| Experimental native x64 subset | 2,311 | 304/304 | 7 | 7 |

Separate process measurements covered all 304 eligible native
actions per lane. Resident growth exceeded the bound on 294
ordinary and 303 metered actions. In both lanes 256 were already
over at edit entry. The readings include setup. Using the sample
just before opening the history still shows at least 292 ordinary
and 303 metered excesses. The later upstream change affects the
compiler guest. Full compiler sweeps on that source and Linux
qualification remain open.

### December 26 · Reader walks and operand reuse

[Alternating Wasm runs](temporal-opcode-research-journal.md#december-26--verify-operand-reuse-and-pending-dispatches)
saved a median 12.3 ms ordinary and 6.6 ms metered over each
80-action sequence. Rebind took longer in both lanes and native
results varied. Full-suite timing and process memory still fail.

| Windows checks on `88d6ec9339` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 44 | 45 |
| Experimental native x64 subset | 2,311 | 304/304 | 8 | 7 |

Wrong results 0, refusals 0, fallbacks 0 and live-history violations 0.
Separate process checks of the same host exceeded the bound in 107 of
112 ordinary and 110 of 112 metered samples. One metered sample was
inconclusive. The first 35 compiler proposals matched fresh. Full
compiler sweeps and Linux qualification remain open.

### December 26 · Prune each surviving producer once

[Reusing the finished propagation queue](temporal-opcode-research-journal.md#december-26--use-the-finished-propagation-queue-for-pruning)
lowered 492 eligible Wasm allocator peaks and 244 native peaks. None
rose. Kept the early operand release out after additional deadline
misses on large edits. The paired runs show no consistent speedup.

| Windows checks on `7e42f82f56` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 36 | 34 |
| Experimental native x64 subset | 2,311 | 304/304 | 6 | 8 |

Wrong results 0, refusals 0, fallbacks 0 and live-history violations 0.
Separate process measurements exceeded the limit in 108 of 112
ordinary and 110 of 112 metered samples. One metered sample was
inconclusive. The first 36 compiler proposals passed. The rest of
the sweep, timing, process memory and Linux qualification remain open.

### December 26 · Use retired accesses for native display ranges

[The x64 host now borrows unused space in retired accesses](temporal-opcode-research-journal.md#december-26--native-reader-pages-and-displaced-display-storage)
during a display replacement. The three 8,192-byte growth actions used
393,168 fewer bytes of peak allocator payload each. Of 304 eligible
native peaks, 13 fell and one rose by 512 bytes. All fit. The native
subset adds 766 actions per lane to the previous 1,545.

| Windows checks using the host in `c28136e2cd` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 35 | 36 |
| Experimental native x64 subset | 2,311 | 304/304 | 8 | 5 |

Wrong results, refusals, fallbacks and live-history violations were
zero against each target's fresh execution. All 35 Linux cases remain
open. A separate x64 process check failed on 108 of 112 ordinary and
110 of 112 metered actions. Four ordinary and one metered action fit.
One metered measurement was inconclusive. Timing, process memory,
full compiler sweeps and exact-tree qualification remain open.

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

### December 26 · Clear dispatch marks through the last stored visit

[Rows appended during repair](temporal-opcode-research-journal.md#december-26--dispatch-marks-on-recycled-and-appended-rows)
now share an interval for their temporary flags. A regression mixes
recycled slots with visits to older rows. All 136 Wasm traces per
lane matched the previous version outside timing fields.

| Windows checks using the host in `016b532792` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 43 | 37 |
| Experimental native x64 subset | 1,545 | 244/244 | 5 | 7 |

Wrong results, refusals, fallbacks and live-history violations were
zero. Timing remains over budget. One eligible native allocator peak
rose by 5,056 bytes and stayed within the limit. Process memory exceeded
the limit on 111 of 112 eligible actions per lane in a separate x64
check. One ordinary action fit and one metered action was inconclusive.
Full compiler sweeps, 35 Linux cases and exact-tree qualification remain
open.

### December 26 · Consecutive writes across a deleted display

[Storing consecutive writes as one run](temporal-opcode-research-journal.md#december-26--reuse-a-displaced-display-across-consecutive-insertions)
reduced 12 eligible allocator peaks by 5,112 to 65,528 bytes each on
both targets. The test with a single retired access failed on the
previous native host and passed on the revised host at both widths.

| Windows checks using the host in `918fe9e019` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 36 | 39 |
| Experimental native x64 subset | 1,545 | 244/244 | 7 | 7 |

Wrong results, refusals, fallbacks and live-history violations were zero.
The separate process check still failed on 111 of 112 eligible actions per
lane. One ordinary action fit and one metered result was inconclusive.
Timing, process peaks, full compiler sweeps, the 35 Linux cases and
exact-tree qualification remain open.

### December 26 · Native range storage and byte initialization

[Retired writes now supply native preview storage](temporal-opcode-research-journal.md#december-26--initialize-byte-cells-on-use-and-borrow-native-output-ranges).
On the three 8,192-byte growth edits, this saved 393,504 bytes of peak
allocator payload each. Initializing byte histories on first use also
reduced the measured working set after recording. The process limit
still failed on 111 of 112 ordinary and 112 of 112 metered actions.
A later contraction used more resident memory. Display timing was
slower in two paired native samples. Both regressions need investigation.

| Windows run on `bc0a03e758` | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 | 6,978 | 543/543 | 49 | 47 |
| Experimental native x64 subset | 1,545 | 244/244 | 7 | 5 |

Wrong results, refusals, fallbacks and live-history violations were all
zero in these runs. The compiler guest from `e0e8b97965` linked to the
new host matched fresh execution on 36 proposals. None reached 90% work.
Full compiler sweeps, the 35 Linux cases, process peaks, timing and
exact-tree qualification remain open.

### December 26 · Output insertions and native Windows measurements

[Consecutive output ids in a single gap](temporal-opcode-research-journal.md#december-26--compact-consecutive-insertions-in-the-pending-display)
now share an insertion position. A contracting display also reserves room
for old write deletions before emitting ranges. The four observed native
allocation failures passed on the revised host. The public layout and the
memory and timing requirements are unchanged.

The Windows tests compared every action with a separate fresh execution.
Both lanes had zero wrong results, refusals, fallbacks and live-history
violations. The compiler rebuild on `e0e8b97965` preserved the Wasm
results and all 6,978 peak payloads. Timing misses remain failures.

| Target | Actions per lane | Eligible allocator peaks within budget | Ordinary timing misses | Metered timing misses |
|---|---:|---:|---:|---:|
| Wasm32 on `e0e8b97965` | 6,978 | 543/543 | 32 | 35 |
| Wasm32 on `8665e6637b` | 6,978 | 543/543 | 40 | 57 |
| Experimental Windows x64 subset on `8665e6637b` | 1,545 | 244/244 | 7 | 8 |

In the [separate native process sample](temporal-opcode-research-journal.md#december-26--native-windows-measurements-of-generic-repair),
111/112 ordinary and 112/112 metered actions exceeded the memory limit.
The private x64 probe exercised eight guests. The 35 Linux-only cases,
complete compiler sweeps on the new host and Linux qualification remain open.

### December 26 · Windows compiler replacement and memory checks

[Long replacements](temporal-opcode-research-journal.md#december-26--grouped-retirement-for-compiler-replacements)
on `623999df39` leave room for later insertions and remove the site
entries of calls in a retired suffix together. Recovery from the
compiler step limit took 21.49 and 17.02 s versus 41.01 and 38.94 s
with the previous host. This case re-executed 74% of fresh work.

Each Windows Wasm lane passed 6,978 actions for results and history
with zero wrong results, refusals or fallbacks. All 543 eligible
allocator peaks fit. Timing still failed on 39 ordinary and 54
metered actions. In the [separate process sample](temporal-opcode-research-journal.md#process-memory-in-separate-windows-owners),
111 of 112 qualifying actions per lane exceeded the memory bound.
Heap addresses and thread-limit output matched across Graph, Fast
and compiled Wasm. The 35 native cases, complete compiler sweeps,
remaining process checks and Linux qualification are open.

### December 26 · Windows dispatch and step-limit checks

[The new host and checker](temporal-opcode-research-journal.md#december-26--count-retired-dispatches-and-shrink-access-records)
on `e4f43fd9df` avoid copying the dispatch list during preview.
An access record now takes 64 bytes on Wasm32, down from 72.
After the compiler update, the added step-limit check kept the
right trap and dispatch order through overlapping retirement
mechanisms and compaction.

Each Windows Wasm lane checked 6,978 actions on 89 fixtures.
Wrong results, refusals, fallbacks and live history violations
were each zero. All 543 eligible allocator peaks fit.
**39 ordinary and 46 metered actions missed their deadlines.**
The 8,192-read process probe on the same host before the checker
extension exceeded the limit on **35 of 36** eligible actions
under default tiering. The smaller access records also lower
the allowed peak. Performance remains open.

Earlier compiler samples on `9221d02251` matched 91 cold outputs
with 60 repairs and 24 matching limits across 84 proposals.
None reached 90% work. Full compiler sweeps on the new build,
suite-wide process peaks, 35 native fixtures and exact-tree
Linux qualification remain outstanding.

### December 26 · Retiring stack and heap allocations on Windows

The [allocation change](temporal-opcode-research-journal.md#december-26--reclaim-allocation-chains-in-one-pass)
on `9221d02251` removes repeated searches through stack links and
shifts of the address index. Retiring 6,144 of 8,192 stack slots
took a median 222 µs against 56,724.5 µs before. With all slots
retained the same test slowed from 37.5 to 77 µs under default
tiering.

Each Windows Wasm lane checked 6,978 actions. Wrong results,
refusals, fallbacks and live history excesses were each zero.
All 543 eligible allocator peaks fit. **29 ordinary and 33 metered
actions missed their deadlines.** The separate 8,192-read probe
exceeded the process memory limit on **34 of 36** eligible actions
with default tiering. Both time and memory remain open.

On the earlier `541f934d15` host, 104 fixed compiler proposals
passed. Seven generated samples matched 91 cold outputs. Of 84
proposals, 60 repaired and 24 reached matching recording limits.
None reached 90% work. Full compiler sweeps on the latest host,
suite-wide process measurements, 35 native fixtures and exact-tree
Linux qualification remain outstanding.

### December 26 · Reclaiming empty reader pages on Windows

The [reclamation check](temporal-opcode-research-journal.md#december-26--avoid-empty-reclamation-work-without-deferring-its-cost)
on `541f934d15` reduced the median cost of an unchanged preview after
a loop switch from 511.5 to 21 µs ordinary and from 523 to 19 µs
metered. The first large switch still missed its deadline in all
twelve pairs. The full Windows run covered 6,978 actions per lane.
Wrong results, refusals and fallbacks were each zero. Every live
history and all 543 eligible allocator peaks fit. **38 ordinary and
41 metered actions missed the deadline.** In the separate 8,192-read
process test, both this host and the reference exceeded the memory
limit on 35 of 36 eligible actions with default tiering.

The seven generated compiler sweeps on the earlier `ddb7380f97`
matched 91 cold comparisons. Of 84 proposals, 60 repaired and 24
reached the same recording limit as fresh execution. None reached
90% work. The full compiler sweeps, suite-wide process peaks,
35 native-only fixtures and Linux qualification remain open.

### December 26 · Generated compiler previews on Windows

The [alias cancellation](temporal-opcode-research-journal.md#december-26--complete-the-generated-alias-preview-on-wasm32)
previously exhausted the 4 GiB address space while the independent
recording and preview coexisted. Recording the oracle first and
retaining every row hash and the emitted bytes let all 12 proposals
finish. The parent was restored. All 13 source images matched cold
Foundation. Source and saved Foundation produced identical Windows x64
executables in each pair. All 26 native runs matched Graph and Fast.
A free-memory check stopped the next sweep before launch.

The staged checker on `5b389ef789` also checks the pending display
reuse flag for a stopped guest. Windows fixtures matched fresh
execution on 6,978 actions per lane. Wrong results, refusals and
fallbacks were each zero. Every live history and all 543 eligible
allocator peaks fit. **35 ordinary and 41 metered repairs missed the
deadline.** The earlier process excesses remain open. The complete
compiler sweeps, 35 native-only fixtures and exact-tree Linux
qualification are still outstanding.

### December 26 · Windows checks for deferred reads and displaced writes

The [Windows measurements](temporal-opcode-research-journal.md#december-26--windows-checks-for-deferred-reads-and-displaced-writes)
on `a308b80fd6` cover 6,978 actions in each lane. Wrong results,
refusals and fallbacks were each zero. Every live history fit.
Graph, Fast and the compiled guest agreed on heap addresses and
thread limits. Of 543 high-work actions, **39 ordinary and 44 metered
repairs missed the deadline**. All 543 eligible allocator peaks fit.

In separate 8,192-read process tests, three growth actions each
saved 393,336 payload bytes. **33 of 36 default process measurements
exceeded the bound**. The first publication also ran slower in both
lanes in twelve paired repeats. Timing and process memory still fail.
Complete compiler sweeps, 35 native fixtures and exact-tree Linux
qualification remain open.

### December 26 · Windows checks with delayed schedule indexing

The [Windows run](temporal-opcode-research-journal.md#december-26--windows-validation-of-delayed-schedule-indexing)
on `56e6a54448` compared 6,974 actions per lane against fresh execution.
Wrong results, refusals and fallbacks were each zero. All live histories
and 543 eligible allocator payload checks fit. Of 543 high-work actions,
50 ordinary and 47 metered actions missed the deadline. Graph, Fast
and the compiled guest agreed on heap addresses and thread limits.

The [permit measurements](temporal-opcode-research-journal.md#december-26--delay-the-old-schedule-index-until-object-counts-can-match)
show a faster discard when the replacement never reaches the old object
count. Timing still fails overall. Process memory, complete compiler sweeps,
native-only checks and Linux qualification remain open.

### December 26 · Windows checks with borrowed write ranges

The [combined Windows run](temporal-opcode-research-journal.md#december-26--windows-validation-of-borrowed-ranges)
on `9d76396ca1` compared 6,974 actions in each lane against fresh
execution, including 436 published traps. Wrong results, refusals
and fallbacks were each zero. All live histories fit. Of 543 eligible
actions, 44 ordinary and 51 metered repairs ran late. All 543 eligible
allocator payloads fit. Heap addresses and thread limits agreed across
Graph, Fast and the compiled guest.

In the [isolated process comparison](temporal-opcode-research-journal.md#december-26--borrowed-write-ranges-and-released-reader-pages)
the same host and entry used an earlier divergent-read fixture.
Borrowing unused reader pages brought three of 36 process peaks
within the allowance. The other 33 exceeded it. Full process coverage,
timing, the current compiler sweeps and Linux qualification remain open.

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

### December 26 · Windows checks after restoring release-time scans

On `356706dffc` the [Windows suite](temporal-opcode-research-journal.md#december-26--mixed-edits-with-release-time-scans)
checked 6,962 actions in each lane. Wrong results, refusals and
fallbacks were each zero. All 434 published traps, the live history
checks and the heap and thread-limit comparisons passed. Of 538
eligible actions per lane, 43 ordinary and 45 metered ran late.
All eligible allocator payloads fit. The isolated process test still
failed on all 36 eligible observations. Acceptance remains open.

The [saved-program comparison](temporal-opcode-research-journal.md#december-26--cold-foundation-and-saved-program-checks)
covered 12 numeric edits, 12 message edits and both original inputs.
All 26 repaired or original Foundation files matched the cold formatter.
Graph, Fast and LLVM produced the same stdout for each source and its
Foundation. Wasm bytes also matched in all 26 pairs. The metered
compiler guest passed both seven-proposal operand undo sequences.
These samples leave the complete compiler sweeps and Linux checks open.

### December 26 · Schedule, compaction and display trial

The Windows trial on `4f5c14b222` passed 6,962 fresh comparisons
in each lane. It missed 61 ordinary and 58 metered deadlines among
538 eligible actions per lane. All 538 eligible allocator payloads
fit. Wrong results, refusals and fallbacks were each zero. The
separate process measurements still failed all 36 eligible checks
on each variant of the isolated mixed sequence.

The [controlled comparison](temporal-opcode-research-journal.md#december-26--release-bounds-increased-process-peaks)
found that caching release bounds increased median process growth at
regrowth by 2,211,840 ordinary and 1,511,424 metered bytes. That
trial change was removed. The metered compiler guest `607fbfe3c61e`
passed both 427-proposal operand sweeps, including 60 cancellations
and restorations across the two. These runs used a different host
from the schedule trial.

### December 26 · Displaced displays and process peaks

On `eb09ff2930`, a preview that replaces an entire display stores only
the inserted slots and borrows the old slots until settlement. The
deletion regression checks that no slot allocation occurs. The paired
timings varied with Wasm compilation settings. Every repetition of
the sixth cancellation in the mixed display trial still ran late.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late publications / 227 | Late cancellations / 151 | Late restorations / 160 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 29 | 13 | 9 |
| Metered | 0 | 0 | 0 | 26 | 20 | 10 |

Each lane passed occurrence, digest, live history and trap checks on
6,962 actions in 89 fixtures. The heap and thread-limit comparisons
passed. Compiler sweeps ran concurrently. Of 538 eligible actions,
51 ordinary and 56 metered missed the deadline. All eligible metered
allocator payloads fit. The 35 Linux-only fixtures remain open.

The [isolated Windows measurement](temporal-opcode-research-journal.md#december-26--separating-windows-process-peaks-from-allocator-payload)
on the preceding host found **36 process-memory violations in 36
eligible observations** on one sequence with default V8 settings.
Twelve peaks were exact. The other 24 exceeded the allowance even at
the lower bound. All 18 metered allocator payloads fit. Nine of 36
process peaks still exceeded the limit with eager optimizing compilation.
Repeat process measurements on the current host and remaining workloads.

### December 26 · Tail retirement and occurrence labels

On Windows tree `f1c07c301e`, a trap can retire the remaining live
interval without first copying all its row IDs. On the ninth publication
of `trap_tail`, the allocator peak dropped from 14,664,021 to 13,054,193
bytes. This repair executed 7 of 27 operations, below the 90% threshold.

On `e3d64dd5d9`, the host can [relabel a short prefix](temporal-opcode.md#inserting-between-adjacent-occurrence-labels)
when inserting between adjacent labels. In 12 alternating Windows pairs
with lazy Wasm compilation disabled, the median time to shrink a mixed
display from 106,501 to 102 operations fell from 1.397 to 0.692 ms.
The shrink still missed all 12 deadlines. The median time to restore
the larger display fell from 18.274 to 18.094 ms.

| Wasm32 tree | Lane | Wrong | Refused | Fallbacks | Late publications / 227 | Late cancellations / 151 | Late restorations / 160 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `f1c07c301e` | Ordinary | 0 | 0 | 0 | 20 | 14 | 6 |
| `f1c07c301e` | Metered | 0 | 0 | 0 | 19 | 7 | 4 |
| `e3d64dd5d9` | Ordinary | 0 | 0 | 0 | 19 | 12 | 4 |
| `e3d64dd5d9` | Metered | 0 | 0 | 0 | 23 | 10 | 5 |

Each lane checked 89 fixtures with 3,082 publications, 1,940 cancellations
and 1,940 restorations. Occurrences, digests, live bytes and trap endpoints
passed, including 434 published traps. Interpreted and compiled output
agreed on the heap and thread-limit tests. The 35 Linux-only fixtures
remain untested on these trees.

Timing still fails. On the later tree, 35 of 538 high-work actions ran
late in the ordinary lane and 38 in the metered lane. Mixed reads account
for 21 and 24 of those misses. On both trees, all 538 metered peaks
passed the allocator payload bound. Among the other 6,424 actions, 29
exceeded that same byte count. Per-edit process peaks remain unverified.

The compiler guest on the later host used the unchanged compiler objects
from `f1c07c301e`. Each cancelled preview also checked the restored parent.

| Compiler series | Published | Cancelled | Wrong | Refused | Fallbacks |
| --- | ---: | ---: | ---: | ---: | ---: |
| Seven length-changing series | 53 | 10 | 0 | 0 | 0 |
| Imported producer undo | 7 | 1 | 0 | 0 | 0 |
| Diagnostics | 13 | 3 | 0 | 0 | 0 |
| Function recording limit | 2 | 1 | 0 | 0 | 0 |

The resize series changed mixed input, messages, numbers, loops, calls,
function bodies and an imported producer. All 105 actions across the
ten series passed the fresh and live-history checks. One publication
reached the same recording limit as fresh execution. None reached the
90% work threshold. The full fixed-length sweeps remain to be repeated
on this host.

### December 26 · Pending reads after a splice

Graph and Fast now settle earlier operations before observing the next
read during a resize. A changed request uses its new width
before reserving lanes. With two 32-byte reads withdrawn at EOF while
32 bytes arrived, the old Windows reactor failed the regression. Both
engines now allocate zero new lanes for those requests. The tests cover
32- and 64-bit pointers and check the final read and output against fresh
execution.

Inserting X opens a read that consumes the displaced key. Two later
requests then change width in opposite directions. The following counts
include the search and the later cursor corrections. Each pair gives the
probes for insertion and undo on the same echo tail.

| Tail bytes | Earlier Graph and Fast | Pending reads |
| ---: | ---: | ---: |
| 32 | 43 / 44 | 4 / 4 |
| 128 | 141 / 142 | 4 / 4 |
| 512 | 527 / 528 | 4 / 4 |

These measurements compare Windows reactors from `b0445d75a` and
`8f2368bf6`. The later `0248455c8` tests also force compaction and
verify interior byte coordinates. Moving the flat transcript still costs
work per shifted read. On `b16654e59f`, a completed signal open and
close before a key read also preserves ordered processing on both a
resize and an equal-length key change. Threaded histories compare
remaining reads individually. A prior stop with unobserved reads still
requires the broader input comparison.

On LLVM, two unsuccessful reads on other streams once prevented the
shifted stdin search from starting. At both 320 and 1,280 lowercase
bytes followed by AB, insertion and undo now validate 3 and 2 bytes
and take 7 and 6 chunk probes. Both keep the last writer. These focused
results leave the broader timing and process memory requirements open.

### December 26 · Replacing a decision interval

On Windows tree `f2e0f10aa6`, the host counted the old path while
finding the join. It could capture writes through the byte index and
detach an intact retirement even after insertions at either boundary.
For one 8,206 to 4,824 occurrence edit, directly sweeping surviving
pages lowered median repair time from 5.630 to 3.540 ms across six
alternating pairs. Five samples still missed the time limit.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 538 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 35 | Unmeasured |
| Metered | 0 | 0 | 0 | 35 | 0 |

Both lanes checked 3,074 publications, 1,938 cancellations and 1,938
restorations across 88 fixtures. Visit counts, semantic digests, live
history bounds and terminal traps matched the fresh checks. The heap
and thread-limit fixtures produced identical interpreted and compiled
output. All 6,950 metered actions passed the allocator payload check.
Mixed edits accounted for 23 timing misses in each lane. The preceding
run on `b0445d75a3` missed 38 and 33 deadlines respectively. Separate
compiler work overlapped the repeat, so these counts establish a
remaining failure without demonstrating an overall speedup.

The rebuilt compiler guest matched fresh execution on all 43 proposals
across diagnostics, a function recording limit and length changes in
calls, loops, messages and numbers. It published 35 and cancelled eight.
Wrong results, refusals, fallbacks and allocator payload violations were
all zero. None reached 90% re-execution. Process peaks, 35 Linux-only
fixtures, the full compiler sweeps and Linux qualification remain open.

### December 26 · Opening the first synchronization object

Windows tree `4de8a0f553` skips the old event index when a first
signal or gate guarantees that the new object count will always exceed
the old one. Moving an existing open still rejoined in both directions
after 91 and 90 dispatches out of 945 occurrences. The step limit on
the open and on its successor matched fresh execution.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 538 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 35 | Unmeasured |
| Metered | 0 | 0 | 0 | 36 | 0 |

Each lane checked 3,074 publications, 1,938 cancellations and 1,938
restorations across 88 fixtures. Occurrences, digest, retained size and
trap termination passed. The other 35 fixtures require Linux. Heap and
thread-limit outputs agreed across Graph, Fast and compiled Wasm.
The six linked compiler cases passed 35 publications and eight
cancellations, with no high-work edits.

In paired measurements at scale 16 the later openings saved a median
1.171 ms and all 30 met the time limit. Undo cost an extra 0.112 ms
and 29 of 30 undos missed. Both first edits missed in all six pairs.
Timing, process memory and Linux qualification remain open.

### December 26 · Reusing reader pages during preview

Windows tree `ef6501ac7c` rebuilds the reader lists in the old pages
when an indexed splice has no work left to propagate. The scheduler
and queued consumers receive pending subscriptions before they resume.
Omitting either installation in a separate test build lost a reader
before publication. The tests also check cancellation, editing the
replacement and releasing a table whose last reader has disappeared.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 534 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 35 | Unmeasured |
| Metered | 0 | 0 | 0 | 40 | 0 |

Each lane checked 3,062 publications, 1,932 cancellations and 1,932
restorations across 88 fixtures. Fresh occurrences, semantic digest,
live size and trap termination passed. The other 35 fixtures require
Linux. Graph, Fast and compiled Wasm agreed on heap addresses and
thread limits.

The six compiler cases passed all 43 proposals. None reached 90%
re-execution. The message case loads the Tower grammar at runtime.
The upstream grammar update increased dispatches over five publications
from 1,689,550 to 2,538,893. Replacing only the grammar in the same
executable's inputs reproduced the old work counts. The two address
placement trials differed in memory charges and agreed on work counts.

In isolated 32 KiB trials before the upstream grammar update, median
insertion repair fell from 53.266 to 44.528 ms. All 12 insertions
still exceeded the time limit. Process memory growth through publication
exceeded the budget on 24 of 24 edits before the change and none in the
final comparison. One earlier trial exceeded it by 1,058,214 bytes.
The later observation including 100 ms of host activity still exceeded
the budget. In repeated pairs, median deletion repair regressed by
0.866 ms. Timing, process memory and Linux qualification remain open.

### December 26 · Linking pending writes

Windows tree `75afcbaf61` links pending writes through their descriptors.
This removes the temporary list of write IDs. Against `741c918319`,
5,374 of 6,918 metered actions had a lower allocation peak and none
had a higher peak. Retained sizes and read probes were unchanged.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 33 | Unmeasured |
| Metered | 0 | 0 | 0 | 35 | 0 |

Each lane checked 3,058 publications, 1,930 cancellations and 1,930
restorations in 88 fixtures. Fresh occurrences, semantic digest, live
size and trap termination passed. Graph, Fast and compiled Wasm agreed
on heap addresses and thread limits. The six compiler suites passed all
43 proposals. None reached the high-work threshold. Compiler history
size varied with Wasm link layout even with identical input objects.

**Time and process memory still fail.** In isolated 32 KiB trials, all
12 insertions missed time and all 12 deletions met it. All 24 exceeded
the 78,211,674-byte process budget during preparation. Median excess
at publication was 1,078,694 bytes for insertion and 1,351,078 for
deletion. The 35 Linux-only cases and full Jenkins recipe remain open.

### December 26 · Removing a complete display

Windows tree `47d6d06034` reserves the change buffer once when an
[indexed retirement](temporal-opcode.md#reclaiming-a-displaced-interval)
covers every old write. Empty writes retain their display slots.
On 32-bit hosts, ordered indexes now split at 256 entries. A contraction
from 65,537 tail bytes to 257 released 9,756 blocks during preparation,
down from 19,484. Over six alternating pairs, median repair on the
bootstrap allocator fell from 29.059 to 16.901 ms. All six missed
the time bound.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 38 | Unmeasured |
| Metered | 0 | 0 | 0 | 40 | 0 |

Each lane checked 3,058 publications, 1,930 cancellations and 1,930
restorations against fresh execution. Occurrences, semantic digest,
live size and trap termination passed. Of those actions, 591 retained
less history and 64 retained more. The largest increase was 41,618
bytes on `rot13` revision 19, still within budget. The six compiler
suites passed all 43 proposals. None reached the high-work threshold.
Heap addresses and thread-limit output agreed across Graph, Fast
and compiled Wasm.

**Time and process memory still fail.** At 32 KiB in repeated edits,
median paired repair savings were 15.488 ms on insertion and 6.914 ms
on deletion. Across 25 widths and two alternating rounds, timing misses
went from 117 to 116 out of 300. In isolated processes, all 12 first
insertions and two deletions missed time. The 78,211,674-byte budget
was exceeded before publication returned in all 24 processes. Median
excess at return was 1,295,782 bytes for insertion and 1,453,478 for
deletion. The 35 Linux-only cases and the Jenkins recipe remain open.

After the linker update on main, tree `741c918319` reran the same 88
fixtures per lane with stronger checks for the last writer, a nearly
full block and the previous bytes of a displaced write. All 17,717
trace lines matched outside clocks and timing flags. The rerun missed
33 ordinary and 29 metered deadlines out of 531 each. The temporal
runtime was unchanged between these measurements.

### December 26 · Returning borrowed blocks with the old pages

Windows tree `300640d4d0` uses discarded reader pages to hold live
index entries while [reclaiming a displaced interval](temporal-opcode.md#reclaiming-a-displaced-interval).
This lets the allocator merge neighboring free blocks. On a repeated
32 KiB prefix edit the number of free ranges after first publication
fell from 1,242 to 536. The last fresh run examined 8.0 million free
blocks, down from 14.8 million.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 43 | Unmeasured |
| Metered | 0 | 0 | 0 | 28 | 0 |

Each lane checked 3,058 publications, 1,930 cancellations and 1,930
restorations. Occurrences, digest, live size and trap termination
matched the fresh oracle within the specified limits. Graph, Fast and
compiled Wasm agreed on heap output and thread limits. All 43 compiler
proposals matched fresh execution. None reached the high-work threshold.

**Timing and process memory still fail.** Over 12 paired insertions
and 12 paired deletions in repeated sequences, median repair savings
were 4.078 ms and 16.420 ms respectively. Across 25 widths in two
alternating rounds, misses barely changed, from 117 to 116 out of 300.
In separate fresh processes, median first insertion slowed from 54.539
to 57.506 ms. Eleven of 12 insertions missed the deadline. All 12
deletions met it.

At publication return all 24 processes exceeded the 78,311,002-byte
budget. Median excess was 1,481,126 bytes for insertion and 1,489,318
for deletion. Samples taken before return independently confirmed
23 failures and left one insertion inconclusive. The 35 Linux-only
cases and the full Jenkins recipe remain open.

### December 26 · Reusing ordered index blocks

On Windows tree `88e94385d2` an unlinked splice can
[pack a different site](temporal-opcode.md#reclaiming-a-displaced-interval)
to supply storage for a split. The focused test checks the borrowed
address, the charge for a leftover block and the reaching definition
at every child visit. Removing the pending-site guard, reuse or the
overlapping move separately broke the expected assertion.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 33 | Unmeasured |
| Metered | 0 | 0 | 0 | 38 | 0 |

Both lanes checked 3,058 publications, 1,930 cancellations and 1,930
restorations against fresh execution. Occurrences, semantic digest,
live size and trap termination passed. Only the repeated `rot13` prefix
sequence changed retained bytes in this suite. Of its actions, 51 held
less and 20 held more, up to 13,312 extra bytes. Graph, Fast and
compiled Wasm agreed on heap output and thread limits. All 43 compiler
proposals matched fresh execution. None met the high-work threshold.

**Process memory and time still fail.** In 12 isolated runs per direction
the 32 KiB prefix edit had a two-history budget of 78,311,002 bytes.
Median process growth above that limit at publication return fell from
3,979,686 to 1,507,750 bytes for insertion and from 2,761,126 to
1,546,662 for deletion. All 24 return readings were over budget.
Independent samples before publication ended established 23 failures
and left one insertion inconclusive. Peak allocated payload fell by
2,468,864 and 1,036,288 bytes respectively.

All 12 insertions missed the deadline, with median repair of 56.286 ms
and fresh execution of 27.985 ms. Every deletion met it. In a separate
sequence with cancellation and restoration, the next insertion slowed
from 63.087 to 99.819 ms. Two more alternating rounds across 25 input
sizes had 123 late actions out of 300 versus 116 previously. The 35
Linux-only cases and the full Jenkins recipe remain unverified.

### December 26 · Retiring a splice by its labels

On Windows tree `0309997fc6` the [compiled host](temporal-opcode.md#reclaiming-a-displaced-interval)
can use a label interval to retire rows between a splice and its join.
The site indexes supply the counts. The preview still identifies the
old source locations. An intervening insertion or retirement marks
the original rows before changing the links. The ordinary walk handles
mixed activations, lifetimes, returns and sparse tables.

For the 65,537-byte tail reduced to 257, median repair fell from
36.984 ms on `3c594bb8dc` to 22.001 ms over six trials per build.
The new build spent 15.600 ms preparing the edit and 6.171 ms
publishing it. Fresh execution took 0.578 ms. All six missed.
The separate 32 KiB prefix sequence still missed all 12 insertions.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 44 | Unmeasured |
| Metered | 0 | 0 | 0 | 41 | 0 |

Each lane checked 3,058 publications, 1,930 cancellations and 1,930
restorations. Fresh occurrences, semantic digest, live history size and
trap termination passed. The 43 compiler proposals also agreed with
fresh execution. Graph, Fast and compiled Wasm agreed on heap output
and thread limits. The 35 Linux-only fixtures and Jenkins remain open.

**Process memory failed in all 24 isolated 32 KiB prefix edits.**
No process exceeded its budget before repair. Windows samples taken
before publication finished put the peak growth above the two-history
limit by at least 1,925,542 bytes on insertion and 2,273,702 on deletion.
The comparison subtracts starting RSS before recording. The exact
insertion maximum was sampled in only three of 12 runs. The lower
bounds alone establish the failures. Wasm memory grew by 17,825,792
bytes during preparation in each process and stayed flat at publication.

### December 26 · Returning discarded pages in address order

The unlinked Wasm32 [compiled host](temporal-opcode.md#reclaiming-a-displaced-interval)
now returns unused pages in groups from low to high addresses. This
lets the allocator combine adjacent free space sooner. The regression
checks both the surviving output and cleanup after an ownership error.

On Windows `3c594bb8dc`, removing most of a long input still missed the
time limit in all 36 trials. Each edit inserted a leading byte and cut
the repeated tail to 257 bytes. Medians in ms over six runs per build
show where time went on the new build.

| Old tail bytes | Repair on `10e7635adc` | Repair now | Prepare | Publish | Fresh now |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 8,193 | 10.023 | 8.907 | 5.693 | 3.184 | 0.528 |
| 32,769 | 48.217 | 18.839 | 14.787 | 4.063 | 0.503 |
| 65,537 | 229.847 | 33.641 | 27.537 | 6.035 | 0.507 |

Both lanes checked 3,058 publications, 1,930 cancellations and 1,930
restorations each. Results, occurrences, semantic digests, history sizes
and trap endpoints passed the fresh checks. All 43 compiler proposals
agreed with the oracle. None of those proposals reached 90% work.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 43 | Unmeasured |
| Metered | 0 | 0 | 0 | 38 | 0 |

In separate 32 KiB prefix tests, all 24 immediate Node peak readings
exceeded the two-history budget. Windows sampling confirmed one of 12
insertion peaks and all 12 deletion peaks at publication. At 100 ms,
before the oracle, it confirmed all 24. The median excess then was
6,404,518 bytes on insertion and 2,441,638 on deletion. Process memory,
the time limit, 35 native-only fixtures and Jenkins qualification remain
open.

### December 26 · Following the surviving rows

The [compiled host](temporal-opcode.md#reclaiming-a-displaced-interval)
now uses the surviving rows' links when rebuilding readers after a large
interval detaches. It clears dispatch flags while counting page occupants.
The new checks caught stale labels, missed flag cleanup and a producer ID
left in an operand after its page was released.

On Windows tree `10e7635adc`, ordinary and metered Wasm32 each checked
3,058 publications, 1,930 cancellations and 1,930 restorations against
fresh execution. Occurrences, semantic digests and trap endpoints matched.
The retained sizes and metered peaks were unchanged from `655217ff19`.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 38 | Unmeasured |
| Metered | 0 | 0 | 0 | 38 | 0 |

Tree `42a8127af8` had the same host before the last test addition.
All 43 compiler proposals matched fresh execution. None reached 90%
work. Heap addresses and thread limits agreed across Graph, Fast and
compiled Wasm at both pointer widths.

Across 12 paired 32 KiB prefix tests, the median saving on insertion
repair was 2.436 ms. All 12 insertions still missed time. The immediate Node
peak exceeded the two-history budget in both directions. Windows
sampling confirmed only three of the 12 immediate insertion peaks in
the last run. At 100 ms after publication, before the fresh oracle,
Windows confirmed all 48 readings across both builds. The new build's
median excess then was 6,191,526 bytes on insertion and 2,470,310
on deletion. The 35 Linux-only fixtures and Jenkins qualification
remain open.

### December 26 · A shared record for accepted writes

The [compiled session](temporal-opcode.md#reclaiming-a-displaced-interval)
now stores the stream and combined offsets with one accepted write.
It reuses that display for byte-only changes. A regression redirects
an empty write from stdout to stderr without producing a byte range.
It failed when the host ignored that change of stream.

On Windows tree `655217ff19`, each Wasm lane checked 3,058 publications,
1,930 cancellations and 1,930 restorations. All matched fresh execution
on results, occurrences, semantic digest and trap termination. Compared
with `3f11166203`, 6,064 retained sizes decreased and none increased.
Five measured peaks rose, all within budget.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 36 | Unmeasured |
| Metered | 0 | 0 | 0 | 41 | 0 |

The 43 compiler proposals matched fresh execution. None reached the
90% work threshold. The full compiler sweeps used earlier trees.
Heap addresses and thread limits matched across Graph, Fast and
compiled Wasm.

On a 32 KiB prefix insertion, isolated publication saved a paired
median of 0.858 ms. All 12 insertions still missed time. Median Node
process growth fell slightly in both directions, while the smaller
histories reduced the allowance by more. Median growth exceeded the
combined history budget by 7,756,198 bytes on insertion and 2,458,022
on deletion. The 35 Linux-only fixtures and Jenkins qualification
remain open.

### December 26 · Removing byte and heap entries at a splice

The [retirement walk](temporal-opcode.md#reclaiming-a-displaced-interval)
now removes the displaced interval from heap order once. Large splices
can also remove the interval directly from each byte's reader and writer
indexes. The same walk checks call frames and allocation lifetimes.

Windows tree `3f11166203` checked 6,918 transitions per lane. All 3,058
publications, 1,930 cancellations and 1,930 restorations matched fresh
execution, including histories and trap tails. The new allocation test
failed when byte index removal was disabled. A separate assertion caught
a release left in heap order.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 531 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 40 | Unmeasured |
| Metered | 0 | 0 | 0 | 36 | 0 |

The 43 compiler proposals matched fresh execution. None reached 90%
work. Heap addresses and the thread limit matched across Graph, Fast
and compiled Wasm. The full compiler sweeps used earlier trees.

For a one-byte insertion at the start of a 32 KiB input, median repair
in isolation fell from 64.928 to 62.885 ms. All 12 insertions still missed.
The standard Node process
grew beyond the combined history budget in both directions, by a median
6,863,270 bytes on insertion and 2,046,374 on deletion. In a separate
96-process comparison, only compiling all Wasm up front with the
optimizing compiler kept process growth within budget on both edits.
All 48 insertions still missed time. The acceptance runner is unchanged.

Timing, process memory, 35 Linux-only fixtures and qualification
remain open.

### December 26 · Short previews after input growth

The [display regression](../scaffolding/tests/native_generic/check.tower)
now grows the accepted image by one byte before cancelling two proposals.
On Windows Wasm32, restoring the 8,199-byte parent after an empty preview
used 14,207,614 bytes of measured payload against a limit of 14,212,334.
The previous buffer transfer kept spare capacity and used 14,215,811.
The inverse edit now takes ownership of the parent buffer and trims its
excess before propagation.

A separate 8,198 → 136 byte contraction tests a full index directory.
Using nearby space before splitting a chunk and sizing the retirement
cache from live bytes reduced peak payload from 14,294,164 to 14,290,260.
The limit was 14,292,092. After a cancellation the same contraction had
968 bytes to spare. All 22 cold comparisons at the two tested parent
sizes passed the payload check. All 22 missed the time limit.

Tree `bbcc1d511f` ran 6,910 transitions per lane, including 3,054
publications, 1,928 cancellations and 1,928 restorations. All histories,
outputs and trap tails matched fresh execution. The 6,901 transitions
shared with `1ff4a3b5b2` kept their dispatch counts. Across 25 additional
widths, 189 payload peaks fell and 11 rose. The largest increase was
38,813 bytes. All stayed within budget.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 528 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 41 | Unmeasured |
| Metered | 0 | 0 | 0 | 40 | 0 |

All 43 compiler proposals matched the fresh oracle. None met the
90% work threshold. Graph, Fast and compiled Wasm agreed on heap
addresses and thread limits. Timing, process memory, 35 Linux-only
fixtures and the full Jenkins run remain open.

### December 26 · Short replacements of long intervals

The [splice join](temporal-opcode.md#finding-dependencies-at-a-splice-join)
can now use the memory index for the displaced rows while walking the
new rows. In 12 paired 4,103 → 264 byte edits, median repair fell from
11.302 to 8.623 ms. All 12 improved and all 12 missed the deadline.
The new path retired 57,346 rows, dispatched 1,064 and preserved the
36,584-byte payload margin.

Windows tree `1ff4a3b5b2` matched all 133 traces per lane from
`879b06811f` except timing. The 6,901 transitions in each lane
included 3,049 publications, 1,926 cancellations and 1,926 restorations.
All histories and trap tails matched fresh execution.

| Wasm32 lane | Wrong | Refused | Fallbacks | Late / 522 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 37 | Unmeasured |
| Metered | 0 | 0 | 0 | 39 | 0 |

The 43 compiler proposals and both heap and thread comparisons passed.
All 24 fresh-parent edits stayed within the payload limit. All 21
high-work edits among them missed time. Six measured contractions
repacked the history after sweeping it. In every case spare input and
display capacity alone exceeded the threshold for compaction. Process
memory, timing, 35 native Linux fixtures and qualification remain open.

### December 26 · Growing a full output table

On a fresh parent, shrinking 4,103 bytes to 264 previously exceeded
the payload budget by 58,308 bytes. The first new write grew a full
4,096-entry vector while the preview still needed the old writes.
[Output pages](temporal-opcode.md#reclaiming-a-displaced-interval)
let the host add a page without moving the old entries. In the
[regression](../scaffolding/tests/native_generic/check.tower) this
left 36,584 bytes to spare.

On Windows tree `879b06811f`, all 24 fresh-parent edits passed the
payload check, including the 15 previous failures. All 21 high-work
edits still missed the deadline. Across the earlier 6,900 transitions,
median retained storage grew by 288 bytes. Each live history stayed
within the allowed size and matched fresh execution, including traps.

| Wasm32 lane | Transitions | Wrong | Refused | Fallbacks | Late / 522 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,901 | 0 | 0 | 0 | 34 | Unmeasured |
| Metered | 6,901 | 0 | 0 | 0 | 44 | 0 |

The longer mixed series missed 58 and 61 of 126 deadlines. The two
repeated-edit runs each missed 96 of 212. At 25 widths the metered
lane missed 70 of 150. Heap addresses and thread limits still matched
Graph and Fast at both widths.

The compiler guest passed another 43 proposals, publishing 35 and
cancelling eight. Each cancellation preserved the parent. No proposal
reached 90% work. The full compiler sweeps used earlier builds.

With the release allocator, each direction had 12 paired 32 KiB
edits in separate Windows processes. These medians include both
the retirement and output changes since `8b186c0c42`. Excess measures
peak working-set growth above the combined history budget.

| Edit | Repair before → after | Fresh before → after | Late after | Excess after |
| --- | ---: | ---: | ---: | ---: |
| Insert | 73.958 → 66.078 ms | 26.561 → 29.277 ms | 12/12 | 6,707,622 B |
| Delete | 116.002 → 111.311 ms | 70.615 → 83.028 ms | 0/12 | 1,980,838 B |

Slower fresh execution raised the deletion deadline. In a separate
metered comparison against `b8b8f01250`, adding output pages slowed
both repair and fresh execution at 8 and 32 KiB. Timing and process
memory remain open, along with 35 native Linux fixtures and Jenkins
qualification.

### December 26 · Reclaiming a detached interval

**Recheck after updating main.** Windows tree `b8b8f01250` includes
the upstream source-location change from `f00e94ccd`. Rebuilding
the reactors changed the source-range tables of 17 LLVM fixtures.
All 133 traces per lane matched the earlier run below except timings.
The ordinary lane missed 35 of 521 high-work deadlines and the metered
lane missed 37. The displaced-read and read-fault checks passed on
Graph and Fast at both widths, along with the IDE fixtures and all
59 Node tests. The 25-width comparison had 76 misses in 150 high-work
transitions. The 1,192-transition mixed series had 61 ordinary and
51 metered misses in 126 high-work transitions per lane.

A single large retirement can release whole pages and keep surviving
row IDs. The [host](temporal-opcode.md#reclaiming-a-displaced-interval)
rebuilds reader links and still charges holes against the storage limit.
Focused tests caught three stale references. A reused allocation reader
could hide a surviving load, a retired writer could still resolve to a
source after publication and a call could retain its old return.
The tests also check that displaced sources remain available during
preview and that retiring the old return preserves its replacement.

On Windows tree `d589a9a428` the two Wasm32 lanes each passed 3,048
publications, 1,926 cancellations and 1,926 restorations across 88
fixtures. Histories and trap tails matched fresh execution. All 133
traces per lane matched `8b186c0c42` on results and dispatched work.
Heap addresses and thread limits matched Graph and Fast at both widths.

| Lane | Wrong | Refused | Fallbacks | Late / 521 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 35 | Unmeasured |
| Metered | 0 | 0 | 0 | 34 | 0 |

At 25 widths, 160 of 200 measured peaks fell, five stayed equal and 35
grew by at most 11,114 bytes. All stayed within the budget. Of the 150
high-work transitions, 79 missed the deadline. The longer mixed series
missed 53 of 126 in both lanes.

A separate 280-transition series alternated large and small inputs in
one session. Strict timing failed on the first insertion. The reporting
runs matched on work, results and retained sizes. They missed 89 and
105 of 212 high-work deadlines respectively. Shrinking from 4,103 to
264 bytes missed all 15 times in each lane.

With the release allocator, each of 12 pairs per direction started a
new Windows process for one 32 KiB edit. The table gives medians.
Process excess measures peak working-set growth from the first host
boundary above the sum of the accepted and fresh histories.

| Edit | Repair before → after | Fresh after | Late after | Process excess before → after |
| --- | ---: | ---: | ---: | ---: |
| Insert | 75.430 → 64.140 ms | 25.690 ms | 12/12 | 10,157,478 → 6,000,038 B |
| Delete | 118.886 → 113.049 ms | 71.082 ms | 11/12 | 6,772,134 → 1,162,662 B |

The compiler guest passed 43 proposals for limits, diagnostics, calls,
loops, messages and numbers. It published 35 and cancelled eight,
checking the restored parents. No proposal reached 90% work. The full
compiler sweeps below used earlier builds. Timing, process memory,
35 native Linux fixtures and full Jenkins qualification remain open.

### December 26 · Counting displaced rows

When the join already has the affected readers and bytes, the host can
[count the two kept ends](temporal-opcode.md#reclaiming-a-displaced-interval)
instead of walking the displaced interval twice. At 32 KiB the median
paired saving in insertion preparation was 3.041 ms. All 12 insertions
and 11 of 12 deletions still missed the deadline.

On Windows tree `8b186c0c42`, all 133 traces per lane matched
`6d853c490d` after removing timings. This includes retained sizes,
dispatch counts and all measured allocation peaks. Each lane exercised
88 fixtures and 6,900 transitions. Neither lane had a wrong result,
refusal, fallback, history mismatch or trap-tail error.

| Lane | Late publications / 219 | Late previews / 148 | Late restores / 154 | Over payload budget |
| --- | ---: | ---: | ---: | ---: |
| Ordinary | 21 | 10 | 6 | Unmeasured |
| Metered | 26 | 11 | 7 | 0 |

The longer mixed series passed 1,192 transitions per lane. Of 126
high-work transitions, 50 were late ordinarily and 43 with metering.
Across 25 widths the metered checker also compared 100 publications,
50 cancellations and 50 restorations. Results, work and storage matched
the display growth trial. Of 150 high-work transitions, 79 were late.

The compiler checker passed all 43 proposals across the recording
limit, diagnostics and four length-changing series covering calls,
loops, messages and numbers. It published 35 edits and cancelled eight,
checking each restored parent. No compiler proposal reached 90% work.
The full compiler sweeps below used earlier revisions. Linux qualification
and the timing and process memory limits remain open.

### December 26 · Publishing a replacement interval

On Windows tree `6d853c490d`, each Wasm32 lane passed 3,048
publications, 1,926 cancelled previews and 1,926 restorations across
88 fixtures. The 35 Linux-only cases still require a native run.
Compared with `81e545865f`, all 133 traces per lane matched on work
and results. At width 4,090 two accepted histories grew by 3,052 bytes
and remained within the limit. All other retained sizes matched.

| Lane | Wrong | Refused | Fallbacks | Late / 521 high-work | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 0 | 0 | 0 | 48 | Unmeasured |
| Metered | 0 | 0 | 0 | 41 | 0 |

The longer mixed series passed 1,192 transitions per lane, with 65
ordinary and 57 metered misses in 126 high-work transitions. The
compiler recording-limit, diagnostics and operand-call resize series
passed all 25 proposals, including five cancellations. The complete
compiler sweeps below used earlier trees.

The [shared host](temporal-opcode.md#reclaiming-a-displaced-interval)
now bypasses a single uninterrupted retirement at publication, writes
directly into reserved slots and removes displaced readers during
rebinding. With the release allocator, 12 alternating pairs at 32 KiB
gave these medians. Each repair missed its time limit.

| Edit | Previous repair | New repair | New fresh | Previous payload peak | New payload peak |
| --- | ---: | ---: | ---: | ---: | ---: |
| Insert | 86.059 ms | 78.220 ms | 27.476 ms | 79,001,286 B | 77,467,546 B |
| Delete | 124.560 ms | 121.115 ms | 72.203 ms | 79,590,278 B | 78,995,434 B |

Both payload peaks fit within 80,392,794 bytes. Median process working
set growth from startup still exceeded that allowance by 10,440,102
and 6,794,662 bytes respectively. Timing and process memory remain open.

### December 26 · Compiler edits and Wasm32 compaction

The generic LLVM host completed all 424 mixed proposals on Windows,
including the cases refused by the earlier [compiler slice](../scaffolding/tests/temporal_slice/README.md).
The checker compared each published result, discarded preview and
restored parent with fresh execution. Counts below include each
proposal once. Each cancellation also checked the restored parent.

| Compiler guest series | Published | Cancelled | Wrong | Refused | Fallbacks |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mixed | 395 | 29 | 0 | 0 | 0 |
| Function body | 397 | 30 | 0 | 0 | 0 |
| Function call | 397 | 30 | 0 | 0 | 0 |
| Length changes across seven series | 53 | 10 | 0 | 0 | 0 |
| Call transitions | 12 | 2 | 0 | 0 | 0 |
| Imported producer undo | 7 | 1 | 0 | 0 | 0 |
| Diagnostics | 13 | 3 | 0 | 0 | 0 |
| Function recording limit | 2 | 1 | 0 | 0 | 0 |

The length changes cover mixed input, loops, messages, numbers, function
bodies and calls, and an imported producer and caller. The 24-function
case stopped at row 16,777,217, shrank to one function and kept the
one-function result after cancelling the expansion. No compiler step in
the table reached 90% work. The complete fixed-width message, number
and import series have [earlier Linux results](#december-23--generic-llvm-host-and-compiler-guests).
This Windows run used the SDK allocator in an isolated link. It used
`a3f37b3701` for mixed, `f473c7c32c` for the other sweeps and
`81e545865f` for the final limit check.

The [compaction change](temporal-opcode.md#reclaiming-a-displaced-interval)
keeps correctly sized chunks when only the descriptor array needs to
shrink. In 12 paired 32 KiB insertions, median publication time fell from
86.146 to 67.848 ms and median repair from 164.830 to 149.438 ms.
All 12 still missed the deadline.

On `81e545865f`, each generic Wasm32 lane checked 3,048 publications,
1,926 cancelled previews and 1,926 restorations. There were no occurrence,
semantic digest, live history or trap tail failures.

| Runtime | Steps | Wrong | Refused | Fallbacks | Late publications / 219 | Late previews / 148 | Late restores / 154 | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,900 | 0 | 0 | 0 | 25 | 12 | 10 | Unmeasured |
| Metered | 6,900 | 0 | 0 | 0 | 25 | 11 | 6 | 0 |

The longer mixed series passed all 1,192 semantic and history comparisons
per lane. Of 126 high-work transitions, 66 were late ordinarily and 55
with metering. All 75 growth cases and 36 contraction sequences stayed
within the measured payload budget.

In a separate run with no competing builds, the two changes together
reduced median 32 KiB insertion time from 198.891 to 123.652 ms with
the bootstrap allocator. Median deletion rose from 135.463 to 146.682 ms.
The [single-owner measurements](temporal-opcode-research-journal.md#december-26--timing-and-process-memory-with-the-other-builds-stopped)
used the release allocator. All 12 insertions and 11 of 12 deletions were
late. Guest payload stayed below the allowance, but median process growth
above startup exceeded it by 10,378,662 and 7,026,086 bytes respectively.

**Acceptance remains open.** Timing and process memory still exceed the
limits. The 35 Linux-only fixtures and exact-tree Jenkins qualification
are also outstanding.

### December 25 · Memory after changing record widths

The Windows Wasm32 runs on `a3f37b3701` covered 88 fixtures in 136
series. Each lane checked 3,048 published edits, 1,926 cancelled previews
and 1,926 restorations. All occurrence, semantic digest, live byte and
trap tail comparisons passed. The 132 unchanged traces agreed with
`b82e5d60c3` on work, results and fresh and retained history sizes.

| Runtime | Steps | Wrong | Refused | Fallbacks | Late publications / 219 | Late previews / 148 | Late restores / 154 | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,900 | 0 | 0 | 0 | 24 | 13 | 8 | Unmeasured |
| Metered | 6,900 | 0 | 0 | 0 | 27 | 11 | 8 | 0 |

The expanded display test caught two independent memory failures. On
an 806-to-26-byte edit, deferring the retired ID allocation reduced
the peak from 1,477,572 to 1,432,868 bytes against a 1,465,664-byte
limit. After clearing the input and growing it again, freeing unused
scratch reduced the peak from 669,338 to 659,610 against 666,852.
Another 36 contraction cases and 75 growing replacements passed.
The [longer mixed series](temporal-opcode-research-journal.md#december-25--long-mixed-edits-after-the-site-and-retirement-changes)
passed all 1,192 comparisons in each lane with zero wrong results,
refusals, fallbacks or metered payload overruns. Of 126 high-work
repairs, 69 missed the deadline ordinarily and 73 with metering.

**Acceptance remains open.** The preceding 32 KiB experiment reduced
median insertion time from 106.223 to 87.805 ms and deletion from
145.364 to 125.164 ms. All 72 samples were late. For the fastest
insertion variant, median process growth above startup, including Node
and V8, exceeded the budget by 10,390,950 bytes on insertion and
7,114,150 on deletion. The 13 heap and nine thread-limit inputs
matched in the compiled guest and Graph and Fast at both pointer
widths. The 35 Linux-only fixtures and full qualification remain open.

### December 25 · Site lookups at long joins

The Windows Wasm32 repeat on `459e0d0e2` used the new site lookup for
long regions. The join regression caught a deliberately excluded first
occurrence. Against the earlier walk, all 133 traces per lane agreed on
dispatch counts, outcomes, fresh history sizes and retained bytes.
Occurrences, semantic digests, live history bounds and trap tails passed
on 3,042 publications, 1,922 cancelled previews and 1,922 restorations.

| Pinned runtime | Steps | Wrong | Refused | Fallbacks | Late publications / 215 | Late previews / 145 | Late restores / 150 | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,886 | 0 | 0 | 0 | 26 | 11 | 6 | Unmeasured |
| Metered | 6,886 | 0 | 0 | 0 | 26 | 9 | 6 | 0 |

**Acceptance remains open.** Of 510 high-work edits, 43 missed the
ordinary deadline and 41 missed it with metering. In the separate
[32 KiB comparison](temporal-opcode-research-journal.md#december-25--checking-site-definitions-at-a-long-join),
repair was faster in 12 of 14 pairs in each direction. All 56 edits
were late. Median process growth above startup, including Node and V8,
exceeded the allowance by 10,180,006 bytes on insertion and 7,161,254
on deletion with the new lookup. The 35 native worker cases, compiler
sweeps and exact-tree Linux qualification remain outstanding.

### December 25 · Worker stacks and compaction

On Windows, the `5195321d1` reactor passed the Graph and Fast suites at
both pointer widths, the IDE fixtures and 59 Node tests. The 13-image
worker sequence checks access after return, including the source location
and history of a faulting fill, both copy operands and a load. Outputs
matched across all four interpreter configurations and generated Wasm32
for 13 heap images and 9 thread-limit images with large frames.

Each Wasm32 lane ran 88 fixtures with 3,042 publications, 1,922 cancelled
previews and 1,922 restorations. The counts below include all 510
high-work steps. Occurrences, semantic digests, live bytes and trap tails
matched the fresh-run requirements throughout.

| Pinned runtime | Steps | Wrong | Refused | Fallbacks | Late publications / 215 | Late previews / 145 | Late restores / 150 | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,886 | 0 | 0 | 0 | 23 | 11 | 4 | Unmeasured |
| Metered | 6,886 | 0 | 0 | 0 | 24 | 9 | 4 | 0 |

**Acceptance remains open.** On the separate 32 KiB switch, all 56
[paired measurements](temporal-opcode-research-journal.md#december-25--transfer-fault-locations-and-index-insertion)
missed the deadline. Median startup-adjusted process peaks, including
Node and V8, exceeded the allowance by 10,659,238 bytes on insertion and
6,942,118 on deletion with the revised index. The 35 native worker cases,
compiler sweeps and exact-tree Linux qualification remain outstanding.

### December 25 · Guest addresses and interval retirement

The `90e632c5a` reactor passed Graph and Fast at both pointer widths,
the IDE fixtures and 11 Node checks. The 13 heap and 9 thread-limit
images produced matching bytes in the interpreters and generic Wasm32.
The [heap fixture](../scaffolding/tests/whole_program_generic_heap_fixture.tower)
now checks the absolute origin. The
[relocation regression](../scaffolding/tests/native_generic/relocated_globals.tower)
also checks that a large global remains distinct from that heap.

With the reconciled `f02854385` sources, 88 Wasm32 fixtures covered
3,042 publications, 1,922 cancelled previews and 1,922 restorations in
each lane. All occurrence, digest, live byte and trap-tail checks passed.
Of the 510 high-work steps, 215 were publications, 145 were previews
and 150 were restorations. The 35 native threaded oracles are excluded.

| Pinned runtime | Steps | Wrong | Refused | Fallbacks | Late publications | Late previews | Late restores | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,886 | 0 | 0 | 0 | 25 | 11 | 9 | Unmeasured |
| Metered | 6,886 | 0 | 0 | 0 | 28 | 14 | 6 | 0 |

**Acceptance remains open.** The [separate process measurements](temporal-opcode-research-journal.md#december-25--relocated-globals-edited-displays-and-retirement-intervals)
on the 32 KiB switch exceeded the allowance by 11,521,446 bytes on
insertion and 6,878,630 on deletion at the median, including Node and
V8. All 12 missed the time limit. Larger main and worker frames still
expose different stack limits. Compiler sweeps and exact-tree Linux
qualification remain outstanding.

### December 25 · Windows repeat with the writer lookup

On `65fac7d19` both interpreter suites, the IDE fixtures and 11 Node
tests passed. Each Wasm32 run below covered the same 87 applicable
fixtures and 135 series. All 6,870 steps agreed on work and traps.
Occurrence, semantic digest, live history bound and trap-tail failures
each totaled zero. Of the 510 high-work steps, 215 were publications,
145 cancelled previews and 150 restorations.

| Runtime | Mode | Wrong | Refused | Fallbacks | Late | Over payload budget |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Pinned | Ordinary | 0 | 0 | 0 | 47 | Unmeasured |
| Pinned | Metered | 0 | 0 | 0 | 49 | 0 |
| Release hint | Ordinary | 0 | 0 | 0 | 41 | Unmeasured |
| Release hint | Metered | 0 | 0 | 0 | 38 | 0 |

**Acceptance remains open.** The deadline failed in every run. The
separate address probe below still finds different absolute pointers.
In the [Windows memory experiment](temporal-opcode-research-journal.md#december-25--locating-the-preceding-writer-during-splice-repair)
on `65fac7d19`, median process growth above startup exceeded the
history allowance by 12,385,702 bytes on insertion and 7,187,878
on deletion. Those figures include Node and V8. Full compiler sweeps,
35 Linux-only cases and exact-tree qualification remain outstanding.

### December 25 · Windows repeat after integration

On `781a0b0b9` both full interpreter suites passed. The focused
Graph and Fast runs at both pointer widths included displaced reads,
invalid streams and 26 heap extent images. They cover two delivered
bytes in a one-byte allocation's aligned span, changing only the
second byte, a short read, EOF, switching to a null buffer for an
empty request and returning to the heap.

Windows ran the generic Wasm32 checker against a separate fresh
recording and ordinary guest. Each lane covered 135 series in 87
fixtures, with 3,034 publications, 1,918 cancelled previews and
1,918 restorations. The 35 fixtures requiring Linux thread support
are excluded. History, live byte and trap-tail failures were zero
in these runs.

| Wasm32 lane | Steps | Wrong | Refused | Fallbacks | High work | Late publications | Late previews | Late restores | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary | 6,870 | 0 | 0 | 0 | 510 | 29 | 11 | 9 | Unmeasured |
| Metered | 6,870 | 0 | 0 | 0 | 510 | 29 | 9 | 6 | 0 |

**Acceptance remains open.** A separate [heap address probe](temporal-opcode.md#heap-placement)
found different absolute addresses even though relative offsets matched.
The timing limit failed in both lanes. The payload meter does not
measure process memory. The Windows runs do not qualify a commit.
The [journal](temporal-opcode-research-journal.md#december-25--reconciled-windows-runs-and-release-order)
records the lowering differences and negative controls.

### December 25 · Compiler edits and stdin extent

The linked compiler guest on tree `84e00d09a` completed 51 publications,
12 cancelled previews and 12 parent restorations. No edit reached 90%
work. The subsequent LLVM runs used the first heap extent fix. Each
target repeated the same cases with allocation tracking enabled.

| Run | Steps | Wrong | Refused | Fallbacks | History mismatches | Oversize | Trap tails | High work | Late | Over payload budget |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Compiler | 75 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | Unmeasured |
| Linux x64 | 8,630 | 0 | 0 | 0 | 0 | 0 | 0 | 622 | 29 | Unmeasured |
| Wasm32 | 6,850 | 0 | 0 | 0 | 0 | 0 | 0 | 509 | 64 | Unmeasured |
| Linux x64 with meter | 8,630 | 0 | 0 | 0 | 0 | 0 | 0 | 622 | 33 | 0 |
| Wasm32 with meter | 6,850 | 0 | 0 | 0 | 0 | 0 | 0 | 509 | 62 | 0 |

**Acceptance remains open.** Timing failed in both modes. Per-edit
process peak remains unverified. A later regression changed an invalid
stream to stdin at EOF. The Foundation oracle stopped on the invalid
stream and both LLVM targets missed the expected trap on stdin. These
failures are outside the table. The Windows repeat above covers the
subsequent fixes and the displaced destination regression.

### December 24 · Reclaiming Wasm table pages

On source tree `c330241e2`, the shared host repeated all 820 series per
mode. The 13,127 publications, 8,292 cancelled previews and 8,292 parent
restorations preserved the work counts from `d0f849f0b`. Each step
matched the fresh results, occurrence count and semantic digest. There
were zero trap tails. The meter checks allocator payload. Per-edit
process peak remains unverified.

| Target | Steps per mode | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 15,869 | 0 | 0 | 0 | 0 | 0 | 2,452 | 587 | 587 | 0 |
| Wasm32 | 13,842 | 0 | 0 | 0 | 0 | 0 | 2,317 | 831 | 851 | 0 |
| Total | 29,711 | 0 | 0 | 0 | 0 | 0 | 4,769 | 1,418 | 1,438 | 0 |

**Timing fails.** A 32,768-byte Wasm loop switch took 534,835 µs
against 33,234 µs fresh. Across all 139 loop lengths, total repair
time on the 834 high-work Wasm steps fell from 59.47 s to 11.13 s.
Fresh time fell from 39.81 s to 4.15 s. Late steps in that group rose
from 590 to 657. In four alternating comparisons including trap handling
and six loop lengths, 85 of 176 high-work steps missed the deadline
before the change and 120 missed it after. Both comparisons count every
miss. The remaining cost is in the shared host.

### December 24 · Saved writes and interpreter schedules

On tree `d0f849f0b` the shared LLVM host passed the result, history
and measured allocator limits for 29,711 steps in each mode. The 820
series per mode include 13,127 publications, 8,292 discarded previews
and 8,292 parent restorations. Occurrences and semantic digests matched
fresh execution. No history extended past a trap. Counts include repeated
inputs and the 8,192-byte regression in both the normal and extended runs.

| Linux x64 and Wasm32 | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Standard suites | 16,416 | 0 | 0 | 0 | 0 | 0 | 1,160 | 85 | 82 | 0 |
| Signals | 2,015 | 0 | 0 | 0 | 0 | 0 | 525 | 10 | 10 | 0 |
| Splices | 6,770 | 0 | 0 | 0 | 0 | 0 | 478 | 187 | 211 | 0 |
| Output stress | 2,244 | 0 | 0 | 0 | 0 | 0 | 936 | 141 | 136 | 0 |
| Changed writes and traps | 42 | 0 | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 |
| Loop switches | 2,224 | 0 | 0 | 0 | 0 | 0 | 1,668 | 1,153 | 1,078 | 0 |
| Total | 29,711 | 0 | 0 | 0 | 0 | 0 | 4,769 | 1,576 | 1,517 | 0 |

**Timing still fails.** The 139 loop lengths per target extend to
32,768 bytes. At that length one Wasm insertion took 4,670,198 µs
against 86,542 µs fresh. The measured peak covers allocator payload.
Per-edit process peak remains unverified.

With 8,192 tail bytes Linux used 20,746,226 allocator bytes at insertion
against a 20,716,106-byte limit. Keeping old bytes only for changed
writes reduced the peak to 19,763,210 bytes against a new limit of
20,126,282. Graph and Fast now remove the scheduling flag when the last
thread operation retires. Cancellation, insertion and undo compare the
live operations with a fresh run at both target widths.

The compiler's full mixed sweep on `049d8bf78` with the verified
`d0f849f0b` guest covered all 424 proposals, including the 31 previously
refused. All 395 publications, 29 cancelled previews and 29 restored
parents agreed with fresh execution through Foundation emission.
The seven resize series and diagnostics covered another 87 steps.

| Compiler guest | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | Trap tails | ≥90% work |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Mixed | 453 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Diagnostics and resize | 87 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

These compiler sweeps did not exercise the high-work limits. The full
message, import, numeric and function results below are from earlier
trees. This rerun covered their length changes.

### December 24 · Switching read loops and removing the last signal

**Acceptance remains open on timing.** On candidate `d94aba4b9`, all
29,541 steps per mode agreed with fresh execution on results, occurrence
counts and semantic digests. No history continued past a trap. The two
modes agreed on the work performed. The meter measures allocator payload.
The per-edit process peak remains unverified.

| LLVM series | Steps per mode | Wrong | Refused | Fallbacks | Occurrence or digest mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 9,090 | 0 | 0 | 0 | 0 | 0 | 629 | 37 | 31 | 0 |
| Wasm32 | 7,310 | 0 | 0 | 0 | 0 | 0 | 519 | 52 | 49 | 0 |
| Extra Linux signals | 1,131 | 0 | 0 | 0 | 0 | 0 | 275 | 8 | 10 | 0 |
| Extra Wasm signals | 884 | 0 | 0 | 0 | 0 | 0 | 250 | 9 | 11 | 0 |
| Extra Linux splices | 3,385 | 0 | 0 | 0 | 0 | 0 | 239 | 193 | 185 | 0 |
| Extra Wasm splices | 3,385 | 0 | 0 | 0 | 0 | 0 | 239 | 28 | 58 | 0 |
| Linux output stress | 1,122 | 0 | 0 | 0 | 0 | 0 | 468 | 18 | 11 | 0 |
| Wasm output stress | 1,122 | 0 | 0 | 0 | 0 | 0 | 468 | 135 | 138 | 0 |
| Linux loop switches | 1,056 | 0 | 0 | 0 | 0 | 0 | 792 | 552 | 527 | 0 |
| Wasm loop switches | 1,056 | 0 | 0 | 0 | 0 | 0 | 792 | 582 | 554 | 0 |
| Total | 29,541 | 0 | 0 | 0 | 0 | 0 | 4,671 | 1,614 | 1,574 | 0 |

The 802 series per mode include 13,045 publications, 8,248 discarded
previews and 8,248 restorations. Some inputs recur. The new loop switch
sweep covers 132 tail lengths per target. It accounts for 1,134 of the
1,614 unmetered time failures. In a separate regression, after removing
the last signal, the same edit again takes 42 operations on Linux and
46 on Wasm at both 80 and 1,280 tail bytes. Graph and Fast also checked
the shifted signal, cancellation and undo at both target widths.

See the [journal](temporal-opcode-research-journal.md#december-24--switching-read-loops-and-removing-the-last-signal)
for the memory failures that motivated the change, compiler guest checks
and remaining costs. The longer compiler sweeps below used earlier trees.

### December 24 · Reusing reads after a request changes width

**Acceptance remains open.** Inserting four bytes after a variable-width
record used to revisit 4,097 input reads with a 4,096-byte tail. When the
request changed one visit later the count was 4,093. Both cases now take
four reads and validate twelve bytes on Linux x64 and Wasm. Undo takes
one read and validates eight bytes. The host keeps the pending request
change when it reuses the read that started the search.

| LLVM series | Steps per mode | Wrong | Refused | Fallbacks | Occurrence or digest mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 9,044 | 0 | 0 | 0 | 0 | 0 | 607 | 17 | 16 | 0 |
| Wasm32 | 7,264 | 0 | 0 | 0 | 0 | 0 | 497 | 33 | 26 | 0 |
| Extra Linux signals | 1,131 | 0 | 0 | 0 | 0 | 0 | 275 | 7 | 7 | 0 |
| Extra Wasm signals | 884 | 0 | 0 | 0 | 0 | 0 | 250 | 9 | 4 | 0 |
| Extra Linux splices | 3,385 | 0 | 0 | 0 | 0 | 0 | 239 | 207 | 200 | 0 |
| Extra Wasm splices | 3,385 | 0 | 0 | 0 | 0 | 0 | 239 | 78 | 76 | 0 |
| Linux output stress | 1,122 | 0 | 0 | 0 | 0 | 0 | 468 | 13 | 7 | 0 |
| Wasm output stress | 1,122 | 0 | 0 | 0 | 0 | 0 | 468 | 118 | 110 | 0 |
| Total | 27,337 | 0 | 0 | 0 | 0 | 0 | 3,043 | 482 | 446 | 0 |

The totals include 11,937 publications, 7,700 cancelled previews and
7,700 parent restorations per mode. No trapped history continued past
the trap. The two modes agreed on work. The meter covers allocator
payload. Per-edit process peak remains unverified. These workloads
include repeated inputs and exclude the separate compiler checks.

See the [journal](temporal-opcode-research-journal.md#december-24--reusing-reads-after-a-request-changes-width)
for the compiler guest, the first thread operation after a shift and
the cost of large edits. The long mixed and fixed-width compiler sweeps
below are from earlier trees.

### December 24 · Bounded storage for growing and shrinking output

**Acceptance remains open.** Changing the record format to produce
2,048 writes used to exceed the combined history budget on both LLVM
targets. On the first growth, peak allocator payload fell from 2,132,649
to 1,471,738 bytes on Linux and from 1,882,901 to 1,377,246 on Wasm.
The regression includes shrinking, cancelling, restoring and regrowing
the output. The two modes agreed on the work at each step.

| Series | Steps per mode | Wrong | Refused | Fallbacks | Occurrence or digest mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 8,998 | 0 | 0 | 0 | 0 | 0 | 601 | 16 | 21 | 0 |
| LLVM Wasm32 | 7,218 | 0 | 0 | 0 | 0 | 0 | 494 | 22 | 29 | 0 |
| Extra Linux signal sweeps | 1,131 | 0 | 0 | 0 | 0 | 0 | 275 | 5 | 2 | 0 |
| Extra Wasm signal sweeps | 884 | 0 | 0 | 0 | 0 | 0 | 250 | 6 | 10 | 0 |
| Separate Linux output stress | 1,122 | 0 | 0 | 0 | 0 | 0 | 448 | 4 | 4 | 0 |
| Separate Wasm output stress | 1,122 | 0 | 0 | 0 | 0 | 0 | 493 | 124 | 127 | 0 |

Steps include cancelled previews and parent restorations. No trapped
history continued past its trap. The stress series repeats some inputs
from the regular suite and extends to 16,384 writes. Per-edit process
peak remains unmeasured. Most stress timing failures were on Wasm.

The compiler guest passed 70 steps across diagnostics and six resize
sweeps. Wrong results, refusals, fallbacks, occurrence mismatches,
digest mismatches and live-byte violations were each zero. No step
reached 90% work. Only the first 33 steps also ran with peak metering.
The full mixed and interpreter results below come from earlier trees.
See the [journal](temporal-opcode-research-journal.md#december-24--bounded-storage-for-growing-and-shrinking-output)
for the controls, paired timing regressions and remaining work.

After integrating `5e400fb7a`, 11 live-edit checks and eight temporal
interpreter and heap checks passed. The compiler guest also passed a
separate 17-step `resize` sequence, including cancellation and restoration.
None reached 90% work. This was a focused integration check.

### December 24 · Propagating signal counts at a branch join

**Acceptance remains open.** A changed permit count can now reach the
next use of that signal without rerunning the intervening loop body in
the unlinked LLVM host. Switching from one signal to another at 255
permits reduced work from 3,331 to 522 of 3,347 operations. A wait that
blocks on either path resumes ordinary scheduling at that wait.

| Workload | Steps | Wrong | Refused | Fallbacks | Occurrence or digest mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 8,984 | 0 | 0 | 0 | 0 | 0 | 594 | 18 | 18 | 0 |
| LLVM Wasm32 | 7,204 | 0 | 0 | 0 | 0 | 0 | 484 | 24 | 17 | 0 |
| Extra Linux signal sweeps | 1,131 | 0 | 0 | 0 | 0 | 0 | 275 | 7 | 7 | 0 |
| Extra Wasm signal sweeps | 884 | 0 | 0 | 0 | 0 | 0 | 250 | 10 | 10 | 0 |

Both modes checked 18,203 steps, including restored parents. No trapped
history ran past its trap. The peak measure covers allocator payload.
Per-edit process peak remains open. The large shrink still misses the
Linux time bound and its Wasm median increased. The
[journal](temporal-opcode-research-journal.md#december-24--propagating-signal-counts-at-a-branch-join)
records the controls, timings and cost of freeing old pages. The
compiler guest and interpreter results below are from earlier runs.

After integrating `c14ce21fc`, the same LLVM series again had zero
wrong results, zero refusals, zero fallbacks, zero history mismatches
and zero live-size and measured peak violations. Of 1,603 high-work
steps, **46 were late without metering and 69 with it**. The rebuilt
compiler guest passed 33 steps in each mode for diagnostics and length
changes in bodies and calls. None reached 90% work. See the
[rerun by target](temporal-opcode-research-journal.md#rechecking-after-the-boolean-reductions-update)
for the results and remaining coverage gaps.

### December 24 · Selecting a language in an imported dependency

**Acceptance remains open.** The retained compiler now uses the resolved
import to select Tower or Foundation for the following declarations in
`dep.tower`. The old guest failed the new regression even when the only
edit was to replace `tower` with `foundation`. The new guest matches the
ordinary compiler's error at `+`, then accepts the same arithmetic in a
local initializer. The test cancels the first edit, publishes it, repairs
the function and restores Tower with the same caller.

| Workload | Steps | Wrong | Refused | Fallbacks | Occurrence or digest mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 8,963 | 0 | 0 | 0 | 0 | 0 | 612 | 15 | 16 | 0 |
| LLVM Wasm32 | 7,204 | 0 | 0 | 0 | 0 | 0 | 502 | 29 | 29 | 0 |
| Compiler diagnostics and resize | 87 | 0 | 0 | 0 | 0 | 0 | 0 | — | — | — |
| Parser resize | 21 | 0 | 0 | 0 | 0 | 0 | 0 | — | — | — |

The LLVM rows include the write-boundary and chunk deletion cases.
The peak check measures allocator payload. Per-edit process peak remains
open. Each cancelled proposal adds a restoration step. No compiler or
parser step reached the timing threshold. The
[journal](temporal-opcode-research-journal.md#december-24--selecting-a-language-in-an-imported-dependency)
records the two code trees and the control runs. Editing the grammar
definitions themselves, long compiler sweeps on this tree and the
earlier sparse recorder failures remain open.

### December 24 · Syntax errors in a retained compiler input

**Acceptance remains open.** In the linked compiler guest, an extra
semicolon after a function used to abort the checker. It now produces
the ordinary compiler's stderr text. Deleting the token restores
Foundation output. The import fixture also checks cancellation,
publication and recovery of a syntax error in `dep.tower`.

| Linux x64, tree `b333d93c2` | Proposals | Cancelled | Steps | Wrong | Refused | Fallbacks | Occurrence or digest mismatches | Over live bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Compiler diagnostics | 16 | 3 | 19 | 0 | 0 | 0 | 0 | 0 |
| Compiler resize series | 55 | 8 | 63 | 0 | 0 | 0 | 0 | 0 |
| Parser resize series | 18 | 3 | 21 | 0 | 0 | 0 | 0 | 0 |

Each cancellation adds a step to check the restored parent. No edit
reached 90% of fresh execution, so these results give no new verdict
on the time or peak limits. The earlier timing failures remain open.
The [journal](temporal-opcode-research-journal.md#december-24--syntax-errors-in-a-retained-compiler-input)
records the failed controls, measurements and fixed-grammar limits.

### December 24 · Finding a splice match at a rare branch

**Acceptance remains open.** Inserting an uppercase letter before a
lowercase run took 63 read index probes. Undo took three. Both counts
held for 320 and 1,280 lowercase bytes on Linux and Wasm. The previous
lookup took 468 probes for the insertion at 640 bytes.

| Workload | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 8,963 | 0 | 0 | 0 | 0 | 0 | 612 | 12 | 11 | 0 |
| LLVM Wasm | 7,204 | 0 | 0 | 0 | 0 | 0 | 502 | 34 | 36 | 0 |
| Compiler guest, Linux x64 | 66 | 0 | 0 | 0 | 0 | 0 | 0 | — | — | — |

The [journal](temporal-opcode-research-journal.md#december-24--finding-a-splice-match-at-a-rare-branch)
gives the scope and measurements for `a212b203e`. Counts include
discarded previews and their restorations. The meter checks allocator
payload. Per-edit process peaks and universal timing remain open.
The linked compiler now fails on any timing miss, including in peak
mode. The short compiler runs cover resizing and diagnostics. The
424-proposal mixed run and long fixed-width sweeps were not repeated.
The earlier sparse recorder failures remain open.

### December 24 · Moving stdin cursors and preserving a trap

**Acceptance remains open.** On the generic LLVM host, inserting a copy
of the 67 bytes read before a trap used to execute 453 of 465 operations.
The same input submitted as an image executed none. Both paths now
execute zero, including through the inverse edit and two cancelled
previews. The new cursor test also inserts at 40 different positions,
removes alternate insertions, then undoes the rest.

| Workload | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 8,462 | 0 | 0 | 0 | 0 | 0 | 598 | 10 | 5 | 0 |
| LLVM Wasm | 6,703 | 0 | 0 | 0 | 0 | 0 | 486 | 31 | 20 | 0 |
| Linux write boundary | 469 | 0 | 0 | 0 | 0 | 0 | 14 | 0 | 0 | 0 |
| Wasm write boundary | 469 | 0 | 0 | 0 | 0 | 0 | 16 | 2 | 2 | 0 |
| Additional splice sequences, both targets | 1,800 | 0 | 0 | 0 | 0 | 0 | 0 | — | — | — |
| Compiler guest, Linux x64 | 66 | 0 | 0 | 0 | 0 | 0 | 0 | — | — | — |

The [journal](temporal-opcode-research-journal.md#december-24--moving-stdin-cursors-and-preserving-a-trap)
records the commands, negative controls and scope on `e986c6508`.
Each row counts the workload once. The meter checks allocator payload.
Process peak per edit and universal timing compliance remain open.
The compiler row covers short length-changing series and diagnostics.
The full 424-proposal sweep was last checked on an earlier tree.
The historical sparse recorder still has open failures.

### December 24 · Variable-width reads and short writes

**Acceptance remains open.** The first aligned read after a one-byte
insertion now rejoins the old run even when two earlier reads missed
the boundary. With 40 or 640 trailing bytes the insertion dispatched
four reads and compared 17 bytes. Undo dispatched two and compared 12.
The expanded sweep includes binary insertions, field deletions,
restorations and edits that select a different loop.

| Workload | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 8,257 | 0 | 0 | 0 | 0 | 0 | 598 | 11 | 23 | 0 |
| LLVM Wasm | 6,505 | 0 | 0 | 0 | 0 | 0 | 486 | 40 | 26 | 0 |
| Linux write boundary | 469 | 0 | 0 | 0 | 0 | 0 | 14 | 0 | 0 | 0 |
| Wasm write boundary | 469 | 0 | 0 | 0 | 0 | 0 | 16 | 2 | 2 | 0 |

The [journal](temporal-opcode-research-journal.md#december-24--rejoining-a-stream-after-its-read-width-changes)
separates publications, discarded previews and parent restorations on
`63da3ec71`. Each row counts the workload once. The meter repeated it
and checked allocator payload, with process peak per edit still open.
The Wasm preview that initially exceeded the budget by 1,318 bytes now
fits by 474 bytes. Both timing columns contain failures.

On this tree the production compiler checked 16 mixed resize proposals,
six diagnostics proposals and both cancelled previews' restorations.
Wrong results, refusals, fallbacks, history mismatches and live-size
violations were each zero. No step reached 90% work. The earlier
424-proposal mixed result on the shared host came from `d82832f84`.
The historical sparse recorder failures remain open.

### December 24 · Mixed-width reads and the recording limit

**Acceptance remains open.** After either a one-byte insertion before a
two-byte header or a five-byte insertion before alternating two- and
three-byte fields, the host checked at most nine bytes and dispatched
at most three reads. Undo preserved the final write and the EOF read.
These bounds held with 40- and 640-byte tails on both targets. A
separate step-limit test now checks that repair stops counting the old
suffix once the new prefix fits.

| Workload | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Late | Late with meter | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 7,904 | 0 | 0 | 0 | 0 | 0 | 579 | 3 | 7 | 0 |
| LLVM Wasm | 6,152 | 0 | 0 | 0 | 0 | 0 | 467 | 29 | 29 | 0 |
| Graph and Fast growth | 64 | 0 | 0 | 0 | 0 | 0 | 32 | 0 | 1 | 0 |

The [journal](temporal-opcode-research-journal.md#december-24--shifted-reads-after-a-different-request-width)
separates publication, preview and restoration. Each workload ran twice
on `61d4a2b23`. Step counts include the workload once. Peak measurements
cover allocator payload or WorkBudget. Per-edit process peaks remain open.

The production compiler guest on the shared LLVM host also passed 58
proposals and eight parent restorations across mixed resize, messages,
imported dependencies, numbers, function bodies, calls, loops and
diagnostics. Wrong results, refusals, fallbacks, history mismatches and
live-size violations were each zero. No compiler step reached 90% work.
This run covers Foundation and diagnostics. The earlier 424-proposal
mixed run and the long fixed-width sweeps were not repeated here.

### December 23 · Shared LLVM fixtures and interpreter recording checks

**Acceptance remains open.** The complete generic LLVM fixture runs
include publication, discarded previews and restoration of their
parents. Each row counts the workload once. The peak pass repeated it.

| Workload | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LLVM Linux x64 | 7,858 | 0 | 0 | 0 | 0 | 0 | 575 | 7 | 0 |
| LLVM Wasm | 6,106 | 0 | 0 | 0 | 0 | 0 | 463 | 22 | 0 |
| Graph and Fast growth | 64 | 0 | 0 | 0 | 0 | 0 | 32 | 0 | 0 |

The metered runs missed nine Linux and 29 Wasm deadlines. Graph and
Fast met the time limit in both passes this time. The measurements
cover allocator payload or WorkBudget, with per-edit process peak still
open. The compiler scan fixture passed 24 fresh-history comparisons.
The [journal](temporal-opcode-research-journal.md#december-23--checking-recording-starts-on-retained-edits)
separates the phases, controls and candidate trees. These checks do
not repeat the long compiler sweeps or resolve the sparse v1 failures.

### December 23 · Recording counts and compiler message previews

**Acceptance remains open.** On `9c07db139`, three runs of the same 64
Graph and Fast growth edits checked root recordings and root machine
steps outside the repair clock. Each pass observed exactly 72 initial
and fresh recordings and zero on retained edits. Every edit matched
the fresh occurrence count and digest and stayed inside the live-byte
bound. The 32 high-work edits per run missed one deadline in ordinary
timing and ten in the separate metered passes across the three runs.
WorkBudget peak violations were zero. Per-edit process peak remains open.

| Workload | Proposals | Published | Cancelled | Wrong | Refused | Fallbacks | History mismatches | Over live bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Graph growth | 32 | 32 | 0 | 0 | 0 | 0 | 0 | 0 |
| Fast growth | 32 | 32 | 0 | 0 | 0 | 0 | 0 | 0 |
| Foundation mixed resize | 16 | 15 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation message resize | 6 | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation message executables | 12 | 11 | 1 | 0 | 0 | 0 | 0 | 0 |

The table counts distinct proposals once. The shared compiler guest
used `1dcbfce17`. All three restorations passed. No compiler edit reached
90% work. All 12 exported messages, including the cancelled preview,
matched separate CLI compilations, native binaries and expected stdout.
The [journal](temporal-opcode-research-journal.md#december-23--counting-recordings-and-checking-cancelled-compiler-output)
records the controls and unsuccessful timing experiments. These runs
precede the upstream isolated recorder change at `af55b76ed`.

### December 23 · Interpreter link storage and preview ownership

The [growth check](../scaffolding/tests/temporal_opcode_growth.tower)
on local tree `7e905689e` ran each edit with ordinary timing and again
with WorkBudget peak measurement. Count each distinct edit once.

| Engine | Edits | Wrong | Refused | Fallbacks observed | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Graph | 32 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 |
| Fast | 32 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 0 |

The 22 previous peak violations in this workload are resolved.
The benchmark checks prior ownership and zero checkpoints. It has
no independent whole-recording counter or per-edit process peak.
The separate generic LLVM meter checks reported zero payload ceiling
violations and timing misses on 1 of 56 Linux and 22 of 56 Wasm
high-work events. **Acceptance remains open.** These checks cover
only the workloads [recorded here](temporal-opcode-research-journal.md#december-23--interpreter-link-storage-and-preview-ownership).

### December 23 · Interpreter growth after paging

**Acceptance remains open.** The same 64 edits ran twice on local
tree `4927fccec` in alternating order with the previous build. Each
invocation ran an ordinary pass and a separate peak measurement pass.
Repeating on `f5a9a87c2` after the upstream grammar change gave the
same counts. The table counts each distinct edit once.

| Engine | Edits | Wrong | Refused | Fallbacks observed | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Graph | 32 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 10 |
| Fast | 32 | 0 | 0 | 0 | 0 | 0 | 16 | 0 | 12 |

The [growth benchmark](../scaffolding/tests/temporal_opcode_growth.tower)
checks that each edit kept its prior run and used no checkpoints. There
is no independent whole-recording counter. The peak check measures
WorkBudget reservations. Per-edit process peak remains unverified.
All 64 peaks fell. The number over the limit went from 32 to 22, so
`tower-temporal-growth` still exits 1. The largest excesses were
168,836 bytes for Graph and 183,352 for Fast, both growing one byte to
18. The earlier LLVM timing and historical recorder failures remain
open. See the [reproduction and results](temporal-opcode-research-journal.md#december-23--paged-interpreter-occurrences-and-dispatch-width).

### December 23 · Default compiler guest and interpreter growth

**Acceptance remains open.** On local tree `8a28492e4`, the two-argument
[compiler build](../scaffolding/tests/temporal_slice/README.md#compile-to-foundation-on-the-generic-llvm-host)
ran 16 mixed resize proposals on the shared LLVM host. The function
insertion and deletion sweep ran another 12 and compared each output
with a separate CLI process. In total, 26 publications, two discarded
previews and both restorations matched fresh execution. Wrong results,
refusals, fallbacks, unequal histories and live-byte excesses were each
zero. No edit reached 90% work. The historical recorder requires
`--legacy`. These short runs do not replace the earlier full sweeps.

| Generic host | Transitions | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 7,858 | 0 | 0 | 0 | 0 | 0 | 575 | 4 | 0 |
| Wasm32 | 6,106 | 0 | 0 | 0 | 0 | 0 | 463 | 45 | 0 |

Timing and peak payload were checked in separate passes. Process peak
remains unverified. The shared engine still misses deadlines on the
large schedule deletion. The independent Graph and Fast growth meter
found lower peaks on 61 of 64 edits. All 32 high-work growth edits
still exceeded the memory bound. The sparse v1 terminal failures below
remain open. See the [journal](temporal-opcode-research-journal.md#december-23--default-to-the-shared-compiler-and-reduce-interpreter-scratch).

### December 23 · Signal joins and superseded previews

**Acceptance remains open.** On local tree `b010f8818` based on
`182846887`, the generic LLVM checker compared 6,152 publications,
3,906 discarded previews and 3,906 restorations with fresh execution.
Both literal guests now cancel a valid preview before publishing a
trapping edit. Stale replies must leave that pending edit intact.

| Target | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 7,858 | 0 | 0 | 0 | 0 | 0 | 575 | 34 | 0 |
| Wasm32 | 6,106 | 0 | 0 | 0 | 0 | 0 | 463 | 47 | 0 |

Times are from ordinary runs with concurrent jobs. A second run measured
requested payload, with minimum margins of 6,976 bytes on Linux and 544
on Wasm. It missed 19 and 46 deadlines respectively. Process peak is
unverified. The 255 to two permit edit executed 69 of 75 operations on
both targets. Linux took 3,746 µs against 324 fresh. Wasm took 441 µs
against 18 fresh.

On `2f2db043e` the revised signal fixture checks that the row immediately
after the first signal close survives. Each target passed 43 publications,
28 discards and 28 restorations including five interruption boundaries.
No wrong results, refusals, fallbacks, history differences, live-size
excesses, timing misses or measured peak excesses. Ten steps per target
reached 90% work. Two Linux negative controls missed this first rejoin
despite producing the right output. Both failed the new check.

On the same tree, the compiler guest checked 20 proposals across
diagnostics, two-field decimal changes and mixed length changes. All
18 publications, two cancellations and two restorations matched fresh
execution. Wrong results, refusals, fallbacks, history mismatches and
live-size violations were each zero. None reached 90% work.

The serial check accepted 861 edits and cancelled 251 per target.
The joined run passed. In a separate rerun Wasm bulk expression edit
45 missed its deadline. Three further launches passed. The legacy
sparse host still refused two terminal proposals per target. Those
four failures are separate from the generic and serial results.

Packing the initial narrow operands of a suspended interpreter region
and trimming excess row space before final linking lowered 21 of 32
high-work growth peaks. Eleven stayed unchanged. **All 32 still exceeded
the bound.** See the [measurements and next experiment](temporal-opcode-research-journal.md#23-december-2026--signal-joins-cancelled-tickets-and-interpreter-storage).

### December 23 · Compiler sweeps and terminal schedules

**Acceptance remains open.** Rebuilt the compiler guest on `fdf7007d6`
after integrating `182846887`. Diagnostics, decimal edits to two matching
fields and mixed length changes covered 20 proposals, 18 publications,
two discarded previews and two restorations. Wrong results, refusals,
fallbacks, history mismatches and live-size failures were each zero.
No step reached 90% work. The measurements below use earlier trees.

On `9fe6be95f` each compiler series below
ran once with the ordinary checker and once with the allocation probe.
Each run started from one recording. The counts describe one pass.
Every cancelled proposal and restored parent had its own fresh check.

| Compiler series | Proposals | Published | Cancelled | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Numeric, one function | 12 | 11 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| Decimal, diagnostic text | 12 | 11 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| Mixed insertions, deletions and replacements | 12 | 11 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |

All 36 edited Foundation files and the three initial files matched
separate CLI compilations. Replacing the cancelled output with its
parent was detected in all three series. No step reached the threshold
for either cost test. These are short runs. The earlier 424-proposal
mixed test and the long message, import and function sweeps have
different coverage.

On cdf93b12b the 24-function `large` and `distinct` inputs and one
coefficient edit each stopped at row 16,777,217, exactly as in the
fresh recordings. Two edited limits, zero wrong results, zero refusals,
zero fallbacks, zero history mismatches and zero live-size failures.
Neither edit reached 90% work. Both histories ended without writes.
Only the unbounded reference produced Foundation. Its four outputs
matched the CLI. Retained Foundation for all 24 functions stays open.

For the Graph and Fast interpreter comparison, releasing detached
storage earlier reduced 17 of 32 high-work growth peaks and left the
other 15 unchanged. **All 32 still exceeded the memory allowance.**
The first growth exceeded it by 198,760 bytes on Graph and 157,468 on
Fast. The candidate met all 48 unmetered high-work deadlines in that
comparison. The [journal](temporal-opcode-research-journal.md#23-december-2026-overlap-of-temporary-interpreter-allocations)
records how the charge was measured and which alternatives regressed.

On local tree `5ba8c0fde` based on `220508941`, the generic LLVM
fixtures ran in ordinary and allocation-metered configurations. Each
pass checked 6,152 publications, 3,902 discarded previews and 3,902
restorations. The time column uses ordinary execution with concurrent
jobs. The peak column covers requested payload in the separate metered
run. Whole-process peak remains unverified.

| Target | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 7,854 | 0 | 0 | 0 | 0 | 0 | 575 | 25 | 0 |
| Wasm32 | 6,102 | 0 | 0 | 0 | 0 | 0 | 463 | 45 | 0 |

The two-permit shrink executed 69 of 75 operations and missed the
deadline on both targets. The separate serial checks passed 861 edits
and 251 cancellations per target. The historical sparse host refused
two terminal edits on each target. Those four failures remain open.

The extended serial sweeps on `7561db965` checked 14,593 acceptances
and 2,950 cancellations per target. Both targets reported zero wrong
results, refusals, fallbacks, history failures and peak violations.
Of 1,465 broad edits per target, Linux missed zero deadlines and Wasm
missed three. The Wasm failures occurred in source table edits, import
growth and the bulk expression parser. The last two also missed once
each in three separate reruns.

### December 23 · Short schedule replacements and interpreter peaks

**Acceptance remains open.** On local tree `4fabd707e` based on
`9058a9dd7`, the generic host checked every edit against a fresh
recording. Times below come from the ordinary run under concurrent
load. The separate allocator run measured requested payload.

| Target and step | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 publication | 3,461 | 0 | 0 | 0 | 0 | 0 | 237 | 7 | 0 |
| Linux x64 discard | 2,196 | 0 | 0 | 0 | 0 | 0 | 159 | 5 | 0 |
| Linux x64 restoration | 2,196 | 0 | 0 | 0 | 0 | 0 | 178 | 5 | 0 |
| Wasm32 publication | 2,689 | 0 | 0 | 0 | 0 | 0 | 186 | 22 | 0 |
| Wasm32 discard | 1,706 | 0 | 0 | 0 | 0 | 0 | 134 | 18 | 0 |
| Wasm32 restoration | 1,706 | 0 | 0 | 0 | 0 | 0 | 142 | 8 | 0 |

Of 1,036 high-work steps, 65 missed their deadlines and 53 missed
in the allocator run. Whole-process peak remains unverified. The ten
focused Foundation compiler series had 69 publications, 11 discards
and 11 restorations. Wrong results, refusals, fallbacks, history
mismatches and live-size failures were each zero. None reached 90%
work. The longer mixed and fixed-width sweeps used earlier trees.

Tree `56875a043` added a two-permit shrink to the maximum schedule
series. Both targets executed 69 of 75 operations. Measured peak
stayed within the bound by 19,264 bytes on Linux and 544 on Wasm.
With other jobs drained, the strict timing check failed on the new
edit on Linux and on the first edit on Wasm. The legacy sparse host
still refused two terminal edits on each target. The configured
serial timing checks also failed.

In a private Graph and Fast comparison, temporary packed operands
lowered 30 of 32 high-work growth peaks and left two unchanged.
All 32 remained above the allowance. The first zero-to-18-byte edit
exceeded it by 261,388 bytes on Graph and 223,114 on Fast. See the
[journal measurements](temporal-opcode-research-journal.md#december-23--operand-links-in-bulk-interpreter-regions).

### December 23 · Scheduler joins and operand storage

**Acceptance remains open.** Local tree `7d34a8345` on `d8b0c404f`
checked every publication, discard and restoration against a fresh
recording. Successful publications now report both history sizes.
The comparisons include terminal traps, ordered operations, producer
links and the number of recordings made by the edited session.

| Target and step | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 publication | 3,461 | 0 | 0 | 0 | 0 | 0 | 237 | 7 | 0 |
| Linux x64 discard | 2,196 | 0 | 0 | 0 | 0 | 0 | 159 | 1 | 0 |
| Linux x64 restoration | 2,196 | 0 | 0 | 0 | 0 | 0 | 178 | 1 | 0 |
| Wasm32 publication | 2,689 | 0 | 0 | 0 | 0 | 0 | 186 | 16 | 0 |
| Wasm32 discard | 1,706 | 0 | 0 | 0 | 0 | 0 | 134 | 16 | 0 |
| Wasm32 restoration | 1,706 | 0 | 0 | 0 | 0 | 0 | 142 | 11 | 0 |

Timing under concurrent load missed 52 of 1,036 deadlines. The separate
allocation run missed 67 deadlines. Its peak covers requested host
payload. Whole-process peak remains unverified. After other jobs drained,
the strict 255-permit check failed on edit one on both targets.

The same tree ran ten focused Foundation compiler series in 11 sessions.
The 69 publications, 11 discarded previews and 11 restorations had
zero wrong results, refusals, fallbacks, history mismatches and live-size
violations. No step reached 90% work. This includes resized messages,
numbers, functions and imports, diagnostics and undo. The long sweeps
[below](#december-23--generic-llvm-host-and-compiler-guests) used earlier trees.

Tree `019979768` restored compilation of the serial checker. Its configured
timing check failed on Wasm bulk expression revision 45. The legacy
sparse host still refused two terminal edits per target. Those refusals
remain failures even though the transactional checks succeeded.

In the private Graph and Fast comparison, packing temporary byte
bindings and delaying an optional shrink reduced 21 of 32 growth
peaks and left 11 unchanged. All 32 still exceeded the allowance.
On the first zero-to-18-byte edit the excess was 363,600 bytes on
Graph and 331,380 on Fast.

### December 23 · Compaction and diagnostic recovery

**Acceptance remains open.** Local code tree `a6c49ad97` on
`f824e7672` completed the generic LLVM fixtures on Linux x64 and
Wasm32. The checker verified each result against a separate recording,
including the terminal occurrence, ordered effects, producer links and
live size. It also checked that the edited session recorded once.
The [diagnostic cases](#december-23--explicit-diagnostics-on-serial-llvm-and-wasm)
run alongside the earlier cases, including explicit cancellation and undo.

| Target and step | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 publication | 3,461 | 0 | 0 | 0 | 0 | 0 | 237 | 7 | 0 |
| Linux x64 discard | 2,196 | 0 | 0 | 0 | 0 | 0 | 159 | 3 | 0 |
| Linux x64 restoration | 2,196 | 0 | 0 | 0 | 0 | 0 | 178 | 2 | 0 |
| Wasm32 publication | 2,689 | 0 | 0 | 0 | 0 | 0 | 186 | 20 | 0 |
| Wasm32 discard | 1,706 | 0 | 0 | 0 | 0 | 0 | 134 | 16 | 0 |
| Wasm32 restoration | 1,706 | 0 | 0 | 0 | 0 | 0 | 142 | 7 | 0 |

The unmetered runs under concurrent load missed 55 of 1,036 high-work
deadlines. The separate allocation runs missed 65 deadlines. Measured
peak covers requested host payload. Whole-process peak remains open.
The counts exclude the retained compiler, which has separate results below.

The retained Foundation guest on the same code tree repeated seven
series through `--compiler`. They cover diagnostics and resizing a
call, imported producer, message, number, loop and function body.
Each series published five edits and discarded one. All 35 publications,
seven previews and seven restorations had zero wrong results, refusals,
fallbacks, history mismatches and live-size failures. None reached the
90% threshold. The earlier long compiler sweeps below used other trees.

In a native Graph and Fast probe, storing aggregate offsets separately
reduced the peak on all 32 growth comparisons. For the first insertion
from zero to 18 bytes, Graph still exceeded the allowed peak by 386,085
bytes and Fast by 347,764. Fast missed one of the 64 combined high-work
growth deadlines. Both the memory and time requirements remain open.

### December 23 · Schedule indexing and interpreter memory

**Acceptance remains open.** On base `30b0b9832`, the generic LLVM
fixture runs on tree `02aa51f1d` checked 5,960 publications, 3,712
discarded previews and 3,712 restorations. The checker counts entry
into the whole-program recorder and compares operand producers and
reverse readers for guests with synchronization sites. Separate builds
measured peak requested host payload. The time counts below come from
unmetered executions under concurrent load.

| Target and step | Steps | Wrong | Refused | Fallbacks | History mismatches | Over live bytes | ≥90% work | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 publication | 3,366 | 0 | 0 | 0 | 0 | 0 | 205 | 6 | 0 |
| Linux x64 discard | 2,101 | 0 | 0 | 0 | 0 | 0 | 127 | 5 | 0 |
| Linux x64 restoration | 2,101 | 0 | 0 | 0 | 0 | 0 | 146 | 2 | 0 |
| Wasm32 publication | 2,594 | 0 | 0 | 0 | 0 | 0 | 154 | 25 | 0 |
| Wasm32 discard | 1,611 | 0 | 0 | 0 | 0 | 0 | 102 | 14 | 0 |
| Wasm32 restoration | 1,611 | 0 | 0 | 0 | 0 | 0 | 110 | 12 | 0 |

Both strict runs failed on the first 255-permit edit. Linux took
3,769 µs versus 2,034 µs fresh. Wasm took 19,837 µs versus 513 µs
fresh. The 128- and 255-permit series account for 9 of the 13 Linux
misses and 22 of the 51 Wasm misses. The payload check measures the
host's requested allocations. Whole-process peak remains unverified.

In a separate native interpreter experiment, releasing completed worker
storage and bounding Fast PC growth reduced the excess over the fresh
index budget on the first 0-to-18-byte insertion from 453,725 to
420,024 bytes on Graph and from 362,260 to 353,052 bytes on Fast.
Timing missed on six of 64 high-work growth edits under load.

### December 23 · Generic LLVM host and compiler guests

Local Linux x64 results. The [Foundation guest](../scaffolding/tests/temporal_slice/README.md#compile-to-foundation-on-the-generic-llvm-host)
compares emitted bytes with the plain module, a fresh recording and a
separate compiler resolving the original imports. The binding tests stop
earlier. Each discarded preview and its restored parent were checked.
The two controls change the target of a local assignment and remove a
module-level write. A fallback here means recording the whole guest again
in the edited session. The independent references are outside repair.

| Stage and corpus | Published | Discarded | Wrong | Refused | Fallbacks | Trace mismatches | Over live bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Foundation, mixed | 395 | 29 | 0 | 0 | 0 | 0 | 0 |
| Foundation, messages | 1,862 | 186 | 0 | 0 | 0 | 0 | 0 |
| Foundation, small number | 397 | 30 | 0 | 0 | 0 | 0 | 0 |
| Foundation, imported producer and caller | 347 | 26 | 0 | 0 | 0 | 0 | 0 |
| Foundation, imported producer undo | 7 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, function body | 397 | 30 | 0 | 0 | 0 | 0 | 0 |
| Foundation, function call | 397 | 30 | 0 | 0 | 0 | 0 | 0 |
| Foundation, two call transitions | 12 | 2 | 0 | 0 | 0 | 0 | 0 |
| Foundation, held-out decimal | 2,048 | 0 | 0 | 0 | 0 | 0 | 0 |
| Foundation, semantic diagnostics | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, resize | 15 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, loop resize | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, function body resize | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, call resize | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, imported producer and caller resize | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, message resize | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Foundation, numeric resize | 5 | 1 | 0 | 0 | 0 | 0 | 0 |
| Bindings, mixed | 395 | 29 | 0 | 0 | 0 | 0 | 0 |
| Bindings, messages | 1,862 | 186 | 0 | 0 | 0 | 0 | 0 |
| Bindings, dependency alone | 347 | 26 | 0 | 0 | 0 | 0 | 0 |
| Bindings, small number | 397 | 30 | 0 | 0 | 0 | 0 | 0 |
| Bindings, function body | 397 | 30 | 0 | 0 | 0 | 0 | 0 |
| Bindings, resize | 15 | 1 | 0 | 0 | 0 | 0 | 0 |
| Bindings, four field resize sequences | 20 | 4 | 0 | 0 | 0 | 0 | 0 |
| Bindings, two controls | 6 | 2 | 0 | 0 | 0 | 0 | 0 |

No published edit above reached 90% re-execution. The Foundation runs
used a 16,777,216-row budget for both edited and fresh execution.
The import resize case edits the dependency and checks the compile-time
result in the unchanged caller. Field edits cover a function body, a call,
a numeric literal, a message and an imported dependency.
The shared host now handles the 424 mixed proposals, including the
31 that the old path checks refused. The legacy driver still has those
restrictions. These counts cover Foundation emission. Native code
generation and executable comparison remain open.

The focused runs on `f22fabc2b`, `b8a5a8c8c` and `c44bddc29` checked all
six Foundation resize sequences and the diagnostic sequence. They verified the exact
error bytes on stderr, the restored parent after cancellation and recovery
to stdout. After an earlier interruption at publication 490, the retained
Foundation guest on `b8a5a8c8c` completed all 2,048 message proposals in
one session. It dispatched 10,539,351 operations across 24,355,871,486
fresh occurrences for the publications. No proposal in that run reached
the 90% threshold.

Tree `174fdd01c` also checked the original imported producer transition
from 281 to 1, the two call sequences from `operands.sh`, the full call
batch and the 2,048 decimal inputs from revisions 321 through 2368.
The call batch retained one history through all 427 proposals. Neither
these publications nor their discarded previews or restorations reached
the 90% threshold. These runs predate the Stronghold update on main.

The separate `limit-functions` check on the 24-function program published
two edits and discarded one preview. It had zero wrong results, refusals,
fallbacks, history mismatches and live-size failures. The original, the
coefficient edit and the discarded expansion all ended at the first
excess row, 16,777,217, in both edited and fresh histories. The short
program compiled after deletion and again after cancellation. No edit
reached 90% work. Deletion took 15.25 s versus 3.56 s fresh, and restoring
the parent took 17.14 s versus 3.87 s fresh. Full retained Foundation
emission for all 24 functions remains open.

The following counts come from separate unmetered and allocation-metered
generic fixture runs on tree `c44bddc29`. The time column uses unmetered
execution. The peak column covers [requested host payload](../scaffolding/tests/temporal_slice/README.md#measure-peak-host-allocations).
Neither count establishes a whole-process peak bound.

| Target | Edits | Wrong | Refused | Fallbacks | Trace mismatches | Over live bytes | ≥90% repairs | Over time | Over measured peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 | 3,366 | 0 | 0 | 0 | 0 | 0 | 205 | 5 | 0 |
| Wasm32 | 2,594 | 0 | 0 | 0 | 0 | 0 | 154 | 17 | 0 |

Wasm omits cases that require the native threaded oracle. The counts
above cover publications. On this earlier tree, the metered runs had six
and seventeen timing misses. Both targets also checked the same 11
cancelled proposals in the prefix sweep. None reached 90% work.

The checker on `7b7480bee` compares the input, read count, ordered writes,
trap and semantic trace before and after collecting **every** discarded
preview. It checks the restored parent again after the inverse edit.
Each step uses its own fresh reference, settled history size and work
count. The following unmetered runs include the original prefix sweep.

| Target and step | Edits | Wrong | Refused | Fallbacks | Trace mismatches | Over live bytes | ≥90% repairs | Over time |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x64 publication | 3,366 | 0 | 0 | 0 | 0 | 0 | 205 | 7 |
| Linux x64 discard | 2,101 | 0 | 0 | 0 | 0 | 0 | 127 | 4 |
| Linux x64 restoration | 2,101 | 0 | 0 | 0 | 0 | 0 | 146 | 1 |
| Wasm32 publication | 2,594 | 0 | 0 | 0 | 0 | 0 | 154 | 21 |
| Wasm32 discard | 1,611 | 0 | 0 | 0 | 0 | 0 | 102 | 16 |
| Wasm32 restoration | 1,611 | 0 | 0 | 0 | 0 | 0 | 110 | 7 |

The allocation-metered runs checked the same counts and found **zero
measured peak violations** at all three steps on both targets. Timing
misses with metering were 7, 5 and 5 on Linux and 24, 15 and 9 on Wasm.
Separate strict runs failed the first 255-count schedule edit on both
targets. These are focused tests of the staged implementation.

Returning to the original input after 12 edits of the maximum-count
thread test exceeded the Wasm peak allowance by 1,468 bytes. Counting
the retired rows that actually own an access slot reduced the peak from
967,132 to 965,456 bytes, 208 bytes below the bound.

The 560-byte lexer expansion was a separate high-work probe. Its measured
peak was 1,225,092,678 bytes against 1,420,483,936 allowed. The interpreter
growth probe met all 64 high-work timing checks after sharing the
accepted byte map. The first eight-byte-width insertion still exceeded
the history-only memory limit by 453,725 bytes on Graph and 362,260
bytes on Fast. Those excesses and the Linux and Wasm timing violations
fail acceptance.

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

The older sparse host previously used by the Playground **failed acceptance** on
both targets. It refused the invalid digit in each fixture, two refusals
per target. Its transactional checks verify the diagnostic and keep the
old output intact. A separate probe at the Playground guest API refused
all four invalid digit edits per target across image and splice requests.
The next valid edit succeeded from the previous revision in each case.
Publication of a trapped revision and repair from it remain open there.
The serial results cover private, nonescaping diagnostic strings and
constant offsets. Mutable messages still need temporal byte dependencies.

The local Playground in tree `a6c49ad97` selects the generic v2 host.
The [shared inputs](../scaffolding/tests/native_opcodes/literal_edits.tower)
cover replacements, insertions, deletions, edits past the last read,
empty input, repeated traps and recovery. Each target published 95
changes, including 47 trapped results. For each change the checker also
discarded a preview using the other transport and verified the parent.
The unmetered suite had 32 high-work edits per phase on each target.
One Linux preview and two Wasm previews failed timing. Publication and
restoration had no timing misses in this subset. These counts are
included in the generic suite totals above.

The separate strict run on an idle host stopped on the first 255-permit
edit on both targets. Linux repair took 3,049 µs against 1,502 µs fresh.
Wasm took 19,636 µs against 3,577 µs fresh. Linux passed both strict
diagnostic series. Wasm passed parity but failed the parser preview at
ticket 18, taking 3,218 µs against 20 µs fresh.

On `576120448`, the configured serial runner stopped on Wasm literal scan
edit 49 at 4,115,894 ns against 66,525 ns fresh. Running all 11 serial
guests independently on each target produced 837 publications and 227
discarded previews per target. Wrong results, refusals, fallbacks,
history failures and peak violations were each zero. Of 123 broad
repairs on each target, Linux missed none and Wasm missed isolated heap
edit 58. This separate run leaves the configured runner failure open.

Node and headless Chromium each exercised both real Wasm guests through
`openOpcodeGuest` and `compiledDisplay`. All four invalid edits across
images and splices published the expected diagnostic at offset zero.
Corrections cleared it and restored the output. The same eight proposals
also ran as discarded previews. These checks cover the transport and
display module. Full Playground worker and editor qualification remains open.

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
The whole retained compiler still fails acceptance on the mixed sweep. See the
[measurements and limitations](temporal-opcode-research-journal.md#december-22--ordered-reads-across-compiler-splices).

### December 23 · Generic LLVM and the pattern compiler

**Acceptance still fails.** On the implementation tree `275a97a21` the
[generic suites](../scaffolding/tests/native_generic/run.sh) and the
[linked pattern guest](../scaffolding/tests/temporal_slice/README.md#compile-a-token-pattern-on-the-generic-llvm-host)
compared each accepted edit and restored discard with a fresh recording.
The history check includes the ordered semantic trace, occurrence count,
trap, byte limit and each byte written by an input read.

| Guest | Edits | Wrong | Refused | Extra recordings | History failures | Over time / high work |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x86-64 generic suite | 3,212 | 0 | 0 | 0 | 0 | 6 / 194 |
| Wasm32 generic suite | 2,440 | 0 | 0 | 0 | 0 | 6 / 143 |
| Linux pattern compiler | 12 | 0 | 0 | 0 | 0 | 0 / 0 |
| Pattern reads at 127, 128 and 129 bytes | 4 | 0 | 0 | 0 | 0 | 0 / 0 |
| Pattern growth to 560 bytes, isolated | 1 | 0 | 0 | 0 | 0 | 0 / 1 |

An extra recording on the edited session would be a fallback. This
counter alone cannot detect every form of excess execution. The generic
suites reported 164 and 15 scheduling regions that reached the end on
Linux and Wasm respectively. Wasm excludes 35 native threaded oracles.
The isolated growth executed 6,589,034 of 7,276,744 operations in 4.212 s
versus 3.265 s fresh. Peak repair memory remains unverified.

The pattern guest invokes the compiler's token pattern parser, regex
lowering and lexer table generation. The full mixed compiler still
reaches the recording limit before reading the edited source. The
frozen compiler refusals below remain open failures.

### December 22 · Generic LLVM edit checks

**Acceptance still fails.** The staged generic checker compared each
accepted revision with a fresh recording, including the streams, trap,
occurrence count, semantic trace and live bytes. It also checked the
parent after discard. These counts cover the cases in
[the generic suite](../scaffolding/tests/native_generic/run.sh).
The last column counts time violations among edits that evaluated at
least 90% of the fresh occurrence count. It includes retired work,
publication and compaction. Pass `--check-time` after the target to
fail the checker on an overrun. The default differential run reports
overruns separately from functional failures.

| Target | Series | Edits | Wrong | Refused | Re-recorded | Over time |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x86-64 | 141 | 3,207 | 0 | 0 | 0 | 14 / 194 |
| Wasm32 | 101 | 2,437 | 0 | 0 | 0 | 8 / 143 |

“Re-recorded” counts additional recordings on the edited session.
It cannot rule out excessive replay within a repair. Schedules reached
the end without a matching event 164 times on Linux and 15 on Wasm.
The Wasm run excludes 35 native threaded oracles. The separate memory
probe covered 57 high-work edits per target and
measured requested allocation bytes. Whole-process peak memory remains
unverified. A repeated-byte insertion preserved the unaffected write,
but finding reusable history can still visit a growing suffix.

The table is from tree `c7b98f923` with other jobs on the machine.
The separate reduced-limit sweep passed all 2,146 Linux and 525 Wasm
comparisons after adding exact resume entries. These include the earlier
153 and 63 mismatches. A later insertion exposed a crash at a read
stopped before its access. Insertion, undo and reinsertion passed at
all 64 sampled limits on both targets after the cursor fix.

The generic suite includes enum lookup and the source and UTF-8 scans.
The linked frontend reached the recording limit before reading the
user module. Its first mixed source produced no Foundation on that host.
Full compiler acceptance remains open, as do general cross-engine
equivalence, peak memory and the cost of finding shifted runs.

### December 22 · Frozen compiler controls

On `c7b98f923`, the [baseline command](../scaffolding/tests/temporal_slice/README.md)
without the later optional lookup optimizations refused **390 of 424**
proposals. Of the 34 publications, 29 were repeats. The new resize
batch refused **7 of 16** proposals. Its nine publications were all
unchanged. The 30-proposal diagnostic string sample refused **28**.
The saved results matched the ordinary compiler in all three runs.
There were no fallback builds in those fixed-history tests. All three
failed. The different settings preclude a direct comparison with the
earlier 20 and 18 refusals. The 21 full builds in the separate linked
comparison remain failures too.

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
- The [default compiler guest](../scaffolding/tests/temporal_slice/README.md#compile-to-foundation-on-the-generic-llvm-host)
  in `scaffolding/tests/temporal_slice` runs on the shared LLVM host.
  The following results concern the historical `--legacy` recorder.
  It linked the whole compiler as one LLVM guest. Fixed-width literal edits replay in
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
