#!/usr/bin/env bash
# Run in scratch root containing fresh public git, prior packet and evidence.
set -euxo pipefail
ev=$PWD/evidence
dist=$PWD/public
prior=$PWD/prior
mkdir -p installed "$ev/stages" "$ev/frozen"
cd "$dist"
git rev-parse release frozen implementation parent > "$ev/revisions.txt"
cp deployment-manifest.json kinmen-build.json "$ev/frozen"
jq -r '.assets | to_entries[] | "\(.value)  \(.key)"' deployment-manifest.json | sha256sum -c - > "$ev/frozen/manifest-check.log"
for runtime in tower.wasm tower-threads.wasm tower-llvm.wasm.gz tower-cross.wasm.gz; do
  git diff --exit-code parent frozen -- "$runtime"
  sha256sum "$runtime"
done
jq -S '.provenance|with_entries(select(.key|test("^(buildSourceCommit|compilerSourceCommit|llvmCompilerSourceCommit|crossCompilerSourceCommit|threadedCompilerSourceCommit)$")))' deployment-manifest.json > "$ev/frozen/runtime-identities.json"
git show parent:deployment-manifest.json | jq -S '.provenance|with_entries(select(.key|test("^(buildSourceCommit|compilerSourceCommit|llvmCompilerSourceCommit|crossCompilerSourceCommit|threadedCompilerSourceCommit)$")))' | cmp - "$ev/frozen/runtime-identities.json"
archive=downloads/f623ce4d-linux-x64.tar.gz
echo "0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5  $archive" | sha256sum -c -
cmp "$archive" "$prior/package/linux-x64.tar.gz"
tar xzf "$archive" -C ../installed
for row in backend/spirv_compute.tower host/driver_spirv.tower; do
  git show "implementation:scaffolding/$row" > "$ev/frozen/${row##*/}"
  git show "release:scaffolding/$row" | cmp - "$ev/frozen/${row##*/}"
  jq -jer --arg path "$row" '[.files[] | select(.path==$path)] | if length==1 then .[0].text else error("editable path count") end' compiler/project.json | cmp - "$ev/frozen/${row##*/}"
  sha256sum "$ev/frozen/${row##*/}"
done
cd ../installed
cp "$prior/package/distribution.sha256" "$ev/"
sha256sum -c "$ev/distribution.sha256" > "$ev/frozen/installation-check.log"
test "$(find . -type f | wc -l)" -eq 72
test "$(wc -l < "$ev/frozen/installation-check.log")" -eq 72
ldd towerc > "$ev/frozen/cli-ldd.txt"
for stage in vertex fragment; do
  entry=vertex
  size=844
  if [ "$stage" = fragment ]; then entry=pixel; size=348; fi
  name=smooth_$stage
  git -C "$dist" show "implementation:scaffolding/examples/shader_vertex_color/$name.tower" > "$ev/stages/$name.tower"
  "$PWD/towerc" "$ev/stages/$name.tower" --target vulkan1.1 --shader-stage "$stage" --entry "$entry" --jobs 1 -o "$ev/stages/$name.spv"
  cmp "$ev/stages/$name.spv" "$prior/modules/$name.spv"
  cmp "$ev/stages/$name.spv" "$prior/device/$name.spv"
  test "$(wc -c < "$ev/stages/$name.spv")" -eq "$size"
  digest=$(jq -r --arg key "${stage}SpirvSha256" '.provenance.smoothVulkanVarying[$key]' "$dist/deployment-manifest.json")
  echo "$digest  $ev/stages/$name.spv" | sha256sum -c -
done
