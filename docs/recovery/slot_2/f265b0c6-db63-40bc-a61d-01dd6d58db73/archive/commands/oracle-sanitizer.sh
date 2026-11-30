set -euo pipefail
rt=$D/compiler/share/tower/runtime-host-linux-x64.ll
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer "$rt" -o runtime.bc
llc -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
"$TOWERC" "$root/scaffolding/tools/instrument_llvm.tower" --foundation "$root/scaffolding/foundation.tower" --library --jobs 1 --emit llvm-optimized -o tool.ll --depfile tool.d
llc -relocation-model=pic -function-sections -data-sections -filetype=obj tool.ll -o tool.o
clang -Wl,--gc-sections tool.o runtime.o -lLLVM-19 -o instrument
"$TOWERC" "$root/scaffolding/examples/shader_vertex_color/window_pixels.tower" --foundation "$root/scaffolding/foundation.tower" --library --jobs 1 --emit llvm-optimized -o fixture.ll --depfile fixture.d
./instrument address fixture.ll asan.ll
opt -S -passes='function(bounds-checking)' asan.ll -o checked.ll
llc -relocation-model=pic -function-sections -data-sections -filetype=obj checked.ll -o checked.o
clang -fsanitize=address -Wl,--gc-sections checked.o runtime.o -o fixture
for phase in original edited resized; do
 ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 ./fixture "$phase" --three-quarter < "$D/evidence/compare/three-quarter-$phase.rgb"
done
