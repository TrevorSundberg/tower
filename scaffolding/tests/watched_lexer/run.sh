#!/usr/bin/env bash
# Filesystem and process transport. Every changed save has a fresh output path.
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
probe=$(realpath "${1:?watched-lexer}")
compiler=$(realpath "${2:?ordinary compiler}")
out=$(realpath -m "${3:?new output directory}")
cd "$root"
mkdir "$out"
mkdir "$out/inputs" "$out/project"
d="$out/inputs"
t=scaffolding/tests/temporal_lexer
example=scaffolding/examples/script_import/scripts
entry="$out/project/score.tower"
target="$out/project/offset.tower"
cp "$example/score.tower" "$entry"
cp "$example/offset.tower" "$d/original.tower"
cp "$t/inputs/"*.tower "$d/"
{ cat "$d/original.tower"; echo '// label A'; } > "$d/comment_a.tower"
sed 's/label A/label B/' "$d/comment_a.tower" > "$d/comment_b.tower"
sed 's/label B/label B expanded/' "$d/comment_b.tower" > "$d/wide_comment.tower"
sed 's/+ 5/+ 8/' "$d/comment_b.tower" > "$d/eight.tower"
sed 's/+ 8/+ 18/' "$d/eight.tower" > "$d/eighteen.tower"
sed 's/label A/label B/' "$d/location.tower" > "$d/location_b.tower"
sed '/label A/a\    // inserted line' "$d/location.tower" > "$d/newline.tower"
sed '/return/i \\' "$d/position.tower" > "$d/shifted.tower"
sed 's/label A/label B/' "$d/string_a.tower" > "$d/string_b.tower"
sed 's@// return@   return@' "$d/delimiter.tower" > "$d/active.tower"
sed '/label A/a\    // inserted line' "$d/bad.tower" > "$d/bad_shifted.tower"
sed 's@/#@/!@' "$d/grammar.tower" > "$d/changed_rule.tower"
names=(original original comment_a comment_b eight eighteen location location_b newline position shifted string_a string_b delimiter active grammar changed_rule grammar bad bad_shifted original comment_b wide_comment)
expects=(ok repeat ok stop spell ok ok stop ok ok ok ok spell ok ok ok invalid ok invalid invalid ok ok ok)
scores=(42 42 42 42 48 68 42 42 42 - - 130 132 42 18 42 - 42 - - 42 42 42)
tc=bootstrap/linux-x64/towerc
"$tc" "$t/guest.tower" --jobs 1 --library -o "$out/guest.o"
for emit in object foundation; do
    p="$out/$emit"
    mkdir "$p"
    args=()
    for i in "${!names[@]}"; do
        cp "$d/${names[i]}.tower" "$target"
        status=0
        "$compiler" "$entry" --jobs 1 --library --emit "$emit" -o "$p/$i.cold" 2>"$p/$i.cold.err" || status=$?
        if [[ ${expects[i]} == invalid ]]; then test "$status" = 1; test ! -e "$p/$i.cold"
        else test "$status" = 0; test -s "$p/$i.cold"; fi
        args+=("$d/${names[i]}.tower" "$p/$i.shared" "${expects[i]}")
        cat "$p/$i.cold.err" >> "$p/cold.err"
    done
    CHECK_LOAN=1 TRACE_TOKENS=1 TIME_HITS=1 "$probe" shared "$emit" "$entry" "$target" "${args[@]}" > "$p/trace" 2>"$p/shared.err"
    cmp "$p/cold.err" "$p/shared.err"
    for i in "${!names[@]}"; do
        if [[ ${expects[i]} == invalid ]]; then test ! -e "$p/$i.shared"; continue; fi
        actual="$p/$i.shared"
        if [[ ${expects[i]} == repeat ]]; then test ! -e "$actual"; actual="$p/$((i-1)).shared"; fi
        cmp "$p/$i.cold" "$actual"
        if [[ $emit == object ]]; then
            for mode in cold shared; do
                product="$actual"
                if [[ $mode == cold ]]; then product="$p/$i.cold"; fi
                "$tc" --sysroot "${TOWER_SYSROOT:-/}" --link-executable "$out/guest.o" "$product" -o "$p/guest"
                "$p/guest" P0 Q0 P1 > "$p/$i.$mode.calls"
            done
            cmp "$p/$i.cold.calls" "$p/$i.shared.calls"
            if [[ ${scores[i]} != - ]]; then head -1 "$p/$i.shared.calls" | grep -Fx "score=${scores[i]} calls=1"; fi
        fi
    done
done
before=$(sed -n '1s/^score=\([0-9]*\) calls=1$/\1/p' "$out/object/9.shared.calls")
after=$(sed -n '1s/^score=\([0-9]*\) calls=1$/\1/p' "$out/object/10.shared.calls")
test -n "$before"
test -n "$after"
test "$((after - before))" = 2
grep -F 'offset.tower:5:12:' "$out/object/18.cold.err"
grep -F 'offset.tower:6:12:' "$out/object/19.cold.err"
grep -F 'No token rule matches source' "$out/object/16.cold.err"
grep -F 'label A' "$out/foundation/6.shared"
grep -F 'label B' "$out/foundation/7.shared"
grep -F 'inserted line' "$out/foundation/8.shared"
