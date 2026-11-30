set -eux
source /tmp/tower12/env
mode=$1
b=/tmp/tower12/build
sys=/tmp/tower12/sysroot/usr/lib/x86_64-linux-gnu
rt=/tmp/tower12/sysroot/usr/lib/llvm-19/lib/clang/19/lib/linux
case "$mode" in
address) san=asan ;;
thread) san=tsan ;;
*) exit 2 ;;
esac
export LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH"
llvm-dis-19 "$b/san-runtime.bc" -o "$b/runtime-$mode.input.ll"
"$b/instrument" "$mode" "$b/runtime-$mode.input.ll" "$b/runtime-$mode.ll"
llc-19 -relocation-model=pic -filetype=obj "$b/runtime-$mode.ll" -o "$b/runtime-$mode.o"
llc-19 -relocation-model=pic -filetype=obj "$b/$mode.ll" -o "$b/$mode.o"
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 "$sys/Scrt1.o" "$sys/crti.o" "$b/$mode.o" "$b/runtime-$mode.o" "$rt/libclang_rt.$san-x86_64.so" "$sys/libvulkan.so.1" "$sys/libatomic.so.1" "$sys/libgcc_s.so.1" "$sys/libc.so.6" "$sys/crtn.o" -Map="$b/$mode.map" -o "$b/$mode"
export ASAN_OPTIONS=halt_on_error=1:detect_leaks=1
export TSAN_OPTIONS=halt_on_error=1
"$b/$mode" 0
