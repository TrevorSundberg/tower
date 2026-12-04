#!/usr/bin/env bash
set -euo pipefail
# Run from the scratch directory containing the two source trees and check outputs.
runner=$(realpath "$1")
dotnet=$(realpath "$2")
mkdir paired
d=scaffolding/benchmarks/intgine/standalone
sha256sum "$runner" "$dotnet" {base,candidate}/"$d"/{main,scene,fixed_math}.tower {base,candidate}-check/{scene,libintgine_fixture.so} base-check/build/bin/Standalone/release/Standalone.dll > paired/artifacts.sha256
{ uname -a; lscpu; free -k; uptime; } > paired/host.txt
for input in frozen/*.in; do
    candidate-check/scene < "$input" | cmp - "${input%.in}.out"
done
for revision in ring_positive ring_negative clamped converged; do
    cmp "base-check/$revision.in" "candidate-check/$revision.in"
    cmp "base-check/$revision.out" "candidate-check/$revision.out"
done
run() {
    local arm=$1 backend=$2 sample=$3 label=$4 result=0 revision prefix
    shift 4
    prefix=paired/$label-$backend-$arm-$sample
    local pairs=()
    for revision in "$@"; do pairs+=("$revision.in" "$revision.out"); done
    /usr/bin/time -f '%e,%U,%S,%M' -o "$prefix.time" \
        taskset -c 2 timeout 90 "$runner" "$arm/scaffolding" intgine-prediction "$backend" \
        "$arm/$d/main.tower" "$prefix.trace" "${pairs[@]}" > "$prefix.stdout" 2> "$prefix.stderr" || result=$?
    printf '%s,%s,%s,%s,%s\n' "$label" "$backend" "$arm" "$sample" "$result" >> paired/status.csv
    if [[ $result == 0 ]]; then
        test ! -s "$prefix.stderr"
        awk -F, 'NF != 22 {exit 1}' "$prefix.stdout"
    fi
}
for sample in {0..7}; do
    arms=(base candidate)
    if (( sample % 2 )); then arms=(candidate base); fi
    for backend in graph fast; do
        for arm in "${arms[@]}"; do
            run "$arm" "$backend" "$sample" late_y frozen/1_3_1 frozen/late_y frozen/late_y frozen/1_3_1
            run "$arm" "$backend" "$sample" clamp frozen/clamp_base frozen/clamp_edit frozen/clamp_edit frozen/clamp_base
            if (( sample == 0 )); then
                for label in 1_7_1 1_8_1 8_1_1 9_1_1 17_0_1 17_1_1; do run "$arm" "$backend" "$sample" "$label" "frozen/$label"; done
                run "$arm" "$backend" "$sample" late_flip frozen/1_3_1 frozen/late_flip
                run "$arm" "$backend" "$sample" insert frozen/1_2_1 frozen/1_3_1
                run "$arm" "$backend" "$sample" delete frozen/1_3_1 frozen/1_2_1
                run "$arm" "$backend" "$sample" ring base-check/ring_positive base-check/ring_negative
            fi
        done
    done
done
for count in 17 16385; do
    for arm in base candidate candidate base; do
        out=$(mktemp "paired/native-$count-$arm.XXXXXX")
        LD_LIBRARY_PATH="$PWD/$arm-check" taskset -c 2-5 "$dotnet" base-check/build/bin/Standalone/release/Standalone.dll \
            measure "$count" 128 11 > "$out"
    done
done
uptime >> paired/host.txt
