#!/usr/bin/env bash
# Run after the current Linux WASI reactor build. A local Git repository
# containing the release commit can be supplied for an offline Jenkins worker.
set -euo pipefail
if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 NEW_OUTPUT_DIRECTORY [RELEASE_GIT_REPOSITORY]" >&2
  exit 2
fi
out=$(realpath -m "$1")
release=$(realpath -m "${2:-$out/release.git}")
mkdir -p "$(dirname "$out")"
mkdir "$out"
cd "$(dirname "$0")/../.."
pin=f7545d65b019fdbb1e42d28da5b013f1abaceae8
export TOWER_TEST_WASM="${TOWER_TEST_WASM:-$PWD/build/browser-wasi/tower.wasm}"
if [[ ! -s $TOWER_TEST_WASM ]]; then
  echo "Missing current test reactor at $TOWER_TEST_WASM. Build the current browser-wasi tower-browser target first." >&2
  exit 1
fi
# Pin the published compiler, its grammar and the target inputs together. The current reactor,
# source revision, generated images, tests and expected image hashes stay per run.
export TOWER_CROSS_BUILD=$out/build
export TOWER_CROSS_PRELUDE=$TOWER_CROSS_BUILD
members=(bedrock.tower foundation.tower foundation_syntax.tower tower.tower types.tower types targets tower-cross.wasm.gz)
mkdir -p "$TOWER_CROSS_BUILD/browser-wasi-llvm"
stage_public_inputs() (
  cache_dir=${XDG_CACHE_HOME:-$HOME/.cache}/tower/published-linker
  mkdir -p "$cache_dir"
  exec 9<"$cache_dir"
  flock -x 9
  cached=$cache_dir/$pin-prelude.tar
  local_copy=$out/public-linker-inputs.tar
  pending=
  trap 'rm -f -- "$local_copy"; if [[ -n $pending ]]; then rm -f -- "$pending"; fi' EXIT
  # Digest of the normalized, uncompressed tar of targets and tower-cross.wasm.gz
  # at the immutable commit above. Check a private copy before extracting it.
  expected=1416240cb26d81ec55f284d8db6bc21ddcef52987dc31501c4bbc0faf1977e43
  verify_snapshot() {
    printf '%s  %s\n' "$expected" "$1" | sha256sum --strict --check --status
  }
  if [[ -f $cached ]] && cp --reflink=auto -- "$cached" "$local_copy" && verify_snapshot "$local_copy"; then
    tar -xf "$local_copy" -C "$TOWER_CROSS_BUILD"
    return
  fi

  # The old site branch stored a fresh copy of the compiler at every deploy.
  # The release holds only the normalized, previously pinned input set.
  pending=$(mktemp "$cache_dir/.inputs.XXXXXXXX")
  curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
    --retry 2 --max-time 120 -o "$pending" \
    "https://github.com/TrevorSundberg/tower/releases/download/linker_tower_production_8c51600f/$pin-prelude.tar"
  verify_snapshot "$pending" || { echo "Pinned public linker inputs differ at $pin" >&2; return 1; }
  tar -xf "$pending" -C "$TOWER_CROSS_BUILD"
  mv -fT -- "$pending" "$cached"
)
if [[ $# == 1 ]]; then
  stage_public_inputs
else
  git -C "$release" archive "$pin" "${members[@]}" | tar -xC "$TOWER_CROSS_BUILD"
fi
set -x
cross=$TOWER_CROSS_BUILD/browser-wasi-llvm/tower-cross.wasm
gzip -dc "$TOWER_CROSS_BUILD/tower-cross.wasm.gz" > "$cross"
(
  cd "$TOWER_CROSS_BUILD"
  sha256sum tower-cross.wasm.gz browser-wasi-llvm/tower-cross.wasm targets/* *.tower types/*.tower
) > "$out/release-inputs.sha256"
reactor_sha=$(sha256sum < "$TOWER_TEST_WASM")
printf '%s  tower.wasm\n' "${reactor_sha%% *}" > "$out/test-reactor.sha256"
node --version
# loadLLVM honors TOWER_TEST_LLVM_WASM in normal tests. Here it must load the
# decompressed release bytes in TOWER_CROSS_BUILD, even on a warm release job.
env -u TOWER_TEST_LLVM_WASM node --test --test-reporter=tap playground/tests/cross-compilation.test.mjs | tee "$out/published.tap"
for summary in 'tests 7' 'pass 7' 'fail 0' 'cancelled 0' 'skipped 0' 'todo 0'; do
  grep -Fx "# $summary" "$out/published.tap"
done
images=$TOWER_CROSS_BUILD/cross
for name in wasm.wasm windows.exe linux.elf linux-arm.elf mac.macho mac-arm.macho; do
  for prefix in '' library-; do
    if [[ ! -s $images/$prefix$name ]]; then
      echo "Missing emitted image: $prefix$name" >&2
      exit 1
    fi
  done
done
git rev-parse HEAD > "$images/source-revision"
echo "$pin" > "$images/release-revision"
cp "$out/"{release-inputs,test-reactor}.sha256 "$images/"
(cd "$images" && sha256sum *.wasm *.exe *.elf *.macho *revision *inputs.sha256 test-reactor.sha256 > SHA256SUMS && sha256sum --check SHA256SUMS)
tar --sort=name --mtime=@0 --owner=0 --group=0 -czf "$out/published-target-executables.tar.gz.tmp" -C "$images" .
mv "$out/published-target-executables.tar.gz.tmp" "$out/published-target-executables.tar.gz"
