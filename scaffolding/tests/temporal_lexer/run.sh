#!/usr/bin/env bash
# Native process and file transport for the Tower checks. Keep individual
# compiler products and raw diagnostics for comparison with fresh processes.
set -euo pipefail
src=$(cd "$(dirname "$0")/../../.." && pwd)
b=$(realpath "${1:?native build directory}")
p=$(realpath "${2:?empty output directory}")
t="$src/scaffolding/tests/temporal_lexer"
example="$src/scaffolding/examples/script_import/scripts"
export PATH="$(llvm-config-19 --bindir):$PATH"
mkdir "$p/inputs" "$p/project"
d="$p/inputs"
root="$p/project/score.tower"
offset="$p/project/offset.tower"
cp "$example/score.tower" "$root"
cp "$example/offset.tower" "$d/original.tower"
cp "$example/score.tower" "$d/first.tower"
sed 's/bytes\[0\]/bytes[1]/' "$d/first.tower" > "$d/second.tower"
{ cat "$d/original.tower"; echo '// label A'; } > "$d/comment_a.tower"
sed 's/label A/label B/' "$d/comment_a.tower" > "$d/comment_b.tower"
sed 's/+ 5/+ 8/' "$d/comment_b.tower" > "$d/eight.tower"
cp "$t/inputs/"*.tower "$d/"
sed '/return/i \\' "$d/position.tower" > "$d/position_shifted.tower"
sed 's/label A/label B/' "$d/location.tower" > "$d/location_b.tower"
sed '/label A/a\    // inserted line' "$d/location.tower" > "$d/newline.tower"
sed 's/label A/label B/' "$d/string_a.tower" > "$d/string_b.tower"
sed 's@// return@   return@' "$d/delimiter.tower" > "$d/active.tower"
sed '/label A/a\    // inserted line' "$d/bad.tower" > "$d/bad_shifted.tower"
sed 's@/#@/!@' "$d/grammar.tower" > "$d/changed_rule.tower"
"$src/bootstrap/linux-x64/towerc" "$t/guest.tower" --jobs 1 --library -o "$p/guest.o"
for group in offset input; do
    cp "$d/first.tower" "$root"
    cp "$d/original.tower" "$offset"
    if [[ "$group" == offset ]]; then
        target="$offset"
        names=(original comment_a comment_b eight location location_b newline string_a string_b delimiter active bad bad_shifted grammar changed_rule grammar grammar position position_shifted)
        expects=(ok ok converge ok ok converge ok ok converge ok ok invalid invalid ok invalid ok repeat ok ok)
        scores=(42 42 42 48 42 42 42 130 132 42 18 - - 42 - 42 42 position position)
    else
        target="$root"
        names=(first second second first)
        expects=(ok ok repeat ok)
        scores=(42 42 42 42)
    fi
    for emit in object foundation; do
        o="$p/$group-$emit"
        mkdir "$o"
        args=()
        : > "$o/cold.err"
        for i in "${!names[@]}"; do
            cp "$d/${names[i]}.tower" "$target"
            status=0
            "$b/towerc" "$root" --jobs 1 --library --emit "$emit" -o "$o/$i.cold" 2>"$o/$i.cold.err" || status=$?
            if [[ "${expects[i]}" == invalid ]]; then
                test "$status" = 1
                test ! -e "$o/$i.cold"
            else
                test "$status" = 0
                test -s "$o/$i.cold"
            fi
            cat "$o/$i.cold.err" >> "$o/cold.err"
            args+=("$d/${names[i]}.tower" "$o/$i.retained" "${expects[i]}")
        done
        "$b/lexer-check" check "$emit" "$root" "$target" "${args[@]}" >"$o/callbacks" 2>"$o/retained.err"
        cmp "$o/cold.err" "$o/retained.err"
        for i in "${!names[@]}"; do
            if [[ "${expects[i]}" == invalid ]]; then test ! -e "$o/$i.retained"; continue; fi
            cmp "$o/$i.cold" "$o/$i.retained"
            if [[ "$emit" != object ]]; then continue; fi
            for mode in cold retained; do
                clang "$p/guest.o" "$o/$i.$mode" -o "$o/guest"
                "$o/guest" P0 Q0 P1 > "$o/$i.$mode.calls"
            done
            cmp "$o/$i.cold.calls" "$o/$i.retained.calls"
            if [[ "${scores[i]}" == position ]]; then continue; fi
            head -1 "$o/$i.retained.calls" | grep -Fx "score=${scores[i]} calls=1"
        done
    done
done
grep -F 'label A' "$p/offset-foundation/4.retained"
grep -F 'label B' "$p/offset-foundation/5.retained"
grep -F 'inserted line' "$p/offset-foundation/6.retained"
grep -F 'offset.tower:5:12:' "$p/offset-object/11.cold.err"
grep -F 'offset.tower:6:12:' "$p/offset-object/12.cold.err"
grep -F 'No token rule matches source' "$p/offset-object/14.cold.err"
grep -Fx 'score=44 calls=2' "$p/input-object/0.retained.calls"
grep -Fx 'score=42 calls=3' "$p/input-object/0.retained.calls"
grep -Fx 'score=42 calls=2' "$p/input-object/1.retained.calls"
grep -Fx 'score=44 calls=3' "$p/input-object/1.retained.calls"
before=$(sed -n '1s/^score=\([0-9]*\) calls=1$/\1/p' "$p/offset-object/17.retained.calls")
after=$(sed -n '1s/^score=\([0-9]*\) calls=1$/\1/p' "$p/offset-object/18.retained.calls")
test -n "$before" && test -n "$after" && test "$((after - before))" = 2
