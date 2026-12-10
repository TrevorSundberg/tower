#!/usr/bin/env bash
# Linux release handoff. internal.sh passes the native and IDE build receipts.
set -euo pipefail
cd "$(dirname "$0")/../.."
repo=$PWD
jobs=${TOWER_BUILD_JOBS:-4}
if ! [[ $jobs =~ ^[1-9][0-9]{0,8}$ ]]; then
  echo 'TOWER_BUILD_JOBS must be a positive integer' >&2
  exit 2
fi
cli=build/native/towerc
if (( $# == 0 )); then
  export TOWER_TEST_WASM="$repo/build/browser-wasi/tower.wasm"
  bash playground/scripts/build-native.sh
  bash playground/scripts/setup-wasi.sh
  bash playground/scripts/build-wasm.sh --ide-test-only
elif [[ $# == 3 && $1 == --accepted && $2 =~ ^[0-9a-f]{64}$ && $3 =~ ^[0-9a-f]{64}$ ]]; then
  export TOWER_TEST_WASM="${TOWER_TEST_WASM:-$repo/build/browser-wasi/tower.wasm}"
  printf '%s  %s\n' "$2" "$cli" "$3" "$TOWER_TEST_WASM" | sha256sum --strict --check
else
  echo "Usage: $0 [--accepted NATIVE_SHA256 IDE_REACTOR_SHA256]" >&2
  exit 2
fi

revision=$(git rev-parse --verify HEAD)
root=$repo/build/linux-linker
mkdir -p "$root"
stage=$(mktemp -d "$root/.stage.XXXXXXXX")
# A failed foreground producer may leave its sibling using the stage.
trap 'wait; rm -rf -- "$stage"' EXIT
release=()
if [[ -n ${TOWER_LINKER_RELEASE_REPOSITORY:-} ]]; then
  release+=("$TOWER_LINKER_RELEASE_REPOSITORY")
fi
published=(bash playground/scripts/check-published-linker.sh "$stage/published-target-executables" "${release[@]}")
if (( jobs > 1 )); then
  "${published[@]}" &
  published_pid=$!
fi
bash playground/scripts/check-macho-linker.sh "$stage/macho-linker" --use-built-cli
if (( jobs > 1 )); then
  wait "$published_pid"
else
  "${published[@]}"
fi

mkdir "$stage/verified"
for name in macho-linker published-target-executables; do
  file="$name-$revision.tar.gz"
  mv "$stage/$name/$name.tar.gz" "$stage/verified/$file"
  mkdir "$stage/$name/unpacked"
  (
    cd "$stage/$name/unpacked"
    tar xzf "$stage/verified/$file"
    sha256sum --strict --check SHA256SUMS
    reference="$repo/playground/tests/fixtures/linker_handoff/$name.sha256"
    if ! sha256sum --strict --check "$reference"; then
      echo "Actual image digests for $name at $revision:" >&2
      while read -r expected image; do sha256sum -- "$image"; done < "$reference"
      exit 1
    fi
    [[ $(cat source-revision) == "$revision" ]] || { echo "Wrong source revision in $file" >&2; exit 1; }
  )
  (cd "$stage/verified" && sha256sum "$file" > "$file.sha256")
done
# Expose both consumer archives and their checksums at one rename boundary.
# Jenkins may repeat a release of the same source in a persistent workspace.
if [[ -d $root/$revision ]]; then
  diff -qr "$stage/verified" "$root/$revision"
else
  mv -T "$stage/verified" "$root/$revision"
fi
printf 'Linux linker handoff verified at %s\n' "$root/$revision"
