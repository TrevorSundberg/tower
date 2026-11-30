set -eu
source .local-check/record/env.sh
for test in window_vsync_recording window_usage_recording; do
 bootstrap/linux-x64/towerc "scaffolding/tests/$test.tower" --emit object --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/$test.o"
 mapfile -t exports < <(nm -g --defined-only "$d/$test.o" | awk '$3 ~ /^__wrap_/{sub(/^__wrap_/,"",$3);print "-Wl,--wrap=" $3}')
 cc "${exports[@]}" "$d/$test.o" "$d/runtime.o" "$d/libSDL3.so.0" "$archlib/libvulkan.so.1" -latomic -o "$d/$test"
 "$d/$test"
done
