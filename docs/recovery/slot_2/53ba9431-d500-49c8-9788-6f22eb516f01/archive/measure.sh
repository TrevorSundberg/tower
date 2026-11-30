#!/usr/bin/env bash
set -euo pipefail
q=$PWD/build/assessment
source "$q/environment.sh"
p=$q/proof
s=$PWD/scaffolding/examples/shader_vertex_color
printf 'compiler\tcase\tjobs\trun\texit\twall\tuser\tsys\trss_KiB\n' >"$p/compiler.tsv"
for jobs in 1 4; do
 cpus=0; if [[ $jobs == 4 ]]; then cpus=0-3; fi
 for spec in 'vertex.tower vertex vertex vertex' 'smooth_vertex.tower vertex perspective perspective_vertex' 'smooth_fragment.tower fragment pixel smooth_fragment'; do
  read -r file stage entry label <<<"$spec"
  for run in 0 1 2 3; do
   for compiler in reviewed rebuilt; do
    tc=$q/compiler/towerc
    if [[ $compiler == rebuilt ]]; then tc=$PWD/build/native/towerc; fi
    rc=0
    /usr/bin/time -q -f '%e\t%U\t%S\t%M' -o "$q/time" taskset -c "$cpus" "$tc" "$s/$file" --jobs "$jobs" --target webgpu-spirv --shader-stage "$stage" --entry "$entry" -o "$q/$compiler-$label.spv" >"$q/measurement.log" 2>&1 || rc=$?
    if [[ $compiler == reviewed && $label != vertex ]]; then
      [[ $rc == 1 ]]; grep -Fq 'smooth f32 requires a Vulkan graphics stage' "$q/measurement.log"
    else
      [[ $rc == 0 ]]; cmp "$q/$compiler-$label.spv" "$p/jobs-$jobs/$label.spv"
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$compiler" "$label" "$jobs" "$run" "$rc" "$(cat "$q/time")" >>"$p/compiler.tsv"
   done
  done
 done
done
printf 'site\trun\twall\tuser\tsys\trss_KiB\n' >"$p/browser.tsv"
for run in 0 1 2 3; do
 for site in baseline flat; do
  /usr/bin/time -f '%e\t%U\t%S\t%M' -o "$q/time" taskset -c 0-3 node scaffolding/examples/shader_fragment/webgpu_check.mjs "http://127.0.0.1:28453/$site/" "$q/timing-$site" "$p/site/$site" --bound-vertex >"$q/$site-timing.log" 2>&1
  printf '%s\t%s\t%s\n' "$site" "$run" "$(cat "$q/time")" >>"$p/browser.tsv"
 done
done
