#!/usr/bin/env bash
# Linux x64 private compiler link. Use a new directory and an existing native build.
set -euo pipefail
cd "$(dirname "$0")/../../.."
p=$(realpath -ms "${1:?new private directory}")
n=$(realpath "${2:?native build containing towerc}")
tc=$n/towerc
t=scaffolding/tests/temporal_slice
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
