# Indexed counter updates

This independently written fixture counts occurrences of six integer IDs. Repeated IDs make later updates depend on earlier ones. The private comparison uses the original Intgine fixed-array indexer as the C# reference and checks every counter. A sum alone would accept a kernel that credits every update to the same bucket.

`histogram_six` accepts an input pointer and signed count, then a destination pointer and its capacity in elements. The caller supplies storage for both ranges. Success returns 1 and publishes all six counters. An invalid bucket or rejected extent returns 0 before writing the destination. A null input is valid for the empty stream. The destination can overlap the input because all reads complete before publication.

With a million values from the original seeded .NET workload, the expected counts in ID order are 166801, 167264, 166452, 166848, 166581 and 166054. Empty input, one item, a repeated ID, a tail, rejected indices and a short destination also matched the independent managed comparison. The Tower regression additionally covers overlapping ranges, null pointers and a negative count. A control that credited every update to bucket zero failed the regression.

Run the public functional regression from the Tower checkout using an empty output directory. Set `out` to that directory.

```sh
export TOWER_ROOT="$(git rev-parse --show-toplevel)"
sc="$TOWER_ROOT/scaffolding"
src="$sc/benchmarks/intgine/indexed_updates"
tc=("$TOWER_ROOT/bootstrap/linux-x64/towerc" --target x86_64-pc-linux-gnu --jobs 1
    --cc clang-19 --bedrock "$sc/bedrock.tower" --foundation "$sc/foundation.tower")
"${tc[@]}" --library "$src/histogram.tower" --emit object --optimized-ir "$out/indexed.ll" -o "$out/indexed.o"
"${tc[@]}" "$src/check.tower" --emit object -o "$out/check.o"
clang-19 -O2 -c "$TOWER_ROOT/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll" -o "$out/runtime.o"
clang-19 -rdynamic "$out/check.o" "$out/indexed.o" "$out/runtime.o" -lm -ldl -pthread -o "$out/check"
"$out/check"
```

The ordinary optimized Windows x64 object tests the index and executes an indexed 32-bit increment. Multiple inputs can select the same destination. Cross-compilation also produced x86, ARMv7 and ARM64 objects. The Linux x64 private run established functional equivalence with the original managed indexer. Original Burst timing and code generation for this workload still require the detached Unity run.
