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
