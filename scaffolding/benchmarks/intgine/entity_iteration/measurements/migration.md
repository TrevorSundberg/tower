# Growth during repeated component additions

When a full table is receiving a run of identical additions from a second
table, their combined length estimates how many rows will eventually move.
The coordinator uses that estimate only when it exceeds ordinary doubling
and fits within four times the current capacity. A failed larger allocation
retries ordinary growth. Budgeted stores keep the existing admission cost.
A different transition, batch, pending reservation, pin, private owner or
reclamation keeps ordinary growth. If a run stops early, a table can retain
up to twice the ordinary capacity. No query, worker or component layout
changed.

## Windows x64

The control is the [last-addition build](addition.md). The trial adds
the capacity rule. Each group ran four fresh Unity Editors per build,
covering 44 [sizes with known sums](boundary-cases.csv). Each timing below
sums 176 readings in 100 ns ticks. Setup includes query creation. Updates
sum medians of 11 samples of 32 steps after four warmup steps. The final
columns count paired wins over Unity when charging setup and one median
update. Those costs were timed separately and their sum is an estimate.

| Creation order | Control setup | Trial setup | Control updates | Trial updates | Burst paired with trial | Control wins | Trial wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [3 interleaved](migration/fragmented/setup.csv) | 2845174 | 2714747 | 200784 | 201467 | 441103 | 153 | 152 |
| [1 sequential](migration/sequential/setup.csv) | 2830309 | 2661516 | 196879 | 207035 | 428104 | 154 | 156 |
| [B batch](migration/bulk/setup.csv) | 1735528 | 1710491 | 207319 | 202443 | 436307 | 176 | 176 |
| [C deferred](migration/deferred/setup.csv) | 2767194 | 2575788 | 199253 | 197496 | 442970 | 151 | 154 |

All 15,488 paired checksums matched in 32 fresh Editors. The trial won
704 of 704 update medians and 7,739 of 7,744 individual samples. The
[five losses](migration/losses.csv) were at 9, 17, 512, 16,384 and 65,535.
Unity creates in bulk throughout. B is the closest setup comparison.
The other Tower groups add components individually. In C, the untimed
reset initializes positions.

Trial setup plus query fell 4.58% interleaved, 5.96% sequentially and
6.92% deferred. It was faster in 33 of the 36 paired comparisons at
65,535 through 65,537 rows. Including setup and one update, the trial
lost 66 of 528 individual-add comparisons against Unity bulk creation.
The control lost 70. All 36 large cases still lost on this measure.
The largest deficit was 4.4234 ms at 65,537 sequential rows. At the
observed rates that pair needed nine update batches for a strict win.
B won all 176 setup-plus-update comparisons with either build.

Warm update totals rose 0.34% interleaved and 5.16% sequentially.
They fell 0.88% deferred and 2.35% with B. Batch setup fell 1.44%.
The standalone controls below measured a 1.25% decrease in sequential
update totals and the opposite sign for batch setup. The worker loop
did not change. These comparisons include scheduling, data placement
and run variation. They do not establish a warm-update improvement.

## Independent controls

A separate Windows-only screen rotated three binaries through the same
three process slots. The alternatives bound table growth to three or
four times the current capacity. Each of three series had three warmups
and six blocks over four layouts. All 108,900 checksums matched. The
[process data](migration/standalone.csv) label the fourfold limit as
trial, ordinary growth as a and the threefold limit as b. The last
four columns compare against two different policies. Use the individual
sums to compare with ordinary growth alone. All-size single-add setup
times totaled 37,040,704 ticks for ordinary growth, 35,936,986 for the
threefold limit and 35,381,864 for the fourfold limit. Batch setup
increased 0.98% with the fourfold limit.

At 65,537 interleaved rows, [median setup](migration/distribution.csv)
fell from 18.251 to 17.023 ms in 18 processes per build. Counts of
zero in this file group 65,535 through 65,537. Layouts 0 to 3 denote
batch, sequential, interleaved and deferred. Arms 0 to 2 are control,
threefold and fourfold. Metrics 0 to 6 are setup, update median, summed
wall and CPU time, process peak and retained bytes, and maximum overlap.
The last statistic comes from a separate trace. Twice the median is
the sum of the two middle observations. Wall and CPU are in 100 ns ticks.
Each process uses four workers and affinity mask 3C. Run the same
boundary inputs and send 616 ASCII x characters on stdin to reproduce
each standalone launch. Rotate the three binaries across the six orders
within each layout.

The direct update loop remains byte-identical with 16 instructions on
Windows x64 and 19 on cross-compiled ARM64. The preparation function
increased from 416 to 526 static disassembly lines on x64 and from
358 to 455 on ARM64. Counts include alignment instructions. Only
Windows ran natively for timings. [Process counters](migration/resources.txt)
include the Editor on the Burst side. Caller GC counters exclude worker
and native allocations. See [the storage tests](../../../../tests/entity_store_cases_test.tower)
for the 10, 16 and 17 row transitions in both budget modes.

## Reproduction

Build the trial with the [regular launcher](../README.md) and `-BuildOnly`.
In a separate checkout with the same sources at the repository root,
run `git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/migration/baseline.patch`
and repeat the build for the control with the same compiler. Use LLVM 19, Windows
SDK 10.0.26100.0 and an external Unity 6000.6.8f1 project with the pinned
Burst 2.0.0 and Entities 6.6.0 lock. The machine was an Intel Core Ultra 9
285K. Only Windows x64 ran natively. Replace only the size and expected
arrays in the external copy with the boundary cases. Force safety checks.

For this experiment, the log slots UD and VD refer to control and trial,
respectively. The previous study used those same labels for different
binaries. Verify the file digests before comparing.

Set `ECS_CORE_MASK=3C`, `TOWER_ECS_WORKERS=4`, `TOWER_ECS_ADDRESS_MODE=D`,
`TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_AUDIT=0` and `TOWER_ECS_LAYOUT`
to the code in the table. Clear the round policy. For each launch set
`ECS_TOWER_EXE` to the corresponding executable. Run the Editor with
`-batchmode -nographics -projectPath` followed by the external path,
`-executeMethod EntityIteration.RunPaired -job-worker-count 4 -logFile`
and a unique log path. Verify both affinity masks and `ECS_PAIRED_PASS`.
Run groups 3, 1, B and C. Within each, run VD then UD for `ECS_REPEAT=0`
and UD then VD for repeat 1. Reverse these build orders for the next cycle.

In each directory, control-launches.csv and trial-launches.csv record
the separate setup and update timers with their own Unity measurements.
The file comparison.csv contains twice the four-launch median in ticks, totals.csv
splits the cycles and control.csv and trial.csv separate sample orders.
The final two columns of setup.csv give estimated batches to a strict win.

| Trial artifact | SHA-256 |
| --- | --- |
| Windows PE | `30132b4bb006801056f1d9eeb1d4e2af00903ad2df2677b4949e5d00e979d6da` |
| x86_64-pc-windows-msvc object | `be4bbd59c8325083582a4b98e8c0ac2a16a54656d96d30a660ee849072c3b7d2` |
| aarch64-pc-windows-msvc object | `5638d6b922a06f5a2abb105834e70e124956f69d6553e762e528c750fcd91c38` |
| Cached Burst job | `626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6` |
