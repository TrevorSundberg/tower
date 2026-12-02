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
core_budget=595  # Reserve the final five seconds for process-group termination.
printf 'Starting native, ASan and TSan core checks\n'
# Verify the normal pin once. An explicit predecessor override still passes through.
bootstrap="$(timeout --kill-after=5s "${core_budget}s" bash playground/scripts/build-bootstrap.sh)" || {
  result=$?
  printf 'Core bootstrap verification failed in %ds (exit %d)\n' "$((SECONDS - started))" "$result" >&2
  exit "$result"
}
export TOWER_BOOTSTRAP_COMPILER="$bootstrap"
native="${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}"
budget="${TOWER_BUILD_JOBS:-4}"
if ! [[ $budget =~ ^[1-9][0-9]{0,8}$ ]]; then
  echo 'TOWER_BUILD_JOBS must be a positive integer' >&2
  exit 2
fi
lanes=3
if (( budget < lanes )); then lanes=$budget; fi
# A two-slot host starts both sanitizer builds together. At width three all
# modes start together. Each child owns a separate CMake tree.
order=(native address thread)
if (( lanes == 2 )); then order=(address thread native); fi
lane_args=()
for i in "${!order[@]}"; do
  jobs=$((budget / lanes + (i < budget % lanes)))
  lane_args+=("${order[i]}" "$jobs")
done
printf 'Core build jobs: %s=%s %s=%s %s=%s\n' "${lane_args[@]}"
# With two lanes the first returned slot starts native. With three, native
# has its own reservation from launch. Each sanitizer returns its grant once.
unset TOWER_CORE_CTEST_JOBS_FILE
if (( lanes > 1 )); then
  core_state=$(mktemp -d)
  trap 'rm -rf -- "$core_state"' EXIT
  export TOWER_CORE_CTEST_JOBS_FILE="$core_state/jobs"
  available=0
  if (( lanes == 3 )); then available=${lane_args[1]}; fi
  printf '%d' "$available" >"$TOWER_CORE_CTEST_JOBS_FILE"
fi
# Include the preceding pin verification in the budget and allow five seconds
# for the whole process group to stop before enforcing the ten-minute ceiling.
remaining=$((core_budget - (SECONDS - started)))
if (( remaining < 1 )); then echo 'Core time budget exhausted during bootstrap verification' >&2; exit 124; fi
if printf '%s\n' "${lane_args[@]}" | timeout --kill-after=5s "${remaining}s" xargs -n 2 -P "$lanes" bash playground/scripts/check-core-lane.sh; then
  printf 'Native, ASan and TSan core checks passed in %ds (including builds)\n' "$((SECONDS - started))"
else
  result=$?
  printf 'Core checks failed in %ds (runner exit %d)\n' "$((SECONDS - started))" "$result" >&2
  exit "$result"
fi
if [[ ${1:-} == --core ]]; then exit 0; fi
if (( lanes > 1 )); then
  rm -r -- "$core_state"
  trap - EXIT
  unset TOWER_CORE_CTEST_JOBS_FILE
fi

bash playground/scripts/check-language-ci.sh
revision=$(git rev-parse --verify HEAD)
ci_output="$repo/build/jenkins-checks"
mkdir -p "$ci_output"
(
  stage=$(mktemp -d "$ci_output/.link-checks.XXXXXXXX")
  trap 'rm -rf -- "$stage"' EXIT
  bash playground/scripts/check-hosted-elf.sh link "$revision" "$stage/images"
  bash playground/scripts/check-hosted-elf.sh execute "$revision" "$stage/images"
  artifact="hosted-elf-$revision.tar.gz"
  tar -czf "$stage/$artifact" -C "$stage/images" x64 arm64
  (cd "$stage" && sha256sum "$artifact" > "$artifact.sha256")
  mv "$stage/$artifact" "$stage/$artifact.sha256" "$ci_output/"
  (cd "$ci_output" && sha256sum --check "$artifact.sha256")
)

sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
llvm_bin="$("${LLVM_CONFIG:-llvm-config-19}" --bindir)"
llvm_lib="$("${LLVM_CONFIG:-llvm-config-19}" --libdir)"
bash playground/scripts/setup-wasi.sh
"${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}/bin/check_core" wasi "$repo" "${TOWER_HOST_WASI_TEST_BUILD:-$HOME/.cache/tower/host-wasi-tests}" "$bootstrap" "$sdk"
tools="$(bash playground/scripts/build-bootstrap.sh --tools verify_bootstrap_symbols)"
"$tools/verify_bootstrap_symbols" --compare "$bootstrap" "$native/towerc" "$repo/scaffolding" "$native" "$llvm_bin/llvm-nm" "$repo/build/bootstrap-check" --jobs "$budget"
bash playground/scripts/build-wasm.sh --ide-test-only
native_sha=$(sha256sum "$native/towerc")
reactor_sha=$(sha256sum build/browser-wasi/tower.wasm)
npm ci --prefix playground
TOWER_TEST_WASM="$repo/build/browser-wasi/tower.wasm" npm run test:ide --prefix playground
bash playground/scripts/check-linux-linkers.sh --accepted "${native_sha%% *}" "${reactor_sha%% *}"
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
TOWER_REQUIRE_BACKENDS=1 npm run test:browser --prefix playground -- --reporter=list
npm run test:deployment --prefix playground
printf 'Linux build and local deployment validation passed. Website: playground/dist/\n'
