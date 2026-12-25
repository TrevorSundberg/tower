# Standalone prediction and correction

This independently authored fixture uses 17 bodies and signed 32-bit state
with eight fractional bits. Each stdin byte supplies one signed impulse for the
first body. Its velocity clamps at ±256 raw units. Later bodies have fixed,
independent velocities. Each tick emits every body's little-endian position
and velocity. The C# oracle starts with fresh state for each revision. The
fixture reads until EOF or 64 commands, including commands delivered in
separate writes to stdin. Each body still publishes its own state write so
the temporal runner can track its occurrence across revisions. The Linux
stream regression sends separate packets of one, three and two bytes. It
checks a zero-length request, an exact-capacity read and a short final read
followed by EOF.

From the repository root with Clang and LLVM 19 in PATH, configure and build
the native driver and execution test executable:

```sh
cmake -S . -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 \
  -DLLVM_DIR="$(llvm-config-19 --cmakedir)" \
  -DTOWER_NATIVE=ON -DTOWER_EXECUTION_TESTS=ON \
  -DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake" \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/towerc"
cmake --build "$build" --target towerc tower-execution-tests
bash scaffolding/benchmarks/intgine/prediction/check.sh "$build" "$out" stable
bash scaffolding/benchmarks/intgine/prediction/check.sh "$build" "$new_out" all
```

Set `DOTNET=dotnet.exe` to use the Windows .NET 9 SDK from WSL. Use a fresh
artifact directory per run. `SAMPLES` defaults to five. Stable mode checks
the supported fixed-length cases. All mode separately tries insertion,
deletion, branch changes, effect retirement and a full-capacity read. It
preserves each failure and returns nonzero if any candidate fails.

The harness issues a checked top-level request through the production Graph
and Fast opcode APIs and accepts only candidates that match clean output.
Each CSV row describes an accepted revision. The timers cover begin, dispatch,
prepare and publication. Oracle validation and trace serialization are outside
the revision timer. Process timings include compiler and harness startup.
`index_bytes` measures retained opcode index capacity. Process peak RSS also
includes code, compiler state, scratch and other allocations.

Trace revisions are zero-based. A dispatch receipt includes the occurrence
ID, kind and global source offsets. A write receipt includes previous and
current occurrence ID, stream, byte offset and length followed by the number
of differing lanes in that write. An absent write has occurrence ID zero.
The raw results preserve the diagnostic and its source offset for rejected
candidates.

## Run the three guests from Tower

The [Tower entry](project.tower) builds and checks the scene, boundary
and effects guests without CMake or .NET. Run it from the repository root
on Linux x64 with Clang 19, the Debian ARM64 cross sysroot and QEMU user
installed. Use a dedicated output directory. Each invocation rebuilds
the selected guests and replaces their outputs.

```sh
export TOWERC="$PWD/bootstrap/linux-x64/towerc"
export TOWER_PROJECT_DIR="$PWD/scaffolding/benchmarks/intgine/prediction"
out=$(mktemp -d)
"$TOWERC" "$TOWER_PROJECT_DIR/project.tower" --cc clang-19 -o "$out/project"
(cd "$out" && TOWER_PROJECT_TARGET=check ./project)
```

Select `TOWER_PROJECT_TARGET=native` for Linux x64 alone. The default
`check` target also runs Linux ARM64 under QEMU. ARM64 files use an
`arm64-` prefix. Compare each command stream (`.in`), reference (`.ref`)
and capture (`.clean`) as binary data.

* [scene.tower](scene.tower) emits 17 position and velocity pairs per
  tick. The entry checks every byte against known first-body velocities
  and constant speeds for the other bodies. The seven inputs cover the
  initial prediction, correction, repeated correction, equal saturation
  with different commands, undo, a seven-tick prefix and 64 ticks.
  The .NET harness replaces the scene references with the independent
  C# outputs and compares those against the same captures before timing.
* [boundary.tower](boundary.tower) caps the first byte at 16. Both
  `20,42` and `21,42` become `16,42`. Both `8,42` and `8` pass through
  unchanged. These checks and the scene checks require stdout.

## Check effect order and destinations

[effects.tower](effects.tower) uses three one-byte commands.

| Input | stdout | stderr | Merged in write order |
| --- | --- | --- | --- |
| `A` | `A` | `A` | `AA` |
| `B` | empty | `B` | `B` |
| `a` | `A` | `a` | `Aa` |

Each case runs twice. One run captures both writes through the same open
file, so reversing the writes for `a` produces `aA` and fails. The other
keeps the streams separate, so writing both bytes to stdout also fails.
Compare the `.clean`, `.clean.stdout` and `.clean.stderr` files in the output
directory.

For retained edits, set `TOWER_PREDICTION_RUNNER` to the absolute path of
the matching `tower-execution-tests` executable. Keep the fixture in its
source tree so the runner can resolve the scaffolding modules. Both Jenkins
and `check.sh` supply this runner. The `graph-effects` and `fast-effects`
modes apply `A → a → a → B → a → A` in one request per backend. They check
merged bytes and the stream, offset and one-byte length of each write
before publication. The repeated input must dispatch no guest operations
and change no writes. See `graph-effects.trace` and `fast-effects.trace`.

Keep the uppercase output in a local byte. The interpreter allocates
a string literal on its first use. In this small guest, even a one-byte
literal grows the interpreter buffer from 4 to 8 MiB and copies the first
4 MiB. The [paired measurements](../../../../docs/temporal-opcode-research-journal.md#avoid-heap-growth-in-the-prediction-effects-probe)
include the cost of the extra local in the opcode index.

The older measurements below predate the lowercase probe and used a
different guest instruction sequence.

## Measured results

Five serial samples on a Core Ultra 9 285K under WSL. The [revision CSV](revisions.csv),
[process CSV](process.csv), [repair trace](repair_trace.txt), and
[diagnostics and hashes](diagnostics.txt) identify the measured checkout.

| Eight-tick scene | Graph | Fast |
| --- | ---: | ---: |
| Initial recording, median | 8.53 ms | 7.38 ms |
| Mid-history correction, median | 375 µs | 362 µs |
| Identical input, median | 4.5 µs | 4.1 µs |
| Clamp-equivalent edit, median | 302 µs | 304 µs |
| Correction guest dispatches / reused | 130 / 31,096 | 129 / 24,657 |
| Correction recorder dispatches | 41 | 49 |
| Later independent body dispatches, initial / correction | 1,408 / 0 | 1,024 / 0 |
| Retained index bytes | 13,673,280 | 14,295,872 |

The clamp-equivalent edit changed one input byte and dispatched 20 Graph
or 19 Fast guest opcodes, with zero changed writes. A correction changed
five effect writes. Clean Tower and C# matched on every scene input,
including the shortened input. The clean executable finished below GNU
time's 10 ms resolution and peaked at 1,152 KiB RSS in these samples.
The [in-process comparison](evidence/06f23288/README.md) measures fresh
Graph and Fast at microsecond resolution on the same eight- and 64-tick
inputs as retained repair.
At 64 ticks the retained index reached 109,093,696 bytes on Graph and
114,074,432 bytes on Fast, with approximately 180 MiB process peak RSS
in the first sample. This exercised input capacity, with occurrence
history still below its limit.

In the historical run above, both opcode backends rejected insertion and deletion at the tick loop
with `Temporal repair requires a new control path`. The two-byte fixture
reproduces the read-count control change without the scene. In the
one-byte effect fixture, Graph retired the stdout write at previous
range [0, 1) and retained the stderr occurrence as it shifted to the
same range. Fast rejected the control change. The test does not measure
LLVM temporal recording, history-limit saturation, or worker overlap.

On pinned main `8105a516`, Fast accepted the effects retirement and
boundary flip, including identical input and undo. The eight-tick prediction
loop still rejected EOF insertion and deletion. See the
[Windows WSL dispatch and effect evidence](evidence/a27f5d98-fast-wsl/README.md).

On Linux x64 the Fast backend also accepts inserting an eighth tick into
the seven-tick scene. The inserted tick enters the inner loop over the 16
other bodies. Fast reused 21,622 guest operations, dispatched 3,164 and
published 17 new body writes. Submitting identical input dispatched zero
guest operations. Undo retired all 17 writes. The repaired output matched
the fresh C# output on insertion, undo and reinsertion. Both backends passed
all eight fixture cases in five repetitions.

## Native forward prediction

`scene_body.tower` provides `prediction_scene_write_states` for native callers
with a reusable output buffer. Supply one signed command byte per tick and
space for 17 aligned `BodyState` values per tick. Input and output occupy
disjoint spans. Each output row contains a position and velocity in body order.
The empty request accepts null spans. An invalid request returns false before
writing. The stream entry uses the same velocity and position arithmetic and
records its individual writes for temporal execution.

On Linux x64 at Tower base `d72520b21`, the native buffer and managed C#
prediction fixture produced identical bytes at 0, 1, 2, 3, 7, 8, 63 and 64
ticks. Command byte `i` was `(128 + 37 * i) % 256`. The native suite checks
the managed CRC for each complete output, both guard states, and rejection of
short, null and oversized requests. At eight ticks the measured median was
16.69 ns for Tower and 164.43 ns for C#. At 64 ticks it was 141.95 ns and
1,651.21 ns. These times cover fresh forward simulation into preallocated
memory. Stream publication and retained input repair have separate measurements.

Both programs ran alone on logical CPU 8 of a Core i7-12700KF. The .NET 9
Release run disabled tiered compilation. Each of eight fresh processes per
implementation and length ran two warmups and seven measured batches of 128
simulations. Length and launch order rotated. Each harness checked every
output against the managed fixture outside the timer. The raw clocks and
frequency are in [samples.tsv](evidence/native-buffer-linux-x64/samples.tsv).
The pooled medians are in [medians.tsv](evidence/native-buffer-linux-x64/medians.tsv).

To compare a generated input and its reference from `Prediction.dll`, build
`buffer_measure.tower` with the Linux x64 target and Clang 19. Run it with
`PREDICTION_INPUT` and `PREDICTION_REFERENCE` set to those file paths. Pass the
same paths to the managed fixture with `--measure INPUT REFERENCE`.
