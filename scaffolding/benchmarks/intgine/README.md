# Intgine comparison fixtures

The [standalone .NET and pure Tower comparison](standalone/README.md) runs
fixed-point spring simulation, raw-state checks and native library interop.
It has no Unity package dependencies.

The [standalone prediction comparison](prediction/README.md) measures
Graph and Fast repair against fresh .NET state. It includes guest dispatches,
retained history, and the diagnostics from rejected input-length changes.

The [first live Unity/Tower ECS pair](entity_iteration/README.md) records
the pinned Editor, package lock, Windows checksums and native samples.
Other reference fixtures cover the [packet codec](packet_codec/README.md)
and [prefab hierarchy](prefab/README.md).

## Run the checks

```sh
sh .githooks/check intgine/
```

runs everything here on Windows, Linux and macOS, without Unity, .NET and
CMake. The table is in [area_intgine.tower](../../check/area_intgine.tower). Each program in
[suites](suites) imports the checks of one subject from `crude_port` and
`fixed_point`, so what they share compiles once. A new `*_check.tower`
belongs into one of them. A check stops at the first mistake, and the table
compares what it prints. The numeric profile is always deterministic, because
the numbers must be the same everywhere. Every computer also runs the scenes
and the prediction as programs for Linux on Arm, in a small machine. The
programs for macOS only have to link there.

## The older recipe for Linux x64

Jenkins uses this until the check above has replaced it. Start in the
repository root. Use Clang 19 and a private output directory. The
[entry](project.tower) selects the Linux x64 target and the same profile.

```sh
export TOWERC="$PWD/bootstrap/linux-x64/tower" CC=clang-19
out=$(mktemp -d)
"$TOWERC" scaffolding/benchmarks/intgine/project.tower --cc "$CC" -o "$out/project"
TOWER_BUILD_JOBS=8 TOWER_PROJECT_OUTPUT="$out" "$out/project"
```

Set `TOWER_SYSROOT` for a separate Linux sysroot. The default job limit
is two. Each fixture compiler uses one worker because the project or
Ninja already runs several compilers in parallel.
The entry compiles the programs of `suites` and
`prediction/stream_check.tower` in parallel, then runs them in that order.
It prints each source path before launching its executable. Compiler
failures stop new work and drain outstanding compilers. A test failure
returns its exit status. Only after all checks pass does the entry move
the staged executables into the output directory.

The direct command rebuilds on every invocation. For repeated builds
the [language checks](../../../playground/scripts/check-language-ci.sh)
compile this same entry. The [CMake adapter](CMakeLists.txt) obtains
the ordered sources and compiler arguments via `TOWER_PROJECT_TARGET=sources`
and `TOWER_PROJECT_TARGET=flags`. These modes emit CMake lists. The adapter
retains the existing Ninja depfiles, module inventory and completion
markers. The [runner](../../tools/check_intgine.tower) executes every
selected program even when no compilation is needed.

The four-job release checks for completion of the six-job Node suite
when it holds the fixture lock. If the suite is still running, Ninja
works at four jobs. The runner rechecks after 16, 48, 80 and 112 programs.
There are fewer now, so the first batch has all of them.
The full target reuses any up-to-date binaries and runs every program
once in the original order. Other grants keep their original size.
Each build has its own completion marker. Run the dispatch regression
with the driver built below in a fresh directory.

Before Ninja starts, the four-slot release check runs the standalone
platforms and prediction projects together. Each writes its own files.
Other slot counts keep the projects sequential. To verify that either
failure remains fatal and the other project finishes before cleanup,
start at the repository root with the native build and the locked
Playground packages installed. Use a fresh working directory.

```sh
export TOWERC="$TOWER_NATIVE_BUILD/tower" CC=clang-19 TOWER_BUILD_JOBS=4
work=$(mktemp -d)
src="$PWD/scaffolding/benchmarks/intgine/prediction"
mkdir "$work/stage"
"$TOWERC" "$src/project.tower" --cc "$CC" -o "$work/stage/prediction-project"
"$TOWERC" scaffolding/tools/check_intgine.tower --library --emit object -o "$work/driver.o"
"$TOWERC" tests/intgine_projects.tower --library --emit object -o "$work/test.o"
"$TOWERC" --link-executable "$work/driver.o" "$TOWER_NATIVE_BUILD/guest-host-library.o" -o "$work/driver"
"$TOWERC" --link-executable "$work/test.o" "$TOWER_NATIVE_BUILD/guest-host-library.o" -o "$work/test"
"$work/test" "$PWD" "$work/driver" "$work/stage" "$work/native" "$src" "$TOWER_NATIVE_BUILD/tower-execution-tests"
"$TOWERC" tests/intgine_slots.tower --library --emit object -o "$work/slots.o"
"$TOWERC" --link-executable "$work/slots.o" "$TOWER_NATIVE_BUILD/guest-host-library.o" -o "$work/slots"
(cd "$work" && ./slots ./driver)
```

## Measured against Unity Burst
The [Q16.16 spring dispatch comparison](physics/README.md) checks two Tower scheduling strategies against the same native Burst job and records every wall sample at seven sizes.

The fixtures checked their outputs before timing on an Intel Core Ultra 9
285K. The table records median wall times for each original comparison.

| Workload | Optimized Tower | Unity Burst |
| --- | ---: | ---: |
| 65,537 entities × 32 updates, serial | 8.594 ms | 6.527 ms |
| 65,537 packets × 64 encode/hash/decode batches, serial | 27.928 ms | 94.838 ms |
| 16,385 Q32.32 spring bodies × 128 ticks, checked Burst NativeArray | 6.138 ms | 28.078 ms |
| Same spring workload, Burst validates the extent then uses a raw pointer | 6.1457 ms | 10.3135 ms |

The ECS pair ran natively on Windows. Unity Burst 2.0.0 with Entities 6.6.0
included scheduling and completion. Tower traversed an open ECS view.
Unity took 1.647 ms with four workers configured in the [original ECS run](entity_iteration/README.md).

A [later paired comparison](entity_iteration/measurements/relative.md)
used batch creation, direct ECS queries and four-byte component handles.
At 65,537 rows and 32 updates on mask 3C, serial Tower took 2.02450 ms
and Burst took 5.82345 ms. With four workers requested, Tower took
0.95915 ms and Burst took 1.92900 ms. These are medians of four launch
medians with checksum 34423429379. The separate Tower traces showed
two or more overlapping workers in all twelve large four-worker cases
on this placement, with a maximum of three. Setup is measured separately.

The codec paired native Windows Burst 1.8.25 with Linux Tower under WSL2.
Unity forced per-access safety checks. Tower checked available lengths and
guard bytes using raw pointers. The speed ratio includes those differences.
[Codec samples and compiler output](packet_codec/warm-serial.md)

The spring pair ran in a single native Windows Editor process. A second
process measured 6.161 ms for the Tower DLL and 27.909 ms for the synchronous
Burst job. Both checked all six state lanes after every qualification tick.
Burst used checked NativeArray accesses. The Tower ABI validated the extent,
alignment and command at entry. The standalone kit contains the same Windows
DLL used for timing. The bounded Burst job and Tower both validated the buffer
at entry and refused invalid inputs before writing. A second process measured
10.3163 ms for bounded Burst and 6.1524 ms for Tower. The 4.16 ms gap includes
synchronous Burst job dispatch and the Tower DLL call.
[Spring samples and per-tick checks](spring_burst_windows/README.md)

The Burst Inspector exported assembly, LLVM IR before and after optimization,
and pass diagnostics for each of these three jobs on x86, x64, ARMv7 and ARM64.
Tower emitted 11 of the 12 corresponding objects. Its pinned ECS build rejected
the ARMv7 foreign ABI. Only x64 has timing samples. The x64 codec listing shows
one hash byte per Burst loop iteration and four in Tower, with the same serial
dependency on the preceding byte. [Listings, triples and reproduction](code_export/README.md)

The spring archive includes both Burst job variants. For the bounded job,
the Inspector reports that vectorizing the three-lane neighbor loop would
require runtime pointer checks on all four targets. The timed Tower x64
DLL contains packed 64-bit adds. These listings identify code the compilers
emitted. The contribution of those instructions to the measured gap has
yet to be isolated. [Spring assembly, LLVM IR and pass diagnostics](spring_burst_windows/evidence/bounded/codegen.tar.gz)

## Standalone results

On a Core Ultra 9 285K, 16,385 bodies over 128 serial spring ticks took
**6.360 ms through the Tower native ABI and 17.749 ms in optimized C#**.
These are the medians of the last 11 paired samples with default .NET 8
tiering on one WSL guest CPU. Each implementation produced the same state
bytes. C# used exact signed integer division for the two constant spring
coefficients. With tiering disabled, the paired medians were 6.181 ms and
29.027 ms. The [forward comparison](standalone/evidence/e01f1ef7_wsl/README.md)
includes the general Int128 reference, repeat runs and memory counters.

With tiering disabled and both arms restricted to the same four guest CPUs,
the .NET host scheduled independent spring islands in parallel. At 16,385
bodies over 128 ticks, the one-, two- and four-worker medians were 6.169,
4.916 and 2.986 ms through the Tower ABI, and 29.829, 15.704 and 11.597 ms
in managed C#. All 11 four-worker samples reached four overlapping callbacks.
At 17 bodies the Tower median rose from 0.006 ms serial to 0.619 ms with
two workers. Each implementation matched the serial state after every tick
at seven sizes up to 65,535 bodies. [Threaded runs and independent repeat](standalone/evidence/d7fc183c_wsl/README.md)

On the **same Q32.32 spring program**, changing the third tick of a one-body
trace changed nine stdout bytes across three writes. In one sample, Graph
repaired it in 5.02 ms and Fast in 4.55 ms. The engines dispatched 4,288
and 4,281 guest operations, respectively. Identical input dispatched zero.
Both recorded eight bodies for one full-output tick and failed at nine.
Both rejected tick insertion and deletion at the EOF branch. A 17-body
initial tick failed before the independent ring could be tested.
The [spring correction and Windows DLL evidence](standalone/evidence/48cd94a1_windows_temporal/README.md)
gives the commands, memory use, source locations and write identities.

The 17-body prediction fixture also has a matched clean-run baseline.
At eight ticks, a repeated changing edit took 322 µs on Graph versus
496 µs fresh. At 64 ticks, it took 4.287 ms versus 3.066 ms fresh on
Graph, and 4.401 ms versus 1.074 ms fresh on Fast. Both reused the later
independent bodies and returned the exact complete output. The 64-tick
histories retained 109 MB and 114 MB of index capacity respectively.
Identical edits took about 11 µs and dispatched zero guest opcodes.
The [matched correction runs](prediction/evidence/06f23288/README.md)
include the clock boundaries and repeated samples.
The [Windows/WSL reproduction](prediction/evidence/b3e8e35e-wsl/README.md)
checks all eight fixed-length scene revisions and four boundary revisions
on Graph and Fast with both the original and extended counters. It records
which length and control-flow edits each backend rejected.

After the Fast branch change, a repeat at `8105a516` accepted the boundary
flip and the edit that removes a stdout write. The latter dispatched eight
opcodes and retired thirteen. Its identical edit dispatched zero, and undo
restored the same stdout occurrence. Insertion and deletion at the prediction
loop's EOF still rejected the first edit on that revision.
[Fast dispatch and write records](prediction/evidence/a27f5d98-fast-wsl/README.md)

These are public, reproducible workloads. Comparing private Intgine's original
stress and rewind tests requires its pinned source and input recordings.

## Public workload sources

The comparison uses revision
`5f77d4d2ac20d9367506e2ec49bd5618cd21756c` of Unity's samples.
The repository declares the Unity Companion License for Unity-dependent
projects. These references identify the operations being compared. The packet
format and its two implementations were written for this comparison.
[Upstream license](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/LICENSE.md)

| Public example | Work represented in the comparison |
| --- | --- |
| [BoidSystem](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples/Assets/Boids/Scripts/BoidSystem.cs) | Query positions, bucket agents into cells, merge cell data, then schedule dependent work. The deterministic broadphase fixture needs a stable ordering of candidate IDs. |
| [HelloCube](https://github.com/Unity-Technologies/EntityComponentSystemSamples/tree/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/Dots101/Entities101/Assets/HelloCube) | Compare chunk and entity iteration, prefab instantiation, reparenting and enableable components. Validate references and query membership after each structural edit. |
| [Linear dashpot](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/PhysicsSamples/Assets/9.%20Modify/Scripts/LinearDashpotBehaviour.cs) and [joints](https://github.com/Unity-Technologies/EntityComponentSystemSamples/tree/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/PhysicsSamples/Assets/8.%20Joints%20and%20Motors) | Read connected bodies and transforms, compute paired impulses and account for a shared body. Freeze integer rules in the paired fixture. |
| [Entities.Graphics entity creation](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/GraphicsSamples/HDRPSamples/Assets/SampleScenes/4.%20API%20Examples/EntityCreation/TestEntityCreationAPI.cs) | Populate transforms and mesh bounds on spawned entities. Compare transformed bounds and visible IDs against a known view volume. |

The pinned EntitiesSamples metadata identifies Editor 6000.2.10f1
(d3d30d158480), Burst 1.8.25, Entities 1.4.3, Collections 2.6.3,
Mathematics 1.3.2 and Entities.Graphics 1.4.16. Record a different authorized
installation under its own editor and lock identity if used.
[Project version](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples/ProjectSettings/ProjectVersion.txt)
· [Package lock](https://github.com/Unity-Technologies/EntityComponentSystemSamples/blob/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples/Packages/packages-lock.json)
