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
for fixture in bulk_expression parity; do
    base="$work/$fixture"
    source="scaffolding/tests/whole_program_${fixture}_fixture.tower"
    "$tc" "$source" "${flags[@]}" --optimized-ir "$base.plain.ll" -o "$base.plain.o"
    "$tc" "$source" "${flags[@]}" --execution-profile "$f/execution.profile" --raw-ir "$base.raw.ll" --optimized-ir "$base.cells.ll" -o "$base.o"
    opt -passes=verify -disable-output "$base.cells.ll"
    if [[ $fixture = bulk_expression ]]; then args=(parser 41 83 1); else args=(parity 12 14 1); fi
    if [[ $suffix = linux-x64 ]]; then
        llvm-objcopy --redefine-sym tower_main=fresh_root --redefine-sym platform_read=fresh_read \
            --redefine-sym platform_write=fresh_write --redefine-sym tower_print=fresh_print "$base.plain.o" "$base.fresh.o"
        "$tc" --sysroot "$sdk" --link-executable "$work/check.o" --link "$base.o" --link "$base.fresh.o" --link "$work/runtime.o" -o "$base"
        "$base" "${args[@]}" > "$base.trace"
    else
        # LLVM objcopy does not rename wasm symbols. Rebind the four oracle ABI
        # symbols in the untouched ordinary module before object emission.
        sed -e 's/@tower_main(/@fresh_root(/g' -e 's/@platform_read(/@fresh_read(/g' \
            -e 's/@platform_write(/@fresh_write(/g' -e 's/@tower_print(/@fresh_print(/g' "$base.plain.ll" |
            llc -filetype=obj -o "$base.fresh.o"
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
    for name in branch_arms heap_move; do
        if "$tc" "scaffolding/tests/whole_program_${name}_fixture.tower" "${flags[@]}" \
            --execution-profile "$f/execution.profile" -o "$work/$name.o" > "$work/$name.log" 2>&1; then
            echo "Unexpected admission of $name" >&2; exit 1
        fi
        grep -Eq 'Unsupported optimized temporal instruction|Native temporal conditional requires' "$work/$name.log"
    done
fi
