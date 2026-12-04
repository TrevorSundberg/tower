#!/usr/bin/env bash
# Run the retained native client and an independent driver on the same live paths.
set -euo pipefail
c=$(realpath "${1:?ordinary compiler}")
b=$(realpath "${2:?experimental link directory}")
out=$(realpath "${3:?empty output directory}")
t=$(cd "$(dirname "$0")" && pwd)
export SOURCE_SCAN="$t/source_scan.tower" IMPORT_SCAN="$t/import_scan.tower" LITERAL_SCAN="$t/literal_scan.tower"
export NAME_SCAN="$t/name_scan.tower" ENUM_SCAN="$t/enum_scan.tower" SOURCE_RESOURCES="$b/share/tower" TRACE_IR_CALLER=selected
mkdir "$out/project" "$out/inputs"
inputs="$out/inputs"
root="$out/project/consumer.tower"
lib="$out/project/enum_producer.tower"
cp "$t/enum_consumer.tower" "$inputs/base"
cp "$t/enum_producer.tower" "$inputs/initial"
sed 's/Signal.Green/Signal.Amber/' "$inputs/base" > "$inputs/use"
sed 's/Signal.Green/Signal.Black/' "$inputs/base" > "$inputs/unknown"
sed 's/Green = 3/Green = 5/' "$inputs/initial" > "$inputs/changed"
sed 's/Green = 3, Amber = 7/Amber = 7, Green = 3/' "$inputs/initial" > "$inputs/moved"
sed 's/Green = 3, Amber = 7/Green = 7, Amber = 3/' "$inputs/initial" > "$inputs/swapped"
uses=(base base base use base base unknown base use base)
declarations=(initial initial changed changed moved initial initial initial swapped initial)
for width in 1 4; do
    for emit in foundation object; do
        dir="$out/$width-$emit"; mkdir "$dir"
        args=()
        for i in "${!uses[@]}"; do
            a="$inputs/${uses[i]}"; p="$inputs/${declarations[i]}"
            cp "$a" "$root"; cp "$p" "$lib"
            rc=0
            "$c" "$root" --library --jobs "$width" --emit "$emit" -o "$dir/$i.cold" 2>"$dir/$i.err" || rc=$?
            if [[ ${uses[i]} == unknown ]]; then
                test "$rc" = 1 && test ! -e "$dir/$i.cold" || exit 1
                rg -Fq "Unknown enum member 'Black'" "$dir/$i.err"
                args+=("$a" "$p" "$dir/$i.frame" invalid)
            else
                test "$rc" = 0 && test -s "$dir/$i.cold" || exit 1
                args+=("$a" "$p" "$dir/$i.frame" ok)
            fi
        done
        TRACE_BODIES=1 "$b/compiler-source-session" frame "$width" "$emit" "$root" "$lib" "${args[@]}" -- --library --emit "$emit" >"$dir/trace" 2>"$dir/frame.err"
        cat "$dir/"[0-9].err > "$dir/cold.err"
        cmp "$dir/cold.err" "$dir/frame.err"
        "$b/checks" enum-edits "$dir/trace" "$emit"
        for i in "${!uses[@]}"; do
            if [[ ${uses[i]} == unknown ]]; then test ! -e "$dir/$i.frame"; continue; fi
            cmp "$dir/$i.cold" "$dir/$i.frame"
            if [[ $width == 4 ]]; then cmp "$dir/$i.cold" "$out/1-$emit/$i.cold"; fi
        done
    done
done
