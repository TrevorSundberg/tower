# Coordinator page growth

The coordinator grows entity descriptor and first component index pages
as the number of live entities increases. For a batch this includes the
rows already prepared. The row target is one eighth of this count with
a floor of 32. Storage caps a page at 16 ordinary pages of slots, at
most 512 slots and 64 KiB before headers and alignment. The allocator
retries with an ordinary page if the larger allocation fails for lack of
memory. Budgeted stores and private stages retain their limits. Free slots
remain reusable. No query, component handle or worker algorithm changes.

## Windows x64 results

QD uses the [relative handle](relative.md) and ordinary descriptor pages.
UD adds page growth. The same binary serves all layouts of a given arm.
Each group has 44 [sizes and checksums](boundary-cases.csv) and four
launches per arm. Entries are sums of 176 observations in 100 ns ticks.
Start includes setup and query opening. Update is the median of 11 samples
of 32 steps per launch and size after four warmup steps. The last column
counts cases where UD start plus one median update beat the corresponding
Burst sum. This estimates amortization from separate timers.

| Tower creation layout | QD start | UD start | QD update | UD update | Burst update paired with UD | UD ahead after one batch |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [B bulk](dense/bulk/setup.csv) | 1843088 | 1691153 | 188326 | 198469 | 436926 | 176/176 |
| [B reversed order](dense/bulk-recheck/setup.csv) | 1873191 | 1708895 | 189352 | 196210 | 424137 | 176/176 |
| [1 sequential](dense/sequential/setup.csv) | 3135542 | 3017208 | 207201 | 197897 | 437759 | 148/176 |
| [3 interleaved](dense/fragmented/setup.csv) | 3350133 | 3287656 | 219077 | 211726 | 426287 | 145/176 |
| [C deferred](dense/deferred/setup.csv) | 3086203 | 3043657 | 202085 | 206585 | 434791 | 150/176 |

Unity always creates its entities in bulk. B gives the closest setup
comparison. The other three orders diagnose individual additions on
Tower and reach the same ID-indexed results. Interleaving changes
physical position order. C leaves positions at default until the untimed reset.
Neither startup timer includes launching the process. The worker trace
is separate. Only the 32-step batch is timed in each update sample.

All 19,360 sample pairs matched their references. UD won all 880 update
medians against Burst and 9,679 of 9,680 individual updates. The exception
was 2,048 rows in the second bulk experiment, cycle one, repeat zero,
first sample, Tower first, checksum 33315265. UD took 1,335 ticks and
Burst took 1,154. Individual adds still leave 85 start-plus-update losses
and can require 19 batches to pull ahead. The two bulk groups had none.

The change favors setup and memory. Bulk start fell 8.24% and 8.77%.
Summed warm update medians increased 5.39% and 3.62% in bulk and 2.23%
in C. Keep these regressions visible. At 65,537 bulk rows UD lost all
four comparisons to QD in the first group, then split the reversed group
two each. No row count lost all four in both groups. At 65,535 through
65,537 rows UD improved bulk start and the sum with one update against
QD in all 24 comparisons. Summed updates fell 4.49% in 1 and 3.36% in 3.

[Process counters and overlap](dense/resources.txt) include the host.
Peak Tower working set fell from about 41.3 to 39.0 MB in both bulk
groups. Retention was mixed. UD had overlapping callbacks in 57 of
60 large traces, never four at once. Requested worker count alone
does not establish four-way execution. CPU counters are coarse. Zero
caller GC bytes do not measure all native or worker allocations.

The 16-instruction, 56-byte x64 direct inner loop and the 19-instruction
ARM64 loop have identical bytes between builds. Static instructions in
the x64 storage reservation function increased from 468 to 483. The cached
595-byte Burst job includes mask iteration and metadata checks. No hardware
cache miss attribution was made. Only Windows x64 ran natively.

## Reproduce

First follow [the instructions for restoring UD](addition.md#reproduction)
in a separate working copy. Build UD with the [regular launcher](../README.md)
using `-BuildOnly`. In a separate copy at the repository root run
`git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/dense/baseline.patch`
to restore QD for the benchmark. Use the same optimized compiler, LLVM 19,
Windows SDK 10.0.26100.0, Intel Core Ultra 9 285K and external Unity
6000.6.8f1 project with pinned Burst 2.0.0 and Entities 6.6.0. Replace
only the size and expected arrays in the copied Unity fixture with
the boundary cases. Keep the package lock and forced safety checks.

Set `ECS_CORE_MASK=3C`, `TOWER_ECS_WORKERS=4`,
`TOWER_ECS_ADDRESS_MODE=D`, `TOWER_ECS_BOUNDARIES=1`,
`TOWER_ECS_AUDIT=0`, `TOWER_ECS_LAYOUT` as in the table and
`ECS_TOWER_EXE` to the corresponding executable. Leave the round policy
unset. Launch each fresh Editor with `-batchmode -nographics -projectPath`
and the path, then `-executeMethod EntityIteration.RunPaired -job-worker-count 4 -logFile`
and a fresh log path. Verify both effective masks, the known checksums and
`ECS_PAIRED_PASS`. Run QD then UD for `ECS_REPEAT=0`, UD then QD for
repeat 1. Reverse these arm orders for the second cycle. Run B, 3, 1, C
and a second B group. Start 1, C and the second B with the reverse cycle.

Each linked directory includes comparison.csv with twice the four-launch
median in ticks, totals.csv by cycle, control.csv and trial.csv grouped by
sample order, and setup.csv by launch and size. The final two setup columns
give the first positive batch count with a strict lead over the paired
Burst measurement assuming the measured costs repeat.

| UD output | SHA-256 |
| --- | --- |
| Windows PE | `b7baa02f102430ce523a1890e56d45e96cf5c83c2cbb1b4916289e2a2ab998f6` |
| x86_64-pc-windows-msvc object | `73c576608c95e424e5d3d68a1234ea5b2700b4ed8ed87124019c69c56e648602` |
| aarch64-pc-windows-msvc object | `2cd73fd14728a39ab87c04807d7a3266b861b8a915c0787eba89a891b8c673e9` |
| Cached Burst job | `626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6` |
