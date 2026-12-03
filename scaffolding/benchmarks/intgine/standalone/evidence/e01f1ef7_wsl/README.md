# Exact reciprocal spring factors on Windows WSL2

Assignment `e01f1ef7-2c90-4f6a-85db-799f919a6ca3` remeasured the public,
independently authored standalone spring fixture. The frozen sources were
`abdf7d745c58f0ea847e557a4eea118fb6cbb500` (old) and
`e01f1ef72c906f6a05db799f919a6ca33e9e3c98` (revised).
The earlier WSL evidence was published at
`2d3ecd9f79f8a1d594fc4226cbe9aee020c7d7f3`. The previous native binary
hashes matched this run. Both managed DLLs were rebuilt from the frozen
sources in separate trees, using the installed SDK from the earlier run.
The rebuilt old DLL has a different hash from the prior receipt, so the
historical timing is included only as context. See [prior evidence](../abdf7d74_wsl/README.md).

The executor was the Intel Core Ultra 9 285K Windows x64 host with WSL2
kernel 6.6.87.2 and 24 guest logical CPUs. All timed processes ran sequentially
with affinity to guest CPU 2. Windows reported 0% CPU load just before the
measurement launch. The first WSL load averages were 0.49/0.24/0.10.
Host core reservation and idle residency were unverified. Both builds used
.NET SDK 8.0.408, runtime 8.0.15, Release, LLVM/Clang 19.1.1, LLD 19, and
the identical pinned Tower Linux x64 bootstrap and native target
`x86_64-pc-linux-gnu`. See [runtime hashes](runtime-sha256.txt) and
[artifact hashes](artifact-sha256.txt).

Both complete frozen checks passed. The revised check validated 6,234
optimized-vs-Int128 lanes, ABI guards, 1 MiB boundary cases, the 65,535-body
case, and the edited-input clean-run oracles. Independently, each timed
workload's generated input matched between revisions. Both managed builds
verified Tower's raw state at every tick via the native ABI. Their full
raw state streams, including each tick hash, were byte-identical to the
Tower executable's stream. In the timing CSVs the workload and arm keys
agree across revisions. Timing and process-counter fields are measurements.
See [raw state and input hashes](raw.sha256), [old check](old-check.log),
and [revised check](new-check.log).

## Tiered compilation and tiered PGO disabled

Each timed batch used the existing harness's two warmup pairs and 11
verified timed pairs. The harness alternates managed-first and Tower-first
order within each process. Processes for the two revisions ran back to back
with alternating revision order across workloads. The large case was
repeated with opposite revision order several seconds later. Intervals
exclude initial state creation, verification and output. The Tower arm
includes one P/Invoke per tick. The simulation is serial. See [batch order](order.txt).

Wall time in microseconds, min / median / max. CPU medians in milliseconds
are ordered old managed / revised managed / old Tower / revised Tower.
Process CPU counters have 10 ms resolution.

| Bodies × ticks | Old managed | Revised managed | Old Tower | Revised Tower | CPU medians |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 × 128 | 4.446 / 5.007 / 8.995 | 3.072 / 3.292 / 4.001 | 1.224 / 1.326 / 1.472 | 1.203 / 1.272 / 1.669 | 0 / 0 / 0 / 0 |
| 17 × 128 | 87.102 / 88.154 / 94.222 | 30.054 / 34.254 / 42.656 | 6.130 / 6.178 / 21.877 | 6.106 / 6.182 / 7.979 | 0 / 0 / 0 / 0 |
| 4,097 × 128 | 23,438 / 23,791 / 23,916 | 7,002 / 7,130 / 7,257 | 1,469 / 1,499 / 1,609 | 1,470 / 1,486 / 1,687 | 20 / 10 / 0 / 0 |
| 16,385 × 128 | 94,106 / 95,075 / 95,363 | 28,892 / 29,027 / 30,811 | 6,170 / 6,195 / 6,232 | 6,128 / 6,181 / 6,590 | 100 / 30 / 10 / 10 |
| 1 × 65,536 | 2,510 / 2,568 / 2,627 | 1,685 / 1,742 / 1,812 | 548 / 558 / 611 | 545 / 557 / 766 | 0 / 0 / 0 / 0 |
| 17 × 8,192 | 5,556 / 5,666 / 5,746 | 2,007 / 2,116 / 2,181 | 385 / 393 / 424 | 386 / 394 / 442 | 0 / 0 / 0 / 0 |
| 16,385 × 128 repeat | 94,690 / 95,959 / 96,472 | 29,226 / 29,497 / 29,709 | 6,688 / 6,953 / 7,133 | 6,434 / 6,777 / 7,420 | 100 / 30 / 10 / 10 |

The managed median improved in every workload, from 1.47× to 3.34×.
For the largest case the improvement was 3.28× initially and 3.25×
in the repeat. Tower's median rose between batches by 12.2% with the old
host and 9.6% with the revised host despite byte-identical native artifacts.
That shift limits fine-grained timing comparisons. Small Tower median
changes across revisions stayed within the corresponding observed ranges.

Timed calling-thread allocation was zero in all non-tiered intervals.
At 16,385 bodies initial old/revised median process RSS was
32,886,784/32,890,880 bytes for either arm. Maximum sampled process
peaks were 34,459,648/34,463,744 bytes. Repeat medians were
33,083,392/32,890,880 bytes and peaks were 34,656,256/34,463,744 bytes.
Each process hosts both implementations and the managed runtime.

## Default .NET tier policy

Default-tier runs ran after the non-tiered matrix. Each process did the same
two built-in warmup pairs followed by 51 verified pairs at 16,385 × 128.
The table summarizes the last 11 pairs. Separate disassembly probes at the
same workload and sample count captured dynamic PGO Tier1-OSR in both
variants and a full Tier1 entry in the old variant. The revised probe only
showed optimized OSR entries for the hot scene method. The timings describe
late samples under the default policy.

| Arm | Old wall ms min / median / max | Revised wall ms min / median / max | Old / revised median CPU ms |
| --- | ---: | ---: | ---: |
| Managed | 69.423 / 69.788 / 90.407 | 17.531 / 17.749 / 17.915 | 70 / 20 |
| Tower | 6.161 / 6.399 / 7.291 | 6.193 / 6.360 / 7.204 | 10 / 0 |

Default tiering improved the revised managed late-sample median versus
non-tiered, with higher shared-process RSS and nonzero timed calling-thread
allocation in both arms. Late old/revised median RSS was
41,156,608/40,124,416 bytes in either arm and sampled peak was
41,955,328/40,140,800 bytes. Maximum per-interval calling-thread allocation
was 7,240/7,216 bytes in the managed arm and 7,240/7,488 in the Tower arm.
The counters do not identify allocation sites or separate retained heap by arm.

The x64 FullOpts JIT listing replaces six generic multiply calls in the
old managed `Scene.Advance` with three shifts by three and three by four.
Each quotient adds 7 or 15 for negative raw values before the arithmetic
shift, preserving truncation toward zero. See [JIT excerpts](jit-excerpt.txt).
The full probes, binary state streams and build files are retained under
`/home/trevor/tower-intgine-e01f1ef7.peZgv1sS` on the assigned executor.

## Reproduce

From the Tower checkout in WSL, with the pinned SDK and LLVM tools installed:

```bash
export DOTNET="$HOME/.local/tower-dotnet-8.0.408/dotnet"
export DOTNET_TieredCompilation=0 DOTNET_TieredPGO=0
work=$(mktemp -d)
case_dir=scaffolding/benchmarks/intgine/standalone
dll=build/bin/Standalone/release/Standalone.dll
for spec in 'old abdf7d745c58f0ea847e557a4eea118fb6cbb500' \
            'new e01f1ef72c906f6a05db799f919a6ca33e9e3c98'; do
    read -r arm rev <<< "$spec"
    mkdir "$work/$arm-src"
    git archive "$rev" | tar -x -C "$work/$arm-src"
    (cd "$work/$arm-src" && bash "$case_dir/check.sh" "$work/$arm")
done
cd "$work"
measure() {
    local arm=$1 tag=$2 bodies=$3 ticks=$4 samples=$5
    LD_LIBRARY_PATH="$work/$arm" taskset -c 2 "$DOTNET" \
        "$arm/$dll" measure "$bodies" "$ticks" "$samples" > "$tag-$arm-$bodies-$ticks.csv"
}
for spec in '1 128 old new' '17 128 new old' '4097 128 old new' \
            '16385 128 new old' '1 65536 old new' '17 8192 new old'; do
    read -r bodies ticks first second <<< "$spec"
    measure "$first" non-tiered "$bodies" "$ticks" 11
    measure "$second" non-tiered "$bodies" "$ticks" 11
done
measure old drift 16385 128 11
measure new drift 16385 128 11
unset DOTNET_TieredCompilation DOTNET_TieredPGO
measure new default 16385 128 51
measure old default 16385 128 51
for arm in old new; do
    COMPlus_JitDisasm='*Advance*' COMPlus_JitStdOutFile="$work/$arm-default.asm" \
        measure "$arm" probe 16385 128 51
    DOTNET_TieredCompilation=0 DOTNET_TieredPGO=0 COMPlus_JitDisasm='*Advance*' \
        COMPlus_JitStdOutFile="$work/$arm-non-tiered.asm" measure "$arm" probe 17 128 1
done
mkdir raw
for spec in '1 128' '17 128' '4097 128' '16385 128' '1 65536' '17 8192'; do
    read -r bodies ticks <<< "$spec"
    stem="raw/$bodies-$ticks"
    for arm in old new; do
        "$DOTNET" "$arm/$dll" generate "$bodies" "$ticks" 1 > "$stem.$arm.in"
        LD_LIBRARY_PATH="$work/$arm" "$DOTNET" "$arm/$dll" native-check \
            < "$stem.$arm.in" > "$stem.$arm.managed"
    done
    cmp "$stem.old.in" "$stem.new.in"
    cmp "$stem.old.managed" "$stem.new.managed"
    new/scene < "$stem.old.in" > "$stem.tower"
    cmp "$stem.new.managed" "$stem.tower"
done
sha256sum raw/*
```

This evidence covers serial forward ticks of the public fixture. Temporal
repair, Unity and private Intgine workloads are outside its scope.
