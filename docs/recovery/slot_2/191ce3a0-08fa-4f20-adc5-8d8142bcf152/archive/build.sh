set -eu
source .local-check/record/env.sh
out=$1
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$d/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$d/runtime.bc" -o "$d/runtime.o"
/usr/bin/time -v -o "$r/$out.compile.time" bootstrap/linux-x64/towerc scaffolding/examples/tower_vulkan_window.tower --emit object --jobs 1 --target x86_64-linux-gnu --foundation "$PWD/scaffolding/foundation.tower" --depfile "$r/$out.d" --optimized-ir "$d/$out.ll" -o "$d/$out.o" >"$r/$out.compile.log" 2>&1
cc "$d/$out.o" "$d/runtime.o" "$d/libSDL3.so.0" "$archlib/libvulkan.so.1" -Wl,-Map="$r/$out.map" -latomic -o "$d/$out"
