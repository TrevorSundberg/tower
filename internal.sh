#!/usr/bin/env bash
# Complete Linux validation; also usable directly with the documented tools.
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
cd "$repo"
if (( $# > 1 )) || { (( $# == 1 )) && [[ $1 != --core ]]; }; then
  echo 'Usage: internal.sh [--core]' >&2
  exit 2
fi
started=$SECONDS
printf 'Starting native language checks\n'
# Verify the normal pin once. An explicit predecessor override still passes through.
bootstrap="$(bash playground/scripts/build-bootstrap.sh)"
export TOWER_BOOTSTRAP_COMPILER="$bootstrap"
native="${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}"
bash playground/scripts/build-native.sh -DTOWER_DRIVER_TESTS=ON -DTOWER_FORMAT_TESTS=ON
cmake --build "$native" --target tower-driver-tests tower-format-tests --parallel "${TOWER_BUILD_JOBS:-2}"
ctest --test-dir "$native" -R '^(tower-format|tower-driver-formatting)$' --no-tests=error --output-on-failure
tools="$(bash playground/scripts/build-bootstrap.sh --tools verify_compiler)"
"$tools/verify_compiler" --development-package "$repo/build/native/towerc" "$repo/scaffolding/tests" "$repo/build/distribution"
core_tools="$(bash playground/scripts/build-bootstrap.sh --tools check_core)"
"$core_tools/check_core" native "$repo" "${TOWER_CORE_TEST_BUILD:-$HOME/.cache/tower/core}" "$bootstrap"
printf 'Native language checks passed in %ds (including build)\n' "$((SECONDS - started))"
if [[ ${1:-} == --core ]]; then exit 0; fi

sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
llvm_bin="$("${LLVM_CONFIG:-llvm-config-19}" --bindir)"
llvm_lib="$("${LLVM_CONFIG:-llvm-config-19}" --libdir)"
bash playground/scripts/setup-wasi.sh
"$core_tools/check_core" wasi "$repo" "${TOWER_HOST_WASI_TEST_BUILD:-$HOME/.cache/tower/host-wasi-tests}" "$bootstrap" "$sdk"
tools="$(bash playground/scripts/build-bootstrap.sh --tools verify_bootstrap_symbols)"
"$tools/verify_bootstrap_symbols" --compare "$bootstrap" "$native/towerc" "$repo/scaffolding" "$native" "$llvm_bin/llvm-nm" "$repo/build/bootstrap-check"
bash playground/scripts/build-wasm.sh --ide-test-only
npm ci --prefix playground
npm run test:ide --prefix playground
# The compiler project and the static site both consume build/browser-wasi.
bash playground/scripts/build-wasm.sh --with-llvm -DTOWER_IDE_TESTS=OFF
TOWER_WORK_TESTS=ON bash playground/scripts/build-threads.sh
TOWER_BROWSER_CROSS=ON bash playground/scripts/build-llvm.sh
(cd build/linking && "$native/tower-driver-tests" --linking "$native/towerc" "$repo/scaffolding" \
  "$llvm_bin/clang" "$llvm_bin/llvm-ar" "$sdk/bin/wasm-ld" "$repo/build/linking/wasm-fixture.a" "$llvm_lib/libLLVM.so")
tools="$(bash playground/scripts/build-bootstrap.sh --tools package_targets)"
"$tools/package_targets" "$repo/build/native/share/tower" "$repo/scaffolding/targets" "$llvm_bin/clang" "$repo/build/targets"
mkdir -p build/target-checks
(cd build/target-checks && "$native/tower-driver-tests" --target-packs "$native/towerc" "$repo/scaffolding" "$llvm_bin" "$repo/build/targets")
(cd build/linking && "$native/tower-driver-tests" --windows-linking "$native/towerc" "$repo/scaffolding" \
  "$llvm_bin/clang" "$llvm_bin/llvm-ar" "$llvm_bin/lld-link" "${TOWER_KERNEL32:-$repo/build/targets/kernel32.lib}")
(cd playground && npx playwright install chromium)
# The site build and the isolated packaging test run the same host program on
# different inputs. Compile that program once for this frozen checkout.
packager=${TOWER_PLAYGROUND_ASSET_PACKAGER:-}
if [[ -z $packager ]]; then
  tools="$(bash playground/scripts/build-bootstrap.sh --tools package_playground_assets)"
  packager="$tools/package_playground_assets"
fi
TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 TOWER_REQUIRE_BACKENDS=1 npm run build --prefix playground
TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 npm run test:node --prefix playground
(cd build/cross && "$native/tower-driver-tests" --browser-exports "$(command -v qemu-aarch64 || true)")
TOWER_REQUIRE_BACKENDS=1 npm run test:browser --prefix playground
npm run test:deployment --prefix playground
printf 'Linux build and local deployment validation passed. Website: playground/dist/\n'
