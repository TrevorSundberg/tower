#!/usr/bin/env bash
set -euo pipefail
# Assemble the research client from the native Ninja build used for the oracle.
native=$(realpath "${1:?pass the native build containing tower-retained-units}")
out=$(realpath -m "${2:?pass an output directory for the instrumented client}")
here=$(cd "$(dirname "$0")" && pwd)
export PATH="$(llvm-config-19 --bindir):$PATH"
mkdir -p "$out"
cd "$here"
tc="$native/towerc"
llvm_lib="$(llvm-config-19 --libdir)/libLLVM.so.1"
cpp=(-std=c++17 -DNDEBUG -O2 "-I$(llvm-config-19 --includedir)")
clang++ "${cpp[@]}" -DCONSTRUCTOR_ONLY -emit-llvm -c apint_abi.cpp -o "$out/unit.bc"
clang++ "${cpp[@]}" -DOWNER_ONLY -c apint_abi.cpp -o "$out/owner.o"

"$tc" frame_leaf.tower --jobs 1 --library -o "$out/transform.o"
llvm-objcopy --keep-global-symbol=main "$out/transform.o" "$out/tool-entry.o"
read -ra inputs <<< "$(sed -n 's/^build tower-retained-units: [^ ]* \(.*\) | .*/\1/p' "$native/build.ninja")"
test "${#inputs[@]}" -gt 0
objects=()
for obj in "${inputs[@]}"; do
    if [[ $obj != retained-unit-driver.o ]]; then objects+=("$native/$obj"); fi
done
clang++ -fuse-ld=lld "$out/tool-entry.o" "${objects[@]}" "$native/libtower-compiler-memory.a" "$llvm_lib" -ldl -o "$out/frame-leaf"
for leaf in apint_width apint_construct; do
    llvm-extract --func="$leaf" "$out/unit.bc" -o "$out/$leaf.bc"
    "$out/frame-leaf" "$out/$leaf.bc" "$out/$leaf.framed.bc"
    opt -passes=verify "$out/$leaf.framed.bc" -disable-output
    llc -filetype=obj -relocation-model=pic "$out/$leaf.framed.bc" -o "$out/$leaf.o"
done

"$tc" session.tower --jobs 1 --library -o "$out/session.o"
hooks=(--redefine-sym temporal_record_load=apint_history_load --redefine-sym temporal_record_store=apint_history_store)
llvm-objcopy "${hooks[@]}" "$out/apint_construct.o" "$out/ctor-bound.o"
llvm-objcopy "${hooks[@]}" --localize-symbol=temporal_record_fail --localize-symbol=temporal_record_move \
    --localize-symbol=temporal_record_region "$out/session.o" "$out/entry.o"
llvm-objcopy --redefine-sym LLVMConstInt=unit_const_int "$native/tower-backend-native.o" "$out/backend-bound.o"
llvm-objcopy --redefine-sym main=units_main --redefine-sym backend_lower=unit_lower \
    "$native/retained-unit-driver.o" "$out/driver-bound.o"
objects=("$out/entry.o" "$out/owner.o" "$out/ctor-bound.o" "$out/apint_width.o")
for obj in "${inputs[@]}"; do
    case "$obj" in
        retained-unit-driver.o) objects+=("$out/driver-bound.o");;
        tower-backend-native.o) objects+=("$out/backend-bound.o");;
        *) objects+=("$native/$obj");;
    esac
done
clang++ -fuse-ld=lld "${objects[@]}" "$native/libtower-compiler-memory.a" "$llvm_lib" -ldl \
    -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
    -o "$out/client"
