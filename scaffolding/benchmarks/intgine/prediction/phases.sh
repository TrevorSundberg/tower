#!/usr/bin/env bash
set -euo pipefail

# Run from the pinned repository root using the accepted latency.sh fixtures.
binary=$(realpath "${1:?Pass the instrumented tower-execution-tests}")
inputs=$(realpath "${2:?Pass the accepted latency.sh output directory}")
out=$(realpath "${3:?Pass an existing output directory}")
cpu=${CPU:-2}
fixture=$(realpath scaffolding/benchmarks/intgine/prediction)
[[ $inputs != "$out" ]] || { echo "Use a separate phase output directory" >&2; exit 1; }
{ uname -sr; lscpu; cat /proc/loadavg; } > "$out/environment.log"
"${TOWERC:-$PWD/bootstrap/linux-x64/towerc}" "$fixture/project.tower" --cc "${CLANG:-clang-19}" -o "$out/project"
(
    cd "$out"
    TOWER_PROJECT_TARGET=phases TOWER_PROJECT_DIR="$fixture" TOWER_PREDICTION_RUNNER="$binary" \
        TOWER_PREDICTION_INPUTS="$inputs" taskset -c "$cpu" ./project
)
cat /proc/loadavg > "$out/load-after"
