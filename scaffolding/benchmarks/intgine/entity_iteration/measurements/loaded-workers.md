# Direct pointer loads with one and four workers

The shorter x64 loop improved serial updates. Its four-worker results varied
with the run. On mask `3C`, both four-worker runs slowed down at 4,096 and
65,535 rows in every matched comparison with the old compiler. The same
sizes improved on all four serial comparisons. These results qualify the
[initial two-mask comparison](loaded.md).

## Windows x64 results

The two follow-ups used 16 fresh Editors. All 7,744 timed pairs matched
the [known checksums](boundary-cases.csv). ND and XD each beat Burst on
176 of 176 paired medians per worker setting. A median covers 11 paired
samples from one Editor at one size, each timing 32 updates.

| Workers and order on 3C | ND update ticks | XD update ticks | Change | XD wins vs Burst by sample |
| --- | ---: | ---: | ---: | ---: |
| 4, original | 246,769 | 243,153 | −1.47% | 1,928 / 1,936 |
| 4, reversed | 244,470 | 256,211 | +4.80% | 1,924 / 1,936 |
| 1, reversed | 423,405 | 401,944 | −5.07% | 1,936 / 1,936 |

The table sums Tower's `median_ticks` over the 44 sizes, two repeats and
two cycles. The first row uses only the original 3C runs. Summing both
four-worker rows gives a **1.65% increase**. Keep mask F separate.
Adding setup and query ticks once per observation, reversed four-worker
cost fell 0.04% and serial cost fell 0.81%. The 12 individual XD losses
in the reversed four-worker run all fell between 65,535 and 65,537 rows.
ND lost five in that run. Neither compiler lost a serial sample.

At 65,535 rows the checksum was `34440469197`. Times are milliseconds,
using the median of the four Editor medians for each arm.

| Workers and order | ND | XD | Burst paired with XD | XD vs ND |
| --- | ---: | ---: | ---: | ---: |
| 4, original | 1.29265 | 1.39865 | 2.11705 | +8.20% |
| 4, reversed | 1.41600 | 1.47565 | 2.06325 | +4.21% |
| 1, reversed | 2.68280 | 2.60330 | 5.80950 | −2.96% |

Reversing the launch order did not eliminate the four-worker slowdown.
In the reversed run, 11 of 12 separate XD traces at 65,535 rows or more
had overlapping callbacks. The maximum was three for Tower and four for
Burst. The serial traces had one thread on both sides. A separate trace
cannot attribute a timed loss to scheduling. Keep both worker counts in
future comparisons. There is no size or processor mask condition in the
compiler.

## Reproduction

Use the same two release executables and locked external Unity project as
in [the initial experiment](loaded.md) on the Core Ultra 9 285K. ND is the
[batch-only compiler](batch.md). XD includes the pointer simplification.
Leave the sources and binaries unchanged across worker settings. Set
`TOWER_ECS_LAYOUT=B`, `TOWER_ECS_ADDRESS_MODE=D`, `TOWER_ECS_BOUNDARIES=1`,
`TOWER_ECS_AUDIT=0`, `ECS_CORE_MASK=3C` and `ECS_TOWER_EXE` to the corresponding
executable. Clear `TOWER_ROUND_POLICY` and `TOWER_OBSERVATIONS`.
Run four workers first, then one. For each row below set `TOWER_ECS_WORKERS`
and the Editor's `-job-worker-count` to the worker count. Set `ECS_REPEAT`
to 0 or 1, launching a fresh Editor for each entry in the indicated order.

```powershell
& $editor -batchmode -nographics -projectPath $project -executeMethod EntityIteration.RunPaired -job-worker-count $env:TOWER_ECS_WORKERS -logFile $log
```

| Workers | Cycle | Repeat 0 | Repeat 1 | Output |
| --- | --- | --- | --- | --- |
| 4 | 1 | ND XD | XD ND | [ND](loaded-workers/one/4-ND.csv), [XD](loaded-workers/one/4-XD.csv), [pairs](loaded-workers/one/4-pairs.csv) |
| 4 | 2 | XD ND | ND XD | [ND](loaded-workers/two/4-ND.csv), [XD](loaded-workers/two/4-XD.csv), [pairs](loaded-workers/two/4-pairs.csv) |
| 1 | 1 | ND XD | XD ND | [ND](loaded-workers/one/1-ND.csv), [XD](loaded-workers/one/1-XD.csv), [pairs](loaded-workers/one/1-pairs.csv) |
| 1 | 2 | XD ND | ND XD | [ND](loaded-workers/two/1-ND.csv), [XD](loaded-workers/two/1-XD.csv), [pairs](loaded-workers/two/1-pairs.csv) |

Use Unity 6000.6.8f1, Entities 6.6.0 and Burst 2.0.0 with forced safety
checks and four warmup updates. Check the two effective masks, the serial
or parallel flag, the expected checksum for each arm, and the final
`ECS_PAIRED_PASS`. Divide ticks by 10,000 for milliseconds. Use
`paired_ratio_ppm` below 1,000,000 for a median win and the pairs files for
individual wins, ties and losses. CPU counters have coarse resolution.
Peak memory includes the Editor on the Burst side. Caller GC bytes were
zero and do not cover native allocations. The original assembly and target
hashes apply here. Only Windows x64 was timed.

The [worker callback control and load order experiment](indirect-reads.md)
runs the same loop on one, two and four workers.
