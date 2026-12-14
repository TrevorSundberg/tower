# Group independent rows by the page they write

In the fragmented query, consecutive rows in one logical range write
every third position. Three different workers can write the same cache
line. With 16,384 rows, an address walk found that 4,110 to 4,113 of
4,134 distinct 64-byte regions held writes from multiple logical ranges.
Across four allocations, grouping the same rows into twelve slices by
destination page brought this count to zero. This counts address sharing.
Hardware cache invalidation counters were unavailable.

## What changed

`entity_table_write_groups` accepts a complete open table, a single
writable term, a lane count and two caller-owned arrays. It checks
interior slots, assigns all runs on a live page to the lane containing
the page midpoint's type rank and coalesces adjacent logical slices.
Workers still load the original descriptors. On x64 the ordinary and
sliced row loops both select two nullable addresses with conditional
moves. The ARM64 object uses conditional selects. Burst's two cached
595-byte x64 `Advance.Execute` bodies matched before and after the runs.
They use scalar indexed loads of the ID at stride four and each pair
at stride eight. See the [symbol lookup](../README.md#native-x64-loop-inspection).
Both Tower row loops do scalar adds. The change affects the distribution of writes from the first
dispatch. Each update still requires one dispatch and one join.

Use this only for independent rows with an exclusive write grant and
disjoint read-only inputs. Keep the view, grant and scratch live until
join. An incomplete table, holes, a dense first stride, an unfilled lane
or insufficient scratch selects the original partitions. A false return
leaves scratch unspecified. The benchmark tries the plan inside each
timed batch using 64 slice slots. It leaves direct mode D as the default.
In L traces, `first` is the cumulative row count in dispatch order. A
single callback can visit several disjoint slices.

## Results on Windows x64

Every pair agreed with the [44 expected checksums](boundary-cases.csv).
The times below are medians of four Editor medians in ms per 32 updates.
D and L use the same executable. The Burst column belongs to L.

| Layout and mask | Rows | Checksum | D | L | Burst |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Fragmented F](slices-CD-F.csv) | 16,383 | 2156383667 | 0.60495 | 0.34705 | 0.53100 |
| Fragmented F | 16,384 | 2147159475 | 0.59935 | 0.37480 | 0.53585 |
| Fragmented F | 16,385 | 2160742640 | 0.59700 | 0.40120 | 0.54020 |
| Fragmented F | 65,536 | 34453445325 | 1.60940 | 1.16650 | 1.66705 |
| [Contiguous 3C](slices-CD-3C.csv) | 65,536 | 34453445325 | 1.68295 | 1.69730 | 2.16945 |

A launch win means the median of eleven paired time ratios is below
one for that size in a fresh Editor. Over 352 launch medians, D won 340
and L won 350. The [previous direct executable on F](slices-ND-F.csv)
and [on 3C](slices-ND-3C.csv) won 339 combined. L lost to the previous
Tower build on all four contiguous launches at 16,385 and 65,536.
The same-binary comparison had no four-launch slowdown. Individually,
L won 3,736 pairs, tied once and lost 135.

In a separate 16-Editor confirmation with both layouts on [F](slices-confirm-F.csv)
and [3C](slices-confirm-3C.csv), L won 351 of 352 launch medians and
7,523 of 7,744 individual comparisons. Each layout and mask combination
won all 44 medians across its four launches. Keep the individual launch
losses in view.

| Round | Layout | Mask | Rows | Tower / Burst paired median | Concurrent Tower callbacks in extra trace |
| --- | --- | --- | ---: | ---: | ---: |
| Comparison | Fragmented | F | 16,383 | 1.560771 | 2 |
| Comparison | Contiguous | 3C | 65,535 | 1.021046 | 2 |
| Confirmation | Contiguous | F | 255 | 1.495902 | 1 |

For the three largest sizes, all 24 L traces in the comparison showed
at least two callbacks overlapping, with at most three. Burst showed four
in 19 traces. These are separately observed updates. They cannot identify
the cause of an individual slow timed sample.

| Comparison arm, 3,872 samples each | Wall ms | CPU ms | Peak bytes | Max retained delta bytes |
| --- | ---: | ---: | ---: | ---: |
| Previous D | 760.7442 | 1,109.375 | 52,105,216 | 10,547,200 |
| Current D | 766.1857 | 859.375 | 52,121,600 | 10,510,336 |
| Current L | 679.5180 | 843.750 | 52,133,888 | 10,022,912 |
| Burst paired with L | 968.9535 | 1,640.625 | 665,669,632 | 0 |

The CPU counter advanced in just 40 L samples. The Burst process includes
the Editor. Its caller GC delta was zero. Exact native allocation counts
were unavailable. At 65,536 fragmented rows, separate world setup cost
22.26805 ms in D and 22.61630 ms in L.

## Reproduce

Use the [boundary procedure](../README.md#page-and-worker-boundaries),
including the two array replacements in the external Unity fixture.
Use Unity 6000.6.8f1 with Burst 2.0.0, Entities 6.6.0 and safety forced.
Build with `run.ps1 -BuildOnly` on the release path. Set
`TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_AUDIT=0`, `TOWER_ECS_WORKERS=4`,
`ECS_TOWER_EXE` and `ECS_CORE_MASK`. Set `TOWER_ECS_LAYOUT=3` for
fragmented rows and `1` for contiguous. Use `TOWER_ECS_ADDRESS_MODE=D`
or `L`. The host was a Core Ultra 9 285K. Confirm both affinity readbacks.
Allow four warmup updates, then eleven alternating pairs and one extra
trace per arm and size. World creation, query opening, reset and checking
are outside the update timer.

The comparison ran contiguous 3C then fragmented F, then reversed that
order. N means the previous executable with D, C the current executable
with D, and X the current executable with L. Use NCXXCN for the first and
third groups and XNCCNX for the others. Set `ECS_REPEAT=0` for the first
three launches of each group and 1 for the last three. The same-binary
comparison can be repeated by omitting N. Confirmation used X only, with
layout order 3, 1, 1, 3. For the first two groups use the original mask,
the other mask twice, then the original mask. Swap the mask order for
the last two groups. Set repeat to 0, 0, 1, 1 per group.

In comparison CSVs, base is D and trial is L. Confirmation uses contiguous
as base and fragmented as trial. Divide the time columns by 20,000 for ms
and the twice-ppm columns by 2,000,000 for the median paired ratio.
Wins and ties are against each arm's own Burst runs. Faster and slower
compare the two Tower times. Only the x64 executable ran on hardware.

| Artifact | SHA-256 |
| --- | --- |
| Burst Advance.Execute body | `626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6` |
| Previous D executable | `de3c7420ee0d0529814fbac6d523acdcdab3c3aefd2547fc65d7b36f127e4b0a` |
| D and L executable | `5b6f0d2d6faf2f7425491eba2a782730d7d3bdf4bcb338f9610dbc44d9879bd7` |
| x86_64-pc-windows-msvc object | `d4e428b0eb2b93e05caa7013d7170b05c1a6cb22654985597c2bbd7bfcc2da49` |
| aarch64-pc-windows-msvc cross object | `637eae15be7d7471f9b58033f629ec3de047d9fcfaf1f056ced35a119a7a3ff0` |
