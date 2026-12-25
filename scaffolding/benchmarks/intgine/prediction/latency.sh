#!/usr/bin/env bash
set -euo pipefail

# Run from the repository root. Use a fresh artifact directory on a local filesystem.
build=$(realpath "${1:?Pass the native CMake build directory}")
out=${2:?Pass a fresh artifact directory}
cpu=${CPU:-2}
mkdir "$out"
out=$(realpath "$out")
fixture=$(realpath scaffolding/benchmarks/intgine/prediction)
dotnet=${DOTNET:-dotnet}
host_path() {
    if [[ $dotnet == *.exe ]]; then wslpath -w "$1"; else printf '%s\n' "$1"; fi
}

SAMPLES=1 bash "$fixture/check.sh" "$build" "$out/frozen" stable
oracle=$(host_path "$out/frozen/build/bin/Prediction/release/Prediction.dll")
{
    uname -a
    taskset -c "$cpu" sh -c 'taskset -pc $$'
    lscpu
    cat /proc/loadavg
    "$dotnet" --version
} > "$out/environment.log"

status=0
(
    cd "$out" || exit 1
    TOWER_PROJECT_TARGET=latency TOWER_PROJECT_DIR="$fixture" TOWER_PREDICTION_RUNNER="$build/tower-execution-tests" \
        TOWER_PREDICTION_SCENE="$out/frozen/scene" TOWER_PREDICTION_ORACLE="$oracle" DOTNET="$dotnet" \
        taskset -c "$cpu" ./frozen/project
) || status=1
sha256sum "$out"/*.in "$out"/*.ref > "$out/inputs.sha256"
export DOTNET_TieredCompilation=0
export WSLENV="${WSLENV:+$WSLENV:}DOTNET_TieredCompilation"
for ticks in 8 64; do
    "$dotnet" "$oracle" --measure "$(host_path "$out/$ticks-corrected.in")" \
        "$(host_path "$out/$ticks-corrected.ref")" > "$out/$ticks-dotnet.csv" || status=1
done
cat /proc/loadavg > "$out/load-after"
exit "$status"
