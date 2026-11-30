#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/mac-diag
source "$d/run.env"
r=$d/receipts
for mode in staging-quiet-tag staging-host-only; do
  dir=$r/validation-$mode; mkdir "$dir"
  (cd "$dir"
   VK_LAYER_PATH="$d/deps/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT VK_LOADER_DEBUG=layer timeout -k 5s 45s "$d/native/candidate" "--$mode" --adapter 0 >app.stdout 2>app.stderr
   cmp ../base/frames.bin frames.bin; sha256sum frames.bin >capture.sha256
   rg 'Insert instance layer.*VK_LAYER_KHRONOS_validation' app.stderr
   if rg -i 'SYNC-HAZARD|VUID-|Validation Error' app.std*; then exit 1; fi)
done
src=$d/refs/scaffolding
for mod in examples/tower_vulkan_window.tower examples/vulkan_generated_draw/{frame_comparison,window_draw}.tower; do cp "scaffolding/$mod" "$src/$mod"; done
sed -i 's/var tag = state.frame + 1;/var tag = state.frame;/' "$src/examples/vulkan_generated_draw/window_draw.tower"
# Only the GPU producer changes. Keep the host expected value unmodified.
sed -i '/var host_only =/,+1 s/var tag = state.frame;/var tag = state.frame + 1;/' "$src/examples/vulkan_generated_draw/window_draw.tower"
diff -u scaffolding/examples/vulkan_generated_draw/window_draw.tower "$src/examples/vulkan_generated_draw/window_draw.tower" >"$r/bad-tag.patch" || [[ $? == 1 ]]
bash "$d/build-control.sh" "$src" bad-tag >"$r/bad-tag-build.log" 2>&1
mkdir "$r/bad-tag"
(cd "$r/bad-tag"
 status=0; timeout -k 5s 45s "$d/native/bad-tag" --staging-quiet-tag --adapter 0 >app.stdout 2>app.stderr || status=$?
 echo "$status" >app.exit; test "$status" -eq 1
 grep -Fx 'staging frame tag mismatch' app.stdout
 grep -Fx 'checked_frame=11' app.stdout
 sed -n 's/^gpu_frame_tag=//p' app.stdout | diff -u <(seq 0 11) -
 cmp ../base/frames.bin frames.bin; sha256sum frames.bin >capture.sha256)
# Truncation and a trailing byte must each fail.
cd "$d/native/generated_draw"
for problem in truncated trailing; do
 cp "$r/base/frames.bin" "$d/$problem.bin"
 if [[ $problem = truncated ]]; then truncate -s -1 "$d/$problem.bin"; else printf x >>"$d/$problem.bin"; fi
 status=0; ../check "$d/$problem.bin" >"$r/$problem.stdout" || status=$?
 echo "$status" >"$r/$problem.exit"; test "$status" -eq 1
 rm "$d/$problem.bin"
done
for name in arm64/report arm64/report/{fresh,reused,repeat} x86_64/report x86_64/report/direct-bindings; do
 dir=$d/inputs/$name
 (cd "$dir" && sha256sum -c capture.sha256)
 stem=${name//\//_}
 status=0; ../check "$dir/frames.bin" >"$r/recheck-$stem.log" || status=$?
 echo "$status" >"$r/recheck-$stem.exit"
 case $name in */fresh|*/reused) test "$status" = 0;; *) test "$status" = 1;; esac
done
