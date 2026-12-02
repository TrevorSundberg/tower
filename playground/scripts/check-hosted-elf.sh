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
# Some Linux executors have LLVM and the native SDK but no cross GCC installation.
# Extract the four link-time packages into this job's scratch directory in that case.
prepare_arm64_sysroot() {
  local base=https://deb.debian.org/debian/pool/main path digest
  mkdir -p "$scratch/arm64-root"
  while read -r digest path; do
    curl --fail --silent --show-error --location --retry 2 "$base/$path" -o cross.deb
    printf '%s  cross.deb\n' "$digest" | sha256sum --strict --check
    dpkg-deb --extract cross.deb "$scratch/arm64-root"
  done <<'PACKAGES'
5e4cf6abf0e89e89c4b3006bb8b7dc47aa831df25d94df9134929b8b968cacb4 c/cross-toolchain-base/libc6-dev-arm64-cross_2.36-8cross1_all.deb
91936cbbee75771c360ed16513f6e734a25ca5517fe7c3e13dfd7835d7553186 c/cross-toolchain-base/libc6-arm64-cross_2.36-8cross1_all.deb
af1e686fc6a416228222e7bfb68317dd2fa2685236301ae29141fc6108a66cac g/gcc-12-cross/libgcc-s1-arm64-cross_12.2.0-14cross1_all.deb
ff1324e262bae2c3aad685c2ed52bd531ab0a2a337a0fe35c3b720947d55b2ba g/gcc-12-cross/libgcc-12-dev-arm64-cross_12.2.0-14cross1_all.deb
PACKAGES
}
for cpu in x64 arm64; do
  reference_flags=()
  case $cpu in
    x64) triple=x86_64-unknown-linux-gnu; sdk=/usr/lib/x86_64-linux-gnu ;;
    arm64) triple=aarch64-unknown-linux-gnu; sdk=/usr/aarch64-linux-gnu/lib ;;
  esac
  if [[ $cpu == arm64 && ! -r $sdk/Scrt1.o ]]; then
    echo "Preparing the pinned Debian arm64 cross sysroot for Tower and LLD"
    prepare_arm64_sysroot
    sdk="$scratch/arm64-root/usr/aarch64-linux-gnu/lib"
    reference_flags=(--sysroot="$scratch/arm64-root" --gcc-toolchain="$scratch/arm64-root/usr" -B"$sdk/" -L"$sdk")
  fi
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
    "$clang" --target="$triple" "${reference_flags[@]}" -fuse-ld=lld -pie -Wl,--export-dynamic \
      program.o arrays.o runtime.o -lgcc_s -o "$out/reference-$optimization"
  done
  (cd "$out" && printf '%s\n' "$revision" > REVISION && printf '%s\n' "$cpu" > ARCH &&
    sha256sum REVISION ARCH "${images[@]}" > SHA256SUMS)
done
mv -T "$scratch/images" "$artifacts"
