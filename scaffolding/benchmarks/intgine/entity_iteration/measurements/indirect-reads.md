# Scheduling independent pointer loads in the worker loop

The two-worker slowdown also occurs when a single thread runs the same
callback. On that path the compiler reloads the column bases through a job
descriptor on every row. The usual serial path keeps the bases in registers.
This distinction explains why timing only the serial loop missed the
regression after [simplifying nullable pointers](loaded.md).

## What changed

On x86-64, in an ordinary optimized self-loop, the compiler can issue two
pointer chains before consuming the first integer load. Each chain reads
a base, indexes it and loads a pointer. The pass delays the first integer
load until just before the next one, within 12 instructions. It crosses
only plain pointer reads and address calculations that do not use the
delayed value. A store, call, branch, fence, atomic or volatile access
ends the search. It makes no alias assumption. The integer reads keep
their relative order so running the pass a second time changes nothing.

In the direct callback this moves two pointer loads before the ID read.
The x64 inner loop stays at 16 instructions and 56 bytes. The changed
part of the disassembly in AT&T syntax is

```asm
# XD                                  # SD
movl 0x8(%rcx), %ecx                  movq 0x10(%rsi), %r8
movq 0x10(%rsi), %r8                  movq (%r8,%rax,8), %r8
movq (%r8,%rax,8), %r8                movl 0x8(%rcx), %ecx
```

Raw IR, the ordinary serial loop and the dispatch code matched XD.
The ARM64 object also matched. Only Windows x64 was timed. The new
schedule reduced summed median update time in all four direct comparisons
with XD. In the separate two-worker comparison against ND it recovered
only part of the earlier loss.

## Results

ND is the batch build before either pass, XD folds nullable choices, and
SD adds scheduling to XD. Each row uses eight fresh Editors on a Core
Ultra 9 285K. Both arms won all 176 per-Editor paired medians against
Burst in every row. All 27,104 timed pairs matched the [expected
checksums](boundary-cases.csv). The last column counts individual trial
wins against Burst. The two one-worker rows are diagnostic controls.

| Workers and mask | Control → trial | Control ticks | Trial ticks | Change | Trial sample wins / 1,936 |
| --- | --- | ---: | ---: | ---: | ---: |
| [2 on 3C](indirect-reads/two/comparison.csv) | [ND](indirect-reads/two/control.csv) → [XD](indirect-reads/two/trial.csv) | 325,577 | 342,687 | [+5.26%](indirect-reads/two/totals.csv) | 1,914 |
| [1 callback on 3C](indirect-reads/callback/comparison.csv) | [ND](indirect-reads/callback/control.csv) → [XD](indirect-reads/callback/trial.csv) | 518,497 | 548,231 | [+5.73%](indirect-reads/callback/totals.csv) | 1,936 |
| [2 on 3C](indirect-reads/scheduled-two/comparison.csv) | [XD](indirect-reads/scheduled-two/control.csv) → [SD](indirect-reads/scheduled-two/trial.csv) | 339,534 | 336,302 | [-0.95%](indirect-reads/scheduled-two/totals.csv) | 1,923 |
| [1 callback on 3C](indirect-reads/scheduled-callback/comparison.csv) | [XD](indirect-reads/scheduled-callback/control.csv) → [SD](indirect-reads/scheduled-callback/trial.csv) | 545,686 | 532,605 | [-2.40%](indirect-reads/scheduled-callback/totals.csv) | 1,936 |
| [4 on 3C](indirect-reads/scheduled-four/comparison.csv) | [XD](indirect-reads/scheduled-four/control.csv) → [SD](indirect-reads/scheduled-four/trial.csv) | 255,058 | 244,364 | [-4.19%](indirect-reads/scheduled-four/totals.csv) | 1,922 |
| [4 on F](indirect-reads/scheduled-F/comparison.csv) | [XD](indirect-reads/scheduled-F/control.csv) → [SD](indirect-reads/scheduled-F/trial.csv) | 200,947 | 197,469 | [-1.73%](indirect-reads/scheduled-F/totals.csv) | 1,936 |
| [2 on 3C](indirect-reads/combined/comparison.csv) | [ND](indirect-reads/combined/control.csv) → [SD](indirect-reads/combined/trial.csv) | 331,609 | 335,805 | [+1.27%](indirect-reads/combined/totals.csv) | 1,924 |

Each total sums 44 sizes × two repeats × two cycles of Tower medians,
each over 11 samples of 32 updates after four warmups. One tick is
100 ns. The comparison files store the median of the four Editor
medians in 50 ns units, so divide by 20,000 for milliseconds. The
control and trial files group by size and by which implementation ran
first in a timed pair. Each group contains 22 pairs. The two middle
values bracket the median. The totals files give each cycle separately,
including setup and query timings. [Process counters](indirect-reads/resources.txt)
include wall and CPU time in 100 ns units, peak and retained bytes and
worker overlap measured on a separate update. CPU time is coarse.
The Editor contributes to its process peak. Zero managed caller GC
bytes cannot rule out native allocations.

In the original one-worker callback control, XD lost 131 of 132 matched samples
to ND at 65,535 through 65,537 rows. With scheduling, the callback improved
137 of 176 matched medians against XD and tied 37. With two workers the
first cycle against XD regressed 0.72% and the second improved 2.57%.
With four workers SD lost all four matches to XD at 255 rows on 3C
and at 1,025 on F. In the last three sizes four callbacks overlapped
in 2 of 12 SD traces on 3C and 1 of 12 on F. The corresponding Burst
counts were 10 and 6. Separate traces cannot attribute an individual loss.

At 65,536 rows on two workers the checksum was `34453445325`. In the
last comparison SD took 2.12350 ms against ND's 2.01755 ms and the
paired Burst time of 2.42535 ms. SD lost all four matches against ND
there. Keep measuring these sizes separately from the small cases.

## Reproduce

These results use the previous eight-byte handle. Restore the library
in a separate benchmark copy as described in [relative records](relative.md)
before comparing the compiler variants below.

Use the [pinned batch project and release build](batch.md) and
[paired launcher command](loaded-workers.md) with Unity 6000.6.8f1,
Entities 6.6.0, Burst 2.0.0 and forced safety checks. Build SD with
both passes enabled. For XD omit only the call to `schedule_indirect_reads` in
`scaffolding/backend/pipeline.tower`. For ND also replace the
`fold_loaded_choices` call with `false`. Rebuild each release compiler
before building its benchmark executable. Keep ordinary optimization on.
Use layout B, direct addressing D, the expanded boundaries, audit off
and the worker count and hexadecimal affinity mask from each row. Use
the same count for `-job-worker-count` and `TOWER_ECS_WORKERS`.
Check both effective masks, the paired checksums and `ECS_PAIRED_PASS`.

In cycle one launch control then trial for repeat zero, trial then
control for repeat one. Reverse both orders in cycle two. In the last
two rows start with cycle two's order and reverse for the second cycle.
Use a fresh Editor for each launch. Keep the executable fixed across
worker counts for ordinary comparisons.

For the two callback controls only, build a separate copy of
`entity_iteration.tower`. Restrict it to one worker with address mode D.
In `paired_tick`, replace the serial `advance(query)` with
`if count != 0 { advance_range(jobs[0]); }`. In the nonempty serial
trace branch use `ranges[0].observe = true;` then `advance_range(jobs[0]);`.
Check that the callback instruction bytes match the ordinary executable
on both targets. The repository kernel retains its original serial path.

SD SHA-256 values for the ordinary executable and objects are

| Output | SHA-256 |
| --- | --- |
| Windows x64 PE | `d27be2bc2ada3c02163ed059398860bb7132706bbbc52872d080156853ea71ea` |
| x86_64-pc-windows-msvc | `e2eae857a65a348e27eaf7a4bf413ae702976d65dfbe3b2ed14c5d419aa9bac0` |
| aarch64-pc-windows-msvc | `5bc1e6ceb4a67b5d212e30fd093ddc121ea3e6a76549f77cb85b1872872b2edd` |
