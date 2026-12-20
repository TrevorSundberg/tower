#!/usr/bin/env bash
# Build a control from the pre-instrumentation compiler used by build.sh.
set -euo pipefail
p=$(realpath "${1:?private build}")
n=$(realpath "${2:?native build}")
fresh=$(realpath "${3:?held-out corpus}")
out=$(realpath -ms "${4:?new control directory}")
mkdir "$out"
ln -s "$n/share" "$out/share"
export PATH="${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin:$PATH"
llc -O=1 -filetype=obj -relocation-model=pic "$p/unit-opt.bc" -o "$out/unit.o"
llvm-objcopy --redefine-sym=main=guest_main "$out/unit.o" "$out/guest.o"
if [[ ${5:-} == worker ]]; then
    # Bind internal calls locally so the instrumented executable cannot
    # interpose its own compiler functions on the ordinary control.
    link=(-shared -Wl,-Bsymbolic,-z,defs)
    product="$out/guest.so"
else
    "$n/towerc" "$(dirname "$0")/ordinary.tower" --jobs 1 --emit llvm -o "$out/runtime.ir"
    opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=main "$out/runtime.ir" -o "$out/runtime.bc"
    llc -filetype=obj -relocation-model=pic "$out/runtime.bc" -o "$out/runtime.o"
    link=("$out/runtime.o")
    product="$out/ordinary"
fi
clang -fuse-ld=lld "${link[@]}" "$out/guest.o" \
    "$n"/{tower-shader-emission,tower-backend-{native,linker,macho,cli-linker,hosted-elf},backend_registry_runtime,runtime-legacy-storage}.o \
    "$n/libtower-compiler-memory.a" -lLLVM-19 -ldl \
    -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
    -o "$product"
if [[ ${5:-} == worker ]]; then exit 0; fi
cases=()
for i in {0321..2368}; do cases+=("$fresh/$i.tower" "$fresh/$i.cold"); done
/usr/bin/time -v -o "$out/time" "$out/ordinary" "$out/result" "${cases[@]}" | tee "$out/run.log"
grep -q '^ordinary=2048 ' "$out/run.log"
