# Native ECS spring timings on Linux x64

This run compares the repository's managed spring fixture with a native
Tower process that owns its ECS store, range descriptors and work pool.
Both consumed the same generated 128-command input per size. Each native
sample compared every position and velocity with the serial array oracle
after timing. All 2,178 final hashes matched the managed results.

The previous implementation dispatched every available range. At 17 bodies
the two ranges contained 16 bodies and one body. Over 128 ticks the native
two-worker median was 0.354 ms and the managed median was 0.239 ms.
In a sweep from 17 through 65,535 bodies, the native single lane was faster
than dispatching multiple lanes through 2,048 bodies. At 4,097 bodies,
two lanes first beat one. The scene now budgets 2,048 bodies per lane and
keeps the original partitions within each tick.

The 22 sizes each ran at requested widths of one, two and four. We ran the
size sweep three times, ascending, descending, then ascending starting at 512
and wrapping to one. Each round used fresh processes. Across the 33 samples
per configuration, all 66 native medians beat managed C# by factors of
1.43 to 14.21. Each of the three rounds also favored Tower in all 66 cases.
An earlier run on the preceding compiler revision lost the first one-body
process pair at each width. These comparisons measure 128 ticks after scene construction.
They exclude final validation and teardown. Both implementations timed two
clock reads per range and overlap accounting at requested widths two and four.
Width one ran without an observer in both. The managed measurements select
the C# arm of a host that also exercises a native DLL.

At 17 bodies and width two the median was 0.0171 ms for Tower and 0.2437 ms
for C#. At 65,535 bodies and width four it was 15.11 ms for Tower and
37.34 ms for C#. At this largest size /usr/bin/time recorded whole-process
peak RSS of 27,876–27,972 KiB for Tower and 53,488–54,620 KiB for the .NET host.

The host was a Core i7-12700KF running x86-64 Linux. Both processes used
logical CPUs 0, 2, 4 and 6, one per physical core. The .NET 8.0.408 SDK ran
the Release fixture on CoreCLR 8.0.15 with tiered compilation disabled.
The Linux Tower bootstrap on base `adf942e9a` had SHA-256
`f60557c1ee8be0b5d8396303f856d911a967837f00eb62bbf07e0a21f60533c5`.
It used Clang 19.1.7 and the Linux GNU x64 target. Each process ran two warmups
and 11 samples per width, rotating the order of widths. Native and managed
process launches were adjacent for each body count. Their order alternated
between sizes, and the second round reversed the starting order. Width is
a maximum. The summary records the minimum observed peak callback count
and median number of overlapping ticks across all 33 native samples.
The sample table retains each individual result, round and state hash.

[Median tick-loop times and overlap](timings.tsv) · [Individual samples](samples.tsv)

## Reproduction

Run the full standalone check from the root of a clean Linux checkout.
Choose a new, absolute output directory for `out` and set `DOTNET` to a
.NET 8 executable. The commands below reproduce one size.

```sh
bash scaffolding/benchmarks/intgine/standalone/check.sh "$out" --all
bootstrap/linux-x64/towerc scaffolding/benchmarks/intgine/standalone/worker_measure.tower \
  --target x86_64-pc-linux-gnu --cc clang-19 --jobs 1 -o "$out/worker-measure"
export DOTNET_TieredCompilation=0 LD_LIBRARY_PATH="$out"
app="$out/build/bin/Standalone/release/Standalone.dll"
"$DOTNET" "$app" generate 65535 128 0 >"$out/commands.in"
taskset -c 0,2,4,6 "$DOTNET" "$app" workers-measure 65535 128 11 >"$out/managed.csv"
taskset -c 0,2,4,6 "$out/worker-measure" <"$out/commands.in" >"$out/native.csv"
```

The native output columns are body count, requested width, sample index,
elapsed nanoseconds, hash, partition count, peak overlapping callbacks and
number of ticks with overlapping callbacks.
