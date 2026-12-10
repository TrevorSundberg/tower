#!/usr/bin/env bash
# Complete Linux validation; also usable directly with the documented tools.
set -Eeu -o pipefail
release_failure() {
  printf 'Release failure (exit %d) in %s, %s:%s: %s\n' "$1" "${release_phase:-core checks}" "$2" "$3" "$4" >&2
}
trap 'release_failure "$?" "${BASH_SOURCE[0]}" "$LINENO" "$BASH_COMMAND"' ERR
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
unset TOWER_CORE_CTEST_JOBS_FILE TOWER_RELEASE_CHECK_DIR
if (( lanes > 1 )) || [[ ${1:-} != --core ]]; then
  core_state=$(mktemp -d)
  trap 'rm -rf -- "$core_state"' EXIT
fi
if [[ ${1:-} != --core ]]; then export TOWER_RELEASE_CHECK_DIR="$core_state"; fi
if (( lanes > 1 )); then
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
unset TOWER_CORE_CTEST_JOBS_FILE

# The native lanes report their joined time above. Keep the rest of the release
# visible in the Jenkins console even when it runs in a single Pipeline sh step.
release_phase=
phase_started=$SECONDS
release_phase_boundary() {
  local now=$SECONDS
  if [[ -n $release_phase ]]; then
    printf 'Release phase completed in %ds: %s\n' "$((now - phase_started))" "$release_phase"
  fi
  release_phase=${1:-}
  phase_started=$now
  if [[ -n $release_phase ]]; then
    printf 'Starting release phase: %s\n' "$release_phase"
  fi
}

release_phase_boundary 'WASI setup'
sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
llvm_bin="$("${LLVM_CONFIG:-llvm-config-19}" --bindir)"
llvm_lib="$("${LLVM_CONFIG:-llvm-config-19}" --libdir)"
bash playground/scripts/setup-wasi.sh
release_phase_boundary
check_bootstrap() {
  release_phase_boundary 'bootstrap comparison'
  (cd "$core_state" && sha256sum verify_release | cmp - verify_release.sha256) || {
    echo 'Release verifier failed its same-build checksum before bootstrap comparison' >&2
    exit 1
  }
  "$core_state/verify_release" --compare "$bootstrap" "$native/towerc" "$repo/scaffolding" "$native" "$llvm_bin/llvm-nm" "$repo/build/bootstrap-check" --jobs "$1"
  release_phase_boundary
}
# Site preparation and native platform packaging write to independent build directories.
prepare_site() {
  release_phase_boundary 'IDE reactor and tests'
  bash playground/scripts/build-wasm.sh --ide-test-only
  native_sha=$(sha256sum "$native/towerc")
  reactor_sha=$(sha256sum build/browser-wasi/tower.wasm)
  npm ci --prefix playground
  TOWER_TEST_WASM="$repo/build/browser-wasi/tower.wasm" npm run test:ide --prefix playground
  release_phase_boundary 'linker handoffs'
  bash playground/scripts/check-linux-linkers.sh --accepted "${native_sha%% *}" "${reactor_sha%% *}"
  # The compiler project and the static site both consume build/browser-wasi.
  release_phase_boundary 'portable reactor'
  bash playground/scripts/build-wasm.sh --with-llvm -DTOWER_IDE_TESTS=OFF
  release_phase_boundary 'threaded reactor'
  TOWER_WORK_TESTS=ON bash playground/scripts/build-threads.sh
  release_phase_boundary 'LLVM reactors and compiler packaging'
  TOWER_BROWSER_CROSS=ON bash playground/scripts/build-llvm.sh
  release_phase_boundary 'site target packs'
  tools="$(bash playground/scripts/build-bootstrap.sh --tools package_targets)"
  "$tools/package_targets" "$repo/build/native/share/tower" "$repo/scaffolding/targets" "$llvm_bin/clang" "$repo/build/targets"
  release_phase_boundary 'browser installation'
  (cd playground && npx playwright install chromium)
  # The site build and the isolated packaging test run the same host program on
  # different inputs. Compile that program once for this frozen checkout.
  release_phase_boundary 'site packaging'
  packager=${TOWER_PLAYGROUND_ASSET_PACKAGER:-}
  if [[ -z $packager ]]; then
    tools="$(bash playground/scripts/build-bootstrap.sh --tools package_playground_assets)"
    packager="$tools/package_playground_assets"
  fi
  TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 TOWER_REQUIRE_BACKENDS=1 npm run build --prefix playground
  printf '%s\n' "$packager" > "$core_state/asset-packager"
  release_phase_boundary
}
check_browser_release() {
  release_phase_boundary 'Playwright'
  bash playground/scripts/check-release-browser.sh --reporter=list
  release_phase_boundary
}
check_deployment() {
  release_phase_boundary 'deployment verification'
  npm run test:deployment --prefix playground
  release_phase_boundary
}
check_platforms() {
  release_phase_boundary 'commit hook checks'
  python3 tests/test-precommit-gate.py
  release_phase_boundary 'language checks'
  bash playground/scripts/check-language-ci.sh
  release_phase_boundary 'hosted ELF'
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

  release_phase_boundary 'WASI tests'
  "${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}/bin/check_core" wasi "$repo" "${TOWER_HOST_WASI_TEST_BUILD:-$HOME/.cache/tower/host-wasi-tests}" "$bootstrap" "$sdk"
  release_phase_boundary 'Windows and Apple package handoffs'
  bash playground/scripts/check-platform-handoffs.sh
  release_phase_boundary
}
check_node_exports() {
  local packager
  IFS= read -r packager < "$core_state/asset-packager"
  [[ -x "$packager" ]]
  release_phase_boundary 'native and target link checks'
  (cd build/linking && "$native/tower-driver-tests" --linking "$native/towerc" "$repo/scaffolding" \
    "$llvm_bin/clang" "$llvm_bin/llvm-ar" "$sdk/bin/wasm-ld" "$repo/build/linking/wasm-fixture.a" "$llvm_lib/libLLVM.so")
  mkdir -p build/target-checks
  (cd build/target-checks && "$native/tower-driver-tests" --target-packs "$native/towerc" "$repo/scaffolding" "$llvm_bin" "$repo/build/targets")
  (cd build/linking && "$native/tower-driver-tests" --windows-linking "$native/towerc" "$repo/scaffolding" \
    "$llvm_bin/clang" "$llvm_bin/llvm-ar" "$llvm_bin/lld-link" "${TOWER_KERNEL32:-$repo/build/targets/kernel32.lib}")
  make -C build/linking -f "$repo/scaffolding/tests/webgpu/linked_entries/Makefile" TOWERC="$native/towerc" check
  release_phase_boundary 'Node tests'
  if [[ -n ${verification_cpus:-} ]]; then
    # Let Chromium service its timers while the target matrix uses the same CPUs.
    TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 nice -n 3 taskset -c "$verification_cpus" npm run test:node --prefix playground
  else
    TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 npm run test:node --prefix playground
  fi
  release_phase_boundary 'browser exports'
  (cd build/cross && "$native/tower-driver-tests" --browser-exports "$(command -v qemu-aarch64 || true)")
  release_phase_boundary
}
if (( budget >= 12 )); then
  # Bound Node worker discovery on machines whose CPU quota is smaller than their affinity mask.
  # Leave room for Chromium and both platform packaging workers.
  verification_cpus=$(python3 -c 'import os; print(",".join(map(str, sorted(os.sched_getaffinity(0))[:5])))')
  export verification_cpus repo sdk llvm_bin llvm_lib native core_state bootstrap budget
  export -f check_bootstrap prepare_site check_browser_release check_deployment check_platforms check_node_exports release_phase_boundary release_failure
  export release_phase phase_started
  # GNU timeout owns a separate process group. Forward a signal addressed to
  # this script as well as one sent to the enclosing Jenkins process group.
  release_pid=
  release_signal=0
  stop_release() {
    release_signal=$1
    if [[ -n $release_pid ]]; then
      trap '' HUP INT TERM
      kill -TERM "$release_pid" 2>/dev/null || :
      wait "$release_pid" || :
      kill -KILL -- "-$release_pid" 2>/dev/null || :
      exit "$release_signal"
    fi
  }
  trap 'stop_release 129' HUP
  trap 'stop_release 130' INT
  trap 'stop_release 143' TERM
  # The browser suite, Node tests and deployment verifier each read the packaged site.
  # The verifier can use the next free slot with its own server on an ephemeral port.
  TOWER_BUILD_JOBS=$((budget - 1)) MAKEFLAGS= MFLAGS= MAKELEVEL=0 \
    timeout --kill-after=5s 0 make -rR -j3 -f - platforms browser node-exports deployment <<'MAKE' &
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.PHONY: comparison site platforms browser node-exports deployment
comparison:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" comparison "$$LINENO" "$$BASH_COMMAND"' ERR; check_bootstrap 4
site:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" site "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$$((budget - 6)) prepare_site
platforms:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" platforms "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=2 check_platforms
browser: site comparison
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" browser "$$LINENO" "$$BASH_COMMAND"' ERR; check_browser_release
node-exports: site comparison
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" node "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=5 check_node_exports
deployment: site comparison
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" deployment "$$LINENO" "$$BASH_COMMAND"' ERR; check_deployment
MAKE
  release_pid=$!
  if (( release_signal )); then stop_release "$release_signal"; fi
  wait "$release_pid"
  trap - HUP INT TERM
else
  export TOWER_BUILD_JOBS="$budget"
  check_bootstrap "$budget"
  prepare_site
  check_platforms
  check_node_exports
  check_browser_release
  check_deployment
fi
printf 'Linux build and local deployment validation passed. Website: playground/dist/\n'
