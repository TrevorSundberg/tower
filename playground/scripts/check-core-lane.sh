#!/usr/bin/env bash
# One isolated Linux core-check process. internal.sh owns the shared job budget.
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$repo"
mode=${1:?expected native, address or thread}
export TOWER_BUILD_JOBS=${2:-${TOWER_BUILD_JOBS:-2}}
native="${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}"
start=$SECONDS
trap 'rc=$?; printf "Core lane %s exited %d in %ds\n" "$mode" "$rc" "$((SECONDS - start))" >&2' EXIT

if [[ $mode == native ]]; then
  bash playground/scripts/build-native.sh -DTOWER_DRIVER_TESTS=ON -DTOWER_FORMAT_TESTS=ON
  cmake --build "$native" --target tower-driver-tests tower-format-tests --parallel "${TOWER_BUILD_JOBS:-2}"
  ctest --test-dir "$native" -R '^(tower-format|tower-driver-formatting)$' --no-tests=error --output-on-failure
  tools="$(bash playground/scripts/build-bootstrap.sh --tools verify_compiler)"
  "$tools/verify_compiler" --development-package "$repo/build/native/towerc" "$repo/scaffolding/tests" "$repo/build/distribution"
  core_tools="$(bash playground/scripts/build-bootstrap.sh --tools check_core)"
  "$core_tools/check_core" native "$repo" "${TOWER_CORE_TEST_BUILD:-$HOME/.cache/tower/core}" "$TOWER_BOOTSTRAP_COMPILER"
  exit 0
fi

case $mode in
  address) export ASAN_OPTIONS="${ASAN_OPTIONS:+$ASAN_OPTIONS:}detect_leaks=1:halt_on_error=1" ;;
  thread) export TSAN_OPTIONS="${TSAN_OPTIONS:+$TSAN_OPTIONS:}halt_on_error=1" ;;
  *) echo "Unknown core lane: $mode" >&2; exit 2 ;;
esac
export TOWER_NATIVE_BUILD="$native-$mode"
bash playground/scripts/build-native.sh --configure-only "-DTOWER_SANITIZER=$mode" -DTOWER_WORK_TESTS=ON -DTOWER_BACKEND_TESTS=ON
cmake --build "$TOWER_NATIVE_BUILD" --target tower-work-tests tower-entity-page-reuse-tests tower-lr-work-tests --parallel "$TOWER_BUILD_JOBS"
runner=()
if [[ $mode == thread ]]; then
  if [[ -n ${TOWER_TSAN_RUNNER:-} ]]; then
    runner=("$TOWER_TSAN_RUNNER")
    printf 'TSan fixture runner: %s\n' "$TOWER_TSAN_RUNNER"
  fi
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
# Each fixture's first exit status, including an overlap skip (77), gates the lane.
"${runner[@]}" "$TOWER_NATIVE_BUILD/tower-work-tests"
"${runner[@]}" "$TOWER_NATIVE_BUILD/tower-entity-page-reuse-tests"
"${runner[@]}" "$TOWER_NATIVE_BUILD/tower-lr-work-tests" "$repo/scaffolding" alias-type-queries
