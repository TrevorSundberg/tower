#!/usr/bin/env bash
# Linux x64, LLVM 19. Supply a real SDK library as the byte-range control.
set -euo pipefail
root=$(realpath "${1:?usage: check_indexed_policy.sh prepared-indexed-directory sdk-library}")
library=$(realpath "${2:?missing SDK metallib}")
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
tc=bootstrap/linux-x64/towerc
sysroot=${SYSROOT:-/}
lib=$sysroot/usr/lib/x86_64-linux-gnu
(cd "$root" && sha256sum --quiet -c SHA256SUMS)
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_reallocate,tower_deallocate,tower_trap \
    bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$stage/runtime.bc"
cp scaffolding/tests/metal_frame/indexed_policy.tower "$stage/"
for coord in 3_23 1_7; do
    cp "$root/$coord/indexed_package.tower" "$stage/"
    "$tc" "$stage/indexed_policy.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --foundation scaffolding/foundation.tower \
        --emit llvm-optimized -o "$stage/policy.ll"
    llvm-link "$stage/policy.ll" "$stage/runtime.bc" -o "$stage/linked.bc"
    manifest=$(sha256sum "$root/$coord/words.spv.manifest")
    pin=$({ printf %s "${manifest%% *}"; cat "$library"; } | sha256sum)
    for mode in release asan; do
        passes=internalize,globaldce
        flags=() libs=()
        if [[ $mode == asan ]]; then
            passes+=,forceattrs,asan
            flags=(-force-attribute=sanitize_address)
            libs=("$lib/libasan.so.8")
        fi
        opt -verify-each -passes="$passes" "${flags[@]}" -internalize-public-api-list=main "$stage/linked.bc" -o "$stage/$mode.bc"
        llc -relocation-model=pic -filetype=obj "$stage/$mode.bc" -o "$stage/$mode.o"
        if [[ $mode == asan ]]; then
            llvm-nm -u "$stage/$mode.o" > "$stage/imports"
            grep -q '__asan_report_load' "$stage/imports"
        fi
        ld.lld --dynamic-linker /lib64/ld-linux-x86-64.so.2 "$lib/Scrt1.o" "$lib/crti.o" "$stage/$mode.o" \
            "${libs[@]}" "$lib/libc.so.6" "$lib/crtn.o" -o "$stage/$mode"
        echo "$coord $mode $pin"
        ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 "$stage/$mode" "$library" "${pin%% *}"
    done
done
