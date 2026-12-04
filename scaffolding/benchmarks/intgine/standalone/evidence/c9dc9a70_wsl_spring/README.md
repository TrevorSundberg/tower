# Constant signed spring scaling in standalone Intgine

Assignment `c9dc9a70-315e-4980-aa37-41861be2715d`, from the Intgine
manager. The baseline was `193a0623b57db078647266a48aecc7324aee3092`.
The [scratch patch](candidate.patch) replaces two constant Q32.32
multiplications with signed division of each raw lane by 8 or 16.
For a positive divisor of this form, the full-precision multiplication
and rescale equal signed division rounded toward zero, including for
the signed minimum. The full standalone suite passed for both arms,
including disjoint workers at all seven sizes. The scratch Tower lane
check compares against the general Tower multiply using the same edge
words and seed as the independent C# Int128 check. The standalone
streams match the published frozen hashes and each fresh Tower
and C# oracle.

**Keep the baseline.** Signed division reduced repair work and opened
larger recordings. The optimized native ABI slowed down by 45% at
16,385 bodies × 128 ticks and 45% at 17 bodies × 128 ticks with default
.NET tiering. Disabling tiering showed regressions of 49% and 47%.
Disassembly of the candidate shared object contains constant shifts
by 3 and 4 and no integer divide. The native regression has no
isolated cause established by these measurements.

## Instrumented standalone results

The same hashed 22-column runner and frozen histories were used for
both arms. Runs were sequential on CPU 2 of an Intel Core Ultra 9 285K
Windows WSL2 worker. Eight repeated processes alternated arm order.
Each timed correction operated on an already recorded history.
In-process medians are in milliseconds. The initial recording and
identical-edit rows place the repairs in context.

| Revision | Graph base → candidate | Fast base → candidate |
| --- | ---: | ---: |
| Three-tick recording | 108.62 → 94.20 | 90.92 → 82.86 |
| Late Y correction | 4.65 → 3.56 | 4.58 → 3.51 |
| Identical late Y | 0.0086 → 0.0091 | 0.0091 → 0.0089 |
| Late Y undo | 4.32 → 3.28 | 4.20 → 3.05 |
| Clamp correction | 1.44 → 0.87 | 1.40 → 0.90 |
| Clamp undo | 0.93 → 0.64 | 0.92 → 0.63 |

For late Y, Graph guest dispatches fell from 4,288 to 3,505 and reused
occurrences fell from 303,757 to 220,318. Fast went from 4,281 to 3,502
dispatches and from 239,460 to 173,411 reused occurrences. Recorder
dispatches fell from 439 to 375 and 454 to 386 respectively. Both engines
changed 158 memory bytes, down from 185. The candidate retained 311,067
Graph and 309,545 Fast rows, down from 419,054 and 417,100. The reported
index allocation for this case stayed at 109,707,840 and 113,902,144
bytes. Median whole-process peak RSS rose from 166,896 to 175,846 KiB
on Graph and from 171,782 to 179,986 KiB on Fast. The clamp edit did
fewer guest dispatches (Graph 1,222 → 420, Fast 1,217 → 419) and
changed 43 memory bytes instead of 84. Identical revisions dispatched
zero guest and recorder instructions.

The effect receipts preserve stdout identity, order and coordinates.
Late Y and undo each changed three existing eight-byte writes at byte
offsets 120, 144 and 160, with 2, 2 and 5 actual byte differences.
The clamp edit and identical revisions report zero changed writes.
The accepted correction sequences added or removed no writes.
Deletion and insertion were refused at EOF control changes, so
there is no accepted removal geometry. The sign-flip correction also
still refused at a control change. Both implementations accepted
17 bodies with header only and both refused the first tick and the
17-body independent-ring sequence before repair.

The baseline accepted eight bodies at one tick and one body at seven
ticks. Both candidate engines additionally accepted the previously
refused nine bodies and eight ticks. A boundary sweep accepted 11
bodies at one tick (7 input bytes, 536 output bytes) and one body at
nine ticks (39 input bytes, 504 output bytes). Both engines refused
12 bodies at one tick and one body at ten ticks. At the new accepted
limits Graph/Fast retained 970,135/964,836 and 937,033/932,537 rows.
These are observed limits for the frozen input generator and runner.

## Native and reproduction

The unmodified .NET 8.0.408 host loaded each optimized native Linux
ABI on CPUs 2–5. Each size used base/candidate/candidate/base process
order, two warmups and 11 measured repetitions per process, with
full-state verification after each timed pair. Median Tower forward
time at 16,385 bodies was 6.46 → 9.34 ms (default tiering) and
6.23 → 9.31 ms (disabled). At 17 bodies the medians were
7.21 → 10.48 µs and 6.33 → 9.30 µs. The .NET comparison, CPU time,
managed allocations, resident bytes and process peaks are retained in
the raw rows. Native throughput was measured through the serial ABI.

From WSL, with both runner binaries described in the
[original standalone receipt](../48cd94a1_windows_temporal/README.md)
and [phase receipt](../../../prediction/evidence/ace46216-phases/README.md):

```bash
bash scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/reproduce.sh \
  "$PWD" "$RUNNER_13" "$RUNNER_22" "$DOTNET" NEW_SCRATCH_DIRECTORY
```

[Temporal samples](temporal.csv) · [Native samples](native.csv) ·
[Process samples](process.csv) · [Write receipts](writes.txt) ·
[Refusals](refusals.txt) · [Artifact hashes](artifacts.sha256) ·
[Standalone check](standalone-check.log)
