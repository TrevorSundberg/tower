# Standalone prediction and correction

This independently authored fixture uses 17 bodies and signed 32-bit state
with eight fractional bits. Each stdin byte supplies one signed impulse for the
first body. Its velocity clamps at ±256 raw units. Later bodies have fixed,
independent velocities. Each tick emits every body's little-endian position
and velocity. The C# oracle starts with fresh state for each revision. The
fixture uses a single read of up to 64 commands and targets Linux x64.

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

For the effects fixture the clean native oracle checks stdout and stderr
individually as well as in write order. Input `A` must write one `A` to each
stream. Input `B` must leave stdout empty and write one `B` to stderr.
The raw `.clean.stdout` and `.clean.stderr` files accompany the merged
`.clean` result. The retained runner records stream and occurrence IDs in
the trace.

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
