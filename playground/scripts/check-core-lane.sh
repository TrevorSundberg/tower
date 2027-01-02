#!/usr/bin/env bash
# One isolated Linux core-check process. internal.sh owns the shared job budget.
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$repo"
mode=${1:?expected native, address or thread}
export TOWER_BUILD_JOBS=${2:-${TOWER_BUILD_JOBS:-2}}
native="${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}"
start=$SECONDS
trap 'printf "Core lane %s interrupted before completion\n" "$mode" >&2' EXIT

return_slots() (
  # Only the two writers serialize. CTest can open a complete snapshot at
  # any time, including while the other lane is still building or testing.
  flock -x 9 || return 1
  local slots
  slots=$(<"$TOWER_CORE_CTEST_JOBS_FILE") && [[ $slots =~ ^(0|[1-9][0-9]{0,8})$ ]] &&
    printf '%d' "$((slots + TOWER_BUILD_JOBS))" >"$TOWER_CORE_CTEST_JOBS_FILE.new" &&
    mv -- "$TOWER_CORE_CTEST_JOBS_FILE.new" "$TOWER_CORE_CTEST_JOBS_FILE"
) 9>"${TOWER_CORE_CTEST_JOBS_FILE}.lock"

finish_lane() {
  local rc=$1
  trap - ERR EXIT
  if [[ -n ${TOWER_CORE_CTEST_JOBS_FILE:-} && ( $mode == address || $mode == thread ) ]] && ! return_slots; then
    printf 'Failed to return %s core slots for %s\n' "$TOWER_BUILD_JOBS" "$mode" >&2
    if (( rc == 0 )); then rc=1; fi
  fi
  printf 'Core lane %s exited %d in %ds\n' "$mode" "$rc" "$((SECONDS - start))" >&2
  exit "$rc"
}

# Publish after a foreground command returns. EXIT alone can also run when
# only the lane shell receives a signal and its child is still working.
trap 'finish_lane "$?"' ERR

check_native_language() {
  local core_tools
  core_tools="$(bash playground/scripts/build-bootstrap.sh --tools check_core)"
  "$core_tools/check_core" native "$repo" "${TOWER_CORE_TEST_BUILD:-$HOME/.cache/tower/core}" "$TOWER_BOOTSTRAP_COMPILER"
}

if [[ $mode == native-language ]]; then
  check_native_language
  finish_lane 0
fi

if [[ $mode == native || $mode == native-inputs || $mode == native-artifacts ]]; then
  if [[ -z ${TOWER_RELEASE_CHECK_DIR:-} || ! -f $TOWER_RELEASE_CHECK_DIR/native-inputs.ready ]]; then
    bash playground/scripts/build-native.sh -DTOWER_DRIVER_TESTS=ON -DTOWER_FORMAT_TESTS=ON -DTOWER_EXECUTION_TESTS=ON
    if [[ -n ${TOWER_RELEASE_CHECK_DIR:-} ]]; then
      tools="$(bash playground/scripts/build-bootstrap.sh --tools verify_release)"
      install -m 700 -- "$tools/verify_release" "$TOWER_RELEASE_CHECK_DIR/verify_release"
      (cd "$TOWER_RELEASE_CHECK_DIR" && sha256sum verify_release > verify_release.sha256)
    fi
  fi
  if [[ $mode == native-inputs ]]; then
    # Both libraries enter the opcode input digest as soon as this lane finishes.
    cmake --build "$native" --target tower-driver-tests tower-execution-services --parallel "$TOWER_BUILD_JOBS"
    : > "${TOWER_RELEASE_CHECK_DIR:?}/native-inputs.ready"
    finish_lane 0
  fi
  cmake --build "$native" --target tower-driver-tests tower-format-tests tower-execution-tests tower-compiler-source-scans --parallel "${TOWER_BUILD_JOBS:-2}"
  # The Stronghold and formatting drivers have separate work directories.
  # Let CTest schedule them together and enforce the IR and package fixtures.
  driver_jobs=$((TOWER_BUILD_JOBS < 4 ? TOWER_BUILD_JOBS : 4))
  driver_tests='^(tower-format|tower-driver-formatting|tower-driver-library-storage|tower-driver-codegen-policies|tower-driver-stronghold(-units|-references)?|tower-stronghold-lifetimes|tower-driver-dynamic-shift-.*|tower-driver-signed-shift-.*|tower-driver-small-copies-.*|tower-driver-guest-memory-model|tower-driver-float-reduction-.*|tower-driver-float-width-deterministic|tower-driver-native-values-native|tower-graph-temporal|tower-strict-float-selector-.*|tower-temporal-scalar-.*|tower-type_layout_order-.*|tower-driver-float-options|tower-nested_branch_blocks-(1|4)|tower-many_instances-(1|4)|tower-unwritten-module-variables-.*|tower-shader-host-1|tower-vector-storage-1|tower-shader-(spirv|valid|wgsl)-(edges|filter_pixel|library-sprite_.*)|tower-shader-refuses-(recursion|outside)|tower-platform-.*)$'
  temporal_tests='^tower-(temporal-(opcodes|heap-(opcodes|retirement|fast(-retirement)?))|compiler-source-opcodes)$'
  if [[ -n ${TOWER_RELEASE_CHECK_DIR:-} ]]; then
    executable="$TOWER_RELEASE_CHECK_DIR/verify_release"
    "$executable" --native-checks "$repo" "$repo/build/native/tower" "$repo/build/distribution" "$(command -v ctest)" "$native" "$temporal_tests" "$driver_tests"
  else
    ctest --parallel "$driver_jobs" --test-dir "$native" -R "$driver_tests" --no-tests=error --output-on-failure
    temporal_jobs=$((driver_jobs < 3 ? driver_jobs : 3))
    ctest --parallel "$temporal_jobs" --test-dir "$native" -R "$temporal_tests" --no-tests=error --output-on-failure
    tools="$(bash playground/scripts/build-bootstrap.sh --tools verify_compiler)"
    executable="$tools/verify_compiler"
    "$executable" --development-package "$repo/build/native/tower" "$repo/scaffolding/tests" "$repo/build/distribution"
  fi
  if [[ $mode == native ]]; then check_native_language; fi
  finish_lane 0
fi

case $mode in
  address) export ASAN_OPTIONS="${ASAN_OPTIONS:+$ASAN_OPTIONS:}detect_leaks=1:halt_on_error=1" ;;
  thread) export TSAN_OPTIONS="${TSAN_OPTIONS:+$TSAN_OPTIONS:}halt_on_error=1" ;;
  *) echo "Unknown core lane: $mode" >&2; finish_lane 2 ;;
esac
export TOWER_NATIVE_BUILD="$native-$mode"
bash playground/scripts/build-native.sh --configure-only "-DTOWER_SANITIZER=$mode" -DTOWER_WORK_TESTS=ON -DTOWER_BACKEND_TESTS=ON
cmake --build "$TOWER_NATIVE_BUILD" --target tower-work-tests tower-entity-page-reuse-tests tower-lr-work-tests --parallel "$TOWER_BUILD_JOBS"
if [[ $mode == address ]]; then
  cmake --build "$TOWER_NATIVE_BUILD" --target tower-backend-tests --parallel "$TOWER_BUILD_JOBS"
  "$TOWER_NATIVE_BUILD/tower-backend-tests"
fi
if [[ $mode == thread ]]; then
  # Record the launch environment even if compiler-rt exits before main.
  exe="$TOWER_NATIVE_BUILD/tower-work-tests"
  uname -srm
  printf 'TSan stack limit (KiB): %s; virtual memory limit (KiB): %s\n' "$(ulimit -s)" "$(ulimit -v)"
  awk '/^(NoNewPrivs|Seccomp|Seccomp_filters):/' "/proc/$$/status"
  for setting in /proc/sys/kernel/randomize_va_space /proc/sys/vm/mmap_rnd_bits; do
    if [[ -r $setting ]]; then printf '%s=%s\n' "$setting" "$(<"$setting")"; fi
  done
  sha256sum "$exe"
  if command -v readelf >/dev/null; then
    readelf -h -n "$exe" | awk '/Type:|Build ID:/' || printf 'Could not read TSan ELF notes\n' >&2
  fi
  if [[ -r $exe.map ]]; then
    runtime=$(awk '/\/libclang_rt\.tsan-x86_64\.a:?\(/ {
      sub(/^[^/]*/, ""); sub(/\.a:?\(.*/, ".a"); print; exit
    }' "$exe.map")
    if [[ -f $runtime ]]; then
      sha256sum "$runtime"
    else
      printf 'TSan runtime archive unavailable from %s.map: %s\n' "$exe" "$runtime" >&2
    fi
  else
    printf 'Missing TSan link map: %s.map\n' "$exe" >&2
  fi
fi
if [[ $mode == thread && -n ${TOWER_TSAN_RUNNER:-} ]]; then
  printf 'TSan fixture runner: %s\n' "$TOWER_TSAN_RUNNER"
  "$TOWER_TSAN_RUNNER" "$TOWER_NATIVE_BUILD" "$repo/scaffolding"
else
  "$TOWER_NATIVE_BUILD/tower-work-tests"
  "$TOWER_NATIVE_BUILD/tower-entity-page-reuse-tests"
  "$TOWER_NATIVE_BUILD/tower-lr-work-tests" "$repo/scaffolding" alias-type-queries
fi
finish_lane 0
