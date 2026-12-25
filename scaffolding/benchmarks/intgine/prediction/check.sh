#!/usr/bin/env bash
set -euo pipefail

# Run from the repository root. A fresh directory keeps all raw evidence.
build=$(realpath "${1:?Pass the native CMake build directory}")
out=${2:?Pass a fresh artifact directory}
mkdir "$out"
out=$(realpath "$out")
fixture=scaffolding/benchmarks/intgine/prediction
dotnet=${DOTNET:-dotnet}
host_path() {
    if [[ $dotnet == *.exe ]]; then wslpath -w "$1"; else printf '%s\n' "$1"; fi
}
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
"$dotnet" build "$(host_path "$(realpath "$fixture/Prediction.csproj")")" -c Release \
    --artifacts-path "$(host_path "$out/build")" --disable-build-servers > "$out/dotnet.log" 2>&1
oracle=$(host_path "$out/build/bin/Prediction/release/Prediction.dll")

git rev-parse HEAD > "$out/revision"
sha256sum "$fixture"/*.tower "$fixture"/Program.cs "$build/towerc" "$build/tower-execution-tests" > "$out/sources.sha256"
lscpu > "$out/hardware.log"
cat /proc/loadavg > "$out/load-before"
mode=${3:-all}
case "$mode" in all|stable) ;; *) exit 2 ;; esac
"$build/towerc" "$fixture/project.tower" --target x86_64-pc-linux-gnu \
    --cc "${CLANG:-clang-19}" --emit exe -o "$out/project" > "$out/project.build.log" 2>&1
(
    export TOWER_PROJECT_DIR="$PWD/$fixture"
    cd "$out"
    TOWERC="$build/towerc" CC="${CLANG:-clang-19}" TOWER_PROJECT_TARGET=native \
        TOWER_PREDICTION_RUNNER="$build/tower-execution-tests" ./project
) > "$out/effects.build.log" 2>&1

scene=(predicted corrected same clamped corrected undo corrected undo)
pair_paths() {
    pairs=()
    for name in "$@"; do pairs+=("$out/$name.in" "$out/$name.ref"); done
}

for name in predicted corrected same clamped short undo stress; do
    "$dotnet" "$oracle" < "$out/$name.in" > "$out/$name.ref"
    cmp "$out/$name.ref" "$out/$name.clean"
done
cmp "$out/corrected.ref" "$out/clamped.ref"
for sample in $(seq "${SAMPLES:-5}"); do
    /usr/bin/time -f 'wall_s=%e user_s=%U sys_s=%S peak_rss_KiB=%M' -o "$out/scene-clean-$sample.time" \
        "$out/scene" < "$out/predicted.in" > "$out/scene-clean-$sample.out"
    cmp "$out/predicted.ref" "$out/scene-clean-$sample.out"
done

printf 'fixture,backend,sample,exit\n' > "$out/status.csv"
status=0
for sample in $(seq "${SAMPLES:-5}"); do
    cases=(scene-stable boundary-stable)
    if [[ $mode == all ]]; then cases+=(effects-retire scene-delete scene-insert boundary-delete boundary-flip scene-stress); fi
    for case_name in "${cases[@]}"; do
        source=${case_name%-*}
        case "$case_name" in
            scene-stable) pair_paths "${scene[@]}" ;;
            scene-stress) pair_paths stress stress ;;
            effects-retire) pair_paths active retired retired active ;;
            scene-delete) pair_paths corrected short ;;
            scene-insert) pair_paths short corrected ;;
            boundary-stable) pair_paths two capped capped two ;;
            boundary-delete) pair_paths changed one ;;
            boundary-flip) pair_paths two changed ;;
        esac
        for backend in graph fast; do
            prefix="$out/$case_name-$backend-$sample"
            result=0
            /usr/bin/time -f 'wall_s=%e user_s=%U sys_s=%S peak_rss_KiB=%M' -o "$prefix.time" \
                "$build/tower-execution-tests" "$(realpath scaffolding)" intgine-prediction "$backend" \
                "$(realpath "$fixture/$source.tower")" "$prefix.trace" "${pairs[@]}" > "$prefix.raw" 2> "$prefix.log" || result=$?
            printf '%s,%s,%s,%s\n' "$case_name" "$backend" "$sample" "$result" >> "$out/status.csv"
            # Rejected runs can append diagnostics after their last accepted revision.
            # The runner's header includes the phase counters when available.
            awk -F, -v revisions="$((${#pairs[@]} / 2))" -v result="$result" '
                NR == 1 && $1 == "input" && $3 == "guest_dispatched" && $13 == "index_bytes" {
                    width = NF; print; next
                }
                width && NF == width {
                    numeric = 1
                    for (field = 2; field <= NF; field++) if ($field !~ /^[0-9]+$/) numeric = 0
                    if (numeric) { print; rows++; next }
                }
                !result { print FILENAME ": invalid metrics at line " FNR > "/dev/stderr"; exit 1 }
                END {
                    if (!result && rows != revisions) {
                        print FILENAME ": expected " revisions " revisions, found " rows+0 > "/dev/stderr"; exit 1
                    }
                }
            ' "$prefix.raw" > "$prefix.csv"
            if [[ $case_name == scene-stable && $result == 0 ]]; then
                awk -F, '
                    NR == 2 { if ($3 == 0 || $5 == 0) exit 1 }
                    NR == 3 { if ($3 == 0 || $4 == 0 || $5 != 0 || $11 == 0) exit 1 }
                    NR == 4 { if ($3 != 0 || $11 != 0) exit 1 }
                    NR == 5 { if ($3 == 0 || $11 != 0) exit 1 }
                    END { if (NR != 9) exit 1 }
                ' "$prefix.csv"
            fi
            if (( result != 0 )); then status=1; fi
        done
    done
done
sha256sum "$out"/*.in "$out"/*.ref "$out"/*.clean.stdout "$out"/*.clean.stderr \
    "$out"/scene "$out"/boundary "$out"/effects > "$out/fixtures.sha256"
exit "$status"
