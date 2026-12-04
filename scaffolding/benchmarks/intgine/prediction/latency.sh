#!/usr/bin/env bash
set -euo pipefail

# Run from the repository root. Use a fresh artifact directory on a local filesystem.
build=$(realpath "${1:?Pass the native CMake build directory}")
out=${2:?Pass a fresh artifact directory}
cpu=${CPU:-2}
samples=${SAMPLES:-7}
mkdir "$out"
out=$(realpath "$out")
fixture=$(realpath scaffolding/benchmarks/intgine/prediction)
dotnet=${DOTNET:-dotnet}
host_path() {
    if [[ $dotnet == *.exe ]]; then wslpath -w "$1"; else printf '%s\n' "$1"; fi
}

SAMPLES=1 bash "$fixture/check.sh" "$build" "$out/frozen" stable
oracle=$(host_path "$out/frozen/build/bin/Prediction/release/Prediction.dll")
for name in predicted corrected same clamped; do
    cp "$out/frozen/$name.in" "$out/8-$name.in"
    cp "$out/frozen/$name.ref" "$out/8-$name.ref"
done
cp "$out/frozen/stress.in" "$out/64-predicted.in"
cp "$out/64-predicted.in" "$out/64-corrected.in"
printf '\376' | dd of="$out/64-corrected.in" bs=1 seek=35 conv=notrunc status=none
cp "$out/64-corrected.in" "$out/64-clamped.in"
printf '\156' | dd of="$out/64-clamped.in" bs=1 seek=36 conv=notrunc status=none
cp "$out/64-corrected.in" "$out/64-same.in"
for name in predicted corrected clamped same; do
    "$dotnet" "$oracle" < "$out/64-$name.in" > "$out/64-$name.ref"
    "$out/frozen/scene" < "$out/64-$name.in" > "$out/64-$name.clean"
    cmp "$out/64-$name.ref" "$out/64-$name.clean"
done
cmp "$out/64-corrected.ref" "$out/64-clamped.ref"
if cmp -s "$out/64-predicted.ref" "$out/64-corrected.ref"; then
    echo "Stress correction did not change output" >&2
    exit 1
fi
sha256sum "$out"/*.in "$out"/*.ref > "$out/inputs.sha256"
{
    uname -a
    taskset -c "$cpu" sh -c 'taskset -pc $$'
    lscpu
    cat /proc/loadavg
    "$dotnet" --version
} > "$out/environment.log"

run() {
    local ticks=$1 backend=$2 label=$3 sample=$4
    shift 4
    local prefix="$out/$ticks-$backend-$label-$sample"
    local transport="$prefix.trace"
    if [[ $backend == fresh-* ]]; then transport="$prefix.out"; fi
    local name result=0
    local pairs=()
    for name in "$@"; do pairs+=("$out/$ticks-$name.in" "$out/$ticks-$name.ref"); done
    taskset -c "$cpu" /usr/bin/time -f '%U,%S,%M' -o "$prefix.process" \
        "$build/tower-execution-tests" "$(realpath scaffolding)" intgine-prediction "$backend" \
        "$fixture/scene.tower" "$transport" "${pairs[@]}" > "$prefix.raw" 2> "$prefix.log" || result=$?
    printf '%s,%s,%s,%s,%s\n' "$ticks" "$backend" "$label" "$sample" "$result" >> "$out/status.csv"
    if (( result != 0 )); then
        printf 'Rejected or failed %s, exit %s\n' "$prefix" "$result" >&2
        return 1
    fi
    if [[ $backend != fresh-* ]]; then
        awk -F, -v label="$label" -v count="$#" '
            NR > 2 && $5 != 0 { bad = 1 }
            NR > 2 && (label == "identical" || (label == "sequence" && NR == 4)) {
                if ($3 != 0 || $11 != 0) bad = 1
            }
            NR > 2 && (label == "clamped" || (label == "sequence" && (NR == 5 || NR == 6))) {
                if ($3 == 0 || $11 != 0) bad = 1
            }
            NR > 2 && (label == "changing" || (label == "sequence" && NR != 4 && NR != 5 && NR != 6)) {
                if ($3 == 0 || $11 == 0) bad = 1
            }
            END { exit bad || NR != count + 1 }
        ' "$prefix.raw"
    fi
}

printf 'ticks,backend,case,sample,exit\n' > "$out/status.csv"
status=0
for ((sample=0; sample<=samples; sample++)); do
    backends=(graph fast)
    if (( sample % 2 )); then backends=(fast graph); fi
    for ticks in 8 64; do
        for backend in "${backends[@]}"; do
            # The first fresh result warms the program. Each retained invocation opens new history.
            run "$ticks" "fresh-$backend" forward "$sample" predicted corrected clamped predicted corrected clamped || status=1
            if [[ $ticks == 8 ]]; then
                run 8 "$backend" sequence "$sample" predicted corrected same clamped corrected predicted corrected predicted || status=1
            else
                run 64 "$backend" changing "$sample" predicted corrected predicted corrected predicted || status=1
                run 64 "$backend" clamped "$sample" corrected clamped corrected clamped || status=1
                run 64 "$backend" identical "$sample" corrected same same same || status=1
            fi
        done
    done
done
export DOTNET_TieredCompilation=0
export WSLENV="${WSLENV:+$WSLENV:}DOTNET_TieredCompilation"
for ticks in 8 64; do
    "$dotnet" "$oracle" --measure "$(host_path "$out/$ticks-corrected.in")" \
        "$(host_path "$out/$ticks-corrected.ref")" > "$out/$ticks-dotnet.csv" || status=1
done
cat /proc/loadavg > "$out/load-after"
exit "$status"
