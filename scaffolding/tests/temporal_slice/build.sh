#!/usr/bin/env bash
# Linux x64 private compiler link. Use a new directory and an existing native build.
set -euo pipefail
cd "$(dirname "$0")/../../.."
p=$(realpath -ms "${1:?new private directory}")
n=$(realpath "${2:?native build containing towerc}")
tc=$n/towerc
t=scaffolding/tests/temporal_slice
if (( $# == 2 )); then set -- "$@" --compiler resize; fi
case $3 in
    --compiler|--parser) ;;
    --pattern)
        [[ $# == 3 || ( $# == 4 && $4 == --check-peak ) ]] || { echo "Expected --pattern [--check-peak]" >&2; exit 2; } ;;
    --legacy)
        (( $# == 3 )) || { echo "--legacy takes no other arguments" >&2; exit 2; } ;;
    *) echo "Expected --compiler (default), --parser, --pattern or --legacy" >&2; exit 2;;
esac
export PATH="${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin:$PATH"
mkdir "$p"
ln -s "$n/share" "$p/share"
pin=bootstrap/linux-x64
(cd "$pin" && sha256sum --quiet -c SHA256SUMS)
flags=(--library --jobs 1 --foundation scaffolding/foundation.tower --emit llvm)
units=()
for name in parser semantics; do
    "$pin/towerc" "scaffolding/compiler/units/$name.tower" "${flags[@]}" -o "$p/$name.ll"
    units+=("$p/$name.ll")
done
for unit in compiler/units/{driver_linux_x64,entities} compiler/utf8 library/bytes \
        compiler/units/interpreter compiler/{frontend_units,parser_presentation,parser_integration} \
        compiler/units/template_build library/graph_components host/{entity_lifecycle,syntax_baseline,legacy}; do
    out="$p/${unit##*/}.ll"
    "$tc" "scaffolding/$unit.tower" "${flags[@]}" --target x86_64-pc-linux-gnu --bedrock scaffolding/bedrock.tower -o "$out"
    units+=("$out")
done
llvm-link "${units[@]}" -o "$p/unit.bc"
if [[ $3 != --legacy ]]; then
    # The guests execute the production compiler routines on the shared
    # generic host. The parser borrows the immutable grammar from its caller.
    guest=pattern
    link=()
    extra=()
    if [[ $3 = --parser ]]; then
        guest=parse
        "$tc" "$t/binding_kernel.tower" "${flags[@]}" --target x86_64-pc-linux-gnu -o "$p/binding_kernel.ll"
        opt -passes='internalize,globaldce' -internalize-public-api-list=work_kernel_execute,bind_source_globals \
            "$p/binding_kernel.ll" -o "$p/binding_kernel.bc"
        link=("$p/binding_kernel.bc" --only-needed)
    elif [[ $3 = --compiler ]]; then
        guest=emit_foundation
        for unit in "$t/guest_transport" "$t/guest_compare" scaffolding/host/{ide_protocol,module_path_wasi}; do
            "$tc" "$unit.tower" "${flags[@]}" --target x86_64-pc-linux-gnu -o "$p/${unit##*/}.ll"
        done
        link=(--only-needed)
        extra=("$p/ide_protocol.ll" "$p/module_path_wasi.ll" "$p/guest_transport.ll" "$p/bytes.ll")
    fi
    "$tc" "$t/$guest.tower" --jobs 1 --foundation scaffolding/foundation.tower --target x86_64-pc-linux-gnu --emit llvm -o "$p/$guest.ll"
    for name in memory work_portable; do
        "$tc" "scaffolding/host/$name.tower" "${flags[@]}" --target x86_64-pc-linux-gnu -o "$p/$name.ll"
    done
    llvm-link "$p/$guest.ll" "${link[@]}" "$p/unit.bc" "${extra[@]}" "$p/memory.ll" "$p/work_portable.ll" "$n/runtime-legacy-storage.ll" -o - |
        opt -passes='internalize,globaldce,default<O1>,function(scalarizer),verify' -internalize-public-api-list=tower_main \
            -vectorize-loops=false -vectorize-slp=false -o "$p/$guest.bc"
    if [[ $3 = --compiler ]]; then
        # The checker and the independent reference compiler use libc bcmp.
        # An exported guest definition would intercept their comparisons.
        llvm-link "$p/$guest.bc" --only-needed "$p/guest_compare.ll" -o - |
            opt -passes='internalize,globaldce,verify' -internalize-public-api-list=tower_main -o "$p/compiler.bc"
        guest=compiler
    fi
    if [[ $3 != --pattern ]]; then
        exec bash scaffolding/tests/native_generic/run.sh "$tc" "$p/$guest" "$3" "$p/$guest.bc" "${@:4}"
    fi
    exec bash scaffolding/tests/native_generic/run.sh "$tc" "$p/pattern" --linked "$p/pattern.bc" "${@:4}" \
        '[0-9]+' '[0-9a-z]+' '[0-9]+' '[0-9' '[0-9]+' '[0-9]+' '[0-2]+' '[0-9]+|雪+' '雪+' 'hex:ff' '' '[0-9]' '[0-9]+'
fi
opt -passes='default<O1>,function(scalarizer)' -vectorize-loops=false -vectorize-slp=false "$p/unit.bc" -o "$p/unit-opt.bc"
"$tc" scaffolding/host/memory.tower --jobs 1 --library --emit object -o "$p/memory.o"
support=("$n/"{runtime-allocate,runtime-trap}.o "$p/memory.o")
"$tc" "$t/generate.tower" --jobs 1 --library --emit object -o "$p/generate.o"
clang -fuse-ld=lld "$p/generate.o" "${support[@]}" -o "$p/generate"
"$tc" "$t/retention.tower" --jobs 1 --library --emit object -o "$p/retention.o"
clang -fuse-ld=lld "$p/retention.o" "${support[@]}" -o "$p/retention"
"$tc" "$t/transform.tower" --jobs 1 --library --emit llvm -o "$p/tool.ir"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=main "$p/tool.ir" -o "$p/tool.bc"
llc -filetype=obj -relocation-model=pic "$p/tool.bc" -o "$p/tool.o"
clang -fuse-ld=lld "$p/tool.o" "${support[@]}" -lLLVM-19 -o "$p/transform"
# Include Tower native lowering in the same history as the driver. Keep
# unit-opt.bc separate for ordinary.sh, which links the original native object.
"$pin/towerc" "$n/tower_backend_native.tower" "${flags[@]}" --target x86_64-pc-linux-gnu \
    --bedrock scaffolding/bedrock.tower -o "$p/backend.ll"
opt -passes='default<O1>,function(scalarizer)' -vectorize-loops=false -vectorize-slp=false "$p/backend.ll" -o "$p/backend.bc"
llvm-link "$p/unit-opt.bc" "$p/backend.bc" -o "$p/compiler.bc"
"$p/transform" "$p/compiler.bc" "$p/traced.bc"
opt -passes=verify "$p/traced.bc" -disable-output
guest="$p/traced.bc"
if [[ ${SLICE_INLINE:-0} == 1 ]]; then
    "$tc" "$t/guards.tower" --library --jobs 1 --emit llvm -o "$p/guards.ir"
    opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=slice_scalar,slice_guard \
        "$p/guards.ir" -o "$p/guards.bc"
    llvm-link "$guest" "$p/guards.bc" -o "$p/combined.bc"
    guest="$p/inline.bc"
    opt -passes='forceattrs,always-inline,function(simplifycfg),verify' \
        -force-attribute=slice_scalar:alwaysinline -force-attribute=slice_guard:alwaysinline \
        "$p/combined.bc" -o "$guest"
fi
llc -O=1 -filetype=obj -relocation-model=pic "$guest" -o "$p/traced.o"
llvm-objcopy --redefine-sym=main=guest_main "$p/traced.o" "$p/guest.o"
"$tc" "$t/session.tower" --jobs 1 --emit llvm -o "$p/runtime.ir"
opt -passes='internalize,globaldce,default<O2>' \
    -internalize-public-api-list=main,slice_prefix,slice_store,slice_store_word,slice_load,slice_indexed,slice_resume,slice_writer,slice_scan_load,slice_zeroed,slice_output,slice_input,slice_resize,slice_move,slice_scalar,slice_probe,slice_probe_end,slice_probe_exit,slice_select_int,slice_select_live,slice_search,slice_guard,slice_switch,slice_scan,slice_enter,slice_leave \
    "$p/runtime.ir" -o "$p/runtime.bc"
llc -filetype=obj -relocation-model=pic "$p/runtime.bc" -o "$p/runtime.o"
runtime="$p/runtime.o"
if [[ ${SLICE_INLINE:-0} == 1 ]]; then
    llvm-objcopy --redefine-sym=slice_scalar=tracked_scalar --redefine-sym=slice_guard=tracked_guard "$p/runtime.o" "$p/inline-runtime.o"
    runtime="$p/inline-runtime.o"
fi
clang -fuse-ld=lld "$runtime" "$p/guest.o" \
    "$n"/{tower-shader-emission,tower-backend-{linker,macho,cli-linker,hosted-elf},backend_registry_runtime,runtime-legacy-storage}.o \
    "$n/libtower-compiler-memory.a" -lLLVM-19 -ldl \
    -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
    -o "$p/session"
