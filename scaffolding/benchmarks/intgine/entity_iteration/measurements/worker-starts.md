# Withdraw unused worker starts in finite batches

The coordinator participates in a finite batch. Its last call to claim
work either fails because all jobs have been claimed or gives it the
final job, which it finishes before returning. A worker that has yet to
consume its start signal can only find an empty queue. The coordinator
tries to take back the signal at this point. If the worker acquired it,
the normal completion and join still apply. No callback is cancelled.
Partial dispatch failure retains its original drain path. Empty, serial,
busy and named-entry calls keep their previous behavior.

The [write-grouping study](slices.md) raised this question. This experiment
holds the page layout, query and row calculations fixed. The x64 and ARM64
optimized IR for the serial traversal and worker row callback matched.
The Windows x64 worker loop still uses atomic fetch-add. The coordinator
checks the slot's busy bit and batch identity before trying the start
signal. ARM64 was cross-compiled only.

## Paired Windows x64 measurements

Both versions won all 352 launch medians. Across 3,872 individual sample
pairs per version, the original lost 82 pairs to Burst and the change
lost 24. Neither tied. Across all 44 fixed sizes on two CPU placements,
each with four fresh Editors per version, no checksum failed. Each arm
has its own Burst timings.

| Layout and mask | Rows | Checksum | Original ms | With withdrawal ms | Burst paired with withdrawal ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Fragmented F](worker-starts-F.csv) | 255 | 358512 | 0.05360 | 0.03755 | 0.08525 |
| Fragmented F | 16,384 | 2147159475 | 0.39970 | 0.30135 | 0.51645 |
| Fragmented F | 65,536 | 34453445325 | 1.12835 | 1.18325 | 1.66370 |
| [Contiguous 3C](worker-starts-3C.csv) | 4,095 | 130008842 | 0.06390 | 0.06515 | 0.16505 |
| Contiguous 3C | 16,384 | 2147159475 | 0.45180 | 0.34115 | 0.72170 |
| Contiguous 3C | 65,536 | 34453445325 | 1.63495 | 1.73775 | 2.00180 |

The new version was faster on all four launches in 55 of 88 settings.
It was slower in all four at 4,095 contiguous rows. At 65,536 rows,
each version won two launches against the other on each mask and the
median increased on both masks. The separate overlap traces at the
largest three lengths showed two or more simultaneous callbacks in
24 of 24 observations for each version. Four callbacks overlapped once
in the control and never in the trial. These intervals measure a
separate update outside the sample.

| Version | Sum of wall times ms | Process CPU ms | Peak bytes | Max retained delta bytes |
| --- | ---: | ---: | ---: | ---: |
| Original | 636.2036 | 828.1250 | 52,097,024 | 10,502,144 |
| With withdrawal | 567.8215 | 578.1250 | 52,133,888 | 10,498,048 |
| Burst paired with withdrawal | 949.6713 | 1,906.2500 | 668,983,296 | 0 |

The CPU counter advanced for only 30 original samples and 25 trial
samples. The Burst process includes the Editor. There were no managed
caller allocations measured. Exact native allocation counts are unavailable.

## Replay

Follow the [boundary procedure](../README.md#page-and-worker-boundaries)
with the [44 expected outputs](boundary-cases.csv), Unity 6000.6.8f1,
Burst 2.0.0, Entities 6.6.0 and forced safety. The CPU was a Core Ultra 9
285K. Build with `run.ps1 -BuildOnly`, using L for both executables,
four workers and the same four warmup updates, eleven timed pairs and
one untimed trace per size as in the write-grouping experiment. Control N
omits the call to `work_batch_withdraw_unused`. Trial X makes that call.
The two measured builds predate a separate change to the internal type
of the range scanner. Hashes below identify these exact binaries.

Run contiguous layout 1 with mask 3C, then fragmented layout 3 with mask F,
then both in reverse order. Use NXXN for groups one and three and XNNX for
groups two and four. Set `ECS_REPEAT` to 0, 0, 1, 1 in each group.
CSV base denotes N and trial denotes X. Divide time fields by 20,000
to obtain ms and twice-ppm fields by 2,000,000 for median paired ratios.

| Executable | SHA-256 |
| --- | --- |
| N | `5b6f0d2d6faf2f7425491eba2a782730d7d3bdf4bcb338f9610dbc44d9879bd7` |
| X | `4e01dbdfd59c52a7584478a035bfe357d761ad07a86a49b825882f3654ec1b72` |
