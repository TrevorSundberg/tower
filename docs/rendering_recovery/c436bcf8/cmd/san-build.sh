#!/bin/bash
set -euo pipefail
app=$1; b=$2; stable=$3; sys=$4; which=$5
sdk=${SDK:-/tmp/finish-cce07bd9/sdk}
lib="$sys/usr/lib/x86_64-linux-gnu"
export PATH="$sdk/usr/bin:$sys/usr/bin:$PATH" LD_LIBRARY_PATH="$sdk/usr/lib/x86_64-linux-gnu:$lib"
rt="$sdk/usr/lib/llvm-19/lib/clang/19/lib/linux"; mkdir -p "$b"; cd "$b"
case $which in asan) attr=sanitize_address;; tsan) attr=sanitize_thread;; esac
opt-19 -S "$stable/runtime.bc" -o runtime.orig.ll
for obj in window runtime; do
 f="$stable/window.ll"; if [[ $obj == runtime ]]; then f=runtime.orig.ll; fi
 sed -E "/^define /s/ \\{$/ $attr {/" "$f" >"$obj.attr.ll"
 opt-19 -S -passes="$which" "$obj.attr.ll" -o "$obj.inst.ll"
 llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj "$obj.inst.ll" -o "$obj.o"
done
sed -n '/^define .*@tower.fn.window_read_state(/,/^}/p' window.inst.ll | rg "__${which}_" >coverage.txt
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections -Map=window.map "$sdk/usr/lib/x86_64-linux-gnu/Scrt1.o" window.o runtime.o "$rt/libclang_rt.$which-x86_64.so" "$app/lib/libSDL3.so.0" "$lib/libvulkan.so.1" "$lib/libatomic.so.1" /lib/x86_64-linux-gnu/libc.so.6 /lib/x86_64-linux-gnu/libgcc_s.so.1 -rpath "$rt" -o "$app/tower_vulkan_window"
