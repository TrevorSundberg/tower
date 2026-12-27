#!/usr/bin/env bash
# Run after the ordinary native driver build, using that checkout's compiler.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../.." && pwd)
cd "$repo"
revision=$(git rev-parse --verify HEAD)
if [[ ${REVISION:-$revision} != "$revision" ]]; then
  echo "Requested revision $REVISION differs from checkout $revision" >&2
  exit 1
fi
printf 'Decimal and TextMate checks for %s\n' "$revision"
native=${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}
cmake --build "$native" --target tower-selected-test-count tower-guest-native-test --parallel "${TOWER_BUILD_JOBS:-4}"
# Each registration checks the compiler's exact terminal count. Select each
# name separately so a missing registration fails even when its siblings exist.
for group in arithmetic ar-archive base64 crc32 zip-crc32 sha256 decimal-text integer-bits float-text float-text-direct float-text-round-trips float-text-round-trips-direct flexbox-layout flexbox-components; do
  for jobs in 1 4; do
    ctest --test-dir "$native" --no-tests=error --output-on-failure -R "^tower-selected-${group}-jobs-${jobs}$"
  done
done
(
  if [[ -n ${TOWER_EDITOR_NODE_BIN:-} ]]; then export PATH="$TOWER_EDITOR_NODE_BIN:$PATH"; fi
  version=$(node --version)
  if [[ $version != v22.* ]]; then
    echo "Editor grammar checks require Node 22, found $version. Set TOWER_EDITOR_NODE_BIN to its bin directory." >&2
    exit 1
  fi
  printf 'TextMate grammar tests on Node %s\n' "$version"
  npm ci --prefix editors/tower
  npm test --prefix editors/tower
)

printf 'Standalone fixed-point arithmetic, native ABI and state output for %s\n' "$revision"
(
  stage=$(mktemp -d)
  trap 'rm -r -- "$stage"' EXIT
  mkdir "$stage/compiled-object"
  fixture="$repo/scaffolding/examples/compiled_object"
  "$native/towerc" "$fixture/project.tower" --cc "${CLANG:-clang-19}" -o "$stage/compiled-object/project-build"
  (cd "$stage/compiled-object" && env -u TOWER_BUILD_STEP TOWER_PROJECT_DIR="$fixture" \
    TOWERC="$native/towerc" CC="${CLANG:-clang-19}" TOWER_PROJECT_TARGET=check ./project-build)
  TOWERC="$native/towerc" bash scaffolding/benchmarks/intgine/standalone/check.sh "$stage/native" --platforms
  printf 'Prediction oracle stdout and stderr for %s\n' "$revision"
  fixture="$repo/scaffolding/benchmarks/intgine/prediction"
  flags=(--target x86_64-pc-linux-gnu --cc "${CLANG:-clang-19}")
  if [[ -n ${TOWER_SYSROOT:-} ]]; then flags+=(--sysroot "$TOWER_SYSROOT"); fi
  "$native/towerc" "$fixture/project.tower" "${flags[@]}" -o "$stage/prediction-project"
  (cd "$stage" && TOWERC="$native/towerc" CC="${CLANG:-clang-19}" TOWER_PROJECT_DIR="$fixture" \
    TOWER_PROJECT_TARGET=check TOWER_PREDICTION_RUNNER="$native/tower-execution-tests" ./prediction-project)
  "$native/towerc" scaffolding/benchmarks/intgine/project.tower "${flags[@]}" -o "$stage/intgine-project"
  "$native/towerc" scaffolding/tools/check_intgine.tower "${flags[@]}" --library --emit object -o "$stage/check-intgine.o"
  "$native/towerc" --link-executable "$stage/check-intgine.o" "$native/guest-host-library.o" -o "$stage/check-intgine"
  fixture_build="$native/intgine-fixtures"
  mkdir -p "$fixture_build"
  exec {fixture_lock}<"$fixture_build"
  flock -x "$fixture_lock"
  cmake -S scaffolding/benchmarks/intgine -B "$fixture_build" -G Ninja \
    -DTOWER_FIXTURE_PROJECT:FILEPATH="$stage/intgine-project" \
    -DTOWER_FIXTURE_COMPILER:FILEPATH="$native/towerc" \
    -DTOWER_FIXTURE_CC:FILEPATH="$(command -v "${CLANG:-clang-19}")" \
    -DTOWER_FIXTURE_SYSROOT:PATH="${TOWER_SYSROOT:-}" -DTOWER_FIXTURE_RUNNER:FILEPATH="$stage/check-intgine"
  cmake --build "$fixture_build" --target check-intgine --parallel "${TOWER_BUILD_JOBS:-2}"
)
