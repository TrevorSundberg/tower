# Fixed-range spring dispatch in Unity and Tower

Two fresh Unity Editor processes ran the same Q16.16 spring step on an Intel Core Ultra 9 285K. At 4,097 bodies, assigning each Tower participant a fixed span reduced four-lane median latency by 24.8% and 29.6%. The serial Tower loop still finished sooner. Scheduled Burst had the lowest median at this size. These were spring dispatch measurements in a single Editor process. Each engine used its own worker pool.

| Engine and schedule | 1,025 bodies, launch A / B | 4,097 bodies, launch A / B | 4,097 bodies p95, A / B |
|---|---:|---:|---:|
| Tower serial | 2.762 / 2.686 | 10.730 / 10.713 | 11.418 / 10.840 |
| Tower dynamic, four lanes | 19.394 / 17.357 | 18.514 / 17.370 | 24.553 / 17.833 |
| Tower fixed ranges, four lanes | 9.659 / 8.112 | 13.926 / 12.222 | 17.819 / 12.422 |
| Burst synchronous | 2.879 / 2.562 | 9.023 / 8.892 | 9.560 / 9.121 |
| Burst scheduled | 2.882 / 2.636 | 5.025 / 4.895 | 5.264 / 5.108 |

Times are microseconds per completed dispatch. Each large sample includes 1,024 dispatches. Each process rotated the five arms for three warmups and eleven measured samples in each of two rounds. The wall clock ran at 10 MHz. At the smallest sizes individual calls sometimes finished within a clock tick. A zero in the raw table means the counter did not advance. Column arm IDs are 0 for Tower serial, 1 for Tower dynamic, 2 for Burst synchronous, 3 for Burst scheduled and 4 for Tower fixed. [All 1,540 wall samples](evidence/wall-samples.csv) · [All 70 median and nearest-rank p95 measurements](evidence/wall-summary.csv)

Both Tower schedules use the same per-body math, immutable input and disjoint writes. The dynamic arm claims job indices from a shared batch. The fixed arm submits one descriptor per child, computes the final span on the caller, and drains the admitted work before releasing the descriptors. The separate 4,097-body traces measured two and three concurrent callbacks with dynamic dispatch, and three with fixed dispatch in both launches. Burst scheduling includes completion. Its internal callback overlap was unmeasured.

All seven fixture sizes used a fixed seed or explicitly constructed edge inputs. The independent reference iterates the springs by edge and checks contacts by all-pairs search. The 53 frames contain 46 transitions. The Unity harness compared every body after each transition, including signed wrap, zero, singleton and odd tails. It poisoned destination rows before timing a sample and verified them afterwards. Its managed negative control checked that calling the job's managed fallback leaves the sentinel in place. A separate Linux control deliberately published the old final body of a range. The four-lane output differed at byte 1,129, while the serial control and restored four-lane run both matched all 966,640 bytes. Native Tower's full trace includes ordered contacts and arithmetic probes. The timed Burst arm checks spring state.

Tower validates span extents and overlap at its ABI. Burst enables forced safety checks and uses NativeArray access permissions. Pool ownership and the lifetime of pinned buffers extend through synchronous completion. At both large sizes, measured caller-thread managed allocation was zero. The Windows memory ranges cover the entire Editor process during samples. Per-worker allocations, native retained memory after teardown, and exclusive ownership of physical cores were unmeasured. Five prelaunch CPU readings peaked at 2.17% and 4.11%. [Process CPU and memory ranges](evidence/cpu-memory-ranges.csv)

## Reproduce

The public fixture uses Tower revision `74f4ad57b6a61a3f90db5d6cdce71d7d7bf5b215`, tree `0a813be8bd82024130bac1de049bac2e27dd3034`. It uses Unity 6000.3.10f1 (e35f0c77bd8e), Burst 1.8.25 and Entities 1.4.3. Fixed-range, dynamic and stock Windows DLLs came from the ordinary release bootstrap. The stock Windows DLL looks up the worker callback in the host executable. Its serial pool opened and its four-worker pool failed in the Editor. The typed callback patch enables the dynamic and fixed worker pools.

From a Tower checkout containing that pinned revision, with Clang, LLVM and LLD 19, build each launch into a new directory. Under WSL the output must be accessible on Windows.

```sh
kit="$PWD/scaffolding/benchmarks/intgine/physics"
bash "$kit/build-pair.sh" /mnt/c/spring-a
bash "$kit/build-pair.sh" /mnt/c/spring-b
```

Set the PowerShell variables to the fixture directory, the Tower checkout with the pinned package files, and the licensed Editor executable. Run each launch in a new disposable Unity project. The launch script verifies the lock and Editor revision, including the package files after execution.

```powershell
& "$Kit/launch.ps1" -Editor $Editor -Checkout $Tower -Output C:/spring-a
& "$Kit/launch.ps1" -Editor $Editor -Checkout $Tower -Output C:/spring-b
```

The output includes `samples.csv`, `intervals.csv`, `pool-control.txt`, and `editor.log` in each launch directory. The native replay uses new output directories and an isolated copy of the frozen sources.

```sh
bash "$kit/controls/check-linux.sh" "$PWD" "$kit" /tmp/spring-linux-check
bash "$kit/controls/check-isa.sh" "$PWD" "$kit" /tmp/spring-coff
```

The object export records x86, x64, ARMv7 and ARM64 Windows target objects, raw and optimized IR, disassembly and LLVM vectorization diagnostics for both schedules. Diagnostic remarks come from a separate LLVM O2 pass on raw IR. Native Unity timings cover Windows x64. The dedicated Linux check runs x64 Tower.

The reference and Tower kernels were written independently for this comparison. The workload is inspired by the public Unity Physics spring examples at pinned revision `5f77d4d2ac20d9367506e2ec49bd5618cd21756c`. See the [sample origins, licenses and workload mapping](../README.md#public-workload-sources). The fixture contains no private Intgine source, recordings or game assets.

## Compiler listings for the timed spring job

Burst Inspector selected `PhysicsCheck+Springs` in the pinned Editor. On x64 the hot body widens the x and y components of one body into a two-lane integer vector. The Inspector reported a NativeArray read that prevented loop vectorization across bodies in the parallel-for producer. The ARM listings used scalar widened arithmetic. The Burst ARMv7 triple was Linux ELF and the Tower ARMv7 triple was Windows COFF. Performance measurements cover x64 only. The worker retained the four-target Burst archive under SHA-256 `063e0d328c3e410e6ba0b9d2e41a710f6d3083f7c5e4404ce184cce8b36f19f5`. [Compiler identity, flags, listing excerpts and hashes](evidence/burst-listings.txt)

`controls/export-spring.ps1 -Checkout $PinnedTower -Kit $Kit -Output $NewOutput -Editor $Editor` reproduces the Inspector export from the pinned checkout. Use a fresh directory for each export. Compare the linked x64 DLL with the SHA-256 recorded below before associating a listing with an execution.

| Timed or control input | SHA-256 |
|---|---|
| Generated input, 165,156 bytes | `00024735c5a251b9db90d80b156fa615b9c624d1767198c52a986cb4ac0c7ae4` |
| Full oracle, 966,640 bytes | `68cabba7c323f878b483a4afb1a3674047dbf8582088acb96b5f2ab81605d023` |
| Stock serial control DLL | `c7af06db5d9dafb576f9fd8d533453e9b6339358183f0609bac9b398bfa90655` |
| Typed callback, serial and dynamic DLL | `7d8001b71f4db6a6c6925fdcde2ee833a7588c26b60311224f69b48bfc525b64` |
| Typed callback, fixed ranges DLL | `f62b2db997a8caceed2862a46e4f4aebcd4e5a155106d846d8a9629747071fc0` |

The original callback rows for [launch A](evidence/intervals-A.csv) and [launch B](evidence/intervals-B.csv) include the half-open clock interval, native thread ID, first row and row count. Counting distinct threads active in the same clock tick gives 1.1 / 3.5 µs of two-or-more-thread overlap for dynamic ranges and 3.7 / 3.4 µs for fixed ranges at 4,097 bodies.

The checked-in interval CSVs use LF line endings. The byte-exact Windows CSVs, including CRLF, are preserved in the archived worker receipt.

## Score a fresh Unity launch

After a successful `SpringPoolCheck.Run`, check the oracle, Editor exit and
package locks as above. Keep the original DLL hashes and affinity mask with
each launch. The [launch reader](controls/read_spring_launch.tower) processes
one raw `samples.csv` at a time. Use the current Tower release compiler as
`tc` on Linux x64. Keep the two launches separate.

```sh
set -eu
kit=scaffolding/benchmarks/intgine/physics
out=$(mktemp -d)
"$tc" "$kit/controls/read_spring_launch.tower" --jobs 1 --cc clang-19 \
    --target x86_64-pc-linux-gnu --emit exe \
    --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
    -o "$out/score"
for launch in /mnt/c/spring-a /mnt/c/spring-b; do
    "$out/score" < "$launch/samples.csv" > "$launch/comparisons.csv"
    test "$(wc -l < "$launch/comparisons.csv")" -eq 19
done
```

The reader checks the header, all 770 records, arm rotation, 10 MHz clock,
batch lengths and working sets before writing any scores. It checks the
empty scene but leaves it out of the 18 comparisons because Burst skips
that job. Serial Tower (0) pairs with synchronous Burst (2). Dynamic (1)
and fixed (4) each pair with scheduled Burst (3). The final four columns
sum CPU time in 100 ns units and managed bytes over 22 samples per arm.
Process CPU includes other Editor threads. Managed bytes cover the
calling thread. Use `intervals.csv` separately for worker overlap.

For µs per dispatch, divide the doubled median by `20 * calls` and
the p95 by `10 * calls`. A large sample times a batch. Its p95 describes
variation between batch averages. A zero on either side means the clock
could not resolve that comparison. The median and p95 labels compare
the two distributions from Tower's perspective. The four sample counts
compare matching rounds and sample indices before sorting. They sum to 22.
Count scheduled Burst only once when summing CPU across arms. The older
[packet reader](controls/read_samples.tower) produces the compact
`wall-samples.csv` from archived binary packets.

### Compare several Editor launches

Use the [cohort reader](controls/read_spring_cohort.tower) after checking
the output, package locks, DLL hashes and process affinity for each launch.
Use a single processor grant per report. Keep a ledger of distinct successful
launches, including the profile and launch order. The sample files lack
those identifiers. Give each profile and order equal representation when
combining them. Both readers use [the same parser](controls/spring_launch_data.tower).

From the checkout root on Linux x64, use the release compiler as `tc`.
The first line gives the expected number of launches (1 to 256). Follow it
with each complete raw file, including its header and final newline.

```sh
set -eu
controls=scaffolding/benchmarks/intgine/physics/controls
out=$(mktemp -d)
for name in read_spring_cohort spring_cohort_fixture; do
    "$tc" "$controls/$name.tower" --jobs 1 --cc clang-19 \
        --target x86_64-pc-linux-gnu --emit exe \
        --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
        -o "$out/$name"
done
"$out/spring_cohort_fixture" > "$out/fixture"
"$out/read_spring_cohort" < "$out/fixture" > "$out/check.csv"
grep -Fx '16,0,3,1,1,1,0,3,0,1,2,143360,0' "$out/check.csv"
grep -Fx '1025,4,2,1,0,1,-39,2,1,0,1,-26,1' "$out/check.csv"
{ echo 2; cat /mnt/c/spring-a/samples.csv /mnt/c/spring-b/samples.csv; } > "$out/input"
"$out/read_spring_cohort" < "$out/input" > "$out/comparisons.csv"
```

For each size and arm the reader computes Tower minus Burst inside
each Editor, then takes the median of those differences. Divide either
delta by 40,960 to get µs per call. Positive values mean Tower took
longer. The two resolved counts exclude launches where either timer
reported zero for that statistic. A zero count makes its delta undefined,
even though the CSV stores zero. The last column counts launches in
which Tower was faster on both measures. The fixture checks half-tick
rounding, unresolved values and a case where subtracting independent
medians gives a different answer.

### Measure callback overlap and peer entry

Use [the interval reader](controls/read_spring_intervals.tower) on the
separate, untimed `intervals.csv` from the same successful launch. It
checks all 40 records before reporting the 12 nonempty groups. Schedule 0
uses dynamic tickets. Schedule 1 assigns fixed ranges. Empty input has
no callbacks. Each schedule uses the original four-lane handle and keeps
its workers alive across scenes.

From the checkout root, use the release compiler as `tc` on Linux x64.
The two saved launches provide a check independent of a local Editor.

```sh
set -eu
kit=scaffolding/benchmarks/intgine/physics
out=$(mktemp -d)
"$tc" "$kit/controls/read_spring_intervals.tower" --jobs 1 --cc clang-19 \
    --target x86_64-pc-linux-gnu --emit exe \
    --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
    -o "$out/intervals"
for launch in A B; do
    "$out/intervals" < "$kit/evidence/intervals-$launch.csv" > "$out/$launch.csv"
    test "$(wc -l < "$out/$launch.csv")" -eq 13
done
grep -Fx '4097,0,4,3,2,0,2,11,14,44' "$out/A.csv"
grep -Fx '4097,1,4,4,1,0,3,37,2,31' "$out/A.csv"
grep -Fx '4097,0,4,3,2,0,3,35,11,21' "$out/B.csv"
grep -Fx '4097,1,4,4,1,0,3,34,8,30' "$out/B.csv"
```

The 10 MHz clock gives ten ticks per microsecond. `threads` counts distinct
callback threads, including any whose entire callback fits within one
clock tick. `zero_ticks` counts those unresolved callbacks. `peak_threads`
counts simultaneous positive-duration intervals. `overlap_ticks` counts
time covered by at least two different threads, counting a triple overlap
once. Touching endpoints give zero overlap. The intervals may include
preemption. Overlap alone cannot prove simultaneous execution on two cores.

The one-body callback identifies the caller. `caller_lanes` counts its
ranges. `first_peer_ticks` and `last_peer_ticks` use each other thread's
first callback start relative to the caller's first callback start. A
negative offset means a peer entered first. Either missing side produces
`NA,NA`. Dynamic groups can run entirely on the caller or entirely on
workers. The file contains no submission timestamp or Burst callbacks.
Use the separate sample measurements to compare dispatch times.

## Ordered contacts at fixed body counts

The density fixture keeps the body count fixed at 17, 65 or 257. For each count, three scenes share an X cell and emit all pairs, pairs within groups of four, or zero pairs. A fourth scene spreads X and preserves the third scene's Y coordinates. A deterministic permutation distributes neighbors across input IDs. At 257 bodies the scenes emit 32,896, 384, zero and zero pairs. The spread scene wraps the 256-entry bucket index once. [Generator](contact_density.tower) · [Ordered-ID check](check_density.tower)

Run these commands from the Tower checkout on Linux x64 using the release 394 bootstrap and Clang 19. The reference tests all body pairs. The ordinary contact entry uses the spatial index. The final check also verifies body counts, group membership, contact counts and every ordered identifier.

```sh
set -eu
out=$(mktemp -d)
kit=scaffolding/benchmarks/intgine/physics
for entry in contact_density oracle check check_density; do
    bootstrap/linux-x64/towerc "$kit/$entry.tower" --jobs 1 --target x86_64-pc-linux-gnu \
        --cc clang-19 --emit exe -o "$out/$entry"
done
"$out/contact_density" > "$out/input"
"$out/oracle" < "$out/input" > "$out/reference"
"$out/check" < "$out/input" > "$out/actual"
cmp "$out/reference" "$out/actual"
(cd "$out" && echo '94d7cfe9c1e756c0208c41d8ce11069421e6e93c50bc1f1f5b954111a2d1f364  actual' | sha256sum -c -)
"$out/check_density" < "$out/actual"
```

In the 257-body fixtures the successor traversal starts at the current body's next link in its own bucket. It visited 32,896 entries in each same-cell scene, including the one that produced zero contacts. Spreading X in the zero-contact scene reduced that count to 517. The original traversal started at the head and visited 66,049 and 775 entries respectively.

Windows worker receipt `2f89a191-8685-41c7-8742-aaf9d03dfa04` ran both traversals on the same Core Ultra 9 285K with Unity 6000.3.10f1, Burst 1.8.25 and Entities 1.4.3. Both Tower DLLs used signed cell shifts. The table gives median microseconds per call at 257 bodies. “Head → next” shows the original traversal and its replacement. Burst used the same jobs throughout.

| Contact pattern | Pairs | Tower serial, head → next | Tower four lanes, head → next | Burst serial | Burst four lanes |
|---|---:|---:|---:|---:|---:|
| Every pair | 32,896 | 111.51 → 68.29 | 348.06 → 346.90 | 173.29 | 75.01 |
| Within quartets | 384 | 95.23 → 52.54 | 37.44 → 30.16 | 124.66 | 41.67 |
| One X bucket | 0 | 95.12 → 50.82 | 39.06 → 28.97 | 120.51 | 39.45 |
| Spread across X buckets | 0 | 6.28 → 5.83 | 17.67 → 19.90 | 3.28 | 6.75 |

The four measured launches ran head, next, next, head, each with four warmups and twelve measured rounds per case and arm. All twelve input frames passed the pair-order and guard checks in each launch. Swapping two expected pair IDs failed on the first frame. Restoration passed. Every active Burst lane passed its native-execution sentinel. The worker recorded zero caller-managed allocations in measured rounds. Its process CPU counters had coarse resolution for individual rounds, and its Burst probes lacked callback start/end timestamps. The median sampled host idle was 91.15%.

Both original Burst jobs began at the head of the body's own bucket. Windows request `3e84a1d7` measures the same head and next-link algorithms in both languages. The request includes separate controls that drop the own bucket in the Burst serial and four-worker jobs.

The signed-coordinate boundary fixture places six bodies near the minimum and maximum Q16.16 coordinates and repeats the scene on the other axis. Each scene has exactly four pairs, (0,2), (1,3), (2,4) and (3,5). In the commands above, compile `contact_coordinate_limits` alongside the other entries, then pipe its output into `oracle` or `check`. Either entry emits a 288-byte stream with SHA-256 `8c8f30b76dffa6733ae8bea985954dc2fffb35cb7e74151b9a7a81348ff1ef34`. Computing the separation in signed 32 bits before widening adds the spurious pair (0,1) in both scenes. [Coordinate fixture](contact_coordinate_limits.tower)

A separate Linux experiment kept the next link in both arms and changed only the two cell shifts. On the i7-11700KF, the median paired wall time across eleven signed/logical/logical/signed blocks fell by 11.36% serial and 16.13% with four workers on the full input. Dense four-worker block changes ranged from −12.90% to +16.00%. Changing only the search shift shrank the x64 range-worker symbol from 1,157 to 917 bytes and the cross-compiled ARM64 symbol from 1,068 to 752 bytes. The code table counts signed divisions by two in optimized LLVM IR. [Linux paired timings and CPU](evidence/cell_extraction_linux.csv) · [Code size and IR counts by site](evidence/cell_extraction_codegen.csv) · [All Windows timings, CPU and allocations](evidence/ordered_contacts_windows.csv)

The recovered native CSV contains 72 rows. Each Tower cell pools 24 samples and each Burst cell pools 48. The timer ran at 10 MHz. The reported p95 uses nearest rank. The next link improved every serial Tower median. At 17 bodies all four threaded medians increased, and dense 65-body latency increased from 25.214 to 28.921 µs. These data support keeping a serial path for small inputs.

## Contact order, distance boundaries and bucket collisions

The pattern generator writes 24 frames at 17, 257, 1,025 and 4,097 bodies.
Each size has three layouts on each axis. Clusters contain at most 257
bodies and include a pair exactly one unit apart. The next layout
cycles through gaps of one unit minus one fixed-point step, one unit,
and one unit plus one step. The last layout puts distant cells in the
same hash bucket without producing contacts. The permutation preserves
the number of bodies and separates position order from input order.

The scatter generator starts with a 257-body control with 32,896
contacts. It then writes 24 deterministic scenes spanning 3, 5, 16, 63,
256 and 1,024 cells at each size. Both generators use the same binary
format as the density fixture. Compare the entire ordered output with
the independent all-pairs calculation. From the checkout root, set
`tc` to the release compiler and run the following on Linux x64.

```sh
set -eu
out=$(mktemp -d)
kit=scaffolding/benchmarks/intgine/physics
for entry in contact_patterns contact_scatter oracle check; do
    "$tc" "$kit/$entry.tower" --jobs 1 --target x86_64-pc-linux-gnu \
        --cc clang-19 --emit exe -o "$out/$entry"
done
for entry in contact_patterns contact_scatter; do
    "$out/$entry" > "$out/$entry.input"
    "$out/oracle" < "$out/$entry.input" > "$out/$entry.reference"
    "$out/check" < "$out/$entry.input" > "$out/$entry.actual"
    cmp "$out/$entry.reference" "$out/$entry.actual"
done
(cd "$out" && sha256sum -c - <<'CHECKS'
4a9bbf11fb206a67b46105cddd21ff4a5e05aa860b693a8451325169bb286e0f  contact_patterns.actual
4b5383add8536f18809c9ff510b751806b3ce8e896f72c2b49f6720f5cb2bac8  contact_scatter.actual
CHECKS
)
```

## Fixed Windows workers with a participating caller

[Build this entry](fixed/spring_library.tower) to measure mandatory ranges
without changing the [dynamic DLL](spring_library.tower) or the historical
pair. This is an optional Windows x64 experiment. Use a machine with host
capacity for four participants. The full grant opens three private peers.
Each call uses the first `min(count, width) - 1` peers for nonempty input
and leaves the last range to the caller. Width one runs inline. Empty input
does no work. Keep each handle on one owner, the input and output pinned
and disjoint, and any trace buffer separate through synchronous return.

When fewer logical processors are allowed than the number of retained
peers, the [group](fixed/worker_group.tower) publishes private tokens before
waking parked peers. A registered owner may wake one receipt early but
always waits for the entire group. Other grants use ordinary Tower signals.

If two or more retained peers exactly fill a known process affinity mask,
the caller needs an additional processor during a full dispatch. In this
case each peer skips the polling loop before its first job and after any
full dispatch. It still checks for a token, registers and checks again
before sleeping. After working on a partial dispatch it uses the usual
polling wait. Peers that sat out a round retain their own previous choice.
For a partial dispatch on this grant, the caller checks for completion
up to 1,000 times, half the normal polling budget, then makes one final
attempt before registering to sleep. It checks again after registration.
A full dispatch keeps the normal completion wait.
The group reads the process mask once before creating the threads. An
unknown mask or multiple processor groups leave ordinary waits in place.
This policy is local to the Windows fixed spring experiment.

The test imposes thread ownership. Scheduled Burst requests batches of 64
and does not report which workers actually executed them.

From the checkout root on Linux x64, set `tc` to the native release Tower
executable with its matching runtime. Use LLVM 19 and an empty output
directory for each profile. Replace `generic` with `skylake` for the second
x64 build.

```sh
set -eu
tc=$(realpath "$tc")
src="$PWD/scaffolding"
kit="$src/benchmarks/intgine/physics"
runtime="$(dirname "$tc")/share/tower/runtime-windows-x64.ll"
target=x86_64-pc-windows-msvc
cpu=generic
out=$(mktemp -d)
cd "$out"
"$tc" "$kit/fixed/spring_library.tower" --library --jobs 1 --cc clang-19 \
    --target "$target" --cpu "$cpu" --bedrock "$src/bedrock.tower" \
    --foundation "$src/foundation.tower" --emit object -o library.obj \
    --raw-ir library.raw.ll --optimized-ir library.opt.ll
opt-19 -passes=verify -disable-output library.opt.ll
opt-19 -passes='internalize,globaldce' \
    -internalize-public-api-list=tower_allocate,tower_deallocate,tower_trap,platform_write,tower_reallocate \
    "$runtime" -S -o runtime.ll
clang-19 --target="$target" -Xclang -triple -Xclang "$target" -O2 -c runtime.ll -o runtime.obj
llvm-dlltool-19 -m i386:x86-64 -d "$src/targets/kernel32_exports.def" -l kernel32.lib
llvm-dlltool-19 -m i386:x86-64 -d "$src/targets/dynamic_windows_ucrtbase.def" -l ucrtbase.lib
lld-link-19 /dll /noentry /nodefaultlib /machine:x64 /brepro /noimplib \
    /export:spring_pool_open /export:spring_pool_close /export:spring_pool_step \
    /export:spring_pool_trace /export:work_windows_entry /out:spring_pair.dll \
    library.obj runtime.obj kernel32.lib ucrtbase.lib
sha256sum library.obj library.opt.ll spring_pair.dll
"$tc" "$kit/fixed/check_springs.tower" --jobs 1 --cc clang-19 \
    --target "$target" --cpu "$cpu" --bedrock "$src/bedrock.tower" \
    --foundation "$src/foundation.tower" --emit object -o check.obj
clang-19 --target="$target" -Xclang -triple -Xclang "$target" -O2 -c "$runtime" -o windows.obj
lld-link-19 /entry:mainCRTStartup /subsystem:console /nodefaultlib /machine:x64 \
    /brepro /export:work_windows_entry /noimplib /out:check.exe \
    check.obj windows.obj kernel32.lib ucrtbase.lib
echo "$out"
```

Run `check.exe` on Windows. Expect exit zero and a single `0`. The
[control](fixed/check_springs.tower) checks the fixed DLL entry functions
directly against serial arithmetic, including prefix changes, thread IDs,
guards, aliasing, bounds, traces, handle reuse and close. On the same
four-lane group it also visits all 16 ordered pairs of active widths
from one through four. It runs the sequence once with ordinary calls
and again with traced calls, then closes after a two-lane call.
The Unity run separately checks the linked DLL against the independent
oracle.

For an Editor launch use a fresh copy of the input files from the
[reproduction procedure](#reproduce). Put this DLL at
`static/spring_pair.dll`. For the dynamic control compile
`$kit/spring_library.tower` with the same command in another directory
and put that DLL at `fixed/spring_pair.dll`. Keep the original
`baseline/spring_pair.dll` negative control and `oracle.bin`. Run
[launch.ps1](launch.ps1) once per fresh project. Use the launch,
cohort and interval readers above. Keep each affinity mask separate
and record all three DLL hashes, compiler hash and launch order.

## Windows dynamic spring batches with limited worker participation

Use [the batch entry](batch/spring_library.tower) to limit how many
threads can claim dynamic work while keeping the five original timed arms.
Width one stays serial. Width four describes logical partitions. A frame
of `n` bodies has `min(n, width)` nonempty ranges with the same endpoints
as [the original dynamic entry](spring_library.tower). Each job still
reads the full immutable source and writes its own output. The callback
and the trace each cover one range.

The participant limit includes the caller and uses the smallest of the
pool's actual capacity, the number of allowed logical CPUs at open and
`ceil(n / 64)`. The last term follows the requested batch size of the
Burst comparison. It controls recruitment and leaves the range boundaries
unchanged. An ambiguous or unavailable affinity mask leaves the pool limit
in effect. Reopen the pool after changing affinity. The pool may keep idle
threads. The caller can run several ranges and completes short frames
alone. To require distinct threads, use the fixed entry above.

For both x64 profiles use the [fixed build commands](#fixed-windows-workers-with-a-participating-caller)
with `batch/spring_library.tower` and `batch/check_springs.tower` in place
of their `fixed/` counterparts. Run the [checker](batch/check_springs.tower)
on Windows and expect exit zero and a single `0`. It observes admitted lane
counts and paired callback entries and exits separately from the times.
Use the same ownership and lifetime rules. Each handle belongs to one DLL
and one caller. Keep naturally aligned input, output and trace storage
pinned, pairwise disjoint and separate from the handle until return.

For the [Unity launcher](launch.ps1), put the resulting batch DLL at
`fixed/spring_pair.dll` in a fresh launch directory. This historical
directory name supplies the serial and dynamic arms. Keep the fixed
workers' DLL at `static/spring_pair.dll`, the original negative control
and the oracle unchanged. Alternate with a second directory using the
original dynamic entry. Record each DLL hash, grant and launch order.
Read the ordinary launch, cohort and interval streams as above. Check arm
0 against Burst Run and arms 1 and 4 against scheduled Burst. Schedule 0
in the **interval** stream denotes dynamic work. The number of trace rows
is the number of ranges. Read their thread IDs and timestamps to measure
observed participation and overlap. These traces are separate
untimed calls. The launcher does not select or check CPU affinity. For a
restricted comparison, set and verify the Editor process mask before
opening the pools. Use a fresh project for each launch.

### Check the boundaries of worker recruitment

The original timings jump from 17 to 1,025 bodies. Two more inputs cover
both sides of the three points at which a four-participant batch can
admit a peer. The [generator](generate.tower) and the launch, cohort and
interval readers all use the [same selection](spring_panel.tower).
Each input starts with the literal three-body example, zero and one.
Keep those controls out of the eight new size comparisons.

| INTGINE_SPRING_PANEL | Seed | Four generated sizes after the controls |
|---|---:|---|
| unset | 1729 | 16, 17, 1025, 4097 |
| low | 81031 | 64, 65, 128, 129 |
| high | 98131 | 192, 193, 1537, 3073 |

Leave the variable unset for the original procedure, including
`build-pair.sh`, `controls/check-linux.sh` and `launch.ps1`. They verify the original hashes.
Finish the original launch first. Keep its pinned project and DLLs.
For each additional panel, use a fresh directory on the Windows volume.
Compile the three readers as above and use the same compiler for these
commands from the repository root in WSL. Set `out` to that directory.

```sh
set -euo pipefail
kit=scaffolding/benchmarks/intgine/physics
for tool in generate oracle check; do
    "$tc" "$kit/$tool.tower" --jobs 1 --cc clang-19 --target x86_64-pc-linux-gnu \
        --emit exe --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
        -o "$out/$tool"
done
export INTGINE_SPRING_PANEL=low
"$out/generate" > "$out/input.bin"
"$out/oracle" < "$out/input.bin" > "$out/oracle.bin"
"$out/check" < "$out/input.bin" | cmp - "$out/oracle.bin"
sha256sum "$out/input.bin" "$out/oracle.bin"
```

Use `high` in the second directory. Check both SHA-256 digests before
running Unity. The Editor checks every spring frame. The full byte
comparison above also checks probes and contact pairs.

| Panel | input.bin | oracle.bin |
|---|---|---|
| low | `fa3fcc855603ae39df33a7e8cfb5c7bf9bb790acc188e7a20bfd170b7e052752` | `570bb22bdc339d2f8bbd5a6a14945d6c9e0bdd5421c38951ef67be50f0495306` |
| high | `f39f1d3c69830199d983c6b0def62e5a6b00e718ad89b4e46771230d919fad75` | `9ac187dfaff9f861c58a9840615c3f36606e2b0ca3f27c2dcec7dc4911457ae0` |

For each fresh Editor process set `INTGINE_SPRING_OUT` to the absolute
Windows path of a new output directory containing the matching
`oracle.bin`. Pass the initialized project's path as `$Project`. Use the
same Editor and grant as the corresponding original launch.

```powershell
Start-Process -FilePath $Editor -WindowStyle Hidden -Wait -PassThru -ArgumentList ('-batchmode -nographics -quit -job-worker-count 4 -projectPath "{0}" -executeMethod SpringPoolCheck.Run -logFile "{1}\editor.log"' -f $Project,$env:INTGINE_SPRING_OUT)
```

Wait for exit zero. Recheck the Editor revision, package locks, DLL and
oracle digests, and pool control after each launch. Expect 770 sample
and 40 interval records plus headers. Keep the matching panel selected
when running the readers in WSL. Mixing panels within a cohort or
selecting a different panel must fail. A useful negative check is to
pass the low samples to the high launch reader and require a nonzero
exit with empty stdout. Unset the variable before scoring the original
fixture again. Only 1,537 and 3,073 use 1,024-call samples in these
additional inputs.

## Measure fixed spring dispatch at different call intervals

Build the [Windows x64 cadence probe](controls/spring_cadence.tower)
using the `check.exe` commands in the fixed spring instructions above.
Replace `"$kit/fixed/check_springs.tower"` with
`"$kit/controls/spring_cadence.tower"`. Keep the same release compiler,
runtime, import libraries and linker flags. Build once for each profile.
On the Windows host, use a fresh file per launch. For example, in
Command Prompt on a machine with logical CPUs 0 and 1 available, run

```bat
check.exe > available.csv
start "" /b /wait /affinity 3 check.exe > two.csv
```

Check exit status zero after each command. Expect a header and 8,128
data rows per process. Keep the decimal affinity mask, QPC frequency,
event path flag (`constrained`) and build profile with the results. With
three eligible CPUs the group shortens some waits and the flag stays
zero. With four or more CPUs the flag is also zero. The probe
uses a four-slot group with one caller and up to three peers. It runs
3, 17, 65 and 129 bodies after minimum gaps of 0, 35, 150 and 300 µs.
Each mode gets a fresh group, 16 warmups and 127 samples per case.
The second pass reverses the cases and runs the traced mode first.
Each call checks unchanged inputs and every output against serial
arithmetic. Traced calls also check partition bounds and thread identities.
Both the requested pause and the validation run outside the dispatch timer.

Group by process, size, requested gap, pass and trace mode. Sort the
127 dispatch durations to read the median at rank 64 and p95 at rank
121, counting from one. Divide ticks by `hz` to get seconds.
`gap_ticks` measures time since the preceding return, including checks.
Use `traced=0` for ordinary calls. Their callback columns are placeholders.
On traced calls, entry and finish times are offsets from dispatch start.
`last_entry_ticks` includes the caller. Subtract `last_finish_ticks` from
`dispatch_ticks` to measure time after the final callback. `overlap_ticks`
counts the union of intervals with at least two active callbacks.
`zero_spans` counts intervals too short to resolve. A zero overlap
does not prove serial execution. This probe cannot identify OS scheduling
events or compare performance against Unity on its own.

### Check one cadence CSV

Use the [cadence reader](controls/read_spring_cadence.tower) for one
complete probe launch including header and final newline. It verifies
consistent affinity, clock and wait flag, sweep order, gaps and callback
bounds before emitting ranks. The launcher must still establish the
expected affinity, executable identity and successful exit.

From the checkout root on Linux x64, set `tc` to the release compiler.
The [fixture](controls/spring_cadence_fixture.tower) exercises a mask
with bit 63 set, fractional ticks per µs, zero-duration calls, descending
ordinary samples and a tie across the slow-call boundary.

```sh
set -eu
unset INTGINE_SPRING_PANEL INTGINE_SPRING_TRANSITIONS
controls=scaffolding/benchmarks/intgine/physics/controls
out=$(mktemp -d)
for name in read_spring_cadence spring_cadence_fixture; do
    "$tc" "$controls/$name.tower" --jobs 2 --cc clang-19 \
        --target x86_64-pc-linux-gnu --emit exe --optimize speed \
        --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
        -o "$out/$name"
done
"$out/spring_cadence_fixture" > "$out/fixture.csv"
"$out/read_spring_cadence" < "$out/fixture.csv" > "$out/known.csv"
test "$(wc -l < "$out/known.csv")" -eq 65
test "$(grep -c ',0,63,120,1,0,0,0,0,0,0,0,0$' "$out/known.csv")" -eq 32
test "$(grep -c ',1,24,40,1,66,7,59,7,7,0,59,61$' "$out/known.csv")" -eq 32
```

Run `"$out/read_spring_cadence" < available.csv > ranks.csv` on a real
launch. Each of 64 rows retains its pass and trace mode. Treat a zero
rank as unresolved. `zero_calls` counts zero dispatch times. Use only
ordinary rows to judge speed. Their callback counts are placeholders.

Traced rows count calls with a peer strictly later than the caller,
calls where the time between caller and last entry exceeds half the
dispatch, and calls where more than half elapsed after the last finish.
The three `slow_` columns repeat these counts for ranks 121 through 127
within that block. Equal times retain sample order. The last two columns
count calls with positive overlap and calls with at least one zero span.
A late entry alone cannot distinguish a delayed wake from delayed scheduling.

### Measure a change in body count on a live pool

Use the same Windows probe with `INTGINE_SPRING_TRANSITIONS=1`. Select
that mode on the reader too. Both programs default to the steady panel
when the variable is empty or absent. Other values fail. With logical
CPUs 0 through 2 available, run these commands in Command Prompt and
check the launch exit status before reading the file.

```bat
set "INTGINE_SPRING_TRANSITIONS=1"
start "" /b /wait /affinity 7 check.exe > transitions.csv
set "INTGINE_SPRING_TRANSITIONS="
```

Each gap and mode now gets one pool for 16 warmup cycles followed by
127 measured cycles. A cycle runs 65, 3, 3 and 65 bodies. The caller
keeps the last active range and the third peer sits out the short calls.
The serial reference changes with the last body's neighbour. The probe
checks both references and guards the unused output suffix. This extra
work is outside the timer and can increase the actual gap.

The CSV still has 8,128 samples. It groups each step's measurements
together. Within a gap and mode, `sample` identifies the cycle. Keep the
four transitions separate when ranking. The second sweep reverses gaps
and modes while retaining the order within each cycle.

| Previous bodies | Current bodies | First sweep pass | Second sweep pass |
| ---: | ---: | ---: | ---: |
| 65 | 65 | 0 | 4 |
| 65 | 3 | 1 | 5 |
| 3 | 3 | 2 | 6 |
| 3 | 65 | 3 | 7 |

Use the Linux executables built above. The fixture adds one tick to
ordinary calls at step 2 so combining the two three-body steps changes
the expected ranks. The last command reads the Windows capture.

```sh
INTGINE_SPRING_TRANSITIONS=1 "$out/spring_cadence_fixture" > "$out/cycle.csv"
INTGINE_SPRING_TRANSITIONS=1 "$out/read_spring_cadence" < "$out/cycle.csv" > "$out/cycle-ranks.csv"
test "$(wc -l < "$out/cycle-ranks.csv")" -eq 65
test "$(grep -Ec ',3,[0-9]+,[26],0,64,121,0,0,0,0,0,0,0,0,0$' "$out/cycle-ranks.csv")" -eq 8
test "$(grep -c ',0,63,120,1,0,0,0,0,0,0,0,0$' "$out/cycle-ranks.csv")" -eq 24
test "$(grep -c ',1,24,40,1,66,7,59,7,7,0,59,61$' "$out/cycle-ranks.csv")" -eq 32
INTGINE_SPRING_TRANSITIONS=1 "$out/read_spring_cadence" < transitions.csv > transition-ranks.csv
```

Keep each sweep paired with its own process and compiler profile.
The two sweeps share a process. This measures Tower dispatch only.

### Measure caller and worker cycles separately

Set `INTGINE_SPRING_CYCLES=1` for a diagnostic run of the same Windows
probe. Redirect standard error separately and check the exit status.
For example, from Command Prompt on a host with CPUs 0 through 2 available

```bat
setlocal
set INTGINE_SPRING_CYCLES=1
set INTGINE_SPRING_TRANSITIONS=
start "" /b /wait /affinity 7 check.exe > ordinary.csv 2> ordinary-cycles.csv
if errorlevel 1 exit /b 1
set INTGINE_SPRING_TRANSITIONS=1
start "" /b /wait /affinity 7 check.exe > mixed.csv 2> mixed-cycles.csv
if errorlevel 1 exit /b 1
endlocal
```

The usual cadence CSV stays on standard output. The second stream has a
header and one row per live group, 64 for steady sizes or 16 for mixed.
Use the mask, frequency, requested gap, sweep and trace flag to match
the streams. For steady work match the body count and `pass = sweep`.
Each row covers 127 measured calls. A mixed row has `bodies=65` and
covers 508 calls across all four steps at passes `4*sweep` through
`4*sweep+3`. It cannot separate the cost of one transition.

`wall_ticks` runs from the final warmup's return through the final
measured return. It equals the sum of the matching `gap_ticks` and
`dispatch_ticks`. QueryThreadCycleTime samples the three peer handles
and the caller before the measured block and after its last validation.
The second sweep reverses the counter read order. The cycle windows are
slightly staggered and the caller includes validation and gap spinning.
The third peer has no job in a steady three-body group. Its counter may
include delayed thread startup. Zero means no charged cycles observed.
Use the thread IDs within one group only. Compare cycle counts separately
from elapsed ticks. Neither counter proves simultaneous execution.
Leave the option unset for regular timing runs.
