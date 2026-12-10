#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
bootstrap="$(bash "$repo/playground/scripts/build-bootstrap.sh")"
output="$repo/build/browser-wasi-threads"
build=${TOWER_WASI_THREADS_BUILD:-$output}
cmake "$@" -S "$repo" -B "$build" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$repo/cmake/WasiThreads.cmake" \
  -DWASI_SDK_PREFIX="$sdk" -DCMAKE_BUILD_TYPE=Release \
  -DTOWER_BROWSER=ON -DTOWER_BROWSER_THREADS=ON \
  -DTOWER_WORK_TESTS="${TOWER_WORK_TESTS:-ON}" \
  -DTOWER_BOOTSTRAP_COMPILER="$bootstrap"
cmake --build "$build" --parallel "${TOWER_BUILD_JOBS:-4}"
if [[ $build != "$output" ]]; then
  mkdir -p "$output"
  cp "$build/tower.wasm" "$output/"
  if [[ ${TOWER_WORK_TESTS:-ON} == ON ]]; then cp "$build/tower-work-tests.wasm" "$output/"; fi
fi
