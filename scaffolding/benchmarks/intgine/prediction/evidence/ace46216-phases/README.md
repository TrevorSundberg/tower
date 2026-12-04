# Prediction repair phase receipt

Assignment `ace46216-27a0-4bbc-a0ce-b17278ce47df`, requested by the Intgine
manager for the compiler manager. Measured public revision
`ace4621627a0b7bba0ceb17278ce47de473facb4` plus the benchmark-only
`measure.tower` change. The prediction scene and production compiler sources
are unchanged.

## Warm medians

Microseconds. Fresh runs use the ordinary Graph or Fast runner and the
corrected input, or the clamped input for clamp rows. Repair rows pool both
directions where the accepted sequence includes both. Four warm sample
processes per case contribute the indicated number of revisions. Samples
ran sequentially on CPU 2 of the same Core Ultra 9 285K Windows WSL2 host,
using the existing Linux x64 Release build and LLVM 19. The host was
lightly loaded without an exclusive-core reservation.

| Ticks | Backend | Edit | n | Fresh | Repair | Begin/input | Step | Prepare | Accept |
| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 8 | Graph | Changing | 16 | 491.05 | 320.40 | 108.57 | 44.32 | 0.77 | 167.01 |
| 8 | Graph | Clamped | 8 | 497.36 | 302.02 | 107.98 | 25.15 | 0.61 | 166.98 |
| 8 | Graph | Identical | 4 | 491.05 | 4.08 | 1.76 | 0.94 | 0.63 | 0.70 |
| 8 | Fast | Changing | 16 | 229.78 | 327.27 | 108.31 | 45.05 | 0.80 | 170.39 |
| 8 | Fast | Clamped | 8 | 232.35 | 315.02 | 117.48 | 24.72 | 0.63 | 168.70 |
| 8 | Fast | Identical | 4 | 229.78 | 3.67 | 1.60 | 0.85 | 0.59 | 0.64 |
| 64 | Graph | Changing | 16 | 3051.49 | 4357.98 | 1232.17 | 498.87 | 6.15 | 2637.61 |
| 64 | Graph | Clamped | 12 | 3015.13 | 4220.86 | 1205.82 | 344.21 | 5.05 | 2664.71 |
| 64 | Graph | Identical | 12 | 3051.49 | 10.39 | 4.36 | 1.82 | 3.78 | 0.59 |
| 64 | Fast | Changing | 16 | 1087.76 | 4351.60 | 1222.98 | 470.93 | 6.14 | 2650.44 |
| 64 | Fast | Clamped | 12 | 1085.10 | 4392.53 | 1292.17 | 332.73 | 5.01 | 2694.33 |
| 64 | Fast | Identical | 12 | 1087.76 | 10.75 | 4.57 | 1.93 | 3.80 | 0.57 |

Begin/input includes `opcode_repair_open` when it runs. Accept includes
`graph_opcode_publish` and teardown of the prior run. At 64 ticks these
two phases account for about 3.9 ms combined on changing and clamp edits.
The measurements cover the enclosing calls, including the row-wide value
copies, and provide no isolated loop timings.

Verification, trace serialization and counter reads occur outside both
timed intervals. The four phases sum exactly to the raw interval on every
row. Independently computed medians need not sum. Raw timings include
clock overhead. The median per-process minimum of 512 back-to-back clock
deltas was 12 ns, giving a 24 ns minimum-scale estimate for the two extra
phase-boundary calls over the prior envelope. No subtraction was applied.

## Production recorder counters

Medians in Graph / Fast order. Value and dirty lengths are sampled after
prepare, before accept releases them. Identical edits keep both arrays
empty, check zero edges and dispatch zero recorder and guest opcodes.
They inspect 8 or 64 rows respectively and generate zero changed writes.

| Ticks | Edit | Inspected | Edges checked | Recorder dispatches | Value and dirty lengths (each) | Guest dispatches |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 8 | Changing | 51740 / 52443 | 424 / 431 | 41 / 49 | 58492 / 59288 | 130 / 129 |
| 8 | Clamped | 29485 / 29888 | 44 / 44 | 3 / 4 | 58492 / 59288 | 20 / 19 |
| 64 | Changing | 460652 / 466899 | 1689 / 1720 | 158 / 190 | 467348 / 473688 | 514 / 513 |
| 64 | Clamped | 263173 / 266744 | 44 / 44 | 3 / 4 | 467348 / 473688 | 20 / 19 |

The 60 fresh and retained invocations, including sample zero, passed.
All revisions matched the frozen full-state byte streams. Retained traces
matched the previous receipt byte for byte. Changing edits differed in
5 writes at 8 ticks and 29 writes at 64 ticks. Clamp and identical edits
reported zero changed writes. The later independent body dispatched zero
opcodes during repairs.

## Reproduce and hand off

At the pinned revision, apply the receipt commit's `measure.tower` patch
and add `phases.sh`. Build `tower-execution-tests` with the [prior native
Release configuration](../06f23288/README.md#reproduce) or reuse its
objects and relink the instrumented test object. Use the existing
`latency.sh` output as the frozen directory.

```sh
mkdir "$out"
CPU=2 SAMPLES=4 bash scaffolding/benchmarks/intgine/prediction/phases.sh \
  "$build/tower-execution-tests" "$frozen" "$out"
```

The runner checks all [input and reference hashes](../06f23288/inputs.sha256)
before sampling. For a focused compiler investigation, use Graph
`64-corrected.in → 64-clamped.in` (offset 36, 100 → 110). It has 20 guest
dispatches, 3 recorder dispatches, zero changed writes and about 3.87 ms
across begin and accept. This isolates a small dependency cascade for
profiling the enclosing calls. Use `64-corrected.in → 64-same.in` as the
zero-dispatch control. The comparison covers Graph and Fast only.

Harness binary SHA-256
`75ab7f4d19c2b2c7deeaecdeec136037ce44d19489d2dea6058b4097c06d494b`.
Phase runner SHA-256
`d62e9e09fca939af7080af9a36bd5a5cc0d6bf7e2b18766f38eb2c316740ec17`.
Scene SHA-256
`7392197d5af4bfc869be01e76a925aaad11408f6d84642dc05bb9faa8ddf6746`.

[Repair samples](repair.csv) · [Fresh samples](fresh.csv) · [Host](environment.log)

The earlier Windows `late_y` traces cover the public standalone scene.
The two case inputs and outputs match the [published fixture hashes](../../../standalone/evidence/48cd94a1_windows_temporal/fixtures.sha256).
The edited input was verified as the generated one-body, three-tick input
with byte 14 set to 40. The traces contain only numeric occurrence,
source-span and write metadata. Each matched the previous publication
check's copy. Uncompressed SHA-256 hashes follow.

| Trace | SHA-256 |
| --- | --- |
| [Graph](late_y-graph.trace.gz) | `f399ca69cb2e2ebe7b2e9887f3da832084718842e9e441f876d252686781f3ec` |
| [Fast](late_y-fast.trace.gz) | `c7509b21471688e3464390c0907f754373d65c5092db22d74b3cb9d7f3ca7725` |
