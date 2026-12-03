# Standalone spring measurement on Windows x64 with WSL2

Assignment abdf7d74-5c58-40ea-847e-557a4eea118f measured the public fixture
at `abdf7d745c58f0ea847e557a4eea118fb6cbb500` on 2026-12-03 UTC. The
fixture is an independently authored fixed-point spring workload. These
measurements cover forward serial ticks through the managed and Tower ABI
paths. Unity, private Intgine, and temporal repair were outside this run.

Ubuntu 24.04.3, WSL2 kernel 6.6.87.2, Intel Core Ultra 9 285K, 24 guest
logical CPUs, affinity limited to guest CPU 2 for the entire .NET process.
The run was sequential on the assigned executor with no concurrent benchmark
started by this assignment. WSL load averages before the run were
0.27/0.27/0.14 and Windows reported 8% CPU load. Guest affinity was enforced
with taskset. Host-level core reservation and idle residency were unverified.

.NET SDK 8.0.408, runtime 8.0.15, Release, tiered compilation and tiered PGO
disabled. The SDK archive matched the published Linux x64 SHA-512
`a9a1e54d10a37f91e1bd9b2e9e8ce6ed31917559898e4d6d36296bd5324f67cc7a13a9106703003cbebc5a7ee50188747ba816f5d828c0cb3a4a9f9920ebac4a`.
Tower used the checkout's Linux x64 bootstrap (SHA-256
`fd5d62e608a20b2ac3dc9980312bbe87d21e8c597eabba2ab96b943b2fae298c`),
default native optimization, Clang and LLVM 19.1.1, and LLD 19.

The frozen `check.sh` passed all arithmetic and state comparisons and all
three SHA-256 checks. Measure mode ran two warmup pairs and 11 timed pairs
per size, alternating arm order. It compared all six final-state words
per body and verified the native guard words after every pair. Each timed
interval excludes initialization, verification, console output and warmup.
Tower timing includes one pin and P/Invoke per tick. Warmup and interop
costs were unmeasured in isolation. The workloads have no simulation
workers. The shared runtime process can have background threads.

| Bodies | Ticks | .NET wall µs min / median / max | Tower wall µs min / median / max | .NET / Tower median CPU ms |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 128 | 4.384 / 4.868 / 5.659 | 1.221 / 1.312 / 1.730 | 0 / 0 |
| 17 | 128 | 84.316 / 89.298 / 94.760 | 6.137 / 6.213 / 7.018 | 0 / 0 |
| 4,097 | 128 | 23,572.568 / 23,808.325 / 23,903.924 | 1,476.099 / 1,536.037 / 1,697.864 | 20 / 0 |
| 16,385 | 128 | 95,495.014 / 96,108.364 / 96,240.238 | 6,556.175 / 6,961.576 / 7,348.303 | 100 / 10 |
| 1 | 65,536 | 2,538.769 / 2,570.817 / 2,632.164 | 550.831 / 565.327 / 663.896 | 0 / 0 |
| 17 | 8,192 | 5,753.931 / 5,816.770 / 5,896.461 | 389.171 / 445.716 / 479.938 | 10 / 0 |

Linux process CPU counters resolved to 10 ms, so zero samples are below
resolution. Timed managed calling-thread allocation was zero in all rows.
At 16,385 bodies the median sampled working set was 33,280,000 bytes for
both intervals, and the highest observed peak was 34,852,864 bytes.
Working set and peak are shared-process figures, with both implementations
and the runtime live. The CSVs retain the sampled process working set
after each timed interval. Per-arm retained heap and peak are unmeasured.

Tower led in every measured configuration, so the conditional Tower
optimization experiment did not apply. The native hot tick inlined the
fixed-point helpers, reduced the spring and drag factors to shifts with
sign handling, and used two-lane integer operations within a body. The
separate .NET x64 JIT disassembly probe showed six calls to generic
`Fixed64.op_Multiply` in `Scene.Advance`. Those code-generation differences
can help explain the result. The data does not isolate their individual
costs or establish a general language speed ratio.

## Reproduce

Run from the repository root in a detached checkout of the frozen revision
using the verified SDK on PATH. Choose an idle executor and identify the
guest CPU used for affinity.

```bash
git switch --detach abdf7d745c58f0ea847e557a4eea118fb6cbb500
export DOTNET="$(command -v dotnet)" DOTNET_TieredCompilation=0 DOTNET_TieredPGO=0
work=$(mktemp -d)
out="$work/baseline"
case_dir=scaffolding/benchmarks/intgine/standalone
bash "$case_dir/check.sh" "$out"
export LD_LIBRARY_PATH="$out"
dll="$out/build/bin/Standalone/release/Standalone.dll"
for spec in '1 128' '17 128' '4097 128' '16385 128' '1 65536' '17 8192'; do
    read -r bodies ticks <<< "$spec"
    taskset -c 2 "$DOTNET" "$dll" measure "$bodies" "$ticks" 11 > "$work/baseline-$bodies-$ticks.csv"
done

mkdir "$work/codegen"
cdg="$work/codegen"
bootstrap/linux-x64/towerc "$case_dir/scene_abi.tower" \
    --target aarch64-unknown-linux-gnu --cc clang-19 --library --emit object \
    --raw-ir "$cdg/arm64.raw.ll" --optimized-ir "$cdg/arm64.opt.ll" -o "$cdg/arm64.o"
llvm-objdump-19 -d --no-show-raw-insn "$out/scene.o" > "$cdg/x86-64.asm"
llvm-objdump-19 -d --no-show-raw-insn "$cdg/arm64.o" > "$cdg/arm64.asm"
cp "$out/scene.raw.ll" "$out/scene.opt.ll" "$cdg/"
for target in x86-64 arm64; do
    ir="$cdg/scene.raw.ll"
    if [[ $target == arm64 ]]; then ir="$cdg/arm64.raw.ll"; fi
    opt-19 -passes='default<O3>' -pass-remarks='loop-vectorize|slp-vectorizer' \
        -pass-remarks-missed='loop-vectorize|slp-vectorizer' \
        -pass-remarks-analysis='loop-vectorize|slp-vectorizer' \
        -disable-output "$ir" > "$cdg/$target.opt19.log" 2>&1
done
COMPlus_JitDisasm='*Advance*' COMPlus_JitStdOutFile="$cdg/dotnet-x86-64.asm" \
    taskset -c 2 "$DOTNET" "$dll" measure 17 128 1 > "$work/jit-probe.csv"
```

The native x86-64 target was `x86_64-pc-linux-gnu`. ARM64 files were
cross-compiled for `aarch64-unknown-linux-gnu`, with no ARM timing.
Standalone opt-19 diagnostic replays report SLP store vectorization on
both targets and missed loop-vectorization opportunities. These diagnostics
come from the replay pass pipeline. The disassemblies come from the
objects that Tower actually emitted. [Artifact hashes](artifact-sha256.txt)
index the raw and optimized IR, assembly, remarks and binaries retained
on the assigned executor under
`/home/trevor/tower-intgine-abdf7d74.Um5wxF31`.
