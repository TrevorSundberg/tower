# Mesh index rebasing

This independently written comparison isolates the index step of Unity Technologies' MIT-licensed mesh combining example, pinned at e82668f26fbf615d3ee4b1a5941c8fe167d3d485. A mesh has its own vertex start and output index slice. The sample chooses the input index width at the mesh boundary. It also transforms positions and normals and combines bounds. This fixture covers the integer index step. [Unity job](https://github.com/Unity-Technologies/MeshApiExamples/blob/e82668f26fbf615d3ee4b1a5941c8fe167d3d485/Assets/CreateMeshFromAllSceneMeshes/CreateMeshFromWholeScene.cs) · [Upstream license](https://github.com/Unity-Technologies/MeshApiExamples/blob/e82668f26fbf615d3ee4b1a5941c8fe167d3d485/LICENSE)

Both entry points widen valid mesh-local indices into the caller's 32-bit output slice and add the mesh's vertex start. The caller owns live input and output arrays of the declared extents. The fixture rejects overlapping slices, negative counts, short outputs, local indices outside the mesh, and sums above the largest 32-bit unsigned index. Empty slices may be null. A failed request returns zero and publishes no output. One serial call processes one mesh. Different meshes can have different input widths and disjoint output slices.

Run from Tower's root with an empty output directory in `out`.

```sh
export TOWER_ROOT="$PWD"
s="$PWD/scaffolding"
g="$s/benchmarks/intgine/mesh_indices"
tc=("$PWD/bootstrap/linux-x64/towerc" --jobs 1 --cc clang-19 --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower")
"${tc[@]}" --target x86_64-pc-linux-gnu --library "$g/rebase.tower" --emit object --raw-ir "$out/raw.ll" --optimized-ir "$out/opt.ll" -o "$out/kernel.o"
"${tc[@]}" --target x86_64-pc-linux-gnu "$g/check.tower" --emit object -o "$out/check.o"
clang-19 -O2 -c "$PWD/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll" -o "$out/runtime.o"
clang-19 -rdynamic "$out/check.o" "$out/kernel.o" "$out/runtime.o" -lm -ldl -pthread -o "$out/check"
"$out/check"
```

The C# oracle and the ordinary optimized Tower functions matched for both input widths at counts 0, 1, 3, 7, 8, 9, 15, 16, 17, 35, 1,025 and 65,537 on Linux x64. The comparison resets a 32-bit LCG to seed 2287 for each count, multiplies by 1664525, and adds 1013904223 modulo 2³². The 16-bit input takes the high 16 bits and the wide input takes the low 21 bits. Each successful output adds 65539 and has guard words 41 and 43. Each row uses SHA-256 of the complete little-endian output including guards. The 24 LF-terminated CSV rows have SHA-256 26f95a360e250603f9b3ae7cb41e3368edbf19726b79b882d7b4126205676fa6.

Ordinary optimized x64 emitted four-lane integer maximum reductions in LLVM IR and packed adds in the final native object. The ARM64 cross-generated object contains widening vector adds. The fixture has no SIMD-specific source or threading annotations. Linux x64 was the executing target for this functional comparison.

The public Unity Editor run on the Windows x64 Core Ultra 9 285K passed all 24 checksum rows and returned 352 timed observations. At 65,537 indices the median Tower/Burst times were 14.4/7.6 µs for 16-bit input and 15.1/8.2 µs for 32-bit input. Tower had the lower median at the tested counts through nine. The worker identified AVX2 in the loaded Burst JIT image. The ordinary Tower x64 object used baseline SSE2. Passing the same raw Tower IR to Clang 19 with `-march=x86-64-v3 -O2` yielded eight-lane loads. The subsequent same-host measurements are described below.

## CPU selection and range validation

In four fresh Editors on the same Windows 285K, Clang O2 reoptimizations of
the original Tower IR used baseline x64, x86-64-v3, v3 and baseline x64 in
that order. All four matched 24 known checksum rows. On 65,537 indices the
two v3 runs took 7.6 and 7.7 µs for u16 and 8.2 and 8.2 µs for u32.
Burst took 7.5 and 7.7 µs for u16 and 8.3 µs in both u32 runs. Sampling
resolution was 0.1 µs per call at that size. The release driver emits generic
x64 for this target.

The updated kernel scans the largest index only when some value of the input
type could violate a bound. For u16, at least 65,536 vertices and a base no
larger than 4,294,901,760 make every input value valid. The input and output
ranges must still be disjoint. The 32-bit entry must inspect its input. Its
688 instruction bytes were identical to those in the original Windows plugin.

The same source change ran in both ordinary release Tower and native Burst.
At 65,537 u16 indices both updated launches measured 5.5 µs per call in
both languages. The two original launches took 14.4–14.5 µs for Tower and
7.6–7.8 µs for Burst. The updated u32 measurements were 15.1–15.2 µs for
Tower and 8.2–8.3 µs for Burst. The 1,025-element wide Tower case varied
between 215.87 and 649.21 ns across updated launches. Host utilization was
sampled across entire Editor lifetimes. Per-call processor class was unknown.
All 1,408 timed batches reported zero caller-thread managed allocations.
The original benchmark sources and the two post-change fixtures stay
separately reproducible in the manager evidence.

The [range check](range_edges.tower) exercises every lane on both sides of
the 8-, 32- and 64-index boundaries. Each of 2,496 calls verifies immutable
inputs, guards and every output, including that rejected writes publish
zero elements. The same Tower driver called the detached managed C# reference.
Weakening either boundary or writing back through the input failed the check.
Both widths also passed the address-sanitized native run with leak detection.

Using the experimental CPU profile directly through Tower's LLVM target
machine reproduced the generic release DLL. Two Windows v3 runs on the
original scanning source returned u16 medians of 7.6 and 7.6 µs versus
Burst at 7.5 and 7.8 µs for 65,537 indices. For u32, Tower measured 8.3
and 9.1 µs versus 8.4 and 8.6 µs for Burst. The slower Tower u32 launch
had a 0.6 µs median absolute deviation. Each Editor passed the native
sentinel and all 24 checksums. These experimental CPU runs used different
binaries from the Clang controls.

## Regular and irregular vertex limits

The comparison kernel now reduces the input with bitwise OR for a contiguous
low-bit limit. For any other limit it tests each unsigned index and reduces
the out-of-range predicates. In both paths a rejected slice leaves the whole
destination intact. The branch that bypasses scanning a provably valid input
type still applies to narrow indices.

Two fresh Unity 6000.3.10f1 processes on the Core Ultra 9 285K compared the
same revised algorithm in ordinary release Tower and Burst 1.8.25 with safety
checks enabled. Both checked all 24 reference hashes. At 65,537 u32 indices
with the irregular limit, Tower measured 9.4 µs in each launch and Burst
10.9 and 10.8 µs. With the earlier maximum-reduction algorithm the same
fixture measured 15.1 and 15.2 µs for Tower and 8.2 and 8.3 µs for Burst.
The contiguous-control medians with the new versions were 8.6 and 8.5 µs
for Tower and 8.4 and 8.3 µs for Burst. The largest u16 medians tied at
5.5 µs across both bounds. Native ARM and isolated per-kernel memory remain
unmeasured. The manager retained the hash-verified CSVs, optimized IR and
assembly under comparison receipts 86307d54 and 952f7062.
