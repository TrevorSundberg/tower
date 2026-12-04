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
