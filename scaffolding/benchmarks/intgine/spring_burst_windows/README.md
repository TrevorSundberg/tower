# Windows Burst and Tower spring pair

The Intgine manager assigned this comparison under
`6d3db7f6-88ab-428f-a90d-ee86d67c58b3`. Both serial workloads run in the
same native Windows x64 Unity Editor process. The project is a disposable
copy of the public Tower entity-iteration fixture at
`4aeb71ae7a1c6e1dc505258110fdba4a09e0aabd`. The spring code is derived
from that revision's public standalone fixture under the Tower repository
license. It uses no private game code or assets. Unity dependencies stay
inside the reference project.

## Reproduce

From the Tower root in Windows PowerShell, with Python 3, the .NET 8
runtime and a compatible SDK, WSL with Clang/LLD/LLVM 19, and the authorized
Unity Editor already installed, run:

```powershell
python scaffolding/benchmarks/intgine/spring_burst_windows/run.py 'C:/Program Files/Unity/Hub/Editor/6000.6.8f1-x86_64/Editor/Unity.exe'
```

Use an idle machine with no other benchmarks. The runner prints the
artifact directory. It verifies the checked-in compiler, uses the ordinary
optimized library object path at `x86_64-pc-windows-msvc`, and links the
existing three-entry ABI using the frozen package command with
`/dll /noentry /nodefaultlib /noimplib /machine:x64 /Brepro`. WSL builds
the PE only. All correctness and timing execution is native Windows.
The runner retains the build log, raw and optimized Tower LLVM IR, PE
exports, native x64 disassembly, input streams, Editor logs and hashes.
The Unity package lock must remain byte-identical. The lock resolves
Burst 2.0.0, Entities 6.6.0 and Collections 6.6.0. The Editor is
6000.6.8f1 (237b6593792b), Release, batch mode and headless, with one
job worker configured. The measured Burst job uses a NativeArray
directly and does not traverse Entities archetypes.

## Qualification

The frozen `Measure.cs` command generator supplies 128 commands for each
size with seed `0x31415926`. Initialization uses seed 42. A distinct
untimed variant substitutes the first two commands with impulses to
bodies `count - 2` and `count - 1`, spanning the last full island and
the one-body tail. Each ring has at most 16 bodies. The velocity pass
uses old positions, signed division truncates toward zero, and a separate
integration pass uses the new velocities. Each state stores six signed
raw Q32.32 words per body in position XYZ, velocity XYZ order.

The frozen standalone `native-check` compares every DLL lane with its
independent C# scene every tick and generates the oracle hashes. Unity
then compares every Burst lane with the DLL every tick and checks the
oracle hash, the guards and the Burst sentinel before allowing timing.
Calling the same job's managed `Execute` directly must set the
`BurstDiscard` sentinel. Synchronous job execution must leave it zero.
The early pilot tried toggling Burst on an already used job and failed
to reestablish the negative control at 1,025 bodies. The explicit
managed call avoids relying on the Editor to invalidate a cached job
entry. No pilot timings are included below.

| Bodies | Seeded tick 127 | Tail variant tick 127 |
| ---: | --- | --- |
| 17 | `36e1c87f73dabe73` | `e575c0461cc19c09` |
| 1,025 | `8039263af11cd177` | `f91e8c16eb8abdd8` |
| 16,385 | `1f2498f58923c723` | `152f547325e77a6a` |

## Measurement boundary

Both arms use contiguous, equally sized caller-owned NativeArrays with
two guard words and one serial owner. Each measured interval includes
128 calls to either synchronous `IJob.Run` with forced Burst safety
checks or the ordinary Tower tick DLL export with ABI checks. The
Tower ABI validates extent, alignment, target and impulse range. The
Burst job additionally uses checked container access. The buffers have
disjoint storage and no concurrent writers. Allocation, initialization,
full-lane comparison, hashing and logging are outside the wall timer.
Each new Editor process runs qualification, two full warmup pairs and
11 measured pairs, alternating which arm goes first. Each timed pair
must end at the qualified seeded state.

CSV columns report 10 MHz wall ticks, process and calling-thread CPU in
100 ns units, managed calling-thread allocation, shared process working
set and cumulative peak working set, and shared Unity allocated bytes.
The fixed scene payload per arm is 816, 49,200 or 786,480 bytes plus
16 guard bytes. The Burst sentinel uses another four bytes. Shared
process memory includes the Editor and both buffers. The CPU clock is
coarse enough that some short intervals round to zero. The serial
boundaries schedule no parallel simulation work. Windows x64 disassembly
shows SSE2 instructions in the Tower DLL. Burst JIT IR, exact JIT ISA,
ARM64, parallel and alternative safety comparisons remain outside this
measurement. These are public spring-fixture results.

See the [raw evidence](evidence/) for both runs. The p95 uses nearest
rank, which is the largest of 11 observations.

## Results

Intel Core Ultra 9 285K, Windows 11 build 26200, 24 logical processors,
affinity mask `0xffffff` and an active power plan with CPU boost disabled.
Prelaunch utilization samples were 0–10.50% and 0–9.29%. The 128-tick wall
intervals are shown in microseconds. Both Editor processes passed every
check. The original first passing serial round and the two retained runs
used the same DLL bytes.

| Bodies | Arm | Run 1 p50 / p95 | Run 2 p50 / p95 |
| ---: | --- | ---: | ---: |
| 17 | Burst | 70.1 / 81.5 | 64.9 / 69.3 |
| 17 | Tower | 6.8 / 6.9 | 6.8 / 7.0 |
| 1,025 | Burst | 1,822.6 / 1,942.8 | 1,770.3 / 1,852.6 |
| 1,025 | Tower | 351.4 / 355.3 | 335.3 / 361.1 |
| 16,385 | Burst | 28,078.1 / 29,757.0 | 27,908.7 / 28,611.4 |
| 16,385 | Tower | 6,138.0 / 6,762.2 | 6,161.2 / 6,178.3 |

At 16,385 bodies, Tower took about 6.15 ms and Burst about 28 ms per
128-tick interval. Both arms reported zero managed caller allocation in
all timed samples. Cumulative process working-set peaks were 694,829,056
and 624,308,224 bytes. These are shared Editor process measurements.
[Run 1](evidence/samples-1.csv),
[run 2](evidence/samples-2.csv),
[CPU summaries](evidence/summary-1.txt),
[repeat CPU summaries](evidence/summary-2.txt).

## Bounded raw Burst job

Run from the Tower root with the same prerequisites and idle executor.

```powershell
$editor = 'C:/Program Files/Unity/Hub/Editor/6000.6.8f1-x86_64/Editor/Unity.exe'
$output = Join-Path $env:TEMP 'tower-spring-bounded'
python scaffolding/benchmarks/intgine/spring_burst_windows/run.py $editor $output --bounded
python scaffolding/benchmarks/intgine/spring_burst_windows/run.py $editor $output --bounded --verify
```

This optional mode reads the exact seeded and tail input files also sent to
the standalone oracle. The runner requires the original release Tower DLL
SHA-256. The original checked mode remains the default and its published
samples are retained above.

The bounded job borrows the payload of its live NativeArray from a single
serial caller, with the same six-word body layout and guards as the Tower
arm, in a separate allocation of the same size. Before writing the payload
it checks null, eight-byte alignment, word extent, body count, target and
both signed impulse ranges. Its checked status NativeArray is separate
from the payload. At every size both entry points refuse a one-word-short
extent, a pointer offset by one byte, null, zero and oversized counts,
targets of -1 and count, and both out-of-range endpoints for each impulse.
The harness compares every word, including both guards, against the
original state after each refusal. Managed Execute and synchronous Burst
dispatch exercise the BurstDiscard sentinel. Each Editor verifies 768
ticks, including every lane, both buffers' guards, and the independent
oracle hashes, before recording any timed samples.

Each timed arm includes 128 commands. The bounded arm uses normal
synchronous IJob.Run and checks the returned status each tick. The Tower
arm calls the release DLL export with the same command and validates its
status. Both include entry validation and dispatch. The raw pointer
carries no explicit no-alias assertion and its payload accesses cannot
consult a NativeArray safety handle. The caller guarantees lifetime and
exclusive serial access. The job keeps DisableSafetyChecks=false and the
bounded run leaves Editor safety options at their existing values. The
checked job has forced checks. The change in access representation,
available alias information, validation and job data prevents attributing
the difference to safety checks alone. A direct compiled Burst entry,
body-only timing, native ARM execution and exact Burst runtime JIT bytes
were outside the measurement.

The runner invokes the existing Burst Inspector exporter after timing.
It records exact Inspector options and hashes alongside raw and optimized
LLVM IR, pass diagnostics and ISA for both jobs. These are Inspector
outputs for the selected targets. The measured Tower x64 DLL's IR and
disassembly come from the actual build. The only native timings here are
for the Windows x64 Editor and DLL.

### Bounded results

The same Windows 11 x64 Core Ultra 9 285K executor and no-boost plan ran
two fresh Editor processes. Prelaunch CPU samples ranged from 0 to 8.01%.
Both processes reported Burst enabled, safety enabled and forced checks.
The Inspector options for both jobs specify Burst LLVM 21 and ForceOn.
Each session used two warmup pairs and 11 measured pairs per size,
alternating arm order. Wall intervals are in microseconds for 128 ticks.

| Bodies | Arm | Session 1 p50 / p95 | Session 2 p50 / p95 |
| ---: | --- | ---: | ---: |
| 17 | Bounded Burst job | 42.1 / 50.2 | 41.5 / 47.4 |
| 17 | Tower DLL | 6.8 / 6.9 | 6.7 / 6.9 |
| 1,025 | Bounded Burst job | 634.1 / 649.4 | 644.6 / 672.3 |
| 1,025 | Tower DLL | 332.3 / 336.3 | 334.5 / 343.6 |
| 16,385 | Bounded Burst job | 10,313.5 / 10,714.6 | 10,316.3 / 10,484.2 |
| 16,385 | Tower DLL | 6,145.7 / 6,477.9 | 6,152.4 / 6,205.5 |

At 16,385 bodies the remaining median wall gap was 4.168 ms and 4.164 ms.
Dividing these gaps by the original checked Burst minus Tower gaps for
the corresponding sessions (21.940 ms and 21.748 ms) gives 19.0% and
19.1%. This compares two runs of the respective job variants across
sessions and does not isolate a single cause.

Both arms had zero managed caller allocations in every timed sample.
The bounded job's status storage was eight bytes, in addition to the
guarded state. Shared Editor working-set peaks were 690,176,000 and
622,522,368 bytes. CPU time is quantized on this executor. At 16,385
bodies the bounded job's process CPU p50 and p95 were both 15.625 ms in
each session. Tower process CPU p50/p95 were 0 / 31.250 ms and
0 / 15.625 ms. These coarse CPU samples cannot resolve the wall gap.

The raw samples, CPU and allocation summaries, all oracle checks,
refusal results, host information and SHA-256 manifests are in the
[bounded evidence directory](evidence/bounded/). The
[code generation archive](evidence/bounded/codegen.tar.gz) includes
checked and bounded Burst Inspector listings for x86 SSE2, x64 SSE2,
ARMv7 NEON and ARM64, plus the measured Tower x64 DLL listings. The
Tower cross-target spring exports are covered by the earlier
[code export assignment](../code_export/README.md).
