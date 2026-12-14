# Component page reuse during individual additions

At 65,537 rows the largest remaining loss was interleaved creation.
In [cycle 2, repeat 1](page-tail/fragmented/trial-launches.csv), both
programs returned 34,423,429,379. Setup took 15.6680 ms in Tower and
12.1912 ms in Burst. One warmed batch of 32 steps took 1.3253 ms and
2.0253 ms respectively. Adding those separately timed costs leaves a
2.7768 ms deficit. Five batches at those rates cover the difference.

## What changed

For an unbudgeted coordinator, check the most recently owned page
before recomputing layout, dividing by slot size and searching the
availability bucket. Only the head of that bucket is eligible. Its
kind must match, the last owner ID must be within one page capacity,
and there must be a never-used slot and no holes. Registration fixes
the layout of the kind. If the locality search would run, it would
select this same first page. Private stages and budgeted stores keep
the original allocation path.

Batch and individual additions share [the same tail reservation](../../../../library/entities.tower).
A full page leaves the availability index. Reopening an older page by
removing a component can put it ahead of the most recent page. The
[reuse tests](../../../../tests/entity_page_reuse_test.tower) exercise that
case, another kind with the same layout, the exact distance boundary,
a distant owner, rollback, hole reuse, detachment and teardown. Removing
each of the kind, distance, hole and bucket-head checks separately or
tightening the distance comparison caused the regression test to fail.

The budgeted property test has a separate accounting correction.
The [relative handle](relative.md) reduced the prefix by four bytes
on each of five retained pages. The [addition hint](addition.md) added
32 bytes to the store, from 2,336 to 2,368. The net change is 12 bytes
for each of the three seeds. Retained bytes, grants and peak were
identical immediately before and after the tail change.

## Windows x64 measurements

The control is the [common argument build](arguments.md). Both used the
same release compiler and unchanged benchmark. The table sums 176 readings
per layout in 100 ns ticks, with 44 sizes and four independent Editor launches.
Setup includes the query. Update is the median of 11 samples of 32 steps
after four warmup steps. Each win compares setup plus one median update
against the paired Unity launch. This sum estimates time to first use.

| Layout | Control setup | Trial setup | Change | Control updates | Trial updates | Paired Burst updates | Control wins | Trial wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [3 interleaved](page-tail/fragmented/setup.csv) | 2523236 | 2419624 | −4.11% | 201351 | 206774 | 436798 | 159 | 162 |
| [1 sequential](page-tail/sequential/setup.csv) | 2426354 | 2240819 | −7.65% | 193283 | 200238 | 437527 | 161 | 171 |
| [B batch](page-tail/bulk/setup.csv) | 1687881 | 1687161 | −0.04% | 200954 | 192158 | 429793 | 176 | 176 |
| [C deferred](page-tail/deferred/setup.csv) | 2404036 | 2271999 | −5.49% | 202191 | 191366 | 439858 | 162 | 170 |

All 15,488 paired samples in 32 Editors matched the [known outputs](boundary-cases.csv).
The trial won all 704 update medians, including the 48 at 65,535–65,537
rows. It won 7,742 of 7,744 individual updates. The [two losses](page-tail/losses.csv)
were 27 µs at 65,535 rows in batch and 0.7 µs at 31 sequential rows.
Warm update costs increased 2.69% interleaved and 3.60% sequentially,
and decreased 4.38% in batch and 5.35% deferred compared with the control.
There is no consistent update improvement.

Including setup and one batch, wins rose from 658 to 679 out of 704.
At the three largest sizes, wins rose from 14 to 28 out of 48. For the
528 individual-add comparisons the [batch estimates](page-tail/measured.csv)
give 503 wins after one batch, 515 after two, 527 after four and 528
after eight. These are projections at the measured rates. Row group 4
combines the three individual layouts, range 0 covers all sizes and arm
1 is the trial. Layout numbers 0 to 3 denote batch, sequential,
interleaved and deferred respectively.

[Process counters](page-tail/resources.txt) include the Editor on the
Burst side. The caller reported zero managed allocation during the trials.
That counter excludes native and worker allocations. CPU time advances
in coarse quanta. Separate trace runs found at least two overlapping
Tower workers in all 48 large trial observations, with a maximum of three
on the four-worker setting. The launch files include those observations.

## Generated code

On Win64 the successful branch calls the tail helper before the general
path's integer division and hash multiply. The object gained 240 bytes
of text, from 52,398 to 52,638. ARM64 text grew from 42,884 to 43,120.
The direct update loops match the control byte for byte on both targets,
16 instructions on x64 and 17 on ARM64. Tower's x64 loop loads indexed
pointers before updating two 32-bit fields. The cached Burst job uses
a low-bit mask and scalar adds before two stores into an indexed
array of eight-byte elements. Its 595 bytes of job code
were identical in both JIT entries after all layouts. This comparison
does not attribute the entire update gap to those instructions. The
timings include scheduling. A separate LLVM 19 generic O2 analysis
reported unknown bounds and trip counts in the range function. Burst
IR and ARM64 runtime measurements were unavailable.

## Reproduction

Use the [launcher and external Unity project](../README.md) on the same
Intel Core Ultra 9 285K with Windows SDK 10.0.26100.0. Keep Unity
6000.6.8f1, Burst 2.0.0 and Entities 6.6.0 pinned. Build the ordinary
release compiler with `TOWER_BUILD_JOBS=8 bash playground/scripts/build_linux_x64.sh "$PWD/build/shared-cost"`
in the Debian 12 LLVM 19 builder. For the control, apply
`git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/page-tail/baseline.patch`
in a second checkout. Use the same compiler and `-BuildOnly` on both.
Use the [boundary cases](boundary-cases.csv) as the external fixture's
size and expected arrays and force safety checks.

Set `ECS_CORE_MASK=3C`, `TOWER_ECS_WORKERS=4`, `TOWER_ECS_ADDRESS_MODE=D`,
`TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_AUDIT=0` and `TOWER_ECS_LAYOUT`
to the code in the table. Clear the round policy. For each launch set
`ECS_TOWER_EXE` to the corresponding executable. Run the Editor with
`-batchmode -nographics -projectPath` followed by the external path,
`-executeMethod EntityIteration.RunPaired -job-worker-count 4 -logFile`
and a unique log path. Verify both affinity masks and `ECS_PAIRED_PASS`.
Run groups 3, 1, B and C. Within each, run VD (trial) then UD (control)
for `ECS_REPEAT=0`
and UD then VD for repeat 1. Reverse these build orders for the next cycle.

In each directory, control-launches.csv and trial-launches.csv record
the separate setup and update timers with their own Unity measurements.
The file comparison.csv contains twice the four-launch median in ticks, totals.csv
splits the cycles and control.csv and trial.csv separate sample orders.
The final two columns of setup.csv give estimated batches to a strict win.

The individual.csv files contain the 1,936 trial pairs per layout.
[Artifact digests](page-tail/binaries.sha256) cover Tower executable,
raw and optimized IR, objects and disassembly for x86_64-pc-windows-msvc
and aarch64-pc-windows-msvc. ARM64 is cross-compiled only. The x64
control SHA-256 is `19b09dc5219cfc1688472e307d359fac244347c99c9a79430a7ef58832aab1b1`.
The trial SHA-256 is `5dd24c2894c9a982f2ded488b22db3332a02b214ca5151fc49a3b94affcb0f1f`.
The Burst job SHA-256 is `626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6`.
