#!/usr/bin/env bash
# Link the two independently emitted guest objects into the Tower differential check.
set -euo pipefail
tc=$(realpath -e "${1:?towerc}")
work=$(realpath -m "${2:?output directory}")
target=${3:-x86_64-pc-linux-gnu}
sdk=${TOWER_SYSROOT:-/}
root=$(cd "$(dirname "$0")/../../.." && pwd -P)
cd "$root"
f=scaffolding/tests/native_opcodes
mkdir -p "$work"
case "$target" in
    x86_64-pc-linux-gnu) suffix=linux-x64;;
    wasm32-unknown-unknown) suffix=wasm32;;
    *) echo "Unsupported check target $target" >&2; exit 2;;
esac
flags=(--target "$target" --emit object --jobs 1 --foundation scaffolding/foundation.tower)
runtime="$(dirname "$tc")/share/tower/runtime-$suffix.ll"
configured="$work/configured-project"
# The entry owns the ordinary and retained profile choices. Keep this shell
# script responsible for target assembly and differential linking only.
# This driver is a native host executable even when the fixture target is wasm.
"$tc" "$f/configured/project.tower" --target x86_64-pc-linux-gnu --cc clang -o "$configured"
"$tc" "$f/check.tower" "${flags[@]}" --optimized-ir "$work/check.ll" -o "$work/check.o"
exports=tower_allocate,tower_reallocate,tower_deallocate,platform_write,tower_trap
if [[ $suffix = wasm32 ]]; then exports+=,malloc,realloc,free; fi
opt -passes='internalize,globaldce,default<O2>' "-internalize-public-api-list=$exports" "$runtime" -o "$work/runtime.bc"
llc -filetype=obj -relocation-model=pic "$work/runtime.bc" -o "$work/runtime.o"
if [[ $suffix = wasm32 ]]; then
    archive=$(realpath -e "${WASI_LIBC:?set WASI_LIBC to the target libc.a}")
    mkdir -p "$work/libc"
    members=(atoi.c.obj memcmp.c.obj strcmp.c.obj strlen.c.obj memcpy.c.obj memmove.c.obj memset.c.obj)
    (cd "$work/libc" && llvm-ar x "$archive" "${members[@]}")
fi
for fixture in bulk_expression parity typed_blocks branch_arms; do
    base="$work/$fixture"
    source="scaffolding/tests/whole_program_${fixture}_fixture.tower"
    configured_work="$work/configured-$fixture"
    mkdir -p "$configured_work"
    (cd "$configured_work" && TOWERC="$tc" TOWER_FIXTURE="$root/$source" TOWER_OPCODE_TARGET="$target" "$configured")
    mv "$configured_work/plain.o" "$base.plain.o"
    mv "$configured_work/plain.ll" "$base.plain.ll"
    mv "$configured_work/retained.o" "$base.o"
    mv "$configured_work/retained.raw.ll" "$base.raw.ll"
    mv "$configured_work/retained.cells.ll" "$base.cells.ll"
    opt -passes=verify -disable-output "$base.cells.ll"
    case "$fixture" in
        bulk_expression) args=(parser 41 83 1);;
        parity) args=(parity 12 14 1);;
        typed_blocks) args=(typed);;
        branch_arms) args=(streams);;
    esac
    # Rebind the oracle imports before compiling its private definitions for each platform.
    sed -e 's/@tower_main(/@fresh_root(/g' -e 's/@platform_read(/@fresh_read(/g' \
        -e 's/@platform_write(/@fresh_write(/g' -e 's/@tower_print(/@fresh_print(/g' "$base.plain.ll" |
        opt -passes='internalize,globaldce' -internalize-public-api-list=fresh_root |
        llc -filetype=obj -relocation-model=pic -o "$base.fresh.o"
    if [[ $suffix = linux-x64 ]]; then
        "$tc" --sysroot "$sdk" --link-executable "$work/check.o" --link "$base.o" --link "$base.fresh.o" --link "$work/runtime.o" -o "$base"
        "$base" "${args[@]}" > "$base.trace"
    else
        wasm-ld --no-entry --initial-memory=8388608 --export=main --export=malloc --allow-undefined \
            "$work/check.o" "$base.o" "$base.fresh.o" "$work/runtime.o" "$work"/libc/*.obj -o "$base.wasm"
        node "$f/wasm_host.mjs" "$base.wasm" "${args[@]}" > "$base.trace"
    fi
    tail -n 1 "$base.trace"
done
if [[ $suffix = linux-x64 ]]; then
    if "$work/bulk_expression" parser 83 41 1 > "$work/wrong-dispatch.log" 2>&1; then
        echo "Swapped LLVM dispatch sites unexpectedly passed" >&2; exit 1
    fi
    grep -q 'Expected changed site to dispatch' "$work/wrong-dispatch.log"
    for name in loop_exit heap_move; do
        negative_work="$work/configured-$name"
        mkdir -p "$negative_work"
        if (cd "$negative_work" && TOWERC="$tc" TOWER_FIXTURE="$root/scaffolding/tests/whole_program_${name}_fixture.tower" \
            TOWER_OPCODE_TARGET="$target" "$configured") > "$work/$name.log" 2>&1; then
            echo "Unexpected admission of $name" >&2; exit 1
        fi
        grep -Eq 'Unsupported optimized temporal instruction|Native temporal conditional requires' "$work/$name.log"
    done
fi
