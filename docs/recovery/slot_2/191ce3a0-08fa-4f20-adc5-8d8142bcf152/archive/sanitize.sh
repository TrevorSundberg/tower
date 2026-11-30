set -eu
source .local-check/record/env.sh
bootstrap/linux-x64/towerc scaffolding/tools/instrument_llvm.tower --library --jobs 1 --target x86_64-linux-gnu --foundation "$PWD/scaffolding/foundation.tower" -o "$d/instrument_llvm.o"
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_print,tower_reallocate,tower_deallocate bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$d/tool-runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$d/tool-runtime.bc" -o "$d/tool-runtime.o"
cc "$d/instrument_llvm.o" "$d/tool-runtime.o" -lLLVM-19 -latomic -o "$d/instrument_llvm"
llvm-dis-19 "$d/runtime.bc" -o "$d/runtime.ll"
for mode in address thread; do
 for obj in final runtime; do
    opt-19 -mtriple=x86_64-pc-linux-gnu -S "$d/$obj.ll" -o "$d/$obj-host.ll"
    "$d/instrument_llvm" "$mode" "$d/$obj-host.ll" "$d/$obj-$mode.ll"
    clang-19 -c "$d/$obj-$mode.ll" -o "$d/$obj-$mode.o"
 done
 clang-19 -fsanitize="$mode" -Wl,-Map="$r/$mode.map" "$d/final-$mode.o" "$d/runtime-$mode.o" "$d/libSDL3.so.0" "$archlib/libvulkan.so.1" -latomic -o "$d/$mode"
done
