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
status=0
(
    export TOWER_PROJECT_DIR="$PWD/$fixture"
    cd "$out" || exit 1
    TOWERC="$build/towerc" CC="${CLANG:-clang-19}" TOWER_PROJECT_TARGET="$mode" \
        DOTNET="$dotnet" TOWER_PREDICTION_ORACLE="$oracle" \
        TOWER_PREDICTION_RUNNER="$build/tower-execution-tests" ./project
) > "$out/effects.build.log" 2>&1 || status=$?
sha256sum "$out"/*.in "$out"/*.ref "$out"/*.clean.stdout "$out"/*.clean.stderr \
    "$out"/scene "$out"/boundary "$out"/effects > "$out/fixtures.sha256"
exit "$status"
