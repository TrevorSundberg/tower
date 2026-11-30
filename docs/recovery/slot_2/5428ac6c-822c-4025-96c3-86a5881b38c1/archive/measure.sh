#!/usr/bin/env bash
set -euo pipefail
tc=$(realpath "$1")
out=$(realpath -m "$2")
sample=$PWD/scaffolding/examples/shader_vertex_color
mkdir -p "$out"
for jobs in 1 4; do
 cpus=0; if [[ $jobs == 4 ]]; then cpus=0-3; fi
 for what in "${@:3}"; do
  entry=pixel; if [[ $what == scaled ]]; then entry=attenuate; fi
  for i in 0 1 2 3; do
   /usr/bin/time -f "$what $jobs $i %e %U %S %M" -a -o "$out/times" taskset -c "$cpus" "$tc" "$sample/${what}_fragment.tower" --target vulkan1.1 --shader-stage fragment --entry "$entry" --jobs "$jobs" -o "$out/$what-$jobs.spv"
   spirv-val --target-env vulkan1.1 "$out/$what-$jobs.spv"
   if [[ $what == smooth ]]; then cmp "$out/$what-$jobs.spv" .trial/input/jobs-1/smooth_fragment.spv; fi
  done
 done
done
