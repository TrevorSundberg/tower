# Stable handles next to aligned component data

This measurement used an eight-byte handle. The current library uses
[a four-byte distance](relative.md) on both pointer widths.

When a table points at a component, the payload starts one handle past
that address. The previous layout stored a pointer to the payload in a
separate descriptor and put a back-pointer immediately before the data.
The new layout uses that same prefix word for the handle. It points to
a separate record of the owner, kind, type index and page. Access through
`entity_component_data` and `entity_component_from_data` preserves null
and the exact address of a live row across changes to other rows.

Code that accessed the old fields directly must be rebuilt and updated.
Use the data, type and owner accessors. Storage code can inspect
`entity_component_details(component)` to find the page or index. The pooled free list
still borrows the retired slot's type index. Standalone storage recovers
its receipt from the details record. Prepared runs compare each slot
address within the same page and break at the first interior mismatch.

## Windows x64 results

The direct row loop previously loaded a second pointer at offset 16 for
each of three columns. With an eight-byte handle, x64 reads the ID at
offset eight. Position and velocity use address arithmetic with two
conditional moves for nullable access. The ARM64 object uses conditional
selects. Only x64 ran on hardware. The storage footprint and dependent
loads both changed.

Both builds use the same compare-exchange worker signal. The base column
is the prior layout and the trial column is the compact layout. Each has
its own paired Burst measurements. Each time in the table below is the
median of four Editor medians for 32 updates of 65,536 rows in ms, with
checksum 34453445325. Each win count covers 44 sizes and four launches
per size, using the median of eleven paired time ratios per launch.
One individual comparison is one pair of 32-update samples.

| Mode and placement | Previous | Compact | Paired Burst for compact | Launch wins out of 176 | Individual wins out of 1,936 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Direct 3C](handles-D-3C.csv) | 5.85845 | 1.61750 | 2.09135 | 175 | 1,896 |
| [Direct F](handles-D-F.csv) | 4.66035 | 1.61215 | 1.66820 | 160 | 1,635 |
| [Grouped 3C](handles-W-3C.csv) | 1.27820 | 1.21165 | 1.96335 | 176 | 1,928 |
| [Grouped F](handles-W-F.csv) | 1.43580 | 1.38200 | 1.64445 | 176 | 1,889 |

All 15,488 paired checks passed. Grouped W still lost 55 individual
comparisons. Direct D lost one launch at 65,536 on 3C and 16 launches
on F, with two individual ties on F. On F it lost all four launches at
16,383, 16,384 and 16,385. At 16,385 the checksum was 2160742640.
Direct took 0.61855 ms against 0.52785 ms paired Burst. The median
paired ratio was 1.1627565. Grouped took 0.31320 ms against 0.51920 ms.
A median of ratios can differ from a ratio of medians.

The compact layout also slowed down relative to the previous Tower
build on every launch for direct 127 on 3C, grouped 32, 127, 805 and
16,384 on 3C, and grouped 128 on F. The largest of these increases
in wall time was grouped 16,384 on 3C, from 0.38425 to 0.40140 ms.
World construction at 65,536 changed from 22.38675 to 21.43380 ms
for direct 3C and from 21.67765 to 22.35400 ms for direct F.

Across the two placements, all 24 direct traces at the three largest
lengths showed at least two workers overlapping. None showed four.
Grouped showed all four in 22 of 24. The two builds shared the same
worker limit. These traces cover an extra update outside timing.

| Traversal across both placements | Total wall ms | Process CPU ms | Peak bytes | Max retained delta bytes |
| --- | ---: | ---: | ---: | ---: |
| Previous direct | 1,816.6478 | 4,656.2500 | 53,698,560 | 11,034,624 |
| Compact direct | 798.7640 | 921.8750 | 52,142,080 | 10,018,816 |
| Previous grouped | 525.1757 | 750.0000 | 54,267,904 | 10,604,544 |
| Compact grouped | 524.0143 | 890.6250 | 52,436,992 | 10,940,416 |

Each total covers 3,872 samples. The CPU counter changed during only
41 of the compact direct samples and 33 of the compact grouped samples.
CPU totals are sensitive to counter granularity. No exact native
allocation counts were available.

## Repeat the comparison

Use the [boundary procedure](../README.md#page-and-worker-boundaries)
and [44 fixed checksums](boundary-cases.csv) with the locked Unity
project copied outside Tower. The tests used Unity 6000.6.8f1, Burst
2.0.0, Entities 6.6.0 and forced safety on a Core Ultra 9 285K.
Build the ordinary release executable with `run.ps1 -BuildOnly` to a
fresh external output directory. For each Editor set
`TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_WORKERS=4`, `TOWER_ECS_AUDIT=0`,
`TOWER_ECS_LAYOUT`, `ECS_CORE_MASK`, `ECS_TOWER_EXE`,
`TOWER_ECS_ADDRESS_MODE` and `ECS_REPEAT`. Leave the round policy
and observation overrides unset. Layout 1 uses contiguous placement
on mask 3C. Layout 3 distributes positions in three groups on mask F.
The masks differ, so compare builds within each placement.

For this comparison N means the previous storage layout and X the
compact layout. D is direct traversal. W includes preparing runs and
grouping workers. Start on mask 3C with ND, XD, XW, NW at repeat zero.
Use the reverse order at repeat one. Repeat on F starting in the
opposite order. The second cycle starts on F, then 3C, reversing the
initial order for each mask. Use a fresh Editor and log each time.
Require the 484 matching pairs, 88 worker trace completions, masks,
forced safety and pass marker for each launch. Keep all samples.
Warm up with four updates. Exclude initial world and query construction,
reset, checksumming and the extra overlap trace from the timed interval.

CSV time fields in 50 ns units divide by 20,000 for ms. Divide the
twice-ppm fields by 2,000,000 for the median paired ratio. The
`faster` and `slower` columns compare Tower launch medians between
layouts of the component handle. The win and tie columns compare each
Tower version with Burst. Process CPU counters are coarse. Working set
includes the runtime and Editor. The GC counter covers the managed
calling thread only.

| Windows x64 executable | SHA-256 |
| --- | --- |
| Previous | `68dc5453fc48ed392194c7462dd4f253270155ea88bbaca9ef024236b8171252` |
| Compact | `b3a574bb1cf7d7ad3c75182abf5f400a9b5b31d207ce27a28b988d637bc22d50` |
