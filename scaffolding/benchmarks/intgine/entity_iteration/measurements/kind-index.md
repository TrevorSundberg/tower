# More inline component references without a larger entity

The coordinator can keep three component references inside an entity.
The instance buffer pointer and its capacity now live with the registered
kind. Ordinary owners no longer pay for those two unused fields. The
descriptor stays at 200 bytes on Windows x64. The kind block grows by
16 bytes. Its payload layout stays fixed and its buffer belongs to the
coordinator. Pinned readers still block publication. Code reading the
implementation fields directly must use `kind.layout.instances` and
`kind.layout.instance_capacity` on a registered kind. The public
`entity_query_count` and `entity_query_at` entry points are unchanged.

At the fourth component the owner promotes the inline array into the
usual four-entry buffer. When a kind's instance buffer fills, the
unbudgeted coordinator can reserve for the live population if it is
over twice and at most four times the current capacity. Each entity
can have at most one instance of a given kind. If that allocation fails,
ordinary doubling gets a second chance. Budgeted stores retain their
usual growth rule. An available destination in a known table transition
can be filled synchronously. A full table or outstanding reservation
still requires admission before publication.

## Paired Windows x64 runs

All 15,488 sample checksums agreed with the [oracle](boundary-cases.csv)
across both builds in 32 fresh Unity Editors. Each row below totals 176
launch and size combinations in 100 ns ticks. The setup timer includes
the query. The update measurement is the median of eleven 32-step
batches after four warmup steps. The last two columns count wins against
each build's paired Burst run when adding setup and one median batch.
This sum estimates time to first use. Unity creates rows in bulk in all
four groups. The B group provides the closest construction comparison.

| Layout | Control setup | Trial setup | Change | Control update | Trial update | Paired Burst update | Control wins | Trial wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [3 interleaved](kind-index/fragmented/setup.csv) | 2418704 | 2156294 | −10.85% | 200607 | 207479 | 439777 | 161 | 172 |
| [1 sequential](kind-index/sequential/setup.csv) | 2270395 | 2063382 | −9.12% | 196943 | 194733 | 439285 | 168 | 174 |
| [B bulk](kind-index/bulk/setup.csv) | 1687431 | 1515879 | −10.17% | 203790 | 203417 | 445568 | 176 | 176 |
| [C deferred](kind-index/deferred/setup.csv) | 2262597 | 2061136 | −8.90% | 204338 | 206691 | 458167 | 172 | 175 |

Both Tower builds won all 704 warmed update medians. The trial won
7,743 of 7,744 individual samples. The [exception](kind-index/losses.csv)
was at 64 deferred rows, 65.7 µs versus 59.3 µs. Relative to the
control, warm update totals increased 3.43% interleaved and 1.15%
deferred. Sequential and batch totals fell 1.12% and 0.18%.
The runs included concurrent, low-priority Linux validation work.
Small timing differences can include background load and scheduling.

The [estimated first-use wins](kind-index/measured.csv) rose from
677 to 697 of 704. At 65,535 through 65,537 rows the individual-add
comparisons improved from 15 to 29 of 36. All seven remaining losses
were gone after four projected batches. In the largest deficit,
[cycle 1, repeat 1](kind-index/fragmented/trial-launches.csv) at
65,537 rows, both programs returned 34,423,429,379. Setup took 14.2830
ms for Tower and 11.9296 ms for Burst. Median updates took 1.3608 and
2.0052 ms. The sum leaves 1.7090 ms to recover.

[Process counters](kind-index/resources.txt) include Unity on the Burst
side. In the large interleaved group Tower's maximum peak working set
fell from 40,845,312 to 37,203,968 bytes and maximum retained working
set fell from 10,637,312 to 9,936,896 bytes. Caller managed allocations
were zero. Native and worker allocations are outside that counter.
CPU samples are coarse. Independent traces show at least two overlapping
workers in 46 of 48 large trial observations for Tower and 48 for Burst.
Four-way overlap occurred in one Tower and 43 Burst observations.

## Generated code and validation

The x64 object text fell from 52,638 to 52,270 bytes. The cross-compiled
ARM64 object grew from 43,120 to 43,164 bytes. The direct update loop
kept identical bytes on each target, 16 instructions on x64 and 17 on
ARM64. LLVM 19 vectorization diagnostics on the raw IR are separate
from ordinary release emission. The Burst job digest was
`626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6`.
Burst IR and native ARM64 timings were unavailable.
[Artifact hashes](kind-index/binaries.sha256) cover raw and optimized
IR, objects, assembly and the trial executable.

The [index tests](../../../../tests/entity_component_faults_fixture_test.tower)
cover populations of 8, 9, 16 and 17 with four existing instances,
budgeted growth, one allocation refusal and a failed retry.
[Publication tests](../../../../tests/entity_store_cases_test.tower)
exercise both sides of promotion in individual and batch construction.
Six injected errors were detected, including incorrect growth bounds,
speculating under a budget, losing the fallback, dropping a preserved
pointer and ignoring an outstanding reservation. The expanded local
selection passed 167 tests and standalone Windows runs passed all 114
layout, update and worker combinations.

## Reproduction

Use the [launcher](../README.md) and [paired procedure](page-tail.md#reproduction)
with the pinned external fixture on a Core Ultra 9 285K, Windows SDK
10.0.26100.0, Unity 6000.6.8f1, Burst 2.0.0 and Entities 6.6.0.
Use this study's [control patch](kind-index/baseline.patch) in place
of the previous one. Run
`git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/kind-index/baseline.patch`
in the control checkout only. Keep the same ordinary optimized compiler
on both sides. The control SHA-256 is
`5dd24c2894c9a982f2ded488b22db3332a02b214ca5151fc49a3b94affcb0f1f`.
The trial SHA-256 is
`19f886da7a9627f98f3c558f621f1d7ea8699c07afac36b02ba2054e3bc4f722`.
To rerun an earlier study, apply this control patch before rolling
back subsequent changes from the previous report.

Use four workers, mask 3C and direct addressing. Run groups 3, 1, B and C
in that order. Each group has two cycles with repeats 0 and 1. Cycle one
runs trial then control for repeat 0, control then trial for repeat 1.
Cycle two reverses each order. In each directory, control-launches.csv
and trial-launches.csv contain setup and median update times alongside
the matching Burst measurements. The individual.csv files have all
trial samples. In measured.csv, arm 0 is control and 1 is trial. Layouts
0 through 3 are B, 1, 3 and C. Layout 4 groups individual additions.
Range 0 covers all sizes. The win columns project the indicated batch counts.
