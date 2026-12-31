# Standalone fixed-point spring comparison

The .NET 8 console project and the pure Tower executable consume the same
stdin tick commands. The C# host can also load the Tower simulation as a
native library and check its state against managed C# after every tick.
Building and running the project requires no Unity installation, packages,
assets or running services.

This original workload exercises two-way nearest-neighbor spring forces,
damping, per-axis speed limits and externally predicted impulses. Rings contain
up to 16 bodies. Every tick reads the previous positions, updates velocities,
then integrates positions. A command to one ring can leave later rings
independent. Initialization and commands use distinct fixed integer seeds.
The pinned private Intgine implementation and its original stress inputs are
unavailable to this checkout. These fixtures characterize the arithmetic
and workload defined here.

## Numeric profile and ABI

Signed `fixed32` uses Q16.16 and `fixed64` uses Q32.32. Multiply and divide
round the full-precision result toward zero, then wrap at the destination
width. Division by zero fails. Tower computes the middle 64 bits of a wide
product using 32-bit limbs and divides by emitting the fractional quotient
bits. The independent .NET implementation uses Int128. The scene uses three
Q32.32 lanes for each position and velocity. Narrow impulses widen exactly.
These names and formats are local to the comparison.

The fixture ABI exports `intgine_fixture_v1_words`, `intgine_fixture_v1_init`
and `intgine_fixture_v1_tick`. A caller supplies an aligned six-word span
per body and owns it through the call. The managed host pins its buffer
at each native call and checks a guard word at each end. A rejected size,
target or impulse returns zero before writing the state.

## Run the checks

```sh
sh .githooks/check intgine/states
```

runs on every computer and needs no .NET, Wine or WASI SDK.
[states.tower](states.tower) computes the arithmetic, the scenes and the
corrections of them, and prints a SHA-256 for each. [states.sha256](states.sha256)
has the numbers that the managed program gave. One thread computes them,
and then two and four workers, whose states must be equal after every tick.
The same program runs as native code, in Node and in Chromium. What follows
describes the older recipe for Linux.

## Run from the Tower entry

From the repository root on Linux x64, use Clang 19 and the checked-in
bootstrap. The [entry](project.tower) builds the math, serial and worker
programs, emits the ABI object and both IR listings, then links and runs
the ABI contract. Give each run a new output directory under an existing
parent. Existing output directories are rejected.

```sh
export TOWERC="$PWD/bootstrap/linux-x64/tower"
work=$(mktemp -d)
"$TOWERC" scaffolding/benchmarks/intgine/standalone/project.tower --cc clang-19 -o "$work/project"
TOWER_PROJECT_OUTPUT="$work/native" "$work/project"
```

The default `native` target checks x64 math and the clamped frame against
[frozen bytes](native.sha256) without starting .NET. For both Linux targets,
install `qemu-user`, `gcc-aarch64-linux-gnu` and `libc6-dev-arm64-cross`.
The [Linux checks](linux_checks.tower) use `qemu-aarch64` with
`/usr/aarch64-linux-gnu` and generate the same inputs as the managed host.

```sh
TOWER_PROJECT_TARGET=linux TOWER_PROJECT_OUTPUT="$work/linux" "$work/project"
```

Each architecture runs the ABI contract and arithmetic checks. Both serial
programs and both worker programs must agree byte for byte on 13 scene
inputs and seven 128-tick worker inputs. Worker widths 1, 2 and 4 also
compare state internally. The x64 streams must match the frozen .NET
results for [the six sizes](expected.sha256), the clamped frame,
[six more revisions and seven worker sizes](linux.sha256).

The `platforms` target adds Windows x64, macOS x64 and ARM64, WASI and browser
Wasm. It always links four PE and eight Mach-O executables. The [Windows module](windows_checks.tower)
builds the thread and allocation import libraries with Tower's COFF
writer. The [Linux](worker_comparison.tower) and [Windows](worker_windows.tower)
entries select the host binding for the [shared worker test](worker_check.tower).

Use Node 22, the Playground's locked dependencies, LLVM 19 development
libraries and WASI SDK 34. Set `WASI_SDK_PATH` for an existing SDK or
use the standard setup below. On Debian with Wine 8, install Chromium
and require the Windows checks with

```sh
bash playground/scripts/setup-wasi.sh
(cd playground && npm ci && npx playwright install chromium)
WINE64=/usr/lib/wine/wine64 TOWER_PROJECT_TARGET=platforms \
    TOWER_PROJECT_OUTPUT="$work/platforms" "$work/project"
```

Without an explicit `WINE64`, the driver looks for `wine64` and then
`wine` on `PATH`. If neither is installed, it reports Windows execution
as skipped. A missing requested runner, failed link, nonzero guest exit
or output mismatch fails the run. The PE files and captured bytes are
under `windows/` in the output directory. This target runs the ABI
contract against a linked object. The DLL check belongs to `package`.

The [Wasm checks](wasm_checks.tower) use the same inputs and x64 reference
bytes for both targets. The [host adapter](../../../../playground/scripts/run-wasm-batch.mjs)
runs WASI Preview 1 through `TowerWASI` on Node and browser Wasm through
Playground's `executeWasm` in Chromium. Each program gets a fresh instance
for every input. The `wasi/` and `browser/` directories contain the ABI
object, linked contract, other modules and raw captures. Both hosts must
execute and consume the complete input. A missing browser fails the run.

The [portable worker entry](worker_portable.tower) checks ECS state at
requested widths 1, 2 and 4, including partition boundaries and the tail.
Its portable pool runs all partitions on one thread.

The [threaded entry](worker_threaded.tower) builds a single WASI Preview 1
threads reactor in `threads/workers.wasm`. Node and an isolated Chromium
worker each run it on `workers-65535.in`. The coordinator runs width one.
The two wider pools keep two and four pthreads alive together, so the host
provides six worker slots. The shared test checks every body against the
serial simulation after each tick and boundary probe. Each host's
`workers-65535.threaded` must match all 128 serial hashes byte for byte.

For one extra tick the [handoff test](worker_handoff.tower) submits all four ranges before collecting any
completion. It checks four distinct pthread identities, all different from
the coordinator, and compares the resulting positions and velocities with
serial execution. This verifies real worker participation independently of
scheduling. It does not measure simultaneous execution or throughput.

The [macOS checks](macos_checks.tower) put `math`, `scene`, `workers`, the
separately linked `abi_contract` and three digest lists in each of
`macos-x64/` and `macos-arm64/`. The [worker entry](worker_macos.tower)
uses the macOS work pool. Only that executable needs the additional
libSystem imports in `work.tbd`. Jenkins checks the links. Execution is
separate and requires a loader for the chosen architecture.

To check x64 under Darling, copy the Linux `$work/project` executable and
`$work/platforms/macos-x64` directory to the same directory on an x64 Linux
host with Darling installed at `/usr/bin/darling`. Preserve execute permissions.
Use a fresh output directory and at least four logical CPUs. From that directory
run the following commands as an ordinary user.

```sh
darling shell /usr/bin/uname -smr
TOWER_PROJECT_TARGET=darling TOWER_PROJECT_MACOS="$PWD/macos-x64" \
    TOWER_PROJECT_OUTPUT="$PWD/results" ./project
darling shutdown
```

The Linux runner generates the 20 inputs, launches the Mach-O programs
through Darling's `/Volumes/SystemRoot` mount and checks serial bytes against
the frozen .NET digests. Each ECS run must match its serial output. Inputs
with at least 16,385 bodies also require the four-thread handoff. The ABI
contract must exit successfully with empty stdout.

With the .NET 8 SDK and LLD 19 installed, `all` compares x64 against the
live managed oracle. To audit the extra digests, hash the six corresponding
`.ref` files and the seven `workers-*.out` files from this run. The digest
list names the corresponding Tower `.out` and `.serial` files.

```sh
TOWER_PROJECT_TARGET=all TOWER_PROJECT_OUTPUT="$work/full" "$work/project"
```

To build the [relocatable host](#run-the-standalone-host) with both x64
libraries, select `package`. This target runs the full comparison in
`$work/bundle/check` before linking the Windows DLL. It then verifies
the packaged inputs from `app` without adding the check directory to
the host's library search path.

```sh
TOWER_PROJECT_TARGET=package TOWER_PROJECT_OUTPUT="$work/bundle" "$work/project"
(cd "$work/bundle/app" && sha256sum --check files.sha256)
```

Use `CLANG` and `TOWER_SYSROOT` to select tools for compiling the fixtures.
`DOTNET` and `LLD` select the optional managed host and shared library
linker. Packaging also uses `LLD_LINK` and `LLVM_READOBJ`, which default
to `lld-link-19` and `llvm-readobj-19`. `TOWER_SYSROOT` applies only
to Linux x64. The [prediction project](../prediction/project.tower) and this
entry share [binary capture and comparison](../fixture_files.tower).
The program and its children keep diagnostics separate from state bytes.

## Reproduction

From the Tower root on Linux x64 with a .NET 8 SDK, LLVM/Clang 19, LLD 19
and the documented native SDK, use a new directory for the outputs.

```sh
out="$PWD/build/standalone_fixed_checks"
mkdir -p "$PWD/build"
scaffolding/benchmarks/intgine/standalone/check.sh "$out"
```

This compatibility command runs the same entry with `all` by default.
Pass `--platforms` for Jenkins coverage, `--linux` for both Linux targets
or `--native` for the short x64 check.
The full check builds Release C#, optimized Tower executables and a shared
library. It compares 4,921 individual arithmetic results (225 edge pairs
and 1,024 seeded pairs), including signed minima, overflowing quotients,
mixed signs and sub-unit fractions. It compares the complete binary state
with managed C# for 1 body over 7 ticks and 17 over 33. At 1,025 bodies and
40 ticks the CLI emits one hash per tick and the managed/native interop check
still compares all six lanes for every body at every tick.

The same check runs two ticks on either side of a 1 MiB caller-owned state
buffer. At 21,845 bodies the state uses 1,048,560 bytes. At 21,846 it uses
1,048,608. The largest count representable in the input header, 65,535,
uses 3,145,680 bytes. Its third tick targets the last body with impulses
of −128 and +127. C# checks all state words and both guard words. These
sizes describe this ABI's state payload. The private Intgine world's allocator
and its growth policy still require a read grant to measure.

The three-byte header contains the body count (little-endian unsigned 16)
and a mode byte (0 for a per-tick hash or 1 for all words plus the hash).
Each tick is a four-byte record with a little-endian unsigned 16-bit target
and two signed 8-bit impulse values. Z takes the negative sum. The output
visits bodies in creation order and writes position XYZ then velocity XYZ as
little-endian signed 64-bit raw values. The per-tick hash folds these words
using xor and multiplication modulo 2^64. Truncated records and unknown
targets fail.

The check saves a prediction, a correction to tick 17, a deletion and an
insertion, plus two first-tick impulses that converge at the speed limit.
These are clean-state oracles for a retained temporal run. A repair result
requires the actual backend dispatch and reuse records on the edited program.
The `native-check` entry always runs forward.

On pinned main `8105a516`, Fast recorded the one-body two- and three-tick
scenes and accepted stable edits, identical input and undo. The EOF and
sign edits rejected, and the 17-body cold recording reached a Fast history
refusal. See the [Windows WSL qualification](evidence/a27f5d98-fast-wsl/README.md).

On one isolated worker, use the same tested native library and .NET assembly:

```sh
export LD_LIBRARY_PATH="$out${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
dotnet "$out/build/bin/Standalone/release/Standalone.dll" measure 4097 128 9 > "$out/samples.csv"
```

This measures 128 sequential tick calls per sample, alternates the two
implementations, runs two warmups, then checks all final lanes after each
pair. Input generation, initial state, output and comparison are outside
the timer. Tower's interval includes one P/Invoke and pin per tick. CPU and
working set are process measures, and peak working set is cumulative within
the shared process. Allocations count the managed calling thread. Record
SDK/runtime versions, tiering settings, host load and affinity with the raw
samples. The checksum runs alone establish no performance ranking.

The [first isolated measurements](evidence/abdf7d74_wsl/README.md) used a
managed spring loop with the general Int128 fixed-point multiplication.
For the two coefficients in this fixture, multiplying by 1/8 and 1/16 in
Q32.32 is exactly signed integer division of the raw value by 8 and 16,
including signed minimum and negative fractional results. The current C#
loop uses that identity. The math check compares all three lanes to the
general operator for both factors on the edge and seeded values. Use the
source revision recorded with each timing table.

## Standalone worker comparison

Run `workers-check BODY_COUNT` with the tested library on the loader path
to check both implementations at requested widths 1, 2 and 4 against direct
serial C# after initialization and every tick. The check emits the same 128
tick hashes as `generate BODY_COUNT 128 0` followed by the serial executable.
It also sends explicit commands to both sides of each partition boundary and
to the tail. The full standalone check runs all seven sizes from 1 to 65,535.

In `worker_check.tower`, each requested worker count owns an ECS scene
and a persistent work pool. Workers borrow dense-query payloads for disjoint
groups of whole islands. The driver streams commands to all three scenes and
compares every position and velocity lane against the separate serial array
implementation after initialization and each tick. It emits the four-worker
scene's hash or full state for comparison with managed C#. After the last
input it also checks both sides of every partition and the last body, then
joins the pools and releases the scenes.

Run `workers-measure 16385 128 11` for paired timings and final-state hashes
on those same 128 generated commands. The .NET host schedules both arms
with a bounded, synchronous `Parallel.For`. It partitions a globally
initialized scene into disjoint ranges of 16-body islands, including the
last short ring in the final range. Only the range owning the target receives
the original impulse. Every other range uses a valid local index and zero
impulse. Each Tower callback pins its slice for one ordinary native tick ABI
call. The host joins all callbacks before it reads any state. One requested
worker calls the direct serial path. Fewer islands than requested workers
reduce the number of ranges. See the [reproduction and raw CSV](evidence/d7fc183c_wsl/README.md).

### Native ECS worker timings

The ECS scenes keep the requested island partitions. The calling thread
runs every partition for small scenes. At 2,048 bodies per available lane,
the scene can use another lane, up to the requested width. A one-body tail
still receives its command and completes its update. The full standalone
check compares all six state lanes with the serial scene on every tick.

The Linux x64 timing entry and the correctness check both import
`worker_scene.tower`. The timing entry reads 128 generated commands, checks
the final state of every sample, and reports the requested width, elapsed
nanoseconds and final hash. For requested widths two and four, both C# and
Tower time each range callback and count overlapping intervals. At 65,535
bodies and width four, every Tower sample observed four overlapping callbacks.
The median for 128 ticks was 15.11 ms for Tower and 37.34 ms for the managed
spring fixture. All three sweeps favored Tower at every size and width. [Commands and all 66 configurations](evidence/native-ecs-linux-x64/README.md)

## Authoritative edit inputs

The validator writes `revisions.txt`, one input basename per accepted-candidate
request, with a matching `.in` and clean `.out` for each. Use the same checked
`main.tower` and retained session across the list. Two revisions apply opposite
impulses to body 2 on tick 17. The full traces differ, the preceding 16 frames
agree byte for byte, and body 16 retains all six words across the later 17
frames. Inspect the recorded producers and dispatches for this independent
body when qualifying repair. The clean files establish its observable state.

Jenkins runs `check.sh NEW_DIRECTORY --platforms` with the compiler under test.
The [platform matrix](../../../../docs/platform-target-matrix.md#standalone-intgine)
records which checks run under emulation.

## Run the standalone host

From the repository root, `bash scaffolding/benchmarks/intgine/standalone/package.sh NEW_DIRECTORY`
runs the [`package` target](#run-from-the-tower-entry) through the
[shared launcher](check.sh). The [packaging module](package.tower)
writes a relocatable .NET 8 host to `NEW_DIRECTORY/app`. It includes
the Linux x64 shared object, the cross-linked
Windows x64 DLL and two binary inputs. The same managed assembly loads either
library through the three exported fixture ABI functions. The Windows DLL
has no import dependencies. Linking and checking its export table can run
on Linux. Windows execution requires a Windows x64 .NET 8 runtime.

From the extracted directory, use a Linux shell or Windows **cmd.exe** for
binary input and output redirection.

```
dotnet Standalone.dll native-check < 17.in > 17.bin
dotnet Standalone.dll native-check < corrected.in > corrected.bin
```

Both commands compare every body's position and velocity with C# at each
tick and exit on the first mismatch. The complete state traces have the
SHA-256 digests in `outputs.sha256`. Check them with `sha256sum -c outputs.sha256`
on Linux or `Get-FileHash 17.bin,corrected.bin` in PowerShell.
