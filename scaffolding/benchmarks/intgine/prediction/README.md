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
