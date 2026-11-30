set -euxo pipefail
w=$PWD
s=$w/source/scaffolding
tc=$w/source/build/native/towerc
lib=$w/retained/linux/lib
export PATH="$w/deps/usr/bin:$(llvm-config-19 --bindir):$PATH"
mkdir -p "$w/evidence/window"
cd "$w/evidence/window"
"$tc" "$s/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit llvm-optimized -o window.ll
llc -relocation-model=pic -function-sections -data-sections -filetype=obj window.ll -o window.o
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer "$w/source/build/native/share/tower/runtime-host-linux-x64.ll" -o runtime.bc
llc -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
syslib=/usr/lib/x86_64-linux-gnu
x86_64-linux-gnu-ld -rpath-link "$lib" -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "$syslib/Scrt1.o" window.o runtime.o "$lib/libSDL3.so.0" "$lib/libvulkan.so.1" "$syslib/libatomic.so.1" "$syslib/libc.so.6" -o tower_vulkan_window
frag=$s/examples/shader_fragment
"$tc" "$frag/color_xy.tower" --target vulkan1.1 --entry pixel --shader-stage fragment --jobs 1 -o color.spv
"$tc" "$frag/color_xy.tower" --library --jobs 1 -o pixel.o
"$tc" "$frag/cpu_rgb_xy.tower" --library --jobs 1 -o oracle.o
"$tc" --link-executable oracle.o pixel.o "$w/build/guest-host-library.o" -o cpu_rgb
