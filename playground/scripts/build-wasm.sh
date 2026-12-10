#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
if [ ! -x "$sdk/bin/clang++" ]; then
  echo 'Set WASI_SDK_PATH or first run playground/scripts/setup-wasi.sh' >&2
  exit 1
fi
mode=standalone
case ${1:-} in
  --ide-test-only) mode=ide; shift; set -- "$@" -DTOWER_IDE_TESTS=ON ;;
  --with-llvm) mode=llvm; shift ;;
esac
bootstrap="$(bash "$repo/playground/scripts/build-bootstrap.sh")"
output="$repo/build/browser-wasi"
build=${TOWER_WASI_BUILD:-$output}
cmake "$@" -S "$repo" -B "$build" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$sdk/share/cmake/wasi-sdk-p1.cmake" \
  -DCMAKE_BUILD_TYPE=Release -DTOWER_BROWSER=ON -DTOWER_BOOTSTRAP_COMPILER="$bootstrap"
# test-ide.mjs loads only tower.wasm. Keep the common object files for the
# release configuration; the full build below produces the package fixtures.
if [[ $mode == ide ]]; then
  cmake --build "$build" --target tower-browser --parallel "${TOWER_BUILD_JOBS:-4}"
  if [[ $build != "$output" ]]; then mkdir -p "$output"; cp "$build/tower.wasm" "$output/"; fi
  exit 0
fi
cmake --build "$build" --parallel "${TOWER_BUILD_JOBS:-4}"
if [[ $build != "$output" ]]; then
  mkdir -p "$output"
  cp "$build"/{tower,script_runtime,script_watch,stream_history}.wasm "$output/"
fi
# LLVM may lower checked 64-bit products in a wasm32 game to compiler-rt.
"$sdk/bin/clang" --target=wasm32-unknown-unknown -O2 -ffreestanding -c \
  "$repo/third_party/llvm-project/compiler-rt/lib/builtins/multi3.c" -o "$repo/build/browser-wasi/frame-math.o"
mkdir -p "$repo/build/linking"
# This small post-build fixture is serial; it does not inherit CMake cache options.
"$bootstrap" "$repo/scaffolding/tests/foreign_fixture.tower" --jobs 1 --library --target wasm32-unknown-unknown -o "$repo/build/linking/wasm-fixture.o"
"$sdk/bin/llvm-ar" rcs "$repo/build/linking/wasm-fixture.a" "$repo/build/linking/wasm-fixture.o"
# build-llvm.sh prepares this image with the final LLVM reactor in a paired build.
if [[ $mode == llvm ]]; then
  if [[ ! -s "$repo/build/browser-wasi/script_runtime.wasm" ]]; then
    echo 'Paired LLVM build requires build/browser-wasi/script_runtime.wasm' >&2
    exit 1
  fi
  exit 0
fi
node "$repo/playground/scripts/prepare-script-image.mjs" "$repo/build/browser-wasi" "$repo/scaffolding" \
  "$repo/scaffolding/examples/editable_program" main.tower scripts/score.tower scripts/points.tower
