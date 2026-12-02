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
if [[ $# == 1 ]]; then
  git init -q --bare "$release"
  git -C "$release" fetch --depth=1 --filter=blob:none https://github.com/TrevorSundberg/tower.git "$pin"
fi
set -x
export TOWER_CROSS_BUILD=$out/build
mkdir -p "$TOWER_CROSS_BUILD/browser-wasi-llvm"
git -C "$release" archive "$pin" tower-cross.wasm.gz targets | tar -xC "$TOWER_CROSS_BUILD"
cross=$TOWER_CROSS_BUILD/browser-wasi-llvm/tower-cross.wasm
gzip -dc "$TOWER_CROSS_BUILD/tower-cross.wasm.gz" > "$cross"
(
  cd "$TOWER_CROSS_BUILD"
  sha256sum tower-cross.wasm.gz browser-wasi-llvm/tower-cross.wasm targets/*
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
