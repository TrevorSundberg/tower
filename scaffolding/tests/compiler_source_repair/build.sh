#!/usr/bin/env bash
# Private experimental link of the native Linux compiler. Caller owns both directories.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../../.." && pwd)
if [[ ${1:-} == --clean ]]; then
    root=$(realpath -ms "${2:?new build directory}")
    mkdir "$root" "$root/units" "$root/link"
    export SRC=$repo/scaffolding PIN=$repo/bootstrap/linux-x64
    export TC=$PIN/towerc SDK=${TOWER_SYSROOT:-/} OUTPUT=$root/distribution
    llvm=${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}
    export CLANG=$llvm/bin/clang ARCHIVER=$llvm/bin/llvm-ar LLVM_CONFIG_DIR=$llvm/include/llvm/Config
    export LLVM_LIBRARY=$llvm/lib/libLLVM.so.19.1 LLVM_RUNPATH=-Wl,-rpath,$llvm/lib
    export LANES=${TOWER_BUILD_JOBS:-4} PATH="$llvm/bin:$PATH"
    unset LINUX_EDIT_MODE LINUX_EDIT_UNIT
    (cd "$PIN" && sha256sum --quiet -c SHA256SUMS)
    cd "$root/units"
    mkdir package
    "$TC" "$SRC/tools/build_linux_x64.tower" --target x86_64-pc-linux-gnu --cc "$CLANG" --sysroot "$SDK" \
        --bedrock "$SRC/bedrock.tower" --foundation "$SRC/foundation.tower" --jobs 1 -o builder
    ./builder
    export TOWER_RESOURCE_ROOT=$OUTPUT/share
    exec bash "$repo/scaffolding/tests/compiler_source_repair/build.sh" "$root/units" "$root/link"
fi
b=$(realpath "${1:?frozen build_linux_x64 object directory}")
p=$(realpath "${2:?empty private object directory}")
llvm=${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}
export PATH="$llvm/bin:$PATH"
sysroot=${TOWER_SYSROOT:-/}
cd "$repo"
pin=bootstrap/linux-x64/towerc
t=scaffolding/tests/compiler_source_repair
flags=(--jobs 1 --foundation scaffolding/foundation.tower)
# Select the complete exported Tower function, before LLVM optimization.
# Include only this definition: the frame profile rejects validate's private stack borrow.
{ head -1 scaffolding/compiler/utf8.tower; sed -n '/^export fn tower_utf8_decode(/,/^}/p' scaffolding/compiler/utf8.tower; } > "$p/decoder.tower"
"$pin" "$p/decoder.tower" "${flags[@]}" --library --execution-profile scaffolding/tests/temporal_frame/execution.profile --raw-ir "$p/decoder.ll" -o "$p/frame.o"
"$pin" "$t/object_trace.tower" "${flags[@]}" --library -o "$p/object_trace.o"
"$pin" "$t/session.tower" "${flags[@]}" --emit object -o "$p/session.o"
"$pin" "$t/source_opcodes.tower" "${flags[@]}" --library -o "$p/scan.o"
llvm-objcopy --keep-global-symbol=source_opcode_index_bytes --keep-global-symbol=source_opcode_name_finish --keep-global-symbol=source_opcode_name --keep-global-symbol=source_opcode_enum_finish --keep-global-symbol=source_opcode_enum --keep-global-symbol=source_opcode_site --keep-global-symbol=source_opcode_literal --keep-global-symbol=source_opcode_run --keep-global-symbol=source_opcode_location --keep-global-symbol=source_opcode_open --keep-global-symbol=source_opcode_close "$p/scan.o" "$p/graph.o"
hooks=(session_names_active session_names_begin session_names_end session_name_operation session_enum_trace session_enum_active session_enum_site session_enum_execute session_ir_caller session_literal session_literal_active parser_validate session_source_nul main syntax_source_create syntax_source_release syntax_source_location parser_decode __wrap_frontend_compile_sources __wrap_backend_emit __wrap_syntax_next)
llvm-objcopy "${hooks[@]/#/--keep-global-symbol=}" "$p/session.o" "$p/entry.o"
"$pin" "$t/kernels.tower" "${flags[@]}" --library --emit llvm -o "$p/kernels.ll"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=__wrap_work_kernel_execute "$p/kernels.ll" -o "$p/kernels.bc"
llc -relocation-model=pic -filetype=obj "$p/kernels.bc" -o "$p/kernels.o"
# Redirect the semantic call before optimization so each real parser-token
# operand supplies the value returned to the native semantic worker.
"$pin" "$t/literal_hook.tower" "${flags[@]}" --library --emit llvm -o "$p/literal_hook.ll"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=instrumented_literal_magnitude "$p/literal_hook.ll" -o "$p/literal_hook.bc"
llc -relocation-model=pic -filetype=obj "$p/literal_hook.bc" -o "$p/literal_hook.o"
"$pin" "$t/enum_hook.tower" "${flags[@]}" --library --emit llvm -o "$p/enum_hook.ll"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=instrumented_enum_member "$p/enum_hook.ll" -o "$p/enum_hook.bc"
llc -relocation-model=pic -filetype=obj "$p/enum_hook.bc" -o "$p/enum_hook.o"
"$pin" "$t/name_hook.tower" "${flags[@]}" --library --emit llvm -o "$p/name_hook.ll"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=checked_name_hash,checked_key_equal "$p/name_hook.ll" -o "$p/name_hook.bc"
llc -relocation-model=pic -filetype=obj "$p/name_hook.bc" -o "$p/name_hook.o"
"$pin" "$t/binding_hook.tower" "${flags[@]}" --library --emit llvm -o "$p/binding.ll"
# Redirect only the actual semantic index reads inside the native resolver.
sed -e '/^define .*@tower.fn.sem_first_probe(/,/^}/s/call i64 @tower.fn.sem_hash(/call i64 @checked_name_hash(/g' \
    -e '/^define .*@tower.fn.sem_find_occupied(/,/^}/s/@tower.fn.sem_key_equal(/@checked_key_equal(/g' \
    -e '/^define .*@tower.fn.sem_alias_edge(/,/^}/s/@sem_equal(/@checked_key_equal(/g' "$p/binding.ll" > "$p/binding_calls.ll"
rg -q 'call i64 @checked_name_hash\(' "$p/binding_calls.ll"
rg -q 'call zeroext i8 @checked_key_equal\(' "$p/binding_calls.ll"
echo 'declare i64 @checked_name_hash(ptr)' >> "$p/binding_calls.ll"
echo 'declare zeroext i8 @checked_key_equal(ptr, ptr)' >> "$p/binding_calls.ll"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=instrumented_enum_name_binding "$p/binding_calls.ll" -o "$p/binding.bc"
llc -relocation-model=pic -filetype=obj "$p/binding.bc" -o "$p/binding.o"
"$pin" scaffolding/compiler/units/semantics.tower "${flags[@]}" --library --emit llvm -o "$p/semantics.ll"
llvm-extract --delete --func=tower.fn.sem_enum_name_binding --func=tower.fn.sem_enum_member --func=tower.fn.sem_literal_magnitude "$p/semantics.ll" -o "$p/semantic_caller.bc"
opt -passes='default<O2>' "$p/semantic_caller.bc" -o "$p/semantic_opt.bc"
llc -relocation-model=pic -filetype=obj "$p/semantic_opt.bc" -o "$p/semantic_caller.o"
# llvm-extract promotes internal symbols. Preserve the visibility of the
# original unit so parser and semantic helpers can keep private copies.
llvm-nm --defined-only --extern-only --format=posix "$b/tower-compiler-semantics.o" | awk '{print $1}' > "$p/semantic_exports"
llvm-objcopy --keep-global-symbols="$p/semantic_exports" --redefine-sym=tower.fn.sem_enum_name_binding=instrumented_enum_name_binding --redefine-sym=tower.fn.sem_enum_member=instrumented_enum_member --redefine-sym=tower.fn.sem_literal_magnitude=instrumented_literal_magnitude "$p/semantic_caller.o" "$p/semantics.o"
"$pin" scaffolding/compiler/units/parser.tower "${flags[@]}" --library --emit llvm -o "$p/parser.ll"
# Leave calls within this object visible across source creation and final release.
symbols=(syntax_source_create syntax_source_release syntax_source_location)
llvm-extract --delete "${symbols[@]/#/--func=}" "$p/parser.ll" -o "$p/caller.bc"
opt -passes='default<O2>' "$p/caller.bc" -o "$p/opt.bc"
llc -relocation-model=pic -filetype=obj "$p/opt.bc" -o "$p/caller.o"
llvm-objcopy --redefine-sym=tower_utf8_validate=parser_validate --redefine-sym=tower_utf8_decode=parser_decode "$p/caller.o" "$p/parser.o"
llvm-objcopy "${symbols[@]/#/--keep-global-symbol=}" "$b/tower-compiler-parser-nodes.o" "$p/sources.o"
llvm-objcopy --redefine-sym=syntax_source_create=native_source_create --redefine-sym=syntax_source_release=native_source_release --redefine-sym=syntax_source_location=native_source_location "$p/sources.o" "$p/native.o"
llvm-objcopy --redefine-sym=main=native_driver --redefine-sym=frontend_source_nul=session_source_nul "$b/tower-driver.o" "$p/driver.o"
"$pin" "$t/checks.tower" "${flags[@]}" --library -o "$p/checks.o"
clang --sysroot="$sysroot" -fuse-ld=lld "$p/checks.o" "$b/runtime-allocate.o" "$b/runtime-trap.o" "$b/memory.o" -o "$p/checks"
# Redirect just the Foundation component reads in the ordinary backend_read.
# Keep the rest of the generated target registry and backend intact.
"$pin" "$b/backend_linux_registry.tower" "${flags[@]}" --bedrock "$repo/scaffolding/bedrock.tower" --library --emit llvm -o "$p/backend.ll"
sed -e '/^declare ptr @sem_get(ptr)$/a declare ptr @source_enum_lower_read(ptr)' \
    -e '/^define .*@tower.fn.backend_read(/,/^}/s/call ptr @sem_get(/call ptr @source_enum_lower_read(/g' \
    "$p/backend.ll" > "$p/observed_backend.ll"
rg -q 'call ptr @source_enum_lower_read\(' "$p/observed_backend.ll"
opt -passes='default<O2>' "$p/observed_backend.ll" -o "$p/backend.bc"
llc -relocation-model=pic -filetype=obj "$p/backend.bc" -o "$p/backend.o"
cd "$b"
objects=()
for file in tower-compiler-*.o tower-shared-*.o tower-backend-*.o tower-shader-emission.o; do
    case $file in tower-compiler-host.o|tower-compiler-parser-nodes.o|tower-compiler-semantics.o|tower-backend-native.o) continue;; esac
    objects+=("$file")
done
clang --sysroot="$sysroot" -fuse-ld=lld \
    -Wl,--wrap=frontend_compile_sources,--wrap=work_kernel_execute,--wrap=backend_emit,--wrap=syntax_next \
    -Wl,--wrap=LLVMBuildCall2,--wrap=LLVMTargetMachineEmitToMemoryBuffer \
    -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
    -Wl,-Map,"$p/link.map" "$p/entry.o" "$p/object_trace.o" "$p/backend.o" "$p/graph.o" "$p/kernels.o" "$p/literal_hook.o" "$p/name_hook.o" "$p/binding.o" "$p/enum_hook.o" "$p/semantics.o" "$p/parser.o" "$p/driver.o" "$p/native.o" "$p/frame.o" \
    "${objects[@]}" backend_registry_runtime.o runtime-legacy-storage.o host.a "$llvm/lib/libLLVM.so.19.1" \
    -ldl -Wl,-rpath,"$llvm/lib" -o "$p/compiler-source-session"
ln -s "${TOWER_RESOURCE_ROOT:-$b/package/share}" "$p/share"
