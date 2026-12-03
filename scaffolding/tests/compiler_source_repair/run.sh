#!/usr/bin/env bash
# Linux process, file and linker transport. Keep every revision on the same input paths.
set -euo pipefail
c=$(realpath "${1:?ordinary compiler}")
b=$(realpath "${2:?experimental link directory}")
out=$(realpath "${3:?empty output directory}")
t=$(cd "$(dirname "$0")" && pwd)
llvm=${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}
sysroot=${TOWER_SYSROOT:-/}
export IMPORT_SCAN="$t/import_scan.tower" SOURCE_SCAN="$t/source_scan.tower" SOURCE_RESOURCES="$b/share/tower"
cd "$out"
mkdir inputs project
cp "$t/entry.tower" "$t/producer.tower" inputs
sed 's/+ 3;/+ 8;/' inputs/entry.tower > inputs/operand.tower
sed 's/return 2;/return 4;/' inputs/producer.tower > inputs/alias.tower
sed 's/+ 8;/+ );/' inputs/operand.tower > inputs/invalid.tower
entry=(entry entry operand operand invalid operand operand entry)
provider=(producer producer producer alias alias alias producer producer)
expected=(13 13 18 28 invalid 28 18 13)
root="$out/project/entry.tower"
lib="$out/project/producer.tower"
"$llvm/bin/clang" --sysroot="$sysroot" -O2 -c "$b/share/tower/runtime-linux-x64.ll" -o runtime.o
for width in 1 4; do
    for emit in foundation object; do
        dir="$out/$width-$emit"
        mkdir "$dir"
        args=()
        for i in "${!expected[@]}"; do
            a="$out/inputs/${entry[i]}.tower"
            p="$out/inputs/${provider[i]}.tower"
            cp "$a" "$root"; cp "$p" "$lib"
            status=0
            "$c" "$root" --jobs "$width" --emit "$emit" -o "$dir/$i.cold" 2>"$dir/$i.err" || status=$?
            if [[ ${expected[i]} == invalid ]]; then
                test "$status" = 1 && test ! -e "$dir/$i.cold" && test -s "$dir/$i.err" || exit 1
                wanted=invalid
            else
                test "$status" = 0 && test -s "$dir/$i.cold" || exit 1
                wanted=ok
            fi
            args+=("$a" "$p" "$dir/$i.frame" "$wanted")
        done
        TRACE_BODIES=1 TRACE_READS=1 "$b/compiler-source-session" frame "$width" "$emit" "$root" "$lib" "${args[@]}" >"$dir/trace" 2>"$dir/frame.err"
        "$b/checks" decoder "$dir/trace"
        cat "$dir/"[0-7].err > "$dir/cold.err"
        cmp "$dir/cold.err" "$dir/frame.err"
        for i in "${!expected[@]}"; do
            if [[ ${expected[i]} == invalid ]]; then test ! -e "$dir/$i.frame"; continue; fi
            cmp "$dir/$i.cold" "$dir/$i.frame"
            if [[ $width == 4 ]]; then cmp "$dir/$i.frame" "$out/1-$emit/$i.frame"; fi
            if [[ $emit == foundation ]]; then continue; fi
            "$llvm/bin/clang" --sysroot="$sysroot" -fuse-ld=lld -nostdlib -static "$dir/$i.frame" runtime.o -o "$dir/$i.guest"
            "$dir/$i.guest" > "$dir/$i.stdout"
            printf '%s\n8\n' "${expected[i]}" > "$dir/$i.expected"
            cmp "$dir/$i.expected" "$dir/$i.stdout"
        done
        cmp "$dir/0.frame" "$dir/7.frame"
    done
done
