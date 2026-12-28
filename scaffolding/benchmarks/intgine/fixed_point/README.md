# Intgine Q32.32 arithmetic

The importable Tower module contains a signed 64-bit Q32.32 value, conversion from signed 32-bit integers, and fixed-to-fixed add, subtract, negate, multiply and divide. The native adapter calls those same functions. The signed fixed range is −2³¹ through 2³¹ − 2⁻³². The public benchmark uses an independently written Tower implementation. The private comparison builds the original C# math functions from Tachyon revision `5dee413fc366e7fd30d2958c08d57198a05d19e8`. That revision attributes its math library to FixedMathSharp revision `df8d45c2b2e9eb0235c49471bfc0222e3d56b0d5` under MIT. The public spring fixture has a separate numeric contract.

The math library exposes `fixed_q32_floor_to_i32(value: FixedQ32)`. It returns the signed integer word, so raw −1 (−2⁻³²) floors to −1 and raw 4294967295 (1 − 2⁻³²) floors to 0.

Addition, subtraction and negation saturate. Multiplication rounds halfway results toward positive infinity. The original also saturates when its integer-word partial product exceeds the accepted carry range. For example, multiplying raw −9223372034707292159 by −4294967297 returns 9223372036854775807. A purely mathematical rounded product would return 9223372036854775806. Division rounds halfway results away from zero. A zero divisor raises an exception in the original and a diagnostic trap in Tower. The remaining overloads, conversions, transcendental functions, vector API coverage, shader execution and library-wide parity are open.

## Reproduce the native checks

From the repository root, set `out` to an empty output directory and run the following in Bash. The first program compares an independently generated 4,097-pair checksum with the pinned original operators. The second checks the native ABI and forward overlap. The third checks the divide-by-zero diagnostic and exit code.

```sh
set -eu
export TOWER_ROOT="$PWD"
s="$PWD/scaffolding"
d="$s/benchmarks/intgine/fixed_point"
tc=("$PWD/bootstrap/linux-x64/towerc" --jobs 1 --target x86_64-pc-linux-gnu --cc clang-19 --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower")
"${tc[@]}" --library "$d/columns.tower" --emit object --raw-ir "$out/raw.ll" --optimized-ir "$out/opt.ll" -o "$out/columns.o"
clang-19 -O2 -c "$PWD/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll" -o "$out/runtime.o"
for name in check check_vector column_abi divide_by_zero; do
    "${tc[@]}" "$d/$name.tower" --emit object -o "$out/$name.o"
    clang-19 -rdynamic "$out/$name.o" "$out/columns.o" "$out/runtime.o" -lm -ldl -pthread -o "$out/$name"
done
"$out/check"
"$out/check_vector"
"$out/column_abi"
rc=0
"$out/divide_by_zero" >"$out/zero.log" 2>&1 || rc=$?
test "$rc" -eq 1
grep -Fx 'Q32.32 division by zero' "$out/zero.log"
```

The detached Release C# comparison checked 263,912 outputs for conversion, addition, subtraction and negation. A separate oracle compared 65,978 edge and seeded multiplication cases and 63,543 nonzero divisions. A directed boundary sweep covered 87,448 products and 88,082 divisions. It exposed three integer-word saturation differences in the first multiplication candidate. The retained implementation matched every result in both sweeps. ASan and leak detection passed on the exported columns using overlapping ranges and an empty call. Linux x64 executed the functional checks. x86, x64, ARMv7 and ARM64 Windows objects were cross-compiled.

The initial 64-bit signed shifts in multiplication lowered to counted loops in the release bootstrap. Extracting the high 32-bit word through unsigned shift and sign extension removed those loops. The final scalar multiply, including the original carry behavior, contains 50 static instructions in the Windows x64 object and 37 in ARM64. These counts exclude alignment padding. The first submitted live Burst fixture uses the earlier multiplication candidate and records its own DLL hash. Only a run of the corrected binary qualifies the retained implementation.

The 16-byte `FixedVec2` contains two `FixedQ32` lanes. Its addition, subtraction, scale, dot and 2D cross product call the scalar operations, preserving saturation and rounding of intermediate products. A private reference comparison checked 44,946 pairs (359,568 outputs) against the original Vector2d at the pinned revision. All matched, including a destination overlapping both inputs. The original managed layout measured 16 bytes with x at offset zero and y at offset eight. Both x64 and ARM64 cross-compiled objects are available. Native Burst speed, physics integration, threading and capacity growth remain open.

The approved executor evaluated the request to run the isolated original fixed-point Burst pair. Automatic execution review rejected the Editor invocation before startup. The run produced zero of 14 planned checksum rows and zero of 308 timing rows. The receipt for that attempt has SHA-256 d209e2fa6b0ccc041dc1026bcecfd2e999d49343590b1eafbdfce272d0c8ddb1. A future approved run must identify the exact corrected DLL and source tree.

## Retained LLVM coordinate edits

The ordinary [coordinate program](coordinates.tower) reads two signed integers in one eight-byte stdin read and calls the original ported Q32.32 constructor on each. The [repair check](coordinate_repair.tower) runs the generic temporal object (`tower.temporal.opcodes.v2`) for Linux x64, a separately compiled fresh object and one retained session. It changes and restores each input byte, including the sign bit of each coordinate. Every single-byte edit or undo of one coordinate reran the same 5 of the 12 recorded rows; the other coordinate kept its load, conversion, shift and print. The ten no-op revisions dispatched nothing. Each change range lies inside the edited coordinate's write and covers every byte that changed. All 708 output bytes across the 26 accepted revisions match a fresh run of the same inputs. The recorded-shape version of this check ran the same revision sequence, and its bytes matched the pinned standalone C# constructor; the C# comparison was not repeated for this port. A second edit is refused while one is pending, and a discarded candidate cannot be accepted. A shorter read is repaired like any edit and traps as a fresh run does. This fixture measures coordinate conversion. Full-dot-product temporal compilation and integrated simulation corrections remain open.

Set the compiler variables and output directory from the native instructions
above. The checked-in bootstrap cannot emit the generic v2 profile. Set
`TOWER_NATIVE_BUILD` to the directory containing the current native
`towerc`. To build it, run `bash playground/scripts/build_linux_x64.sh build/opcode-compiler`
and set `TOWER_NATIVE_BUILD="$PWD/build/opcode-compiler"`. The checker prints
the dispatch count, change ranges and output bytes of each revision.

```sh
current=("${TOWER_NATIVE_BUILD:?Set TOWER_NATIVE_BUILD to the native compiler directory}/towerc" "${tc[@]:1}")
"${current[@]}" "$d/coordinate_repair.tower" --emit object -o "$out/repair.o"
"${current[@]}" "$d/coordinates.tower" --emit object -o "$out/plain.o"
"${current[@]}" "$d/coordinates.tower" --emit object --execution-profile "$s/tests/native_generic/execution.profile" \
    --optimized-ir "$out/cells.ll" -o "$out/cells.o"
llvm-objcopy-19 --redefine-sym tower_main=fresh_root --redefine-sym platform_read=fresh_read \
    --redefine-sym platform_write=fresh_write --redefine-sym tower_print=fresh_print "$out/plain.o" "$out/oracle.o"
opt-19 -passes='internalize,globaldce,default<O2>' \
    -internalize-public-api-list=tower_allocate,tower_reallocate,tower_deallocate,platform_write,tower_trap \
    "$PWD/bootstrap/linux-x64/share/tower/runtime-linux-x64.ll" -o "$out/host.bc"
llc-19 -filetype=obj -relocation-model=pic "$out/host.bc" -o "$out/host.o"
clang-19 -no-pie "$out/repair.o" "$out/oracle.o" "$out/cells.o" "$out/host.o" -lm -ldl -pthread -o "$out/coordinate_repair"
"$out/coordinate_repair"
```

## Rounding and grid snapping

The pinned standalone reference produced 378 rows for absolute value, floor,
ceiling and integral rounding. The inputs cover both endpoints, each side of
a half, both tie parities, all five .NET midpoint modes and two unnamed modes.
In the original, rounding −0.5 with AwayFromZero gives −2. At the top of the
range, ceiling saturates to the largest representable raw value. The check
also exercises an in-place column with surrounding canaries at lengths 0–17.

Use the compiler variables and runtime object from the native checks above.

```sh
"${tc[@]}" --library "$d/rounding_column.tower" --emit object \
    --raw-ir "$out/rounding.raw.ll" --optimized-ir "$out/rounding.opt.ll" -o "$out/rounding.o"
"${tc[@]}" "$d/check_rounding.tower" --emit object -o "$out/check_rounding.o"
clang-19 -rdynamic "$out/check_rounding.o" "$out/rounding.o" "$out/runtime.o" \
    -lm -ldl -pthread -o "$out/check_rounding"
"$out/check_rounding" > "$out/rounding.csv"
(cd "$out" && printf '%s  rounding.csv\n' \
    9934e14ea61fb5ed24d2d06829abc93fd86b8aa426deb522ba9f3a71bd878074 | sha256sum -c -)
```

The graphics entry selects nearest-even rounding at compile time. The ordinary
optimized Tower compiler produced two-lane 64-bit integer loops for that entry
on x64 and ARM64. The entry accepting a runtime midpoint mode produced scalar
loops on those targets. ARM64 evidence comes from cross-compilation.

### Windows Burst comparison for nearest-even grid snapping

On an Intel Core Ultra 9 285K, the optimized serial Tower grid entry and an
independent synchronous Burst function pointer matched a managed decimal
oracle at 0, 1, 3, 4, 17, 257, 4,097 and 65,537 coordinates. Both checked
the entire result and guards outside each timed batch. The public detached
fixture used Unity 6000.3.10f1, Burst 1.8.25 and Entities 1.4.3 with safety
checks forced on. The two Editors reversed their starting order. Each sample
used newly restored inputs and three warmup batches preceded 11 measured
batches per implementation and size in each launch.

| Coordinates | Calls per batch | Tower median, launch A / B | Burst median, launch A / B |
| ---: | ---: | ---: | ---: |
| 1 | 1,024 | 49 / 49 | 58 / 59 |
| 17 | 1,024 | 144 / 154 | 154 / 154 |
| 4,097 | 15 | 425 / 424 | 513 / 513 |
| 65,537 | 1 | 451 / 451 | 546 / 546 |

Times are 100 ns QPC counts per batch. At the largest size Tower took
45.1 µs and Burst 54.6 µs in both launches. At 17 coordinates the second
launch tied. The manager reconstructed all 32 sets of median, median absolute
deviation and p95 values from the worker packet. The 448 warmup and timed
batches recorded zero calling-thread managed allocations. OS thread CPU
accounting was too coarse to resolve a batch. One kernel thread ran throughout.
The project lock SHA-256 was
`12bc5b00b28a9b87191938e4d742167bd07fff2745eb3642562190db73d31750`.
The original game's Burst tick is a separate open measurement. [All samples](grid_samples.csv)

## Fixed-point linear interpolation

The ordinary native export in [interpolation.tower](interpolation.tower)
clamps weights outside the unit interval and uses two separately rounded
Q32.32 products inside it. Over 6,293 inputs its raw output matched the
original standalone Intgine method at the pinned private revision. Replacing
the weighted sum with a scaled endpoint difference changes 1,251 of those
results. The [fixture](check_interpolation.tower) includes a direct check
that catches that regression.

From the repository root, use the release compiler, Linux x64 target and
runtime object from the native checks above.

```sh
"${tc[@]}" --library "$d/interpolation.tower" --emit object -o "$out/interpolation.o"
"${tc[@]}" "$d/check_interpolation.tower" --emit object -o "$out/interpolation_check.o"
clang-19 -rdynamic "$out/interpolation_check.o" "$out/interpolation.o" "$out/runtime.o" -lm -ldl -pthread -o "$out/check_interpolation"
env -u INTERPOLATION_INPUTS "$out/check_interpolation" > "$out/interpolation.csv"
printf '%s  %s\n' 7bce51d08688c7a5e9e19d19ad1bb1047b4561bfc1250087efc83a1c08957007 "$out/interpolation.csv" | sha256sum -c -
```

Setting INTERPOLATION_INPUTS=1 emits just the input triples for the reference
oracle. These checks measure arithmetic equivalence. Latency and retained
execution of the whole interpolation are separate comparisons.

### Scalar and three-axis bounds

Import `library.intgine.math.fixed_q32` for the signed, eight-byte Q32.32
value and its scalar clamp. It uses [`library.range.clamp`](../../../library/range.tower)
on the signed raw words without rescaling.
It returns the lower bound if the value is strictly below it, then tests the
upper bound. With limits of 8 and −5 raw units, a value of 3 returns 8 and
a value of 8 returns −5.

```tower
import tower;
import library.intgine.math.fixed_q32 as scalar;

var value: scalar.FixedQ32 = {raw: 3};
var bounded = scalar.fixed_q32_clamp(value, {raw: 0}, {raw: 2});
print(bounded.raw);
```

The same library module provides the scale constants and arithmetic functions.
Import `library.intgine.math.fixed_vec2`, `library.intgine.math.square_root`,
`library.intgine.math.reciprocal` and `library.intgine.math.fixed_trig` for
vector operations, roots, reciprocals and trigonometry. The [physics
example](../../../library/intgine/physics/README.md) uses these modules
without the benchmark tree.

The benchmark's `clamp.tower` retains the scalar entry point and applies
the library clamp to each vector lane.
The pointer entry reads all three input values before storing so the
destination can share an input's storage.

Compile `check_clamp.tower` and link with the same release runtime as the
other fixtures above. The directed and fixed-seed run produces 6,293 CSV
rows with SHA-256 `2e1a55ec5c0f14c5ac3546ef61556bfedf49e1ca3b96a7f6ba88a87861f14001`.
The first three fields give the input raw values. The last three are the
clamped lanes. The test also writes into each input in turn, then moves a
three-lane result one word right and one word left in a shared buffer. Both
moves check every word, including those outside the output. Changing the
implementation to store each lane immediately fails the right shift in
ascending order and the left shift in descending order.

The [bot controller workload](../crude_port/bot_controller_measure.tower)
measures repeated clamps in their caller. It advances 4,096 seeded controllers
for 1,024 ticks each, including button input, inertia, noise and a mid-run
responsiveness change. It checks the accumulated values and velocities before
printing the checksum and elapsed monotonic nanoseconds. From the repository
root, with `tc` and `out` set as above, run the following on Linux x64.

```sh
"${tc[@]}" "$d/../crude_port/bot_controller_measure.tower" --numeric-semantics deterministic -o "$out/bot-measure"
"$out/bot-measure"
```

### Scalar and three-axis minima and maxima

The four functions in `extrema.tower` compare signed Q32.32 values without
rescaling or subtracting them. The vector forms select each lane independently.
`extrema_abi.tower` provides raw scalar and pointer-based vector entry points
for the C# comparison. Clamp and extrema share the same `FixedVec3` type.

Build and run `check_extrema.tower` like `check_clamp.tower`. Both consume
the same thirteen signed endpoints and seed-2287 generator. Each extrema row
contains the three minima followed by the three maxima. Its 6,293-row output
has SHA-256 `a1bf2feb6edd1243c15124d5840734c103f066673a6820c86a0bf7d2220d591f`.
The concrete scalar and vector methods in the original standalone C#
assembly at revision `5dee413f` produced the same values.

`extrema_rows.tower` is the timed, single-threaded batch entry. It reads two
columns of three-lane values and writes two disjoint columns of results. The
public Unity fixture compares every lane and output guard at 0, 1, 7, 8, 9,
35, 1,025 and 65,537 rows. A detached Unity project and the pinned Editor
are required for the Burst measurement.

### Unsigned magnitude of a raw word

Both Intgine arithmetic profiles use `unsigned_magnitude_i64` from
`library.integer_bits`. It returns the magnitude of an `i64` in a `u64`
without changing its scale. For a raw Q32.32 value of −4,294,967,296 the
result is 4,294,967,296. The most negative `i64` produces 9,223,372,036,854,775,808.
The legacy `fixed_q32_magnitude` entry point accepts the same raw word.
