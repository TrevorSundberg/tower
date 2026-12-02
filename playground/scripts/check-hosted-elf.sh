#!/usr/bin/env bash
# Produce on Linux x64, then run the same four images on each native CPU.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../.." && pwd)
if [[ $# != 3 || ( $1 != link && $1 != execute ) || ! $2 =~ ^[a-f0-9]{40}$ ]]; then
  echo "Usage: check-hosted-elf.sh link|execute REVISION ARTIFACT_DIRECTORY" >&2
  exit 2
fi
mode=$1
revision=$2
artifacts=$(realpath -m -- "$3")
cd "$repo"
if [[ $(git rev-parse --verify HEAD) != "$revision" ]]; then
  echo "Hosted ELF check requires checkout $revision" >&2; exit 1
fi
if [[ $(uname -s) != Linux ]]; then echo 'Hosted ELF requires Linux' >&2; exit 1; fi
case $(uname -m) in
  x86_64) host=x64 ;;
  aarch64) host=arm64 ;;
  *) echo "Unsupported hosted ELF executor: $(uname -m)" >&2; exit 1 ;;
esac
images=(tower-raw tower-optimized reference-raw reference-optimized)
if [[ $mode == execute ]]; then
  cd "$artifacts/$host"
  sha256sum REVISION ARCH "${images[@]}" | diff -u SHA256SUMS -
  if [[ $(<REVISION) != "$revision" || $(<ARCH) != "$host" ]]; then
    echo "Hosted ELF artifact must match $revision on $host" >&2; exit 1
  fi
  printf 'Native hosted ELF execution on %s at %s\n' "$host" "$revision"
  log=$(mktemp -d)
  trap 'rm -rf -- "$log"' EXIT
  printf '%s\n' 'Tower hosted libc, unwind and dynamic export passed' \
    'Tower hosted fini order passed' > "$log/expected"
  result=0
  for name in "${images[@]}"; do
    printf 'Executing %s\n' "$name"
    chmod +x "$name"
    if TOWER_HOSTED_CHECK=environment "./$name" hosted | tee "$log/actual"; then
      if ! diff -u "$log/expected" "$log/actual"; then result=1; fi
    else
      echo "$host/$name failed" >&2
      result=1
    fi
  done
  exit "$result"
fi
if [[ $host != x64 ]]; then echo 'The pinned development compiler needs Linux x64' >&2; exit 1; fi
if [[ -e $artifacts ]]; then echo "Hosted ELF output already exists: $artifacts" >&2; exit 1; fi
mkdir -p "$(dirname "$artifacts")"
scratch=$(mktemp -d "$(dirname "$artifacts")/.hosted-elf.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"
native=${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}
bootstrap="$repo/bootstrap/linux-x64/towerc"
driver="$repo/build/native/towerc"
clang="$("${LLVM_CONFIG:-llvm-config-19}" --bindir)/clang"
for helper in driver arrays; do
  "$bootstrap" "$repo/scaffolding/tests/elf_hosted_$helper.tower" --library -o "$helper.o"
  "$driver" --link-executable "$helper.o" "$native/guest-host-library.o" -o "$helper"
done
for cpu in x64 arm64; do
  case $cpu in
    x64) triple=x86_64-unknown-linux-gnu; sdk=/usr/lib/x86_64-linux-gnu ;;
    arm64) triple=aarch64-unknown-linux-gnu; sdk=/usr/aarch64-linux-gnu/lib ;;
  esac
  for input in Scrt1.o crti.o libc.so.6 libgcc_s.so.1 crtn.o; do
    if [[ ! -r "$sdk/$input" ]]; then echo "Missing $cpu hosted ELF input: $sdk/$input" >&2; exit 1; fi
  done
  out="$scratch/images/$cpu"
  mkdir -p "$out"
  ./arrays "$cpu" arrays.o
  "$clang" --target="$triple" -Wno-override-module -O2 -ffreestanding -fno-builtin \
    -mllvm -disable-loop-idiom-all -c "$native/guest-host-library.ll" -o runtime.o
  for optimization in raw optimized; do
    flags=()
    if [[ $optimization == raw ]]; then flags=(--no-optimize); fi
    "$bootstrap" "$repo/scaffolding/tests/elf_hosted_program.tower" --library --target "$triple" "${flags[@]}" -o program.o
    ./driver "$out/tower-$optimization" "$cpu" 4 "$sdk/Scrt1.o" "$sdk/crti.o" \
      program.o arrays.o runtime.o "$sdk/libc.so.6" "$sdk/libgcc_s.so.1" "$sdk/crtn.o"
    "$clang" --target="$triple" -fuse-ld=lld -pie -Wl,--export-dynamic \
      program.o arrays.o runtime.o -lgcc_s -o "$out/reference-$optimization"
  done
  (cd "$out" && printf '%s\n' "$revision" > REVISION && printf '%s\n' "$cpu" > ARCH &&
    sha256sum REVISION ARCH "${images[@]}" > SHA256SUMS)
done
mv -T "$scratch/images" "$artifacts"
