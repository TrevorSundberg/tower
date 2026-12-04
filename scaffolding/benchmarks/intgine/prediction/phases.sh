#!/usr/bin/env bash
set -euo pipefail

# Run from the pinned repository root using the accepted latency.sh fixtures.
binary=$(realpath "${1:?Pass the instrumented tower-execution-tests}")
inputs=$(realpath "${2:?Pass the accepted latency.sh output directory}")
out=$(realpath "${3:?Pass an existing output directory}")
cpu=${CPU:-2}
samples=${SAMPLES:-4}
fixture=$(realpath scaffolding/benchmarks/intgine/prediction)
receipt="$fixture/evidence/06f23288/inputs.sha256"
(cd "$inputs" && sha256sum -c "$receipt")
{ uname -sr; lscpu; cat /proc/loadavg; } > "$out/environment.log"

run() {
    local ticks=$1 backend=$2 label=$3 sample=$4
    shift 4
    local name prefix="$out/$ticks-$backend-$label-$sample"
    local pairs=()
    for name in "$@"; do pairs+=("$inputs/$ticks-$name.in" "$inputs/$ticks-$name.ref"); done
    local transport="$prefix.trace"
    if [[ $backend == fresh-* ]]; then transport="$prefix.out"; fi
    taskset -c "$cpu" "$binary" "$(realpath scaffolding)" intgine-prediction "$backend" \
        "$fixture/scene.tower" "$transport" "${pairs[@]}" > "$prefix.raw"
    if [[ $backend != fresh-* ]]; then
        cmp "$transport" "$inputs/$ticks-$backend-$label-$sample.trace"
        awk -F, 'NR > 1 && ($2 != $14+$15+$16+$17 || $5 != 0 && NR > 2) { exit 1 }' "$prefix.raw"
    fi
}

for ((sample=0; sample<=samples; sample++)); do
    backends=(graph fast)
    if (( sample % 2 )); then backends=(fast graph); fi
    for ticks in 8 64; do
        for backend in "${backends[@]}"; do
            run "$ticks" "fresh-$backend" forward "$sample" predicted corrected clamped predicted corrected clamped
            if [[ $ticks == 8 ]]; then
                run 8 "$backend" sequence "$sample" predicted corrected same clamped corrected predicted corrected predicted
            else
                run 64 "$backend" changing "$sample" predicted corrected predicted corrected predicted
                run 64 "$backend" clamped "$sample" corrected clamped corrected clamped
                run 64 "$backend" identical "$sample" corrected same same same
            fi
        done
    done
done
cat /proc/loadavg > "$out/load-after"