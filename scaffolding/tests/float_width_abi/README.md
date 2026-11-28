# Linux x64 float width conversion ABI

Compile the caller once with the public bootstrap. The compiler loads the integer software reference from its packaged `library/float_bits.tower`. The caller passes real floats and doubles to four external functions and compares the returned bit patterns. A mismatch prints the operation followed by the unsigned decimal input, wanted word and actual word. The caller prints up to 24 diagnostics, counts every mismatch and exits 1 on failure.

From the checkout root in Bash with LLVM 19 installed, run the following commands. The archived `caller.o`, `throughput.o` and `runtime.o` can also be reused directly.

```bash
set -eu
S="$PWD/scaffolding/tests/float_width_abi"
C="$PWD/bootstrap/linux-x64/towerc"
D=$(mktemp -d)
target=x86_64-unknown-linux-gnu
flags=(--target "$target" --jobs 1)
(cd bootstrap/linux-x64 && sha256sum --check SHA256SUMS)
"$C" "$S/caller.tower" "${flags[@]}" --emit object --depfile "$D/caller.d" -o "$D/caller.o"
clang-19 --target="$target" -O2 -ffreestanding -fno-builtin -mllvm -disable-loop-idiom-all \
    -Wno-override-module -c bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$D/runtime.o"
for provider in callee libc_reference faulty_callee; do
    "$C" "$S/$provider.tower" "${flags[@]}" --library --emit object -o "$D/$provider.o"
    "$C" --link-executable "$D/caller.o" --link "$D/$provider.o" --link "$D/runtime.o" \
        "${flags[@]}" -o "$D/run-$provider"
done
for provider in callee libc_reference; do
    "$D/run-$provider" > "$D/$provider.stdout"
    cmp "$S/reference.expected" "$D/$provider.stdout"
done
rc=0
"$D/run-faulty_callee" > "$D/faulty.stdout" || rc=$?
test "$rc" = 1
test "$(tail -1 "$D/faulty.stdout")" = 633
```

For a candidate replay, keep `S`, `C`, `D` and `flags` as above, or point `D` to the extracted evidence directory. Set `CANDIDATE` to the compiler under test and pass its hardware-conversion selection flags in the first command if required by that compiler.

```bash
"$CANDIDATE" "$S/callee.tower" "${flags[@]}" --library --emit object \
    --optimized-ir "$D/candidate.ll" -o "$D/candidate.o"
llvm-nm-19 -u "$D/caller.o" "$D/candidate.o"
"$C" --link-executable "$D/caller.o" --link "$D/candidate.o" --link "$D/runtime.o" \
    "${flags[@]}" -o "$D/run-candidate"
"$D/run-candidate" > "$D/candidate.stdout"
cmp "$S/reference.expected" "$D/candidate.stdout"
```

Inspect `candidate.ll` for the intended lowering. A software fallback can pass every numerical check. The pinned strict callee calls `tower_strict_float_convert` in all four functions. The caller has no dependency on that external helper. Its four unresolved conversion symbols are `narrow_f64`, `widen_f32`, `convert_f32` and `convert_f64`.

## Inputs and independent qualification

The 60 fixed signed inputs produce 240 comparisons. Each checks the integer software result and the callee result at both output widths. The narrowing midpoints and their immediate binary64 neighbors distinguish ties to even at zero, at the largest subnormal, at two successive binary32 ties above one, and at overflow. Both signs of zero, infinity, a signaling NaN with a low payload, and a quiet NaN with a nonzero payload have explicit expected encodings. All NaNs must become the positive canonical quiet NaN, including on same-width conversion.

Two deterministic xorshift streams supply another 131,072 inputs at each width and 524,288 comparisons. The separate `libc_reference` callee independently qualifies those expectations on glibc. It formats the source as exact hexadecimal text and parses directly at the destination precision, dropping the sign on the text `-nan`. Each trial starts in the process's default floating environment. The faulty callee rounds the two positive boundary midpoints down, erases negative zero on widening and copies same-width NaNs unchanged.

## Paired throughput

```bash
"$C" "$S/throughput.tower" "${flags[@]}" --emit object -o "$D/throughput.o"
"$C" --link-executable "$D/throughput.o" --link "$D/callee.o" --link "$D/runtime.o" \
    "${flags[@]}" -o "$D/throughput"
flock /tmp/tower-host4-timing.lock taskset -c 0 /usr/bin/time -v "$D/throughput"
```

One run makes 4,194,304 dependent narrow/widen pairs on finite normal inputs near narrowing midpoints. The sum of the widened output words must be 562949953421312. For a matched comparison, relink the same throughput object with the candidate callee, warm each executable once and alternate samples on the same host under the timing lock.
