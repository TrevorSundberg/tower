# Repeated arguments in Win64 calls

The compiler can now share a specialized version of a local helper across
direct calls. At least four callers must agree on at least half of the
arguments, all integer literals or null pointers. Exactly one call must
be the exception. The rule rejects conflicting exceptions. Only plain
word-sized arguments with an ordinary ABI are eligible. The search is
bounded to 5 through 16 arguments and 5 through 64 calls. For each
argument, a literal occurring at every call but one must occur at least
twice among the first three. Checking this candidate across all callers
takes linear time per argument. The weight of an individual call is
unknown. The rule makes no use of function names.

The size check counts LLVM instructions other than PHIs. Each four
instructions, rounding up, require one saved stack slot or one binary
operand made constant. Add the two counts. Count a stack slot for each
call where it disappears, and count a binary operand only once in the
shared body. A six-word call reduced to three arguments saves two stack
slots. Four such calls plus two literal operands cover 40 instructions.
A body with 41 needs another benefit. The exceptional call contributes
nothing. Keep an absolute ceiling of 3,024 instructions even when more
operands become constant. This is a heuristic.
Register allocation can add copies for PHIs and the final machine code
can still grow.

In this module the rule grouped 22 calls to the storage allocator. LLVM
removed five of the ten arguments from the specialized calls and inlined
the one remaining general call. The creation path now places one argument
on the stack. The previous six used five stores including a vector store.
The direct worker loop retained all 16 instructions byte for byte.
Windows x64 object text grew from 50,714 to 52,398 bytes. The ARM64
object and the 13-kernel library were unchanged. ARM64 was cross-compiled.
See the [implementation](../../../../backend/common_arguments.tower)
and [positive and negative cases](../../../../tests/backend_common_argument_tests.tower).

A first version of the size check considered stack slots alone. In an
independent stream test it prevented a useful specialization. Repeated
integer multiplies with constant coefficients lowered to shifts and adds.
Counting both benefits preserved the measured ECS executable, x64 and
ARM64 IR and objects byte for byte. The 18 original and size boundary
tests plus two arithmetic boundary tests all pass on LLVM 19. In a
separate allocation experiment, 21 sites saved 105 slots. Two operands
in the shared body supplied the remaining credit for 427 instructions.
Taking the larger count alone lost that specialization when an unrelated
call disappeared.

## Paired measurements

The control is the [table growth build](migration.md). Only the
compiler changed. Each group used four fresh Editors per build, with
44 [known sums](boundary-cases.csv) in each Editor. The table sums
176 readings per column in 100 ns ticks. Setup includes creating the
query. Each update reading is the median of 11 samples of 32 steps
after four warmup steps. The last two columns count wins over Unity
when charging setup plus one median update. Those costs were timed
separately. Their sum estimates the time to first use.

| Creation order | Control setup | Trial setup | Control updates | Trial updates | Burst paired with trial | Control wins | Trial wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [3 interleaved](arguments/fragmented/setup.csv) | 2758482 | 2543406 | 207054 | 202058 | 438563 | 152 | 157 |
| [1 sequential](arguments/sequential/setup.csv) | 2592820 | 2430896 | 200129 | 201569 | 433867 | 156 | 162 |
| [B batch](arguments/bulk/setup.csv) | 1711215 | 1643381 | 206965 | 205953 | 434521 | 176 | 176 |
| [C deferred](arguments/deferred/setup.csv) | 2661214 | 2412886 | 194687 | 201546 | 438409 | 153 | 161 |

All 15,488 paired checksums matched in 32 Editors. Trial updates beat
Burst on all 704 medians and 7,740 of 7,744 individual samples. The
[four losses](arguments/losses.csv) occurred at 15, 127, 255 and 511 rows.
Warm updates fell 2.41% interleaved and 0.49% in batch, and rose 0.72%
sequentially and 3.52% deferred. These timings include worker scheduling.
There is no consistent update gain.

Setup fell 7.80% interleaved, 6.25% sequentially, 3.96% in batch and
9.33% deferred. All 36 individual-add comparisons at 65,535 to 65,537
rows improved over the control. Charging setup and one update, the
individual-add layouts still lost 48 of 528 comparisons against Unity
bulk creation. The control lost 67. Of the 36 large comparisons the
trial lost 34. The worst case was 65,537 interleaved rows with a
3.507 ms deficit. At those observed rates that pair needed eight
update batches to win. B is the closest setup comparison and won
all 176 comparisons on both builds. Unity used bulk creation for
all layouts. The deferred case initializes positions during reset.

[Process counters](arguments/resources.txt) include the Editor on the
Burst side. CPU accounting is coarse. Caller GC counters exclude worker
and native allocations. Trace samples were separate from timings. In
one large interleaved trial trace, parallel overlap was absent despite
a four-worker configuration.

## Reproduction

For both builds first revert the [subsequent page change](page-tail.md)
with `git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/page-tail/baseline.patch`.
Build the compiler with `TOWER_BUILD_JOBS=8 bash playground/scripts/build_linux_x64.sh "$PWD/build/arguments"`
in the Debian 12 LLVM 19 builder. For the control, use a separate
checkout, apply `git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/arguments/baseline.patch`
at the repository root and repeat the compiler build. Use each
compiler with the [regular launcher](../README.md) and `-BuildOnly`.
Use Windows SDK 10.0.26100.0, Unity 6000.6.8f1, Burst 2.0.0 and
Entities 6.6.0 with the external project and pinned lock file. The
CPU was an Intel Core Ultra 9 285K. Replace the size and expected
arrays in the external copy with the boundary cases. Force safety checks.

For this experiment, the log slots UD and VD refer to control and trial,
respectively. The previous study used those same labels for different
binaries. Verify the file digests before comparing.

Set `ECS_CORE_MASK=3C`, `TOWER_ECS_WORKERS=4`, `TOWER_ECS_ADDRESS_MODE=D`,
`TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_AUDIT=0` and `TOWER_ECS_LAYOUT`
to the code in the table. Clear the round policy. For each launch set
`ECS_TOWER_EXE` to the corresponding executable. Run the Editor with
`-batchmode -nographics -projectPath` followed by the external path,
`-executeMethod EntityIteration.RunPaired -job-worker-count 4 -logFile`
and a unique log path. Verify both affinity masks and `ECS_PAIRED_PASS`.
Run groups 1, B, 3 and C. Within each, run VD then UD for `ECS_REPEAT=0`
and UD then VD for repeat 1. Reverse these build orders for the next cycle.

In each directory, control-launches.csv and trial-launches.csv record
the separate setup and update timers with their own Unity measurements.
The file comparison.csv contains twice the four-launch median in ticks, totals.csv
splits the cycles and control.csv and trial.csv separate sample orders.
The final two columns of setup.csv give estimated batches to a strict win.

| Trial artifact | SHA-256 |
| --- | --- |
| Windows PE | `19b09dc5219cfc1688472e307d359fac244347c99c9a79430a7ef58832aab1b1` |
| x86_64-pc-windows-msvc object | `276749b2c3713fd90a9b66dda418e9a3463c41521958946fa6c70c8e344fbe72` |
| aarch64-pc-windows-msvc object | `5638d6b922a06f5a2abb105834e70e124956f69d6553e762e528c750fcd91c38` |
| Cached Burst job | `626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6` |
