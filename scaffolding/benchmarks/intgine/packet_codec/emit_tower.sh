#!/usr/bin/env bash
# Export the measured packet loop without linking or running the timing harness.
set -euo pipefail
if [[ $# != 2 ]]; then
    echo "Usage: bash emit_tower.sh TARGET_TRIPLE NEW_DIRECTORY" >&2
    exit 2
fi

target=$1
fixture=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$fixture" rev-parse --show-toplevel)
compiler="$root/bootstrap/linux-x64/towerc"
mkdir -- "$2"
cd -- "$2"
python3 "$fixture/make-timing.py" "$fixture" .
{
    git -C "$root" rev-parse HEAD
    printf 'target=%s\ntowerc SHA-256 ' "$target"
    sha256sum < "$compiler"
    clang-19 --version
    opt-19 --version
} > toolchain.txt

if "$compiler" check.tower --target "$target" --cc clang-19 --emit object \
        --raw-ir raw.ll --optimized-ir optimized.ll -o packet.o 2>compiler.stderr; then
    test -s packet.o
else
    status=$?
    cat compiler.stderr >&2
    exit "$status"
fi

llvm-readobj-19 --file-headers packet.o > header.txt
llvm-objdump-19 -dr packet.o > assembly.txt
# These remarks come from a second LLVM pass over the captured input IR.
opt-19 '-passes=default<O2>' '-pass-remarks=(loop-vectorize|slp-vectorizer)' \
    '-pass-remarks-analysis=(loop-vectorize|slp-vectorizer)' \
    '-pass-remarks-missed=(loop-vectorize|slp-vectorizer)' \
    -disable-output raw.ll 2>remarks.txt || { cat remarks.txt >&2; exit 1; }
grep -Fx "target triple = \"$target\"" optimized.ll
grep -Eq '^define .*@tower\.fn\.check_batch\(' raw.ll
grep -Eq '<_?tower_main>:' assembly.txt
sha256sum check.tower packet_codec.tower PacketCodecCheck.cs raw.ll optimized.ll \
    packet.o header.txt assembly.txt remarks.txt compiler.stderr toolchain.txt > SHA256SUMS
