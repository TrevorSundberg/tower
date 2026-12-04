# Integer ECS entity iteration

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
handle lookup, job scheduling and completion per update. Tower's single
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


### Windows x64 results

The fixture at `82084d9f334c4d635c9642883ffb4bf35fcd4e5d` was byte-identical
to the fixture at the clean build base `827c9400d5bea8d6955255be1a61550efb087ce7`.
The follow-up used that base plus the changes accompanying this report.
All 330 measured pairs matched the accepted checksums and passed every
per-ID check. The original Tower serial protocol passed independently.
No Tachyon data or source was used.

The Core Ultra 9 285K Windows x64 host ran under the no-boost power plan,
with both processes restricted to logical CPUs 0?3 before the measurement.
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
include the calling thread. Five intersecting callbacks on a four-CPU
mask describe scheduling lifetimes. At 1,025 rows the Tower peaks were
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
