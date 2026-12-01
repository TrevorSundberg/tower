# Retaining a checked native caller after its frontend closes

An imported leaf function changed. The caller's previously executed staged call still
returned 4 for argument 11. The experimental driver checked that result in the new
frontend and installed seven checked operations using the current bindings. On this
save the downstream function entered its checker, lowerer and evaluator zero times.
Changing the reached dependency so the call returned 5 made the checker run again.
The linked guest then returned 6. Each edit had a fresh compiler run as its oracle.

The experiment stores scalar values, source coordinates and local references in a
37,728-byte snapshot before disposing the old frontend. Ordinary compilation on this
fixture remains faster at both measured widths. The benefit of the snapshot is the
earlier release of the previous frontend's memory.

| Worker lanes | Driver | Peak budgeted frontend bytes | Median edit inside driver (ms) | Median elapsed edit (ms) |
| ---: | --- | ---: | ---: | ---: |
| 1 | Ordinary retained | 23,747,432 | 102.77 | 103.92 |
| 1 | Keep previous frontend alive | 28,504,035 | 104.07 | 105.24 |
| 1 | Owned snapshot | 23,784,456 | 103.38 | 104.48 |
| 4 | Ordinary retained | 27,731,101 | 118.21 | 119.29 |
| 4 | Keep previous frontend alive | 32,487,960 | 121.22 | 122.27 |
| 4 | Owned snapshot | 27,768,125 | 120.58 | 121.63 |

Six measured rounds followed one warm-up on a Linux x64 Ryzen 5 9600X with LLVM
19.1.7. The driver received a base request and one warm single-byte edit. The
peak byte counts come from a separate run on the same files. The timing table
uses the `leaf_edit` rows with `rep` from 1 through 6. The raw samples also
include process CPU ticks, RSS and high-water memory. [Timing samples](samples.tsv)

The bundled Git objects preserve the source of the measured trial, including its
actual staged-call evaluator hooks and fallback. The compiler on main uses its
ordinary build. To inspect the trial in a checkout containing the base, run

```sh
packet=docs/research/native_scalar_snapshot/source.bundle
git bundle verify "$packet"
git fetch --no-tags "$packet" refs/heads/experiment/owned-scalar-handoff
git diff 64e99ddb3c9215daddf7e7e2e1dbdc55df6ea805 FETCH_HEAD -- scaffolding
```

The experiment tip is `6d1835ce008f87665c42394426c21a16513518b0`. The job
archive for `5ebea978-7cf8-4a06-930b-1eb5a53159a8` contains the replay
instructions, the three drivers, raw compiler and guest results, and sanitizer
logs. Its SHA-256 is `9375b8c431ac25615fb3b0b48cb2415f4ad7ea51378c6e0f55ec2d410d2e7720`.
The retained ASan/leak and TSan clients completed all eleven edits at both
widths. Two direct-reference TSan processes failed during startup. Tower UBSan
coverage and cancellation during the successor request remain open.
