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
configured=${4:-"$work/configured-project"}
# The entry owns the ordinary and retained profile choices. Keep this shell
# script responsible for target assembly and differential linking only.
# This driver is a native host executable even when the fixture target is wasm.
if [[ $# -lt 4 ]]; then
    "$tc" "$f/configured/project.tower" --target x86_64-pc-linux-gnu --cc clang -o "$configured"
fi
"$tc" "$f/check.tower" "${flags[@]}" --optimized-ir "$work/check.ll" -o "$work/check.o"
exports=tower_allocate,tower_reallocate,tower_deallocate,platform_write,tower_trap
exports+=,tower_strict_float_binary,tower_strict_float_convert,tower_strict_float_from_integer,tower_strict_float_to_integer
if [[ $suffix = wasm32 ]]; then exports+=,malloc,realloc,free; fi
opt -passes='internalize,globaldce,default<O2>' "-internalize-public-api-list=$exports" "$runtime" -o "$work/runtime.bc"
llc -filetype=obj -relocation-model=pic "$work/runtime.bc" -o "$work/runtime.o"
if [[ $suffix = wasm32 ]]; then
    archive=$(realpath -e "${WASI_LIBC:?set WASI_LIBC to the target libc.a}")
    wasi_clang=$(dirname "$archive")/../../../../bin/clang
    builtins=$("$wasi_clang" --target=wasm32-wasip1 --print-libgcc-file-name)
    mkdir -p "$work/libc"
    members=(atoi.c.obj memcmp.c.obj strcmp.c.obj strlen.c.obj memcpy.c.obj memmove.c.obj memset.c.obj)
    (cd "$work/libc" && llvm-ar x "$archive" "${members[@]}")
fi
if [[ $suffix = linux-x64 ]]; then
    "$tc" scaffolding/host/work_linux.tower --library "${flags[@]}" -o "$work/frame-worker.o"
fi
for fixture in bulk_expression parity branch_arms typed_blocks loop_exit heap_move base64 base64_unoptimized rot13 rot13_unoptimized rolling_hash bulk_hash bulk_hash_unoptimized conditional_copy conditional_read jump_arm struct_return float_return framed_stream framed_cleanup framed_worker_exit fill_suffix repair_regions; do
    base="$work/$fixture"
    source="scaffolding/tests/whole_program_${fixture}_fixture.tower"
    option=
    provider=()
    case "$fixture" in
        bulk_expression) args=(parser 41 83 1);;
        parity) args=(parity 12 14 1);;
        branch_arms) args=(select);;
        typed_blocks) args=(typed);;
        framed_stream)
            args=(extension framed-stream)
            if [[ $suffix = linux-x64 ]]; then
                source=scaffolding/tests/whole_program_framed_worker_fixture.tower
                provider=(--link "$work/frame-worker.o")
            fi;;
        framed_cleanup) args=(extension framed-cleanup);;
        framed_worker_exit)
            if [[ $suffix != linux-x64 ]]; then continue; fi
            args=(extension framed-stream)
            provider=(--link "$work/frame-worker.o");;
        fill_suffix)
            args=(extension fill-suffix)
            if [[ $suffix = linux-x64 ]]; then
                source=scaffolding/tests/whole_program_fill_worker_fixture.tower
                provider=(--link "$work/frame-worker.o")
            fi;;
        repair_regions) args=(revisions ABC XBC XDC XDE XDE ABC); option=--no-optimize;;
        loop_exit) args=(revisions ABC AXC A ABC ABC);;
        heap_move) args=(heap);;
        rot13) args=(extension);;
        rot13_unoptimized) args=(extension restore-write); source=scaffolding/tests/whole_program_rot13_fixture.tower; option=--no-optimize;;
        bulk_hash) args=(extension bulk-hash);;
        bulk_hash_unoptimized) args=(extension bulk-hash); source=scaffolding/tests/whole_program_bulk_hash_fixture.tower; option=--no-optimize;;
        rolling_hash) args=(extension rolling);;
        conditional_copy) args=(extension interior);;
        conditional_read) args=(extension reads);;
        jump_arm) args=(extension jumps); option=--no-optimize;;
        struct_return) args=(extension struct-return); option=--no-optimize;;
        float_return) args=(extension float-return); option=--no-optimize;;
        base64) args=(display); source=scaffolding/examples/base64/main.tower;;
        base64_unoptimized) args=(base64-regions catdogx catdigx catdigx catdogx); source=scaffolding/examples/base64/main.tower; option=--no-optimize;;
    esac
    configured_work="$work/configured-$fixture"
    mkdir -p "$configured_work"
    (cd "$configured_work" && TOWERC="$tc" TOWER_FIXTURE="$root/$source" TOWER_OPCODE_TARGET="$target" TOWER_FIXTURE_OPTION="$option" "$configured")
    mv "$configured_work/plain.o" "$base.plain.o"
    mv "$configured_work/plain.ll" "$base.plain.ll"
    mv "$configured_work/retained.o" "$base.o"
    mv "$configured_work/retained.raw.ll" "$base.raw.ll"
    mv "$configured_work/retained.cells.ll" "$base.cells.ll"
    opt -passes=verify -disable-output "$base.cells.ll"
    if [[ $fixture = repair_regions ]] && [[ $(grep -c '^define internal i32 @tower.repair.region' "$base.cells.ll") -lt 2 ]]; then
        echo "The repair fixture must exercise more than one generated function" >&2
        exit 1
    fi
    # Rebind the oracle imports before compiling its private definitions for each platform.
    sed -e 's/@tower_main(/@fresh_root(/g' -e 's/@platform_read(/@fresh_read(/g' \
        -e 's/@platform_write(/@fresh_write(/g' -e 's/@tower_print(/@fresh_print(/g' "$base.plain.ll" |
        opt -passes='internalize,globaldce' -internalize-public-api-list=fresh_root |
        llc -filetype=obj -relocation-model=pic -o "$base.fresh.o"
    if [[ $suffix = linux-x64 ]]; then
        "$tc" --sysroot "$sdk" --link-executable "$work/check.o" --link "$base.o" --link "$base.fresh.o" --link "$work/runtime.o" "${provider[@]}" -o "$base"
        "$base" "${args[@]}" > "$base.trace"
    else
        wasm-ld --no-entry --stack-first -z stack-size=262144 --initial-memory=8388608 --export=main --export=malloc --allow-undefined \
            "$work/check.o" "$base.o" "$base.fresh.o" "$work/runtime.o" "$work"/libc/*.obj "$builtins" -o "$base.wasm"
        node "$f/wasm_host.mjs" "$base.wasm" "${args[@]}" > "$base.trace"
    fi
    tail -n 1 "$base.trace"
done
if [[ $suffix = linux-x64 ]]; then
    if "$work/bulk_expression" parser 83 41 1 > "$work/wrong-dispatch.log" 2>&1; then
        echo "Swapped LLVM dispatch sites unexpectedly passed" >&2; exit 1
    fi
    grep -q 'Expected changed site to dispatch' "$work/wrong-dispatch.log"
fi
