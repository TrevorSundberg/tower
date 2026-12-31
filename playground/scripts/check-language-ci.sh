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
native=${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}

selected() (
  printf 'Decimal and TextMate checks for %s\n' "$revision"
  cmake --build "$native" --target tower-selected-test-count tower-guest-native-test --parallel "${TOWER_BUILD_JOBS:-4}"
  "$native/tower-selected-test-count" --language-ci "$native"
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

standalone() (
  printf 'Standalone fixed-point arithmetic, native ABI and state output for %s\n' "$revision"
  stage=$(mktemp -d)
  trap 'rm -r -- "$stage"' EXIT
  mkdir "$stage/compiled-object"
  fixture="$repo/scaffolding/examples/compiled_object"
  "$native/tower" "$fixture/project.tower" --cc "${CLANG:-clang-19}" -o "$stage/compiled-object/project-build"
  (cd "$stage/compiled-object" && env -u TOWER_BUILD_STEP TOWER_PROJECT_DIR="$fixture" \
    TOWERC="$native/tower" CC="${CLANG:-clang-19}" TOWER_PROJECT_TARGET=check ./project-build)
  printf 'Prediction oracle stdout and stderr for %s\n' "$revision"
  fixture="$repo/scaffolding/benchmarks/intgine/prediction"
  flags=(--target x86_64-pc-linux-gnu --cc "${CLANG:-clang-19}")
  if [[ -n ${TOWER_SYSROOT:-} ]]; then flags+=(--sysroot "$TOWER_SYSROOT"); fi
  "$native/tower" "$fixture/project.tower" "${flags[@]}" -o "$stage/prediction-project"
  "$native/tower" scaffolding/benchmarks/intgine/project.tower "${flags[@]}" -o "$stage/intgine-project"
  "$native/tower" scaffolding/tools/check_intgine.tower "${flags[@]}" --library --emit object -o "$stage/check-intgine.o"
  "$native/tower" --link-executable "$stage/check-intgine.o" "$native/guest-host-library.o" -o "$stage/check-intgine"
  TOWERC="$native/tower" CC="${CLANG:-clang-19}" "$stage/check-intgine" --projects \
    "$stage" "$stage/native" "$fixture" "$native/tower-execution-tests"
  fixture_build="$native/intgine-fixtures"
  mkdir -p "$fixture_build"
  exec {fixture_lock}<"$fixture_build"
  flock -x "$fixture_lock"
  cmake -S scaffolding/benchmarks/intgine -B "$fixture_build" -G Ninja \
    -DTOWER_FIXTURE_PROJECT:FILEPATH="$stage/intgine-project" \
    -DTOWER_FIXTURE_COMPILER:FILEPATH="$native/tower" \
    -DTOWER_FIXTURE_CC:FILEPATH="$(command -v "${CLANG:-clang-19}")" \
    -DTOWER_FIXTURE_SYSROOT:PATH="${TOWER_SYSROOT:-}" -DTOWER_FIXTURE_RUNNER:FILEPATH="$stage/check-intgine"
  "$stage/check-intgine" --build-fixtures "$(command -v cmake)" "$fixture_build"
)

case "$#:${1:-}" in
  0:) selected; standalone ;;
  1:--selected) selected ;;
  1:--standalone) standalone ;;
  *) echo "Usage: $0 [--selected|--standalone]" >&2; exit 2 ;;
esac
