#!/bin/bash
# Bootstrap and publish one fresh distribution on the output filesystem.
set -euo pipefail
unset LINUX_EDIT_MODE LINUX_EDIT_UNIT
if [[ ${1:-} = --edit && $# = 4 ]]; then
    case $2 in ordinary|fresh|retained) ;; *) echo "Unknown edit mode: $2" >&2; exit 2;; esac
    export LINUX_EDIT_MODE=$2 LINUX_EDIT_UNIT=$3
    shift 3
elif (( $# > 1 )) || [[ ${1:-} = --edit ]]; then
    echo "usage: $0 [new-output-directory] | --edit ordinary|fresh|retained unit-source new-session-directory" >&2
    exit 2
fi
root=$(cd "$(dirname "$0")/../.." && pwd -P)
output=$(realpath -ms -- "${1:-$root/build/linux_x64}")
if [[ -e $output || -L $output ]]; then echo "Output already exists: $output" >&2; exit 1; fi
pin=$root/bootstrap/linux-x64
(cd "$pin" && sha256sum --check --quiet SHA256SUMS)
TC=$(realpath -e -- "${TOWER_BOOTSTRAP_COMPILER:-$pin/towerc}")
export SRC=$root/scaffolding PIN=$pin
llvm=${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}
SDK=$(realpath -e -- "${TOWER_SYSROOT:-/}")
export TC SDK
export OUTPUT=$output
export CLANG=$llvm/bin/clang ARCHIVER=$llvm/bin/llvm-ar LLVM_CONFIG_DIR=$llvm/include/llvm/Config
export LLVM_LIBRARY=$llvm/lib/libLLVM.so.19.1 LLVM_RUNPATH=-Wl,-rpath,$llvm/lib
export LANES=${TOWER_BUILD_JOBS:-4}
[[ $llvm = /* && $("$CLANG" -dumpmachine) = x86_64-pc-linux-gnu && -x $ARCHIVER && -r $LLVM_LIBRARY ]] || {
    echo "Expected an absolute Debian LLVM 19 root with Linux x64 Clang, llvm-ar and libLLVM.so.19.1: $llvm" >&2; exit 2;
}
[[ $LANES =~ ^[1-9][0-9]{0,2}$ ]] || { echo "Expected TOWER_BUILD_JOBS in 1..999" >&2; exit 2; }
parent=$(dirname -- "$output")
mkdir -p -- "$parent"
if [[ -v LINUX_EDIT_MODE ]]; then
    mkdir -- "$output"
    stage=$output
else
    stage=$(mktemp -d -- "$parent/.tower-build.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
fi
cd "$stage"
mkdir package
"$TC" "$SRC/tools/build_linux_x64.tower" --target x86_64-pc-linux-gnu --cc "$CLANG" --sysroot "$SDK" \
    --bedrock "$SRC/bedrock.tower" --foundation "$SRC/foundation.tower" --jobs 1 -o builder
./builder
