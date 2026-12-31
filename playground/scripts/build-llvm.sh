#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
prepare_script_image() {
  if [ -f "$repo/build/browser-wasi/script_runtime.wasm" ]; then
    local wasm="$repo/build/browser-wasi"
    node "$repo/playground/scripts/prepare-script-image.mjs" "$wasm/script_program.json" "$wasm/tower.wasm" \
      "$wasm/script_runtime.wasm" "$wasm/script_recorder.wasm" "$repo/build/browser-wasi-llvm/tower-llvm.wasm" \
      "$repo/scaffolding/examples/editable_program" main.tower scripts/score.tower scripts/points.tower
  fi
  # The landing page compiles these Foundation images with this tower.wasm.
  node "$repo/playground/scripts/prepare-landing-demos.mjs" "$repo/build/browser-wasi/landing_demos.json" \
    "$repo/build/browser-wasi/tower.wasm"
}
if [[ ${1:-} == --script-only && $# == 1 ]]; then
  test -f "$repo/build/browser-wasi/script_runtime.wasm"
  prepare_script_image
  exit
fi
sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
bootstrap="$(bash "$repo/playground/scripts/build-bootstrap.sh")"
revision="$(git -C "$repo/third_party/llvm-project" rev-parse HEAD)"
cross="${TOWER_LLVM_WASM_BUILD:-$HOME/.cache/tower/llvm-wasi-$revision}"
package_project() {
  local tools
  if [ "${TOWER_BROWSER_CROSS:-OFF}" = ON ]; then
    tools="$(TOWER_BOOTSTRAP_COMPILER="$bootstrap" bash "$repo/playground/scripts/build-bootstrap.sh" --tools package_compiler_project)"
    mkdir -p "$cross/compiler-project-gzip"
    "$tools/package_compiler_project" "$repo" "$repo/build/browser-wasi" "$cross" \
      "$repo/build/compiler-project" "$cross/compiler-project-gzip"
  fi
}
case "$*" in
  --package-only) package_project; prepare_script_image; exit ;;
  --project-only) package_project; exit ;;
  ''|--reactors-only) ;;
  *) echo 'Usage: build-llvm.sh [--reactors-only|--package-only|--project-only|--script-only]' >&2; exit 2 ;;
esac
source="${TOWER_LLVM_SOURCE_DIR:-$(bash "$repo/playground/scripts/cache-llvm-source.sh")}"
prepare_tools="$(TOWER_BOOTSTRAP_COMPILER="$bootstrap" bash "$repo/playground/scripts/build-bootstrap.sh" --tools prepare_llvm)"
# Native tablegen must be built with the same LLVM source revision. Keep the
# large intermediate builds on the Linux filesystem when called through WSL.
host="${TOWER_LLVM_HOST_BUILD:-$HOME/.cache/tower/llvm-tablegen-$revision}"
# Windows Git checkouts may use CRLF. These upstream shell scripts must have LF
# for sh under WSL. Restore their exact original bytes when this build exits.
backup="$(mktemp -d)"
restore_scripts() {
  "$prepare_tools/prepare_llvm" "$source" --restore-scripts "$backup"
}
trap restore_scripts EXIT
"$prepare_tools/prepare_llvm" "$source" --prepare-scripts "$backup"
if [ ! -f "$host/build.ninja" ]; then
  cmake -S "$source/llvm" -B "$host" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
  -DLLVM_HOST_TRIPLE="$(clang -dumpmachine)" \
  -DLLVM_TARGETS_TO_BUILD=WebAssembly -DLLVM_INCLUDE_TESTS=OFF \
  -DLLVM_INCLUDE_BENCHMARKS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF -DLLVM_ENABLE_ZSTD=OFF
fi
cmake --build "$host" --target llvm-tblgen --parallel "${TOWER_BUILD_JOBS:-6}"
cmake -S "$repo" -B "$cross" -G Ninja \
  -DCMAKE_PROJECT_scaffolding_INCLUDE="$repo/cmake/TowerBackend.cmake" \
  -DCMAKE_TOOLCHAIN_FILE="$sdk/share/cmake/wasi-sdk-p1.cmake" \
  -DCMAKE_BUILD_TYPE=Release -DTOWER_BROWSER=ON -DTOWER_BROWSER_LLVM=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$bootstrap" \
  -DLLVM_ENABLE_ASSERTIONS=OFF \
  -DTOWER_BROWSER_CROSS="${TOWER_BROWSER_CROSS:-OFF}" \
  -DTOWER_LLVM_SOURCE_DIR="$source" \
  -DLLVM_TABLEGEN="$host/bin/llvm-tblgen" -DLLVM_NATIVE_TOOL_DIR="$host/bin"
targets=(tower-browser-llvm)
if [ "${TOWER_BROWSER_CROSS:-OFF}" = ON ]; then targets+=(tower-browser-cross tower-release-cross); fi
cmake --build "$cross" --target "${targets[@]}" --parallel "${TOWER_BUILD_JOBS:-6}"
mkdir -p "$repo/build/browser-wasi-llvm"
cp "$cross/tower-llvm.wasm" "$repo/build/browser-wasi-llvm/tower-llvm.wasm"
"$sdk/bin/llvm-strip" "$repo/build/browser-wasi-llvm/tower-llvm.wasm"
if [ "${TOWER_BROWSER_CROSS:-OFF}" = ON ]; then
  # Share the release image between browser downloads and offline packages.
  # package_project uses tower-cross.wasm, the editable browser-only link.
  cp "$cross/tower-release.wasm" "$repo/build/browser-wasi-llvm/tower-cross.wasm"
  "$sdk/bin/llvm-strip" "$repo/build/browser-wasi-llvm/tower-cross.wasm"
fi

if [[ ${1:-} != --reactors-only ]]; then package_project; prepare_script_image; fi
