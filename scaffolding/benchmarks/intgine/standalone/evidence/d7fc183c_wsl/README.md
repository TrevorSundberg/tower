# Standalone island workers on Windows WSL2

Assignment `d7fc183c-807e-44e1-8850-bacacab3a968` from the Intgine
manager, registered project `bd57a52e-88b8-4b0b-890a-9197ca488c83`.
The original serial host and native scene were rebuilt at
`8c7eb15252ba3b2e4c4c1fec5090e7062ae1fc4c`. The revised build used the
same Tower bootstrap and produced a byte-identical native library. Both
builds passed their full standalone checks. The revised check covered 1,
15, 16, 17, 1,025, 16,385 and 65,535 bodies. It checked every lane against
serial C# after initialization and every tick for both arms at requested
widths 1, 2 and 4. It also compared the first 128 tick hashes against the
ordinary Tower executable and checked additional impulses around partition
edges and at the final body. A throwaway native host mutation that
reinitialized nonzero-offset ranges before ticking failed on body 16 in
the 17-body case. [Input, output and artifact digests](digests.sha256)

The executor was a Windows x64 Intel Core Ultra 9 285K running Ubuntu
24.04 under WSL2. Windows had about 242 GB free on C: at checkout, and WSL
had 905 GB available on its root filesystem. Sources and build caches
were staged separately in WSL. The measurements used Release .NET SDK
8.0.408/runtime 8.0.15 and Tower's checked-in Linux x64 compiler with
Clang/LLD 19.1.1 targeting `x86_64-pc-linux-gnu`. All timed processes
ran sequentially. The affinity mask was guest CPUs 2–5 for every arm
and width. Guest CPU numbering does not establish physical-core
reservation by Windows. Guest idle was 99–100% immediately before the
repeat. No other benchmark was active in the assigned checkout.
[Toolchain and CPU](environment.txt) · [Repeat load](repeat-load.txt)

## Wall time, process CPU and overlap at 16,385 bodies × 128 ticks

Each cell is min / median / max over 11 samples after two warmups per
arm and width. Each process rotates width order and alternates the first
arm. The repeat runs the same matrix in a separate process. Both arms
read the same frozen command sequence. The last body is a one-body tail.
Initialization, the full correctness suite, final lane verification and
formatting are outside the timed interval. Parallel measurements include
dispatch, join, P/Invoke for Tower and overlap instrumentation for both
arms. The one-worker arms call their normal serial entry points directly.
[First samples](workers-16385.csv) · [Repeat samples](repeat-workers-16385.csv)

| Arm | Workers | Wall ms | Process CPU ms | Ticks with overlap, out of 128 | Repeat wall median ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| .NET | 1 | 29.538 / 29.829 / 31.492 | 30 / 30 / 30 | 0 | 29.469 |
| .NET | 2 | 15.454 / 15.704 / 18.195 | 30 / 30 / 40 | 124 / 128 / 128 | 15.557 |
| .NET | 4 | 9.647 / 11.597 / 13.338 | 30 / 40 / 50 | 127 / 128 / 128 | 11.552 |
| Tower | 1 | 6.137 / 6.169 / 6.519 | 0 / 10 / 10 | 0 | 6.150 |
| Tower | 2 | 4.496 / 4.916 / 5.345 | 0 / 10 / 20 | 126 / 127 / 128 | 4.750 |
| Tower | 4 | 2.671 / 2.986 / 3.795 | 10 / 10 / 20 | 127 / 128 / 128 | 3.195 |

Every large parallel sample reached its requested peak overlap. Start and
stop timestamps enclose each synchronous range callback. Intersecting
intervals count distinct concurrent callbacks, including any time a runnable
worker was descheduled. CPU counters are process-wide with 10 ms resolution.
The first four-worker median was 2.57× faster than direct .NET and 2.07×
faster than direct Tower. The repeat yielded 2.55× and 1.92×, respectively.

At 17 bodies only two ranges exist. Median .NET wall time rose from
36 µs direct to 676 µs with two workers. Tower went from roughly 6 µs
to 619 µs. Median overlap was 16 and 1 ticks, respectively. At one body
a single range avoids dispatch; the range bookkeeping still added about
5 µs per 128 ticks to both arms. [One-body samples](workers-1.csv) ·
[17-body samples](workers-17.csv)

The unchanged `measure` entry at 16,385 bodies recorded old → new medians
of 29.210 → 29.641 ms for .NET (+1.5%) and 6.260 → 6.384 ms for Tower
(+2.0%). The native library was identical and timing ranges overlapped.
Repeat raw data captures run-to-run drift. [Original serial](base-serial-16385.csv) ·
[Revised serial](new-serial-16385.csv) · [Original repeat](repeat-base-serial-16385.csv) ·
[Revised repeat](repeat-new-serial-16385.csv)

One-worker timed managed allocation was zero in the large first batch.
Two-worker process-wide allocation was about 200–203 KB per 128 ticks
and four-worker allocation about 254–259 KB. Each large state payload
is 786,480 bytes. Each profile process keeps one serial oracle and the
active arm, plus frozen commands and bounded range metadata. Maximum RSS
sampled in the first large worker process was 38,969,344 bytes. The CSV
contains the approximate managed heap after each sample, including
uncollected objects and shared runtime state, plus current and cumulative
peak RSS. The counters cannot attribute retained heap, thread-pool pages
or peak RSS to individual arms. The WSL runs exercised extent checks, ABI
guards, synchronous joins and full-state concurrency stress on forward
public spring ticks. A separate Linux run of the 17-body entry passed native
ASan and reported a CoreCLR race under TSan. [Sanitizer coverage](native_sanitizers.md)

## Reproduce

Use the installed .NET 8 SDK and LLVM 19 in WSL. Run from a checkout of
this change with idle guest CPUs. Use fresh WSL-side build directories.

```bash
export DOTNET="$HOME/.local/tower-dotnet-8.0.408/dotnet"
export DOTNET_TieredCompilation=0 DOTNET_TieredPGO=0 DOTNET_PROCESSOR_COUNT=4
work=$(mktemp -d)
case_dir=scaffolding/benchmarks/intgine/standalone
mkdir "$work/base-src" "$work/new-src"
git archive 8c7eb15252ba3b2e4c4c1fec5090e7062ae1fc4c | tar -x -C "$work/base-src"
git archive HEAD | tar -x -C "$work/new-src"
for arm in base new; do
  (cd "$work/$arm-src" && bash "$case_dir/check.sh" "$work/$arm")
done
cd "$work"
dll=build/bin/Standalone/release/Standalone.dll
for n in 1 17 16385; do
  "$DOTNET" "base/$dll" generate "$n" 128 0 > "frozen-$n.in"
  LD_LIBRARY_PATH="$PWD/base" "$DOTNET" "base/$dll" native-check \
    < "frozen-$n.in" > "frozen-$n.out"
  cmp "frozen-$n.out" "new/workers-$n.out"
  for arm in base new; do
    LD_LIBRARY_PATH="$PWD/$arm" taskset -c 2-5 "$DOTNET" "$arm/$dll" \
      measure "$n" 128 11 > "$arm-serial-$n.csv"
  done
  LD_LIBRARY_PATH="$PWD/new" taskset -c 2-5 "$DOTNET" "new/$dll" \
    workers-measure "$n" 128 11 > "workers-$n.csv"
done
```

The executor retains the extracted sources, check logs, object, IR, shared
library, managed assemblies, frozen inputs and state-hash streams under
`/home/trevor/tower-d7fc183c`.
