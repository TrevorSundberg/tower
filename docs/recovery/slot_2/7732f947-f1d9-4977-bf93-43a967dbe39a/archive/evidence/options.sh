set -euxo pipefail
w=$PWD
s=$w/source/scaffolding
tc=$w/source/build/native/towerc
export PATH="$(llvm-config-19 --bindir):$PATH"
mkdir -p "$w/evidence/options"
cd "$w/evidence/options"
"$tc" --help > help.txt
"$tc" --version > version.txt
for term in '--float-lowering strict|hardware' '--execution-profile file' tower.temporal.scalar.v1 tower.temporal.frame.v1 vulkan1.1 webgpu-spirv '--shader-stage compute|vertex|fragment'; do rg -F -- "$term" help.txt; done
cp "$s/examples/shader_compute/transforms.tower" shader.tower
cp "$s/tests/temporal_frame/guest.tower" guest.tower
cp "$s/tests/temporal_frame/execution.profile" frame.profile
printf 'preexisting output\n' > result
printf 'preexisting dependencies\n' > deps.d
printf 'tower.temporal.frame.v1' > no-LF.profile
printf 'unknown\n' > unknown.profile
sha256sum shader.tower guest.tower *.profile result deps.d > before.sha256
reject() {
 label=$1; expect=$2; shift 2
 rc=0; "$tc" "$@" > "$label.stdout" 2> "$label.stderr" || rc=$?
 test "$rc" -eq 1
 rg -F -- "$expect" "$label.stderr"
 sha256sum --strict -c before.sha256
}
for target in vulkan1.1 webgpu-spirv; do
 for dest in result shader.tower frame.profile; do
  reject "$target-$dest" '--execution-profile requires one isolated x86-64 GNU/Linux' shader.tower --target "$target" --entry mix_word --shader-stage compute --execution-profile frame.profile -o "$dest" --depfile deps.d
 done
done
for src in guest.tower missing.tower; do
 reject "native-stage-$src" '--shader-stage requires --target vulkan1.1 or webgpu-spirv' "$src" --target x86_64-linux-gnu --library --execution-profile frame.profile --shader-stage vertex -o result --depfile deps.d
done
for src in stack_range mixed_range; do
 reject "$src" 'Temporal frame copy requires two registered ranges' "$s/tests/temporal_frame/$src.tower" --jobs 1 --library --execution-profile frame.profile -o result
done
reject invalid 'Unknown execution profile in' guest.tower --library --execution-profile unknown.profile -o result
reject no-LF 'Expected LF after the execution profile' guest.tower --library --execution-profile no-LF.profile -o result
