# Standalone prediction repair versus fresh execution

Assignment `06f23288-4e94-4b71-8fc0-aed5b40aad01`. Compiler base
`9e839a5c54eacde39ab13263f99ad4741a573673` descends from
`06f232884e940b714fc0aed5b40aad01aa96e458`. The scene source is byte-identical
between those revisions. The benchmark does not modify compiler or guest code.

## Results

Wall microseconds, min / median / max for the measured samples. Ratios use
medians from the same Tower backend and input length.

| Ticks | Backend | Fresh | Cold history | First changing edit | Alternating changing edits | Clamp-equivalent edits | Identical |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 8 | Graph | 483 / 496 / 615 | 10,238 / 10,298 / 10,687 | 353 / 369 / 383 | 315 / 322 / 375 | 298 / 303 / 329 | 3.34 / 3.50 / 3.97 |
| 8 | Fast | 229 / 234 / 504 | 9,210 / 9,290 / 9,538 | 352 / 378 / 397 | 321 / 332 / 375 | 302 / 326 / 355 | 3.43 / 3.85 / 4.31 |
| 64 | Graph | 3,020 / 3,066 / 3,243 | 81,727 / 92,546 / 102,177 | 4,586 / 4,667 / 4,711 | 4,182 / 4,287 / 4,528 | 4,046 / 4,151 / 4,511 | 8.26 / 11.32 / 23.65 |
| 64 | Fast | 1,052 / 1,074 / 1,137 | 72,982 / 76,492 / 92,625 | 4,653 / 4,756 / 5,211 | 4,239 / 4,401 / 4,871 | 4,113 / 4,314 / 4,632 | 8.42 / 11.24 / 23.39 |

- At 8 ticks, Graph repair was **1.35×** faster for the first changing edit,
  **1.54×** for repeated changes and **1.64×** for clamp-equivalent edits.
  Fresh Fast was **1.61×**, **1.42×** and **1.39×** faster for those cases.
- At 64 ticks, fresh Graph was **1.52×**, **1.40×** and **1.35×** faster.
  Fresh Fast was **4.43×**, **4.10×** and **4.02×** faster.
- Identical edits beat the fresh medians by **142× / 61×** at 8 ticks and
  **271× / 96×** at 64 ticks, Graph / Fast. Cold histories cost about
  **21× / 40×** and **30× / 71×** the paired fresh medians.
- The separate Windows .NET fresh runner measured **0.113 / 0.154 / 0.163 µs**
  at 8 ticks and **0.941 / 0.955 / 1.237 µs** at 64 ticks per repetition.
  It reads an in-memory input and writes to preallocated spans. It includes
  initial state clearing and all little-endian state encoding, with zero
  measured managed allocations in the timed batch. Its transport and affinity
  differ from the WSL interpreter measurements.

All 96 timed-process invocations, including the sample-zero warmups,
succeeded. Each repetition compared the complete state stream outside its
timer against C# stdin output, also byte-checked against compiled native
Tower output. The 8-tick changing edit modifies index 3. The 64-tick edit
modifies index 35. The adjacent clamp edits change 100 to 110, with the same
complete state. Both backends accepted the 64-tick edits, including repeated
alternation. Length-changing repair is outside these measurements.

At 64 ticks, the changing edit dispatched 514 Graph or 513 Fast guest
occurrences, reused 248,496 or 197,103 and made 29 writes differ. The clamp
edit dispatched 20 or 19 with zero changed writes. Both edits changed one
input byte. Identical edits dispatched zero guest opcodes and produced zero
changed writes. Later independent body dispatches stayed at zero during all
repairs. Low dispatch counts coexist with slower end-to-end repair at 64
ticks. The timers do not isolate individual recorder or publication costs.

| Ticks | History index bytes, Graph / Fast | Retained process median peak RSS, Graph / Fast | Fresh process median peak RSS, Graph / Fast |
| ---: | ---: | ---: | ---: |
| 8 | 13,673,280 / 14,295,872 | 85.3 / 85.4 MiB | 72.7 / 72.8 MiB |
| 64 | 109,093,696 / 114,074,432 | 167.1 / 170.2 MiB | 72.7 / 72.7 MiB |

Index capacity is one component of retained memory. Linux process peaks
include the compiler, trace buffers and guest storage. .NET working set
was approximately 24–25 MiB, including its batch buffer.

## Reproduce

Use the [native build commands](../../README.md), passing
`-DTOWER_RUNTIME_HOST_CC=/usr/bin/clang-19` and
`-DTOWER_BACKEND_HOST_CC=/usr/bin/clang-19` if Clang has only versioned
invocations. Run from the repository root:

```sh
DOTNET=dotnet.exe CPU=2 SAMPLES=7 bash \
  scaffolding/benchmarks/intgine/prediction/latency.sh "$build" "$out"
```

The Windows Core Ultra 9 285K ran WSL2 6.6.87.2 with all measured Tower
processes pinned to guest CPU 2 and scheduled sequentially. No host
exclusive-core reservation was verified. The native build was Release,
Linux x64, Clang/LLVM 19.1.1. The managed comparison used Windows SDK
9.0.300 Release with tiered compilation disabled. The Windows process
was not affinity-pinned. See [environment](environment.log).

Fresh and retained paths compile the same checked program before timing.
Fresh Graph/Fast open real input and output files before the interval.
The interval includes machine initialization, Fast preparation where
applicable, ordinary guest execution through guest platform reads and
writes bound to buffered file I/O, and the final output flush. It excludes
file open/close, validation and teardown. The retained interval includes
temporal setup on the cold revision, then input binding, dispatch,
result preparation and publication, with validation and trace emission
excluded. Retained stdin and output are history-owned buffers. The
clock reports nanoseconds and its empirical minimum positive delta is
recorded per fresh process. The .NET clock is reported in its own raw
ticks and batches 128 full executions between timestamps.

Sample zero was a warmup of each workload. Fresh processes also warmed
on their first three checked runs, with their remaining three used for
the table. Cold history begins with an empty retained session in each
process. Alternating and clamp/no-op repeat counts are visible in the raw
rows. The runner preserves a failing candidate's trace and diagnostic,
continues independent cases and returns nonzero if a case failed.

[Raw samples](samples.csv) · [Process CPU and peak RSS](process.csv) ·
[Statuses](status.csv) · [.NET 8 ticks](8-dotnet.csv) · [.NET 64 ticks](64-dotnet.csv) ·
[Input and oracle hashes](inputs.sha256) · [Artifact hashes](artifacts.sha256)
