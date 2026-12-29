#!/usr/bin/env bash
# Linux Jenkins build side of macho_linker.yml. Use an exclusive checkout.
set -euo pipefail
if [[ $# != 1 && ( $# != 2 || ( $2 != --smoke && $2 != --use-built-cli ) ) ]]; then
  echo "Usage: $0 NEW_OUTPUT_DIRECTORY [--smoke | --use-built-cli]" >&2
  exit 2
fi
out=$(realpath -m "$1")
mkdir -p "$(dirname "$out")"
mkdir "$out" # Existing output could contain images from a previous build.
cd "$(dirname "$0")/../.."
repo=$PWD
host=$out/host
images=$out/images
mkdir "$images"
unset TOWER_BOOTSTRAP_COMPILER
bootstrap=$(bash playground/scripts/build-bootstrap.sh)
export LLVM_CONFIG=llvm-config-19
bin=$("$LLVM_CONFIG" --bindir)
export PATH="$bin:$PATH"
cc=$bin/clang
for tool in "$cc" "$bin/clang++" "$bin/llvm-ar" "$bin/ld64.lld" "$bin/llvm-readobj"; do
  "$tool" --version
done
git rev-parse HEAD > "$images/source-revision"
sha256sum bootstrap/linux-x64/{towerc,SHA256SUMS} scaffolding/tests/{macho,pe}_link_{program,library}.tower \
  scaffolding/tests/macho_link_{driver,checks}.tower scaffolding/targets/libSystem.tbd > "$out/inputs.sha256"
set -x
case $("$cc" -print-target-triple) in
  x86_64-*-linux-gnu|x86_64-linux-gnu) ;;
  *) echo "The Mach-O host driver requires an x86_64 Linux GNU toolchain" >&2; exit 1 ;;
esac
mkdir "$host"
tools=$host
if [[ ${2:-} == --use-built-cli ]]; then
  tools=${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}
fi
cmake -S . -B "$tools" -G Ninja -DTOWER_TOOLS_ONLY=ON -DCMAKE_BUILD_TYPE=Release -DTOWER_BOOTSTRAP_COMPILER="$bootstrap" \
  -DCMAKE_C_COMPILER="$cc" -DCMAKE_CXX_COMPILER="$bin/clang++" -DTOWER_RUNTIME_HOST_CC="$cc" \
  -DTOWER_RUNTIME_LLVM_CONFIG="$(command -v "$LLVM_CONFIG")"
cmake --build "$tools" --target tower-macho-link-inputs --parallel 1
driver=$host/driver
# Resolve the host CRT, system libraries and linker again for each release.
"$cc" "$tools/macho_link_driver.o" "$tools/guest-host-library.o" -pthread -ldl -Wl,--export-dynamic -o "$driver"
"$driver" "$host/imports.tbd" --imports

check_image() {
  local file=$1 format=$2
  local headers=$host/$(basename "$(dirname "$file")")-${file##*/}.headers
  "$bin/llvm-readobj" --file-headers "$file" > "$headers"
  grep -Fx "Format: $format" "$headers"
  if [[ $format == COFF-* ]]; then
    grep -F IMAGE_FILE_EXECUTABLE_IMAGE "$headers"
  else
    grep -F 'FileType: Executable' "$headers"
  fi
}
# What an image means to macOS: its symbols, their sections and libraries, its
# architecture and version. LLD adds its header symbol and its lazy binder.
image_facts() {
  "$bin/llvm-nm" -m --extern-only "$1" | sed -E 's/^ *[0-9a-f]* *//' | grep -Ev ' (__mh_execute_header|dyld_stub_binder)( |$)' | LC_ALL=C sort
  "$bin/llvm-objdump" --macho --dylibs-used "$1" | tail -n +2
  "$bin/llvm-readobj" --file-headers --macho-version-min "$1" | grep -E 'Magic|Cpu|FileType|Platform|Version|SDK'
}
archive() {
  cp "$out/inputs.sha256" "$images/inputs.sha256"
  (cd "$images" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS && sha256sum --check SHA256SUMS)
  tar --sort=name --mtime=@0 --owner=0 --group=0 -czf "$out/$1.tar.gz.tmp" -C "$images" .
  mv "$out/$1.tar.gz.tmp" "$out/$1.tar.gz"
}
for cpu in x64 arm64; do
  arch=x86_64
  format='Mach-O 64-bit x86-64'
  if [[ $cpu == arm64 ]]; then arch=arm64; format='Mach-O arm64'; fi
  triple=$arch-apple-macos11
  runtime=$host/runtime-$cpu.o
  "$cc" --target="$triple" -O2 -ffreestanding -fno-builtin -fno-stack-protector -mllvm -disable-loop-idiom-all \
    -c "bootstrap/linux-x64/share/tower/runtime-macos-$cpu.ll" -o "$runtime"
  for mode in raw optimized; do
    flags=()
    if [[ $mode == raw ]]; then flags+=(--no-optimize); fi
    case_dir=$host/$cpu-$mode
    dest=$images/macho-$cpu-$mode
    mkdir "$case_dir" "$dest"
    "$bootstrap" scaffolding/tests/macho_link_program.tower --emit object --target "$triple" "${flags[@]}" -o "$case_dir/program.o"
    "$bootstrap" scaffolding/tests/macho_link_library.tower --library --target "$triple" "${flags[@]}" -o "$case_dir/library.o"
    "$bin/llvm-ar" --format=darwin rcs "$case_dir/library.a" "$case_dir/library.o"
    inputs=("$case_dir/program.o" "$runtime" "$case_dir/library.a" scaffolding/targets/libSystem.tbd "$host/imports.tbd")
    sha256sum "${inputs[@]}" | sed "s|  .*/host/|  host/|" >> "$out/inputs.sha256"
    "$driver" "$dest/tower-$mode" "$cpu" 4 --checks "${inputs[@]}" | tee "$case_dir/tower.log"
    grep -Fx 'Mach-O archives, workers, overlap, cancellation, signatures and failures passed' "$case_dir/tower.log"
    "$bin/ld64.lld" -arch "$arch" -platform_version macos 11.0 11.0 -e _main "${inputs[@]}" -o "$dest/reference-$mode"
    check_image "$dest/tower-$mode" "$format"
    check_image "$dest/reference-$mode" "$format"
    # Each LLD release lays out other bytes, so compare the meaning. The digests in
    # tests/fixtures/linker_handoff pin the bytes of Tower's own images.
    image_facts "$dest/tower-$mode" > "$case_dir/tower.facts"
    image_facts "$dest/reference-$mode" > "$case_dir/reference.facts"
    diff "$case_dir/tower.facts" "$case_dir/reference.facts" || { echo "Tower's $cpu $mode image differs from LLD's" >&2; exit 1; }
    grep -Fx '(undefined) external _malloc (from libSystem)' "$case_dir/tower.facts"
    if [[ ${2:-} == --smoke ]]; then archive macho-smoke; exit 0; fi
  done
done

if [[ ${2:-} != --use-built-cli ]]; then
  export TOWER_NATIVE_BUILD="${TOWER_NATIVE_BUILD:-$out/native}"
  TOWER_BUILD_JOBS="${TOWER_BUILD_JOBS:-3}" bash playground/scripts/build-native.sh
fi
cli=$repo/build/native/towerc
sha256sum build/native/towerc >> "$out/inputs.sha256"
dest=$images/cli-executables
mkdir "$dest"
for mode in raw optimized; do
  flags=()
  if [[ $mode == raw ]]; then flags+=(--no-optimize); fi
  for cpu in x64 arm64 windows; do
    target=x86_64-apple-macos11
    fixture=macho
    format='Mach-O 64-bit x86-64'
    link=(--link "$host/imports.tbd")
    name=cli-$cpu-$mode
    case $cpu in
      arm64) target=arm64-apple-macos11; format='Mach-O arm64' ;;
      windows) target=x86_64-pc-windows-msvc; fixture=pe; format=COFF-x86-64; link=(); name+=.exe ;;
    esac
    "$cli" scaffolding/tests/"${fixture}_link_program.tower" --unit scaffolding/tests/"${fixture}_link_library.tower" \
      --target "$target" "${flags[@]}" --cc "$cc" "${link[@]}" -o "$dest/$name"
    check_image "$dest/$name" "$format"
  done
done
archive macho-linker
