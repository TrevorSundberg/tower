#!/usr/bin/env bash
# Link the two independently emitted guest objects into the Tower differential check.
set -euo pipefail
tc=$(realpath -e "${1:?tower}")
work=$(realpath -m "${2:?output directory}")
target=${3:-x86_64-pc-linux-gnu}
sdk=${TOWER_SYSROOT:-/}
root=$(cd "$(dirname "$0")/../../.." && pwd -P)
cd "$root"
f=scaffolding/tests/native_opcodes
source "$f/fixture_jobs.sh"
mkdir -p "$work"
case "$target" in
    x86_64-pc-linux-gnu) suffix=host-linux-x64;;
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

# Only share compiler outputs in the native build that produced this driver.
# Rebuild both profiles for live_heap and borrowed_span on every invocation.
reuse=false
cache=
products=(check.o check.ll serial.o interval.o span.o extension.o)
driver=$(dirname "$tc")
if [[ -n ${TOWER_NATIVE_BUILD:-} && $tc = "$(realpath -e "$TOWER_NATIVE_BUILD")/tower" &&
      -f $driver/libtower-driver-request-services.so && -f $driver/libtower-execution-services.so ]]; then
    cache="$driver/native-opcode-inputs/$suffix"
    mkdir -p "$cache"
    exec 8<"$cache"
    flock -x 8
    # Record the configured executable by content since its name is temporary.
    # Include new source paths that could shadow an existing import. Collect
    # the inputs outside a pipeline so any unreadable input fails the run.
    {
        printf '%s\0' "$root" "$target" "$tc" "${TOWER_LLVM_ROOT:-}" "$sdk"
        sha256sum <"$configured"
        sha256sum "$tc" "$driver"/libtower*.so
        ldd "$tc" "$driver"/libtower*.so |
            awk '/=> not found/ {print >"/dev/stderr"; exit 1}
                 $2=="=>" && $3~/^\// {print $3}
                 $1~/^\// && $2~/^\(0x/ {print $1}' |
            LC_ALL=C sort -u | xargs -r -d '\n' sha256sum
        find -L scaffolding "$driver/share/tower" -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum
    } >"$cache/inputs.list"
    inputs=$(sha256sum <"$cache/inputs.list")
    if [[ -f $cache/stamp && $(head -n 1 "$cache/stamp") = "$inputs" ]]; then
        if (cd "$cache" && sha256sum objects.tar | cmp - <(tail -n +2 stamp)); then
            tar -C "$work" -xf "$cache/objects.tar"
            echo "Reusing verified $target recorder objects"
            reuse=true
        else
            echo "Rebuilding damaged $target recorder objects" >&2
        fi
    fi
fi
if ! $reuse; then
    # These independent recorders share no outputs. Make waits for every
    # started compiler even if one fails, before any guest can be linked.
    tc="$tc" f="$f" work="$work" MAKEFLAGS= MFLAGS= MAKELEVEL=0 \
        make -rR -j"${TOWER_BUILD_JOBS:-1}" -f - check extension interval serial flags="${flags[*]}" <<'MAKE'
.PHONY: check extension interval serial
check:
	@"$$tc" "$$f/check.tower" $(flags) --optimized-ir "$$work/check.ll" -o "$$work/check.o"
extension:
	@"$$tc" "$$f/extension_receipt.tower" $(flags) -o "$$work/extension.o"
interval:
	@"$$tc" "$$f/interval_receipt.tower" $(flags) -o "$$work/interval.o"
serial:
	@"$$tc" "$$f/serial_receipt.tower" $(flags) -o "$$work/serial.o"
MAKE
fi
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
if [[ $suffix = host-linux-x64 ]]; then
    "$tc" scaffolding/host/work_linux.tower --library "${flags[@]}" -o "$work/frame-worker.o"
fi
timing=${5:-}
run_interval() {
    local out=$1 name=$2 host=$3 object
    local -a command
    shift 3
    if [[ $suffix = host-linux-x64 ]]; then
        local objects=()
        for object in "$@"; do objects+=(--link "$object"); done
        "$tc" --sysroot "$sdk" --link-executable "$host" "${objects[@]}" --link "$work/runtime.o" -o "$out"
        command=("$out")
    else
        wasm-ld --no-entry --stack-first -z stack-size=262144 --initial-memory=8388608 --export=main --export=malloc --allow-undefined \
            "$host" "$@" "$work/runtime.o" "$work"/libc/*.obj "$builtins" -o "$out.wasm"
        command=(node "$f/wasm_host.mjs" "$out.wasm")
    fi
    if [[ $timing == --time-after-join && $name == *.serial ]]; then return; fi
    "${command[@]}" "$name"
}
if [[ $suffix = wasm32 ]]; then
    "$tc" "$f/clock_growth.tower" "${flags[@]}" -o "$work/clock_growth.o"
    run_interval "$work/clock_growth" clock_growth "$work/clock_growth.o"
fi
run_case() {
    local run=()
    if ! $reuse || [[ $fixture = live_heap ]]; then
        configured_work="$work/configured-$fixture"
        mkdir -p "$configured_work"
        (cd "$configured_work" && TOWERC="$tc" TOWER_FIXTURE="$root/$source" TOWER_OPCODE_TARGET="$target" TOWER_FIXTURE_OPTION="$option" "$configured")
        mv "$configured_work/plain.o" "$base.plain.o"
        mv "$configured_work/plain.ll" "$base.plain.ll"
        mv "$configured_work/retained.o" "$base.o"
        mv "$configured_work/retained.raw.ll" "$base.raw.ll"
        mv "$configured_work/retained.cells.ll" "$base.cells.ll"
    fi
    opt -passes=verify -disable-output "$base.cells.ll"
    if [[ $fixture = repair_regions ]] && [[ $(grep -c '^define internal i32 @tower.repair.region' "$base.cells.ll") -lt 2 ]]; then
        echo "The repair fixture must exercise more than one generated function" >&2
        exit 1
    fi
    # Rebind the oracle imports before compiling its private definitions for each platform.
    # The ordinary guest and recorder receive the same ordered clock observations.
    sed -e 's/@tower_main(/@fresh_root(/g' -e 's/@platform_read(/@fresh_read(/g' \
        -e 's/@clock_gettime(/@fresh_clock_gettime(/g' \
        -e 's/@platform_write(/@fresh_write(/g' -e 's/@tower_print(/@fresh_print(/g' "$base.plain.ll" |
        opt -passes='internalize,globaldce' -internalize-public-api-list=fresh_root |
        llc -filetype=obj -relocation-model=pic -o "$base.fresh.o"
    if [[ $suffix = host-linux-x64 ]]; then
        "$tc" --sysroot "$sdk" --link-executable "$host" --link "$base.o" --link "$base.fresh.o" --link "$work/runtime.o" "${provider[@]}" -o "$base"
        run=("$base")
    else
        wasm-ld --no-entry --stack-first -z stack-size=262144 --initial-memory=8388608 --export=main --export=malloc --allow-undefined \
            "$host" "$base.o" "$base.fresh.o" "$work/runtime.o" "$work"/libc/*.obj "$builtins" -o "$base.wasm"
        run=(node "$f/wasm_host.mjs" "$base.wasm")
    fi
    # The full release runs the timed serial checks after its parallel
    # lanes drain. A standalone invocation runs the same linked guests now.
    if [[ $timing == --time-after-join && $host == "$work/serial.o" ]]; then return 0; fi
    "${run[@]}" "${args[@]}" > "$base.trace"
    if [[ $fixture = live_heap ]]; then
        if ! $reuse; then
            "$tc" "$f/borrowed_span.tower" --library "${flags[@]}" -o "$work/span.o"
        fi
        run_interval "$work/interval" "$fixture" "$work/interval.o" "$work/span.o" "$base.o"
    fi
    case "$fixture" in
        bulk_expression|parity)
            run_interval "$base.serial" "$fixture.serial" "$work/serial.o" "$base.o" "$base.fresh.o"
            ;;
        live_heap|compiler_join|final_iteration|serial_frames|local_resize|typed_blocks)
            run_interval "$base.serial" "$fixture" "$work/serial.o" "$base.o" "$base.fresh.o"
            ;;
        worker_parallel|worker_posts|edited_pool)
            run_interval "$base.serial" "$fixture" "$work/serial.o" "$base.o" "$base.fresh.o" "$work/frame-worker.o"
            ;;
    esac
    tail -n 1 "$base.trace"
}
for fixture in live_heap compiler_join source_scan import_scan literal_scan name_scan isolated_heap driver_arguments clock_samples recursive recursive_slots serial_trap callback quotient range_scan local_resize bulk_expression parity branch_arms typed_blocks loop_exit loop_store store_value inactive_stack loop_decision literal_exit path_length final_iteration nested_loop inserted_visit growing_write conditional_marker edited_pool frame_task nested_inputs serial_frames last_visit carried_results unrolled_results last_phi loop_cleanup stack_phi wide_phi scalar_after heap_move slot_growth local_release advanced_release heap_entry incoming_slot grown_loop fill_exit retained_resize heap_regions heap_branches bypass bypass_worker shifted_release switch_release conditional_release null_loop local_phi scalar_arm worker_select worker_phi worker_result worker_quotient worker_loop_exit worker_parallel worker_posts worker_return worker_nested_return paired_phi store_phi direct_store literal_store store_exit subtree frame_guard command_join stream_exit base64 base64_unoptimized rot13 rot13_unoptimized rolling_hash bulk_hash bulk_hash_unoptimized conditional_copy conditional_read jump_arm struct_return float_return framed_stream framed_cleanup framed_worker_exit fill_suffix repair_regions dynamic; do
    base="$work/$fixture"
    source="scaffolding/tests/whole_program_${fixture}_fixture.tower"
    option=
    provider=()
    host="$work/check.o"
    case "$fixture" in
        compiler_join) args=(extension compiler-join); source=scaffolding/tests/compiler_source_repair/enum_scan.tower;;
        source_scan|import_scan|literal_scan|name_scan) args=("$fixture"); host="$work/serial.o"; source="scaffolding/tests/compiler_source_repair/$fixture.tower";;
        serial_trap|callback) args=("$fixture"); host="$work/serial.o"; source="$f/$fixture.tower";;
        isolated_heap|driver_arguments|clock_samples|recursive|recursive_slots) args=("$fixture"); host="$work/serial.o"; source="$f/$fixture.tower"; option=--isolated-heap;;
        literal_exit) args=(extension literal-exit);;
        path_length) args=(extension path-length);;
        quotient) args=(extension quotient);;
        range_scan) args=(extension range-scan);;
        advanced_release) args=(extension advanced-release);;
        local_release)
            args=(extension local-release)
            if [[ $suffix = host-linux-x64 ]]; then
                source=scaffolding/tests/whole_program_local_release_worker_fixture.tower
                provider=(--link "$work/frame-worker.o")
            fi;;
        live_heap) args=(extension live-heap);;
        local_resize) args=(extension local-resize);;
        bulk_expression) args=(parser 41 83 1);;
        parity) args=(parity 12 14 1);;
        branch_arms) args=(select);;
        typed_blocks) args=(typed);;
        framed_stream)
            args=(extension framed-stream)
            if [[ $suffix = host-linux-x64 ]]; then
                source=scaffolding/tests/whole_program_framed_worker_fixture.tower
                provider=(--link "$work/frame-worker.o")
            fi;;
        framed_cleanup) args=(extension framed-cleanup);;
        nested_inputs) args=(extension nested-inputs);;
        inserted_visit) args=(extension inserted-visit);;
        growing_write) args=(extension growing-write);;
        conditional_marker) args=(extension conditional-marker);;
        worker_select|worker_phi|worker_result|worker_quotient|worker_loop_exit|worker_parallel|worker_posts|worker_return|worker_nested_return)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(worker "$fixture")
            provider=(--link "$work/frame-worker.o");;
        frame_task)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(extension frame-task)
            provider=(--link "$work/frame-worker.o");;
        edited_pool)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(extension edited-pool)
            provider=(--link "$work/frame-worker.o");;
        serial_frames) args=(extension framed-stream);;
        framed_worker_exit)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(extension framed-stream)
            provider=(--link "$work/frame-worker.o");;
        fill_suffix)
            args=(extension fill-suffix)
            if [[ $suffix = host-linux-x64 ]]; then
                source=scaffolding/tests/whole_program_fill_worker_fixture.tower
                provider=(--link "$work/frame-worker.o")
            fi;;
        repair_regions) args=(revisions ABC XBC XDC XDE XDE ABC); option=--no-optimize;;
        loop_exit) args=(revisions ABC AXC A ABC ABC);;
        loop_decision) args=(extension loop-decision);;
        final_iteration) args=(extension final-iteration);;
        nested_loop) args=(extension nested-loop);;
        inactive_stack) args=(revisions GABCDEFGHI GBBCDEFGHI CBBCDEFGHI CABCDEFGHI GABCDEFGHI GABCDEFGHJ CABCDEFGHJ CABCDEFGHI GABCDEFGHI GBBCDEFGHJ CBBCDEFGHJ GBBCDEFGHI GABCDEFGHI);;
        loop_store|store_value) args=(revisions GDDEH ADDEH EDDEH ADDEH FDDEH DDDEH EEFEH EDDEH GDDEH GDDEH);;
        carried_results|unrolled_results)
            args=(revisions 7ABCDEFGHI 4ABCDEFGHI 0ABCDEFGHI 4ABCDEFGHI 7ABCDEFGHI 0ABCDEFGHI
                7ABCDEFGHI 5ABCDEFGHI 7ABCDEFGHI 1ABCDEFGHI 4ABCDEFGHI 0ABCDEFGHI
                7ABCDEFGHI 3ABCDEFGHI 0ABCDEFGHI 4BCDEFGHIJ 1CDEFGHIJK 3DEFGHIJKL 7EFGHIJKLM);;
        last_visit) args=(revisions AAACEG ZZACEG BBACEG AAACEG ZZACEG ZZACEG ZAACEG AZACEG AAACEG GGACEG AAACEG);;
        last_phi)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(revisions A4BDFHGDDEH G4BDFHGDDEH H4BDFHGDDEH A4BDFHGDDEH
                E4BDFHGDDEH A4BDFHGDDEH G4BDFHGDDEH G4BEFHGDDEH H4BEFHGDDEH
                A4BEFHGDDEH A4BEFHGDDEH A4BDFHGDDEH A4BDFHADDEH G4BDFHADDEH
                A4BDFHADDEH G4BDFHADDEH G4BDFHADDEH G4BDFHGDDEH A4BDFHGDDEH)
            provider=(--link "$work/frame-worker.o");;
        stack_phi|wide_phi|scalar_after)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(extension local-phi)
            provider=(--link "$work/frame-worker.o");;
        loop_cleanup)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(revisions ABCDE AB ABCDE ABCDE A ABCDE BCDEF B BCDEF)
            provider=(--link "$work/frame-worker.o");;
        heap_move) args=(heap);;
        slot_growth)
            args=(extension slot-growth)
            if [[ $suffix = host-linux-x64 ]]; then
                source=scaffolding/tests/whole_program_slot_worker_fixture.tower
                provider=(--link "$work/frame-worker.o")
            fi;;
        incoming_slot) args=(extension incoming-slot);;
        fill_exit) args=(extension fill-exit);;
        grown_loop) args=(extension grown-loop);;
        retained_resize) args=(extension retained-resize);;
        heap_entry) args=(extension heap-entry);;
        heap_regions) args=(extension heap-regions);;
        heap_branches) args=(extension heap-branches);;
        bypass) args=(extension bypass);;
        bypass_worker)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(extension bypass-worker)
            provider=(--link "$work/frame-worker.o");;
        subtree) args=(extension subtree);;
        shifted_release) args=(extension shifted-release);;
        switch_release|conditional_release|null_loop|local_phi|scalar_arm|paired_phi|store_phi|direct_store|literal_store|store_exit|frame_guard|command_join|stream_exit)
            if [[ $suffix != host-linux-x64 ]]; then continue; fi
            args=(extension "${fixture/_/-}")
            provider=(--link "$work/frame-worker.o");;
        rot13) args=(extension);;
        dynamic) args=(extension dynamic);;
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
    if [[ ${args[0]:-} = extension ]]; then host="$work/extension.o"; fi
    if [[ $fixture != live_heap ]]; then
        products+=("$fixture".{plain.o,plain.ll,o,raw.ll,cells.ll})
    fi
    check_case "$fixture"
done
finish_cases
# This guest consumes pointers owned by the interval host. The host knows
# each byte of both allocations and checks the historical views after free.
span="$work/configured-borrowed-span"
mkdir -p "$span"
(cd "$span" && TOWERC="$tc" TOWER_FIXTURE="$root/scaffolding/tests/whole_program_borrowed_span_fixture.tower" \
    TOWER_OPCODE_TARGET="$target" TOWER_FIXTURE_OPTION= "$configured")
opt -passes=verify -disable-output "$span/retained.cells.ll"
"$tc" "$f/span_serial.tower" "${flags[@]}" -o "$span/host.o"
run_interval "$work/borrowed_span.serial" borrowed_span "$span/host.o" "$work/span.o" "$span/retained.o"
run_interval "$work/borrowed_span.interval" borrowed_span "$work/interval.o" "$work/span.o" "$span/retained.o"
# The serial recorder can preview a corrected interval from its dependency slice.
# This guest and driver compare every preview, refusal and discard with an
# independent model and with a fresh execution of the original guest.
preview="$work/configured-serial-preview"
mkdir -p "$preview"
(cd "$preview" && TOWERC="$tc" TOWER_FIXTURE="$root/scaffolding/tests/whole_program_serial_preview_fixture.tower" \
    TOWER_OPCODE_TARGET="$target" TOWER_FIXTURE_OPTION= "$configured")
opt -passes=verify -disable-output "$preview/retained.cells.ll"
sed -e 's/@tower_main(/@fresh_root(/g' -e 's/@platform_read(/@fresh_read(/g' \
    -e 's/@platform_write(/@fresh_write(/g' -e 's/@tower_print(/@fresh_print(/g' "$preview/plain.ll" |
    opt -passes='internalize,globaldce' -internalize-public-api-list=fresh_root |
    llc -filetype=obj -relocation-model=pic -o "$preview/fresh.o"
run_interval "$work/serial_preview" serial_preview "$work/serial.o" "$preview/retained.o" "$preview/fresh.o"
if [[ $suffix = host-linux-x64 ]]; then
    if "$work/bulk_expression" parser 83 41 1 > "$work/wrong-dispatch.log" 2>&1; then
        echo "Swapped LLVM dispatch sites unexpectedly passed" >&2; exit 1
    fi
    grep -q 'Expected changed site to dispatch' "$work/wrong-dispatch.log"
fi

if ! $reuse && [[ -n $cache ]]; then
    # Cache only compiled inputs. The release runs the linked timing
    # checks after its parallel lanes drain, even on a cache hit.
    rm -f "$cache/stamp"
    tar -C "$work" -cf "$cache/objects.tar" -- "${products[@]}"
    tar -C "$work" -df "$cache/objects.tar"
    (
        cd "$cache"
        { printf '%s\n' "$inputs"; sha256sum objects.tar; } >stamp.tmp
        mv -T stamp.tmp stamp
    )
fi
