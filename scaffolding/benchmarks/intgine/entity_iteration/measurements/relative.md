# Relative component records

A live component still has a stable address immediately before its data.
The handle now holds a four-byte backward distance to its own record
inside the same allocation. The owner, type, index and page stay there.
Only metadata users resolve the distance. Reading a payload or recovering
a handle from data still takes a constant offset and preserves null.
Rebuild clients and use the data, type and owner accessors. Storage code
can use `entity_component_details` on a live handle.

Pooled components cap their slot budget at 2,147,483,647 bytes. At least
two slots must fit. Even allowing one alignment gap, the distance fits
in a u32. A standalone record sits just before the handle with the
padding needed to align both the record and the payload. Its receipt
still identifies the original allocation. Raw storage keeps its pointer
prefix. The [layout fixture](../../../../tests/entity_component_layout_test.tower)
covers a distance above 65,535, adjacent slots, reuse and budget return.

## Paired Windows x64 updates

SD is the [scheduled loop](indirect-reads.md) with an eight-byte handle.
QD uses the same compiler and a four-byte handle. Both use the ordinary
direct query, address mode D. Layout B creates a batch. Layout 3 uses
individual adds and interleaves the physical positions of three groups
while keeping the same logical query order. Burst runs the same Entities
job in each pair. These timings include 32 updates per sample, after a
four-update warmup. Setup and query opening are separate.

| Layout, workers, hex mask | SD ticks | QD ticks | Reduction | QD wins vs Burst | 65,537 rows in ms, SD / QD / paired Burst |
| --- | ---: | ---: | ---: | ---: | ---: |
| [B, 4, 3C](relative/four-workers/comparison.csv) | 256797 | 190603 | 25.78% | 1935/1936 | 1.50525 / 0.95915 / 1.92900 |
| [B, 2, 3C](relative/two-workers/comparison.csv) | 336001 | 282206 | 16.01% | 1936/1936 | 2.12325 / 1.67230 / 2.40960 |
| [B, 4, F](relative/four-F/comparison.csv) | 198032 | 182845 | 7.67% | 1936/1936 | 0.99855 / 0.88905 / 1.67585 |
| [B, serial, 3C](relative/serial/comparison.csv) | 403420 | 327884 | 18.72% | 1936/1936 | 2.59090 / 2.02450 / 5.82345 |
| [3, 4, 3C](relative/fragmented/comparison.csv) | 255595 | 209044 | 18.21% | 1936/1936 | 1.47910 / 1.04995 / 1.91840 |

Each ticks column sums 176 per-launch size medians in 100 ns ticks.
The right column gives medians of the four launch medians for that size.
The paired Burst column belongs to QD. All 19,360 timed pairs across
both arms matched the [expected checksums](boundary-cases.csv), including
`34423429379` at 65,537. QD won 880 of 880 launch medians. Its only
individual loss was at 64 rows, Tower first, four workers on 3C.
Against SD it was slower in all four launches at 7 rows on four workers
on 3C and at 513 and 1,025 rows on F, all in layout B. Keep these cases.

Each comparison has adjacent `control.csv` and `trial.csv` distributions
by size and first runner (22 samples per row), plus `totals.csv` for both
cycles including setup and query time. The comparison columns ending in
`_50ns` store twice the median in ticks. Divide by 20,000 for ms.
[Process counters](relative/resources.txt) include coarse CPU time and
wall time in 100 ns ticks, resident and retained bytes, and managed
caller allocations. The Editor contributes to its peak. Zero managed
bytes cannot establish zero native allocation. The separate large-row
traces showed at most three simultaneous QD workers even with four
requested. The ordinary serial path used one thread.

## Generated code

The x64 direct range loop stays at 16 scalar instructions in 56 bytes.
Its payload offsets change from 8 and 12 to 4 and 8. The ARM64 object
retains 19 instructions and paired loads, with the same offset change.
Only x64 ran on hardware. The cached Burst x64 job includes mask
iteration and metadata checks. The static path through that code does
not establish which branches ran on a timed sample.

For a four-byte ID and two eight-byte pairs aligned to four, the three
payload slot strides on x64 fall from 16, 16, 16 to 8, 12, 12. Including
the three pointer columns, the nominal span at 65,536 rows falls from
4.5 to 3.5 MiB. This excludes metadata and page gaps. No hardware cache
miss counts were collected.

## Reproduce

Use the [release build and boundary procedure](batch.md) with the
[paired command](loaded-workers.md#reproduction) on a Core Ultra 9 285K.
Restore QD first with the [descriptor page baseline](dense.md#reproduce).
For SD, also apply
`git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/relative/baseline.patch`
in a separate source copy at the repository root. This restores only
the five earlier library inputs for the benchmark. Use the same release
compiler for both, with default optimization, LLVM 19, the Windows
10.0.26100.0 SDK and the same kernel. Keep the Unity 6000.6.8f1
project external, with Burst 2.0.0, Entities 6.6.0 and safety forced.
Replace only the size and checksum arrays using the 44 boundary
cases. Set `TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_AUDIT=0`,
`TOWER_ECS_ADDRESS_MODE=D`, `TOWER_ECS_LAYOUT` and `ECS_CORE_MASK` as
above. Use the indicated worker count (one for serial) for both
`TOWER_ECS_WORKERS` and `-job-worker-count`. Set `ECS_TOWER_EXE` to
each arm's executable. Launch a fresh Editor each time, with `ECS_REPEAT` set to
zero in SD, QD order and repeat one in QD, SD order. Reverse both
orders for cycle two. For the last three groups start with the reversed
cycle. Verify both effective masks, checksums and `ECS_PAIRED_PASS`.

| QD output | SHA-256 |
| --- | --- |
| Windows x64 PE | `6575f1947add32f157be9501969e653f63b6829a65811f78d1573c2c7578d906` |
| x86_64-pc-windows-msvc | `cc741b5f753a03593a3203874babfffca2a6d02b3ad5e42d54e338e481e6761d` |
| aarch64-pc-windows-msvc | `ab2dd27b713490d726ddf72fc50120e879992294c404596ab7ac9d8e94cf43f4` |
