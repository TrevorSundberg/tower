# Three-coordinate flocking benchmark

The Tower kernel, Windows harness and Linux readers are original code under
the Tower repository license. The workload is inspired by BoidSystem in
[EntityComponentSystemSamples](https://github.com/Unity-Technologies/EntityComponentSystemSamples).
No Unity code, packages or assets are included. The serial kernel uses
preallocated arrays. It measures CPU code generation separately from ECS
scheduling, allocation and job safety overhead.

## Check the output on Linux x64

From the root, use LLVM 19 and set TOWER_NATIVE_BUILD to the absolute path
of the Tower Release build. The verifier runs the two distributions and three
operations at ten sizes. It checks the empty prefix, invalid requests,
input digests and destination guards. The 54 nonempty cases must match the
frozen output in expected.csv. Run the same command with --no-optimize to
check unoptimized code.

```sh
set -eu
src="$PWD/scaffolding"
kit="$src/benchmarks/boids"
out=$(mktemp -d)
cd "$out"
options=(--jobs 1 --cc clang-19 --bedrock "$src/bedrock.tower" --foundation "$src/foundation.tower")
"$TOWER_NATIVE_BUILD/towerc" "$kit/verify_boids.tower" "${options[@]}" \
  --emit exe --link /lib/x86_64-linux-gnu/libm.so.6 -o verify
./verify > results.csv
diff -u "$kit/expected.csv" results.csv
```

Distribution 0 uses seed 1526846786 for uniform positions and headings.
Distribution 1 uses seed 2910725537 and includes coincident positions, zero
headings and negative half-integers. Mode 0 builds the spatial hash and
copies observable cell results. Mode 1 steers after an untimed hash build.
Mode 2 builds the hash and steers. Each case uses 1,024 buckets, four targets
and four obstacles. The digest treats signed zeros as equal.

## Inspect the Windows code

Continue in the same Bash session. The objects target Windows. Only x64 was
timed. Use the ARM64 output for assembly inspection.

```sh
for arch in x86_64 aarch64; do
  "$TOWER_NATIVE_BUILD/towerc" "$kit/driver.tower" "${options[@]}" \
    --target "$arch-pc-windows-msvc" --emit object --raw-ir "$arch.raw.ll" \
    --optimized-ir "$arch.ll" -o "$arch.obj"
  opt-19 -passes=verify -disable-output "$arch.ll"
  llvm-objdump-19 -dr "$arch.obj" > "$arch.asm"
done
```

The external Windows fixture uses Unity 6000.3.10f1, Burst 1.8.25 with safety
checks forced on, and Entities 1.4.3. It calls measure_boids with a compiled
Burst function pointer, three separate guarded buffers and preallocated
world storage. Link the x64 object with the Windows guest runtime, kernel32
and ucrtbase. Export measure_boids. The fixture requires an independently
licensed Editor and a separate managed implementation. The verifier above
works without these dependencies.

For each nonempty case, run two warm-up pairs and eleven timed pairs per
Editor. Alternate engine order within the Editor and alternate starting
order between Editors. Compare digests before interpreting timings.

The untimed correctness check gives each engine its own guarded output.
During timing, both engines in a pair write the same output buffer.
The harness reads and checks the first result before the second engine
can overwrite it. The warm-ups touch both buffers. The timed sequence
repeats A, B, B, A so that each engine goes first on each buffer once
every four pairs. This prevents a slow destination from being assigned
exclusively to either engine. Keep results from the older fixed assignment
separate when comparing builds.

The first input line for the reader is the number of Editor runs. Each
samples.csv includes its own header.

```sh
"$TOWER_NATIVE_BUILD/towerc" "$kit/read_boids.tower" "${options[@]}" --emit exe -o reader
{ echo 8; cat run-{0..7}/samples.csv; } | ./reader > score.csv
diff -u "$kit/expected.csv" <(cut -d, -f1-3,13 score.csv)
```

For a 10 MHz timer, multiply the doubled median tick count by 50 and
divide by calls for nanoseconds per call. Multiply the p95 tick count by
100 and divide by calls. Divide doubled median thread cycles by twice
the call count. Report elapsed time and thread cycles separately.

## Check overlapping column descriptors

Use the Linux setup above. Build the reference and the optimized gather
separately so the optimizer cannot combine their loops. The reference
tracks column indices when writing a row replaces one or more pointers.
The harness moves the descriptor from just before the destination through
the last row and beyond, including lengths on both sides of eight rows.
An invalid hoist reads a different, still valid column. Compare every
output word and both guards. The expected line is
`tests=17139 rows=809298 errors=0`.

```sh
"$TOWER_NATIVE_BUILD/towerc" "$kit/verify_column_copy.tower" "${options[@]}" \
  --no-optimize --emit object -o verify.o
"$TOWER_NATIVE_BUILD/towerc" "$kit/column_copy.tower" "${options[@]}" \
  --library --emit object --raw-ir raw.ll --optimized-ir opt.ll -o generic.o
opt-19 -passes=verify -disable-output opt.ll
llc-19 -O2 -relocation-model=pic -mcpu=skylake -mattr=+prefer-no-gather \
  -filetype=obj opt.ll -o skylake.o
llc-19 -O2 -relocation-model=pic -filetype=obj \
  "$TOWER_NATIVE_BUILD/share/tower/runtime-host-linux-x64.ll" -o runtime.o
for cpu in generic skylake; do
  clang-19 -no-pie verify.o "$cpu.o" runtime.o -lm -o "$cpu.elf"
  "./$cpu.elf"
done
```

Run the Skylake diagnostic only on a host with the required instructions.
