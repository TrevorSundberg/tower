#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
if [ ! -x "$sdk/bin/clang++" ]; then
  echo 'Set WASI_SDK_PATH or first run playground/scripts/setup-wasi.sh' >&2
  exit 1
fi
bootstrap="$(bash "$repo/playground/scripts/build-bootstrap.sh")"
cmake "$@" -S "$repo" -B "$repo/build/browser-wasi" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$sdk/share/cmake/wasi-sdk-p1.cmake" \
  -DCMAKE_BUILD_TYPE=Release -DTOWER_BROWSER=ON -DTOWER_BOOTSTRAP_COMPILER="$bootstrap"
cmake --build "$repo/build/browser-wasi" --parallel "${TOWER_BUILD_JOBS:-4}"
mkdir -p "$repo/build/linking"
# This small post-build fixture is serial; it does not inherit CMake cache options.
"$bootstrap" "$repo/scaffolding/tests/foreign_fixture.tower" --jobs 1 --library --target wasm32-unknown-unknown -o "$repo/build/linking/wasm-fixture.o"
"$sdk/bin/llvm-ar" rcs "$repo/build/linking/wasm-fixture.a" "$repo/build/linking/wasm-fixture.o"
node "$repo/playground/scripts/prepare-script-image.mjs" "$repo/build/browser-wasi" "$repo/scaffolding" \
  "$repo/scaffolding/examples/editable_program" main.tower scripts/score.tower scripts/points.tower
