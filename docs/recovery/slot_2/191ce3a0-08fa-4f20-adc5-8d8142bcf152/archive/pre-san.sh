set -eu
source .local-check/record/env.sh
mkdir -p "$d/snapshot"
base=431cff2b44da4709b58252d7381f13abdc7ade22
mapfile -t files < <(tr ' ' '\n' < "$r/pre.d" | tail -n +2 | sed "s|^$PWD/||" | sed '/^$/d')
git archive "$base" -- "${files[@]}" | tar -x -C "$d/snapshot"
bootstrap/linux-x64/towerc "$d/snapshot/scaffolding/examples/tower_vulkan_window.tower" --emit object --jobs 1 --target x86_64-linux-gnu --foundation "$d/snapshot/scaffolding/foundation.tower" --optimized-ir "$d/pre.ll" -o "$d/pre-again.o"
cmp "$d/pre.o" "$d/pre-again.o"
opt-19 -mtriple=x86_64-pc-linux-gnu -S "$d/pre.ll" -o "$d/pre-host.ll"
for mode in address thread; do
 "$d/instrument_llvm" "$mode" "$d/pre-host.ll" "$d/pre-$mode.ll"
 clang-19 -c "$d/pre-$mode.ll" -o "$d/pre-$mode.o"
 clang-19 -fsanitize="$mode" "$d/pre-$mode.o" "$d/runtime-$mode.o" "$d/libSDL3.so.0" "$archlib/libvulkan.so.1" -latomic -o "$d/pre-$mode"
done
