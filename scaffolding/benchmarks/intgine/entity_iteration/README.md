# Integer ECS entity iteration

See [component indexes](measurements/kind-index.md) for the latest
bulk and single-add comparisons, including time to first update.
[Component page reuse](measurements/page-tail.md),
[common call arguments on Win64](measurements/arguments.md),
[table growth during repeated additions](measurements/migration.md), the
[last-addition study](measurements/addition.md) and
[page growth measurements](measurements/dense.md) document the earlier builds.

Run from a Windows PowerShell at the Tower root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scaffolding/benchmarks/intgine/entity_iteration/run.ps1
```

Use the installed Unity Editor 6000.6.8f1 (237b6593792b), the pinned package
manifest and lock, WSL with Clang 19, Windows LLVM tools and Windows SDK
10.0.26100.0. The launcher prints the new artifact directory. It copies the
public fixture there, invokes the real Editor in batch mode, checks the lock
and pairs all samples against the known checksums. It leaves the temporary
project and logs in place for inspection. The published inputs contain no
assets or code from Intgine or Tachyon Tactics.

The Windows launcher passes the SDK's kernel, CRT and synchronization import
libraries to the packaged Tower compiler in WSL. Tower emits the executable
through its built-in PE linker. The raw and optimized IR come from that build.
A separate object emission with the same target and optimization settings
provides symbols for the x64 disassembly. Both launchers share this build step.
The executable uses the ordinary Windows worker entry and requires a Windows
version supporting address waits.

## Workload and provenance

Tower baseline `e9a73cabc78c34b92e5c88fa595f7b1d25b0cb5f`. Public reference
`Unity-Technologies/EntityComponentSystemSamples@5f77d4d2ac20d9367506e2ec49bd5618cd21756c`.
HelloCube provides context for iterating ECS components. The integer kernel and
harnesses here are original. The pinned reference is under the Unity Companion
License, and no sample source or assets are bundled.
[Public sample tree](https://github.com/Unity-Technologies/EntityComponentSystemSamples/tree/5f77d4d2ac20d9367506e2ec49bd5618cd21756c),
[reference license](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/LICENSE.md).

Each entity has a stable ID and signed 32-bit position and velocity pairs.
The initial values use fixed seed 42 and bounded modular arithmetic. Each tick
adds velocity to position and adds one to X for odd IDs. Both implementations
validate every component result by stable ID against the closed-form 32-step
result. The signed 64-bit checksum is the sum of
`(id + 1) * (position.x + 3 * position.y)`, independent of row order.

| Entities | Checksum |
| ---: | ---: |
| 0 | 0 |
| 1 | -193 |
| 17 | 21790 |
| 1025 | 9167285 |
| 65537 | 34423429379 |

Unity uses real Entities archetype chunks via `IJobChunk`, with single-job
and parallel scheduling. It forces Burst safety checks, uses checked arrays
and declares ID and velocity handles read-only. A `BurstDiscard` marker would
add one extra to each X update in managed execution, causing the per-ID
oracle to fail for every nonempty case. The empty case checks empty-query
behavior. Tower uses its ordinary ECS table query over published component
columns, with one serial owner and stable payloads. Its invariant checks
cover the live row count, resulting values and successful store disposal.
This exercises Tower's raw-pointer execution model. Full runtime safety
equivalence and intentionally unsafe variants are open.

## First passing pair

Windows x64, Intel Core Ultra 9 285K (24 cores and logical processors), with
three pre-run total CPU utilization readings of 0–7.04% before Tower and
0–3.46% before Unity. Both workload executables ran natively, sequentially.
The ordinary Tower executable used the checked-in compiler and default
optimization with Windows target `x86_64-pc-windows-msvc`. The compiler ran
under WSL. Windows LLVM 22.1.5 compiled the existing runtime with `-O2` and
linked the COFF objects with the Windows SDK imports. The launcher retains
the raw and optimized Tower LLVM IR, x64 object disassembly and SHA-256
hashes of both IR files, objects, native executable, disassembly and package
lock. The optimized IR has no vector loop in this fixture. Burst IR,
vectorization diagnostics and ARM64 code generation were outside this run.

Unity resolved the editor-built-in Burst 2.0.0, Entities 6.6.0 and Collections
6.6.0 during lock creation, although the initial manifest requested the
public reference's Burst 1.8.25 and Entities 1.4.3. The fixture now declares
the versions it actually resolves.

Each case warmed for four ticks. Nine samples timed 32 ticks each, resetting
positions before each sample and validating them afterwards. Unity's timed
interval includes handle acquisition, scheduling and completion per tick.
Tower's includes direct table traversal over an open view. The wall samples
below use 100 ns ticks (10 MHz), listed as min / median / max.

| Entities | Tower serial | Unity single job | Unity parallel, four workers configured |
| ---: | ---: | ---: | ---: |
| 0 | 0 / 0 / 1 | 693 / 764 / 5722 | 93 / 100 / 102 |
| 1 | 0 / 1 / 1 | 629 / 708 / 878 | 704 / 799 / 970 |
| 17 | 5 / 5 / 6 | 627 / 675 / 801 | 660 / 710 / 862 |
| 1025 | 457 / 457 / 458 | 1680 / 1734 / 1868 | 988 / 1040 / 1892 |
| 65537 | 85608 / 85935 / 86215 | 62034 / 65267 / 66566 | 14498 / 16465 / 21236 |

At 65,537 rows the Tower median was 8.594 ms and the Unity single-job median
was 6.527 ms. Small cases include different dispatch overhead. Process CPU
time at 65,537 rows, in min / median / max milliseconds, was Tower
0 / 15.625 / 15.625, Unity single job 0 / 15.625 / 31.25, and Unity parallel
0 / 0 / 62.5. The observed CPU clock quantization was 15.625 ms, too coarse
to infer worker overlap for these samples.

At the largest case, Tower's first live/peak OS working sets were
52,531,200 / 54,632,448 bytes. After disposal its working set was 9,711,616
bytes. Unity's post-disposal working set was 724,226,048 bytes with a
725,434,368-byte peak, which includes the Editor. Unity reported
331,701,974 bytes allocated and 977,739,776 reserved after disposal.
Caller-thread managed allocation deltas for the largest Unity parallel case
were zero. This captures process memory and Unity allocator totals, with
per-world native allocation and retention attribution pending. Actual Unity
worker overlap and a Tower threaded comparison remain unmeasured.

The first passing pair's raw artifact directory on the assigned executor is
`%TEMP%/tower-entity-15482786-pair`. `tower.log` begins with timer frequency.
Each sample lists count, index, checksum, wall ticks, CPU ticks, working set
and peak on consecutive lines. Each group ends with two post-disposal memory
values, followed by a final zero for the whole run. `unity.log` includes the
corresponding `ECS_CONFIG`, `ECS_SAMPLE` and `ECS_AFTER_DISPOSE` records.
The original Unity attempt used a source-generated job from a static harness
and failed because scheduling was unreplaced. Explicit chunk jobs passed.


## Isolated Windows worker comparison

From the Tower root, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scaffolding/benchmarks/intgine/entity_iteration/run-workers.ps1
```

Use a fresh artifact directory for each invocation. The launcher builds the
native Tower executable, checks it independently at 1, 2 and 4 workers, and
then runs two fresh process pairs per worker count through a private copy of
the original locked Editor fixture. Run the same launcher with
`-StandaloneOnly` for a check that requires neither Unity nor its packages.
The original `run.ps1` remains available for the accepted serial fixture.
Its default output protocol and serial dispatch remain available.

The Editor coordinates process order through a byte on the Tower child's
stdin. Both arms are idle between requests. The Tower executable owns its
world, query and scheduling, and the Editor does not load or mutate its
ECS storage. Each size warms for four updates and then runs 11 alternating
pairs of 32 updates. Repeat 1 reverses the order of repeat 0. Both arms
reset outside timing and validate all stable IDs, positions and the accepted
checksum after each sample. World creation and query construction have
separate QPC intervals. Reset, checksum, IPC, observer and pool construction
are outside the reported traversal intervals. Unity's interval includes
handle lookup, job scheduling and completion per update. In the default mode, Tower's single
worker keeps the direct table loop. The multi-worker path includes an
ordinary live WorkPool dispatch and drain per update over disjoint ranges.
The Unity worker count is its configured Job System workers, with possible
caller participation during completion. The Tower count is a ceiling
including its participating caller.

Tower's owner constructs one checked, non-overlapping partition of the
query. Its view pins storage and the owner retains the entities until the
jobs drain. ID and velocity columns are read by workers, and each position
payload has one writer. This fixture uses raw payload pointers after
coordinator validation. Unity's component handles and NativeArrays use
forced Burst safety and the job scheduler's access/dependency checks.
These safety boundaries differ. Neither arm adds a no-alias assertion.

The trace records native thread IDs and QPC start/end around callbacks in
a separate update. Burst records each chunk by its unique chunk index.
Tower records each nonempty range by its ordinal. Empty cases issue no
callbacks. Callback overlap is the intersection of positive-duration
intervals on distinct threads within the same arm and update, and can
include time when a thread was descheduled. It establishes overlapping
callback lifetimes, without measuring simultaneous CPU instruction issue.
Process working set and peak include the Editor on its side. Caller GC
deltas and Unity allocated/reserved bytes are distinct from those figures.


### Component addresses and repeated batches

For independent rows with one writable column, mode `L` groups logical
slices by the page containing the output. It checks the plan inside the
timer and uses the original ranges on fallback. Dispatch and join still
occur for each update. See [write grouping and both CPU masks](measurements/slices.md)
for the constraints, reproduction steps and measured losses.

The worker launcher inherits `TOWER_ECS_ADDRESS_MODE`. Leave it unset or
select `D` for the original direct descriptor loop. To measure contiguous
payloads with the ordinary queue, set `S`. To repeat a stable batch with a
barrier between steps, set `R`. For example, from the Tower root in a fresh
PowerShell session, run

```powershell
$env:TOWER_ECS_ADDRESS_MODE = 'R'
powershell -NoProfile -ExecutionPolicy Bypass -File scaffolding/benchmarks/intgine/entity_iteration/run-workers.ps1 -CoreMask F
```

The additional `G` mode uses R and keeps a range in one job when **every**
column fits one contiguous span. It tests this inside the timed batch. A
page boundary or an out-of-order descriptor in any column leaves the
ordinary partitions in place. The coordinator still participates in the
pool and every round still completes before the following update.

The prepared path builds an address plan for an open table view. A worker
can borrow the initial payload and signed byte displacement for each
column of a regular run. It verifies every descriptor, including interior
rows, and stops at the first mismatch or page boundary. The public
`entity_table_range_span` function still requires consecutive slots. A
single run lives inline. Fragmented tables switch to explicit addresses
when another record would cost more than a table of row addresses.
The batch includes preparation, buffer growth and disposal in its timer.
Callers retain the view and disjoint permissions through the final join.
A plan owns its storage and must be closed before the view. Concurrent
preparation requires a gated budget or a store with no budget.

Mode `W` opts into a further experiment for independent rows with one
writable term. The first update uses the original jobs. At the first
barrier each worker publishes its immutable assignments for spaced runs.
On subsequent updates exactly one logical lane visits each run. The
position column is the only writer here. Preserve the original order
when a callback has side effects, emits ordered results, reads other rows,
or writes more than one column. The separate one-update worker trace
observes the first update. It cannot establish later worker overlap.

Leave `TOWER_ECS_LAYOUT` unset for the original insertion order. With
`1`, `2`, `3` or `R`, construct the same IDs and assign positions in
physical order, in two or three interleaved groups, or in reverse order.
Publish rows by adding velocity in ID order. The Unity input stays fixed.
These additional experiments vary Tower storage only. Compare G and W
with the same layout and masks. They use identical arithmetic, checksums,
setup boundaries and barriers. The earlier G results below predate this
shared library and used the benchmark's consecutive-only collector.

Use the same four logical CPUs for both arms and all modes in a comparison.
The Windows Editor calls SetProcessAffinityMask for itself and the Tower
child. Before sending the first request, it calls GetProcessAffinityMask
for both. A failure or disagreement aborts the run. Check the `editor_mask`
and `tower_mask` readbacks on the `ECS_PAIR` line when reviewing a log.
An older log with only `mask` establishes which CPUs were requested.
The earlier prepared-pointer control `P` is only valid when launching the
paired fixture directly with `TOWER_ECS_WORKERS=1`. The multi-worker launcher
runs all three worker counts. The original serial `run.ps1` uses `D`.

In `S` and `R`, each job discovers spans on its first update. A span ends
when any column reaches a page boundary or the next descriptor is out of
order. Standalone allocations form one-row spans. No component values are
copied. Each update reads IDs and velocities and updates the live positions.
The interval includes address discovery, scratch allocation and release,
all 32 updates and every join. A retained view protects addresses until
the final join. The caller partitions writes by row and must still exclude
structural changes and overlapping writers. Forced Burst safety checks and
Tower's pointer lifetime contract provide different runtime checks.

In `R` an idle threaded pool can keep one job per participant, including the
caller. All participants finish each round before the next starts. Observed
or oversubscribed batches use the ordinary pool. A single worker follows
the same path as `S`. Compare each mode separately, including slower cases.
Do not select a mode from the observed timing of an individual size.

### Verified CPU affinity on 13 December 2026

The Core Ultra 9 285K Windows host has 24 logical CPUs. The previous
Editor code assigned `Process.ProcessorAffinity` and logged the requested
value. In a diagnostic run requesting `F`, the native Windows API returned
`FFFFFF` for **both** processes. That difference also appeared in callback
processor numbers. With direct Windows bindings, both processes reported
`F` in the two repeats on CPUs 0 through 3. A separate trace of all 32
steps observed the start and end CPU of 11,264 callbacks at 1,025 and
65,537 entities. Every observed endpoint was inside that mask. Tracing
is excluded from the scores below.

Run the worker command with each mode and mask `F`. The fixture uses the
pinned packages above and normal optimized x64 compilation. The native
link here used Clang and LLD 19 under WSL, the Windows SDK, a runtime
object restricted to required symbols and a reproducible link. Use the
supplied launcher for a normal build. Binary hashes can change with linker
and compiler version. ARM64 assembly was cross-compiled only.

The [direct](measurements/descriptor.csv), [span](measurements/spans.csv)
and [repeated batch](measurements/rounds.csv) tables use one executable
(SHA-256 `0736d4118e65449d98052dba7bee7e069cdcc38b3797270e39116a4ec24aa3b0`)
and the corrected Windows binding. It was built before the additional
grouping mode. The three tables include 990 timed pairs. Each row gives
a distribution over 11 observations for one process, repeat, worker
count and size. The CSV files use 10 MHz wall ticks and median paired
ratios in parts per million. CPU time is quantized. RSS is process-wide.
The allocation counter measures the Unity caller only. The empty case
approaches the timer resolution. All modes checked every component and
the expected checksums above.

At 65,537 entities the two wall medians in milliseconds per 32 updates
were as follows. The Burst column comes from the Editors paired with R.
Each CSV records that mode's own Burst comparison.

| Workers | D | S | R | Burst paired with R |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 8.4639 / 8.6923 | 3.4919 / 3.4936 | 3.5233 / 3.2310 | 5.4005 / 5.2703 |
| 2 | 4.7459 / 4.7223 | 1.7101 / 1.7162 | 1.5105 / 1.5349 | 2.0892 / 2.1162 |
| 4 | 3.8723 / 3.7070 | 1.5573 / 1.3260 | 1.5188 / 1.4991 | 1.6558 / 1.6360 |

D beat Burst in both repeats in 8 of 15 settings, S in 11 and R in 14.
The remaining R loss was 17 rows with four workers. Tower ran four
callbacks, each with only a few rows, in 104.3 / 161.4 microseconds.
Burst ran one chunk in 79.0 / 67.8 microseconds.

Two additional verified four-worker comparisons use uniform CPU classes
on this host. Mask `C03` selects CPUs 0, 1, 10 and 11. Mask `3C` selects
CPUs 2 through 5. The values are hardware dependent. See [C03 spans](measurements/spans-c03.csv),
[C03 rounds](measurements/rounds-c03.csv), [3C spans](measurements/spans-3c.csv)
and [3C rounds](measurements/rounds-3c.csv). R lost at 17 and 1,025 rows
on C03 and at 65,537 on 3C. These results remain separate from the
original four CPU comparison.

### One-span grouping

The [G results](measurements/grouped.csv) and [R control](measurements/group-control.csv)
come from the same executable with the grouping option available
(SHA-256 `7d8cb3e126ecf2617a2d2b15f24dd49a8a4eb8eb65752fa88d3800c837d809c9`).
These are separate repeats from the previous table. All 1,100 timed
pairs across the three masks reproduced the expected outputs. The table
shows microseconds for 32 updates with four workers on mask `F`.

| Rows | R | G | Burst paired with G |
| ---: | ---: | ---: | ---: |
| 17 | 64.1 / 83.3 | 0.8 / 0.8 | 66.3 / 66.0 |
| 1,025 | 200.8 / 86.5 | 123.7 / 203.4 | 115.5 / 110.8 |
| 65,537 | 1,574.4 / 1,599.0 | 1,581.9 / 1,532.6 | 1,665.5 / 1,667.4 |

G emitted one callback for 17 entities. It still issued four callbacks
for each larger size. G led both repeats for 14 of 15 settings with
mask F. Its four-worker 1,025 case trailed in both repeats. The R control
changed direction between repeats there. Do not combine wins across
builds, modes or repeats into a single parity claim.

On C03 the [grouped run](measurements/grouped-c03.csv) lost at 1,025,
and on 3C the [grouped run](measurements/grouped-3c.csv) lost at 65,537.
See the matching [C03 control](measurements/group-control-c03.csv) and
[3C control](measurements/group-control-3c.csv). Each mask's worker,
memory and trace fields come from that mask's own processes.

### Published component pages

For a dense component kind in an unbudgeted store, the coordinator can
allocate a new page with up to the current number of live instances. The
initial 64-row policy remains in effect while the live count is at most
64. The existing 16 KiB limit on slots still applies. This affects only
new pages. Partial pages keep their addresses and capacity. Budgeted
stores and private stages keep their existing limits.

In this fixture each x64 slot uses a 40-byte descriptor and a 16-byte
stride including the link back to the descriptor. A 65,537-row column
therefore goes from 1,025 pages of up to 64 rows to two pages of 64,
one of 128, one of 256 and 223 of 292, including the final partial page.
An independent native layout check found 3,877,575 and 3,720,341
requested page bytes per column respectively, including page headers.
At 129 rows the larger third page increased the request from 11,349 to
14,933 bytes per column. The three columns still have separate allocations. The check for every
interior descriptor remains in the timed region.

To repeat the measurements, set `$env:TOWER_ECS_ADDRESS_MODE = 'G'` and
run the worker command above once per mask with `-CoreMask F`,
`-CoreMask C03` and `-CoreMask 3C`. Check the CPU classes on the local
machine first. We scored 1, 2 and 4 workers on F and only 4 on C03 and 3C.
Each table includes both processes and both repeats. A win requires a
median paired Tower/Burst wall-time ratio below one in each repeat.
A repeat has 11 pairs at each size after four warmups. The setup and
query times are separate.

| Mask | Original page limit | Growing pages |
| --- | --- | --- |
| F | [Control](measurements/fixed-f.csv) | [Candidate](measurements/live-f.csv) |
| C03 | [Control](measurements/fixed-c03.csv) | [Candidate](measurements/live-c03.csv) |
| 3C | [Control](measurements/fixed-3c.csv) | [Candidate](measurements/live-3c.csv) |

All 1,100 pairs matched their checksums. Using one G executable
(`0620c2acf2f7ef6ccda422094bb331e326a4533733524736bccd13c081373982`),
Tower led in 24 of 25 settings. On 3C at 65,537 rows the original G
executable took 2.1181 / 2.0425 ms for 32 updates. Growing pages took
1.3150 / 1.3670 ms against 1.7265 / 1.6456 ms for its paired Burst runs.
The remaining loss was at 1,025 rows on C03. Growth took 81.7 / 208.1
microseconds against 105.1 / 102.1. The second repeat missed the target.

The x64 object code for the 568-byte Tower callback through its trap
was identical, excluding alignment padding. The inner loop advances
three pointers by their byte strides and updates both position fields
with scalar adds. Burst's 595-byte x64 JIT function uses scalar indexed
addressing with strides of 4 and 8 bytes. Both cached JIT copies had
the same body. The timings isolate a change to storage policy. Hardware
cache and TLB counters were unavailable. The ARM64 Tower disassembly
was cross-compiled and has no native times.

### Choosing how to finish a repeated batch

We repeated the G measurements above with the same new pages and a
different dispatch rule. The coordinator and its workers complete two
rounds in parallel when an unobserved, threaded batch with several jobs
has at least three rounds. The first call can include setup. The second
measures each callback using the system monotonic clock. After the
barrier all participants compare the sum of those durations with elapsed
time from the previous round's last finish to this round's last finish.
When the work takes strictly less time than that interval, the caller
performs every remaining job in each round. A tie, invalid reading or
unavailable clock keeps the parallel path. The decision uses neither the
entity count nor CPU identity. Job order within a round is independent.
Every round still finishes before the next one starts.

| Mask | Growing pages only | Growing pages with scheduling |
| --- | --- | --- |
| F | [Control](measurements/rounds-live-f.csv) | [Candidate](measurements/scheduled-f.csv) |
| C03 | [Control](measurements/rounds-live-c03.csv) | [Candidate](measurements/scheduled-c03.csv) |
| 3C | [Control](measurements/rounds-live-3c.csv) | [Candidate](measurements/scheduled-3c.csv) |

The combined G executable
(`20a23a99da4b1a9969c5bb6dd6290c6a1d02de6ab5fcd10482fb037995267991`)
led both repeats in all 25 settings in this run. All 1,100 pairs,
including the fresh controls, reproduced the five expected checksums.
The callback bytes matched the previous build. The table shows wall
medians in microseconds per 32 steps, with four workers. Each Burst
entry is from the session paired with the combined executable.

| Mask | Rows | Pages only | Combined | Burst |
| --- | ---: | ---: | ---: | ---: |
| F | 1,025 | 80.9 / 173.9 | 39.6 / 43.7 | 118.6 / 113.9 |
| F | 65,537 | 1,351.0 / 1,275.2 | 1,316.3 / 1,338.9 | 1,653.7 / 1,627.9 |
| C03 | 1,025 | 82.6 / 219.8 | 40.7 / 41.5 | 96.1 / 107.9 |
| C03 | 65,537 | 971.1 / 961.7 | 1,140.0 / 964.6 | 1,517.4 / 1,517.3 |
| 3C | 1,025 | 40.3 / 41.1 | 33.1 / 34.1 | 88.8 / 96.5 |
| 3C | 65,537 | 1,239.4 / 1,337.0 | 1,537.2 / 1,275.8 | 1,735.9 / 1,602.5 |

The scheduling change helped the small multi-page batches. Compared
with pages alone it slowed both large C03 medians, and the direction
varied across repeats for F and 3C. The separate one-round callback
trace checks the initial partition and overlap. It cannot say how
often a measured batch switched to the caller. These results apply to
G on this Windows host. The direct D control has separate costs.

### Page and worker boundaries

The [44 inputs](measurements/boundary-cases.csv) include the original five,
the first page boundary, later pages, uneven partitions and vector tails.
The [independent checksum program](boundary_checksums.tower) advances four
seed streams and applies 32 updates per row. It can be checked separately
from Unity. From the repository root on Linux x64 with Clang 19, run

```sh
bench=scaffolding/benchmarks/intgine/entity_iteration
mkdir -p build
bootstrap/linux-x64/towerc "$bench/boundary_checksums.tower" --emit exe --cc clang-19 --jobs 1 --target x86_64-unknown-linux-gnu --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower -o build/boundary_checksums
build/boundary_checksums > build/boundary_results.txt
tail -n +2 "$bench/measurements/boundary-cases.csv" | cut -d, -f2 | diff -u - build/boundary_results.txt
```

Use a private copy of the locked project. In `RunPaired`, replace the
numeric contents of `sizes` and `expected` with the rows and checksum
columns of boundary-cases.csv in order. Set `TOWER_ECS_BOUNDARIES=1`
for the matching 44-size Tower driver. Leave this variable unset for
the original five-size launcher. Compile and link with the same release
settings as the worker comparison. Launch each Editor directly with
`-batchmode -nographics -projectPath PROJECT -executeMethod EntityIteration.RunPaired -job-worker-count WORKERS -logFile LOG`.
Set `ECS_TOWER_EXE` to the executable, `ECS_CORE_MASK` to the mask below,
`TOWER_ECS_WORKERS` to WORKERS, `TOWER_ECS_ADDRESS_MODE` to D or G and
`ECS_REPEAT` to 0 or 1. The five-size launcher's checks still apply to the
original inputs. Require the two affinity readbacks, 484 sample pairs,
88 trace completions, ECS_PAIRED_PASS and a clean exit per Editor.

| CPU mask | Workers | D wins | G wins |
| --- | --- | ---: | ---: |
| [F](measurements/boundary-f.csv) | 1, 2, 4 | 45/132 | 132/132 |
| [C03](measurements/boundary-c03.csv) | 4 | 2/44 | 44/44 |
| [3C](measurements/boundary-3c.csv) | 4 | 2/44 | 44/44 |

This Windows x64 run used the same machine and pinned packages as the
verified affinity run. Repeat 0 ran D then G on F with four workers,
G then D on F with two, D then G on F with one, G then D on C03 and D
then G on 3C. Repeat 1 reversed the order. A win requires the median of
11 paired Tower/Burst ratios below one in **both** fresh Editors. The
tables give D as control and G as candidate, 100 ns median wall ticks
per 32 updates, Burst medians paired with G, and the median ratios in
parts per million using each version's own paired Burst samples. All
9,680 pairs matched. The empty case approaches timer resolution.

The expanded executable had SHA-256
`10f8ac8dc762a0f3e2218d42c14d442f9db4ca1c31e64372dba2cecc17b535cb`.
The 568-byte x64 update body matched the five-size build. The two cached
595-byte Burst Execute bodies also matched the earlier workload.
The exact same expanded G executable then served as control in three
further experiments. With those controls included, 219/220 settings
won every repeat. One C03 repeat at 16,383 rows reached a paired median
ratio of 1.111085. Across 15,488 G pairs, 135 lost, including 83 within
one row of 16,384. These are measurements of one ECS kernel. The separate
trace observes a single step and does not identify which schedule ran
during every timed batch.

### Spaced writes in a single executable

Use the 44-size procedure above. Keep the private Editor project and
both processes on the same mask. With `TOWER_ECS_BOUNDARIES=1`, set
`TOWER_ECS_LAYOUT` to `3`, then `2`. Compare `TOWER_ECS_ADDRESS_MODE` G
and W in the same release executable. Start fresh Editors in the order
below for each layout. The letter gives the mode, followed by the CPU
mask and repeat. Set both worker counts to four.

```text
W C03 0    G C03 0    G 3C 0    W 3C 0    W F 0    G F 0
G F   1    W F   1    W 3C 1    G 3C 1    G C03 1  W C03 1
```

[The measurement tables](measurements) named `writes-LAYOUT-MASK.csv`
record the checksum, medians and counts. Control denotes G, candidate
denotes W and the Burst ticks are paired with W. One tick is 100 ns.
A win requires a paired median ratio below 1,000,000 parts per million
on both repeats. Each of 24 fresh Editors checked every ID and 484
paired samples. This is a storage stress test on Tower. The Unity input
and physical arrangement were held fixed.

| Layout | G wins / 132 | W wins / 132 | W pairs ahead / 2,904 | W p90 ahead / 264 | W faster twice than G | W slower twice than G |
|---|---:|---:|---:|---:|---:|---:|
| Every third slot | 110 | 125 | 2,775 | 235 | 50 | 32 |
| Every second slot | 119 | 127 | 2,777 | 238 | 37 | 54 |

At [4,096 rows on C03](measurements/writes-3-c03.csv), checksum
136918794, G took 0.3418 / 0.3489 ms for 32 updates. W took
0.1374 / 0.1248 ms against Burst at 0.1816 / 0.1876 ms. The W
p10 / p50 / p90 wall ticks were 1,239 / 1,374 / 1,947 and
1,200 / 1,248 / 1,637. Both Tower traces observed four workers and
two overlapping callbacks on the first update. The Tower processes
peaked at 11,702,272 and 11,796,480 bytes, with working sets after
teardown of 8,970,240 and 9,113,600. Caller GC deltas were zero for
Burst. The median CPU deltas were below clock resolution. The process
figures include the runtime. No exact allocator counts were collected.
At this spacing W still missed on F at 16,383 and 65,535 through 65,537,
and on C03 at 16,383 through 16,385. With every second slot, the misses
were at 16,383 through 16,385 on F and 16,384 through 16,385 on C03.
Across both layouts W was faster than G twice at 87 settings and slower
twice at 86. Keep W opt-in.

The x64 code tests one lane tag per run and increments three addresses in
the scalar loop. ARM64 assembly was cross-compiled only. Unity runs use
the existing forced checks. Tower relies on the caller to keep the view
live and grant exclusive write access. The measurements apply only to
this independent update. See the project journal for the controls,
including the reverse-order and dense regressions.

### Historical Windows x64 results

The fixture at `82084d9f334c4d635c9642883ffb4bf35fcd4e5d` was byte-identical
to the fixture at the clean build base `827c9400d5bea8d6955255be1a61550efb087ce7`.
The follow-up used that base plus the changes accompanying this report.
All 330 measured pairs matched the accepted checksums and passed every
per-ID check. The original Tower serial protocol passed independently.
No Tachyon data or source was used.

The Core Ultra 9 285K Windows x64 host ran under the no-boost power plan,
with both processes requesting logical CPUs 0 through 3. This older run
recorded the requested mask only. Windows readback later showed that the
managed setter could leave all 24 CPUs available. Treat affinity in this
historical table as unknown.
Prelaunch system CPU samples were 0?8.10%, with one transient 21.12%
sample before repeat 0 at four workers. No other benchmark was launched
concurrently. The runs used the original Editor 6000.6.8f1, Burst 2.0.0 and
Entities 6.6.0 lock. Tower used the checked-in bootstrap under WSL with
Clang 19, the default release optimization, target
`x86_64-pc-windows-msvc`, Windows LLVM 22.1.5 and the SDK linker inputs
listed by the launcher. The output package lock SHA-256 was
`c932da67339030e7727f8edbfebfeb8fc27aaf45e537c415076c693078b602d7`.

At 65,537 entities, wall milliseconds per 32 updates were:

| Workers configured | Tower repeat 0 p50 / p95 | Tower repeat 1 p50 / p95 | Burst repeat 0 p50 / p95 | Burst repeat 1 p50 / p95 |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 8.737 / 8.946 | 8.586 / 8.723 | 6.246 / 7.031 | 5.946 / 6.403 |
| 2 | 4.906 / 5.548 | 4.473 / 4.871 | 2.330 / 2.491 | 2.265 / 2.546 |
| 4 | 2.173 / 3.079 | 2.491 / 3.216 | 1.783 / 2.315 | 1.670 / 2.224 |

The four-worker Tower path improved its own largest-case serial median
3.45?4.02?. At 1,025 rows the direct Tower loop took 45.9?46.2 ?s
median, whereas its four-worker path took 563.0?573.9 ?s. The WorkPool
path pays a dispatch and join per tick even when the ranges are short.
The timings do not isolate those costs from changes in traversal.

At 65,537 rows the peak callback overlap was 1/2/4 for Tower and 1/3/5 for
Burst across the configured 1/2/4-worker runs, in both repeats. Unity can
include the calling thread. Five intersecting callbacks describe
scheduling lifetimes. At 1,025 rows the Tower peaks were
1/2/2 and 1/1/2, while the Burst peaks were 1/1/3 and 1/2/2. At 17 rows
neither arm exhibited overlap between distinct threads. Every one-row
case had one callback and every empty case had zero. Some short Tower
intervals had identical start and end counts at the 10 MHz QPC resolution.
The raw records preserve them and the overlap summary counts only
positive-duration intervals.

At the largest size, Tower setup took 26.9?28.3 ms and open-view/query
construction took 1.4?2.3 ?s. Unity setup took 12.7?13.5 ms and query
construction 13.2?22.1 ?s. These are once-per-case intervals with the
respective setup boundaries above. Tower peaked at 54.6?54.8 MB and
retained 9.7?9.9 MB working set after disposal. The Unity Editor peaked
at 643?720 MB. All 330 Unity samples recorded zero caller-thread GC bytes.
Per-world native allocation counts and allocator retention were unavailable.
Process CPU ticks were quantized in 15.625 ms increments, so the summary
retains those values without deriving parallelism from them.

### Native x64 loop inspection

The Tower object is
`329630ab8608fd8dd9d85f542af9414baa729dcc3df8f7783a35a3d1ba0bf069`
(SHA-256). On the scalar row path in `tower.fn.advance`, addresses
`0x5030?0x504b` show three column-slot pointer loads and three dependent
loads of the `EntityComponent.data` field at offset 16. The field points to
the stable payload. Those six pointer loads per row precede the corresponding
payload accesses. This matches `EntityTable.columns` and `EntityComponent.data`
in `scaffolding/library/entity_types.tower`. The column arrays contain
pointers to records, and the records link to the component payloads.

The private Editor fixture retained two JIT cache DLLs whose PDBs identify
the `Advance.Execute` body at section 1 offset 768, with a 595-byte range
at `0x180001300`. Their disassembled instructions in that range match.
The DLL SHA-256 values are
`8d724b279a6d45334111451d5f1539b01ec41eba0edf4e6bb3923f6ea4a65ef0`
and `67e1377bbe48021ae2552c3ec1ffc6fb12d5b26a4d155f906e4327673324e6ff`.
To reproduce the lookup, search the copied project's `Library/BurstCache/JIT`
PDBs for `[[Advance,`, then use `llvm-pdbutil dump -symbols` to locate
`S_GPROC32 Advance.Execute`. Use `llvm-objdump -h` to map the section and
`llvm-objdump -d --start-address=? --stop-address=?` to extract the body.

In Burst's scalar row path, X and Y are loaded and stored at the chunk
column base plus `row * 8` and offsets 0/4. ID is loaded at its column
base plus `row * 4`. See position loads at `0x180001466` and `0x18000146a`,
the ID load at `0x1800014f6` and position stores at `0x1800013d0` and
`0x1800013d4`. It still reads array metadata and checks ranges and safety
state. The instruction counts here describe addressing in the disassembly.
No hardware cache-miss or stall counter data was taken, so the serial wall
gap remains unattributed among storage layout, safety, and dispatch.

The Inspector separately exported LLVM raw/optimized IR, pass diagnostics
and x86, x64, ARMv7 and ARM64 listings with forced checks. These are
cross-target exports. The timings and JIT loop inspection are Windows x64
only. Clang rejected ThreadSanitizer for this target. These runs provide
checked-state and overlap evidence, with no address/undefined-behavior
instrumentation or thread-sanitizer coverage.

[Raw paired samples, timestamps, summary and x64 excerpts](evidence/windows-x64-workers.zip).
The full builds, JIT cache and Inspector artifacts remain in
`%TEMP%/tower-ecs-final-b16ac692aa2d4ab3a12e8f53f52dd34f`.

### Native worker handoff on Windows

Use the 44-size [boundary procedure](#page-and-worker-boundaries) and
the same forced safety settings. Build with `run.ps1 -BuildOnly` into
an empty external artifacts folder. Keep optimization enabled. Run
`EntityIteration.RunPaired` with four workers. Use layout 1 on mask
3C and layout 3 on mask F. Each CPU mask applies to both processes.
The layout changes the Tower table placement. Do not attribute the
difference between layouts solely to memory or CPU placement.

* D follows three component descriptors on each row and submits each step.
* S prepares addresses within the batch and also submits each step.
* W can group an unbroken span and keep workers across repeated steps.

The worker signal now uses a strong atomic compare-exchange on a u32.
Only the slow path registers a sleeper under the exclusive Windows lock.
For the semaphore control, use the same compiler with just
`scaffolding/host/work_windows.tower` from 1e14b55a5. Both use the same
[query](entity_iteration.tower). Timed work includes preparing any temporary plan,
executing all 32 updates and joining the workers. It excludes constructing
the query, tracing callbacks and checking the completed positions.

In the [direct 3C](measurements/signals-ND-3C.csv) and
[direct F](measurements/signals-ND-F.csv) tables the control uses a
semaphore and the trial uses compare-exchange. The
[grouped 3C](measurements/signals-NW-3C.csv) and
[grouped F](measurements/signals-NW-F.csv) tables use that same change.
The [prepared 3C](measurements/signals-XS-3C.csv) and
[prepared F](measurements/signals-XS-F.csv) tables compare S with W on
the same new executable. Each version has a paired Burst column. The
control and trial columns count 50 ns units so that the median of four
launch medians can retain half of a 10 MHz timer tick. A launch win
requires a median of eleven paired Tower/Burst time ratios below one.
Divide the last two columns by 2,000,000 for the median of the four
launch ratios. Equal times count separately from wins.

To repeat the main comparisons, use N for the semaphore host and X
for the new host, followed by the address mode. The full experiment
also included an intermediate counted-lock host C to check the cost
of an exclusive lock around every permit transfer. The public tables
compare N and X, or two modes of X. Use fresh Editors and a new log
per invocation. For the first cycle on 3C run ND, XD, XS, XW and NW
with repeat 0, then reverse the order with repeat 1. On F begin with
the reverse order. In the second cycle run F first and reverse the
starting order at each placement. Keep the number of workers at four
and group results by placement, program, address mode and length.

The x64 SHA-256 digests are
`39aded06a9becaf29d4481315267bc438254025abf97e4a2c9f0dfce3e53c2ff`
for N and
`68dc5453fc48ed392194c7462dd4f253270155ea88bbaca9ef024236b8171252`
for X. The direct and prepared row loops have identical machine code
between N and X up to their error paths. The new signal publishes a
permit with a locked compare-exchange on x64. The ARM64 cross-compiled
object uses LDAXR and STLXR. Timings are Windows x64 only. The Burst
loop inspected in the JIT cache uses scalar integer adds with scaled
array indices. The cache does not identify the instruction address
executed during each individual timing.

The paired runs on the Intel Core Ultra 9 285K used Unity 6000.6.8f1,
Burst 2.0.0, Entities 6.6.0 and seed 42. The 64 Editors included a
third signal implementation C. The full order on 3C was ND, XD, CD,
CS, XS, CW, XW, NW followed by the reverse. The same reversals apply
across layouts and cycles. Every one of the 30,976 checksum pairs
matched. There were 5,632 separate trace groups. Each large Tower
trace for X showed at least two simultaneous callbacks. The 100 ns
process CPU counter had many zero deltas, so use it only in aggregate.

| Four-worker query | Median wins on 3C / 176 | Median wins on F / 176 | Individual wins / 3,872 |
| --- | ---: | ---: | ---: |
| N direct | 8 | 8 | 176 |
| X direct | 164 | 137 | 3,143 |
| X prepared | 176 | 144 | 3,393 |
| N grouped | 176 | 176 | 3,823 |
| X grouped | 176 | 176 | 3,792 |

At 15 contiguous rows (checksum 15098) direct time fell from 0.47015
to 0.03650 ms against 0.05850 ms for Burst paired with X. At 65,535
(checksum 34440469197) direct X took 5.82620 ms against 2.12000 ms.
Prepared X took 0.95140 ms against 2.04140 ms. The direct path still
traverses three descriptor arrays. Prepared ranges also lost all four
launches for every third row at lengths 2,048, 4,095, 4,096 and
16,383–16,385.

Grouped X lost 79 individual comparisons and tied one. It was slower
than grouped N on all four launches at 803 rows on F (0.06880 versus
0.03730 ms) and 65,536 rows on 3C (1.34995 versus 1.23780 ms).
The grouped path also decides whether to finish the batch on the
caller from its first observed round. These measurements do not
distinguish a different decision from a change in wake latency.

### Stable component handles

[Direct and grouped traversal with compact component handles](measurements/handles.md)
compares the storage layouts with the same worker handoff.

### Unused worker starts

[Finishing finite batches](measurements/worker-starts.md) compares the same jobs
with and without withdrawing pending starts after the last claim.

### Creating entities together

[Batch creation](measurements/batch.md) measures the cost of constructing a
common signature and running the first 32 updates on the same rows.

[Loads through nullable pointers](measurements/loaded.md) compares the same
batch kernel before and after native pointer simplification.

[Scheduling independent loads](measurements/indirect-reads.md) examines
the worker callback on its own and inside scheduled queries.

[Relative component records](measurements/relative.md) compares four-byte
and pointer-sized handles at 44 sizes with serial and threaded execution,
two processor placements and an interleaved position column. It includes
the setup costs, per-size distributions and worker overlap traces.
