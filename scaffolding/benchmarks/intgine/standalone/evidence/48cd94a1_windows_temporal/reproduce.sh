#!/usr/bin/env bash
# Reproduce measured standalone evidence with the existing native host and test runner.
set -euo pipefail
source_root=$(realpath "$1")
package=$(realpath "$2")
runner=$(realpath "$3")
dotnet=$(realpath "$4")
mkdir "$5"
out=$(realpath "$5")
source_file=$source_root/scaffolding/benchmarks/intgine/standalone/main.tower
host=("$dotnet" "$package/app/Standalone.dll")
oracle() {
    local name=$1
    "${host[@]}" < "$out/$name.in" > "$out/$name.out"
    "$package/check/scene" < "$out/$name.in" | cmp - "$out/$name.out"
}
generate() {
    local name=$1
    shift
    "${host[@]}" generate "$@" > "$out/$name.in"
    oracle "$name"
}
edit() {
    local name=$1 original=$2 offset=$3 byte=$4
    cp "$out/$original.in" "$out/$name.in"
    printf "\\$(printf '%03o' "$byte")" | dd of="$out/$name.in" bs=1 seek="$offset" conv=notrunc status=none
    oracle "$name"
}
run() {
    local label=$1 expected=$2 result=0 revision
    shift 2
    local prefix=$out/$label-$backend
    local pairs=()
    for revision in "$@"; do pairs+=("$out/$revision.in" "$out/$revision.out"); done
    /usr/bin/time -f 'wall_s=%e user_s=%U sys_s=%S peak_rss_KiB=%M' -o "$prefix.time" \
        timeout 90 "$runner" "$source_root/scaffolding" intgine-prediction "$backend" \
        "$source_file" "$prefix.trace" "${pairs[@]}" > "$prefix.stdout" 2> "$prefix.stderr" || result=$?
    printf '%s,%s,%s\n' "$label" "$backend" "$result" | tee -a "$out/status.csv"
    if [[ $result != "$expected" ]]; then
        cat "$prefix.stdout" "$prefix.stderr" >&2
        return 1
    fi
    if [[ $expected == 1 ]]; then test -s "$prefix.trace"; fi
}
for spec in '1 1 0' '1 1 1' '1 2 1' '1 3 1' '1 7 1' '1 8 1' '8 1 1' '9 1 1' '17 0 1' '17 1 1'; do
    read -r bodies ticks mode <<< "$spec"
    generate "${bodies}_${ticks}_${mode}" "$bodies" "$ticks" "$mode"
done
edit late_y 1_3_1 14 40
edit late_small 1_3_1 13 113
edit late_flip 1_3_1 13 166
edit clamp_y 1_1_1 6 0
edit clamp_base clamp_y 5 100
edit clamp_edit clamp_base 5 110
cmp "$out/clamp_base.out" "$out/clamp_edit.out"
if cmp -s "$out/1_3_1.out" "$out/late_y.out"; then exit 1; fi
for backend in graph fast; do
    for label in 1_1_0 1_1_1 1_7_1 8_1_1 17_0_1; do run "$label" 0 "$label"; done
    run late_y 0 1_3_1 late_y late_y 1_3_1
    run late_small 0 1_3_1 late_small late_small 1_3_1
    run clamp 0 clamp_base clamp_edit clamp_edit clamp_base
    run late_flip 1 1_3_1 late_flip
    run insert 1 1_2_1 1_3_1
    run delete 1 1_3_1 1_2_1
    for label in late_flip insert delete; do
        grep -Fx 'Temporal repair requires a new control path' "$out/$label-$backend.stdout"
    done
    for label in 1_8_1 9_1_1 17_1_1; do
        run "$label" 1 "$label"
        if [[ $backend == graph ]]; then
            grep -Fx 'Temporal opcode history exhausted or missing a producer' "$out/$label-$backend.stdout"
        else
            grep -Fx 'Cannot retain Fast instruction output' "$out/$label-$backend.stdout"
        fi
    done
    for label in late_y late_small clamp; do
        awk -F, -v label="$label" '
            NR==3 || NR==5 {
                writes = label=="late_y" ? 3 : 0
                if ($3<=0 || $4<=0 || $6<=0 || $7!=1 || $8<=0 || $11!=writes) exit 1
            }
            NR==4 && ($3!=0 || $6!=0 || $11!=0) {exit 1}
            END {if (NR!=5) exit 1}
        ' "$out/$label-$backend.stdout"
    done
done
(cd "$out" && sha256sum -- *.in *.out > fixtures.sha256)