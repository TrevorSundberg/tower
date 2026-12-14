# Creating a set of entities with the same components

The coordinator can reserve a complete signature once and publish all rows
together. This avoids visiting a partial table for every addition to every
new owner. Existing code can still add components one at a time.

Use `entity_create_batch_result(store, kinds, arity, output, count)` from
`scaffolding/library/entity_batch.tower` with no pinned view. Provide a
nonempty list of distinct registered types from that store, and space for
`count` handles separate from the types and the store. On success the caller
owns one reference per returned entity in ID order. Initialize each payload
before reading it. Components with an enabled prefix start disabled. A
failure leaves the output, membership, reference counts and next ID intact.

## Windows x64 measurements

On a Core Ultra 9 285K, using the same release executable, mode C created
each owner and added each component separately in dense column order.
Mode B used the batch API. Both wrote IDs and velocities at creation and
first wrote positions at reset. Both used direct iteration with four
workers. The default, spaced and reversed controls are unchanged.

All 7,744 timed checksum pairs matched the [44 expected values](boundary-cases.csv).
Each mode had 352 comparisons, one per size, repeat, CPU mask and cycle.
Both won all 352 medians of 11 paired update ratios against Burst. B won
3,863 of 3,872 individual update pairs and C won 3,867. There were no ties.

The table gives the percentage change in the sum of ticks for the indicated
sizes. Start includes setup and opening the query. Update is the median
time for 32 updates. The last two columns add those two observations to
estimate the cost of one use. They exclude warmup, reset, process launch,
trace and teardown. A negative number means B took less time.

| Rows | Comparisons | Start vs C | Update vs C | One use vs C | One use vs paired Unity |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0 to 2,049 | 280 | -50.47% | -0.25% | -42.32% | -95.34% |
| 4,095 to 4,097 | 24 | -39.89% | +6.32% | -36.70% | -44.65% |
| 16,383 to 16,385 | 24 | -36.08% | +0.25% | -33.72% | -27.97% |
| 65,535 to 65,537 | 24 | -36.47% | +1.83% | -34.07% | -18.52% |
| All sizes | 352 | -37.33% | +1.45% | -34.64% | -58.33% |

B improved start over C in 335 comparisons. All 17 exceptions had at most
33 rows. With a single use B beat C in 321 and its paired Unity run in
352. In an earlier separate run of B, Unity won one such comparison at
65,537 on 3C. The setup observation occurs once per case, so the margin
can vary. Repeated use can also change the tradeoff. B and C share the
update function and B's setup advantage only applies once.

At 65,537 rows (checksum `34423429379`), the median across the four
observations on each mask gives these milliseconds for mode B.

| Mask | Tower setup | Tower query | Tower updates | Burst updates |
| --- | ---: | ---: | ---: | ---: |
| F | 11.27575 | 0.00210 | 1.01275 | 1.66265 |
| 3C | 11.50750 | 0.00245 | 1.49555 | 1.91950 |

All 24 B traces at 65,535 and above showed at least two overlapping worker
callbacks. Tower reached three and Burst reached four. Both recorded zero
caller GC bytes. Peak process memory reached 42,434,560 bytes for Tower and
668,168,192 for the Editor, which includes Unity itself. Tower's largest
reported retained delta was 11,190,272 bytes. The Windows process CPU time
counter is coarse enough to read zero for many short samples.

## Reproduction

Use the [benchmark launcher and provenance](../README.md#workload-and-provenance)
and [boundary procedure](../README.md#page-and-worker-boundaries).
Run the launcher with `-BuildOnly`, keep the copied project outside the
repository and use its locked packages. Edit only the boundary arrays in
that copy. This run used Unity 6000.6.8f1, Burst 2.0.0, Entities 6.6.0 and
forced safety checks. Set `TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_WORKERS=4`
and `TOWER_ECS_ADDRESS_MODE=D`. Leave the round policy unset. Use the
same `ECS_TOWER_EXE` for both values of `TOWER_ECS_LAYOUT` (C and B).
For each mask set `ECS_CORE_MASK` and for each repeat set `ECS_REPEAT`.
Launch a fresh Editor for each letter in the following order.

| Cycle | Mask | Repeat 0 | Repeat 1 | Measured rows |
| --- | --- | --- | --- | --- |
| 1 | F | C B | B C | [C](batch/one/F-C.csv), [B](batch/one/F-B.csv) |
| 1 | 3C | B C | C B | [C](batch/one/3C-C.csv), [B](batch/one/3C-B.csv) |
| 2 | 3C | C B | B C | [C](batch/two/3C-C.csv), [B](batch/two/3C-B.csv) |
| 2 | F | B C | C B | [C](batch/two/F-C.csv), [B](batch/two/F-B.csv) |

Each CSV contains alternating Tower and Burst rows after four warmup steps.
Divide elapsed ticks by 10,000 for milliseconds. Compare `paired_ratio_ppm`
with 1,000,000 to score a median. Use the per-arm `median_ticks` for the
one-use estimates. Match controls by cycle, mask, repeat and count.
The x64 executable SHA-256 was
`2365eebe744b56619ff4c810e04a6910fe4c2ff66e3d24d1ce7da57616674f23`.
The x64 object was
`8803d932bae99c87bd27dcb8ba2e0ca421fd0e358011ff2acc15bd67d2afa5f6`.
The ARM64 object was cross-compiled only and had SHA-256
`288ba2521a0a55c2c71c21d8034be3c253db79b3450b4a4bb6ee1202a1d491d2`.
