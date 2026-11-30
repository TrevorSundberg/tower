#!/bin/bash
# Run from the packaging source checkout. DIST must be a clean, verified
# export of PARENT (including its receipt). E is an empty output directory.
set -euo pipefail
export LC_ALL=C
: "${DIST:?}" "${E:?}" "${PARENT:?}" "${SOURCE:?}" "${PACKAGER:?}"
sha() { sha256sum "$1" | cut -d' ' -f1; }
archive() { tar -C "$DIST" --exclude=./kinmen-build.json --format=gnu --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX -cf - . | gzip -n -9; }
mkdir -p "$E"
cp "$DIST/deployment-manifest.json" "$E/parent-manifest.json"
cp "$DIST/kinmen-build.json" "$E/parent-receipt.json"
test "$(archive | sha256sum | cut -d' ' -f1)" = "$(jq -r .archiveSha256 "$E/parent-receipt.json")"
rm "$DIST/kinmen-build.json"
cp playground/index.html "$DIST/index.html"
cp playground/style.css "$DIST/style.css"
"$PACKAGER" "$DIST" scaffolding/examples
cp "$DIST/deployment-manifest.json" "$E/collector.json"
jq -e --slurpfile p "$E/parent-manifest.json" '.assets as $a|$p[0].assets as $old|
  ([$old|to_entries[]|select($a[.key]!=.value)|.key]==["index.html","style.css"]) and
  (($a|keys)-($old|keys)==(["colors.bin","fragment.wgsl","index.html","page.mjs","positions.bin","presentation.mjs","vertex.wgsl"]|map("shader_vertex_color/"+.)))' "$E/collector.json"
jq --arg s "$SOURCE" --arg tree "$(git rev-parse "$SOURCE^{tree}")" --arg parents "$(git show -s --format=%P "$SOURCE")" --arg parent "$PARENT" --arg mh "$(sha "$E/parent-manifest.json")" --arg tool "$(sha "$PACKAGER")" --arg seed "$(sha bootstrap/linux-x64/towerc)" --arg zip "$(sha docs/evidence/shader_vertex_color/webgpu.zip)" --slurpfile p "$E/parent-manifest.json" --slurpfile receipt "$E/parent-receipt.json" '
 .assets as $a | $p[0] as $old | .provenance=($old.provenance + {
  sourceCommit:$s,sourceTree:$tree,sourceParents:($parents|split(" ")),buildSourceCommit:$s,
  packagerBuildSourceCommit:$s,packagerSha256:$tool,packagerBootstrapSha256:$seed,
  previousDeployment:{commit:$parent,manifestSha256:$mh,buildReceipt:$receipt[0],provenance:$old.provenance},
  reusedAssets:{deployment:$parent,manifestSha256:$mh,assets:($old.assets|with_entries(select(.value==$a[.key])))},
  shaderVertexColorExample:{entry:"./shader_vertex_color/",sourceCommit:$s,indexSourceCommit:$s,styleSourceCommit:$s,
   archive:"docs/evidence/shader_vertex_color/webgpu.zip",archiveSha256:$zip,
   shaderSourceCommit:"6626191de7581b4c3d597277fca314b1741093d3",
   assets:($a|with_entries(select(.key=="index.html" or .key=="style.css" or (.key|startswith("shader_vertex_color/")))))}
 })' "$E/collector.json" >"$DIST/deployment-manifest.json"
archive | sha256sum >"$E/archive.sha256"
jq -n --arg s "$SOURCE" --arg h "$(cut -d' ' -f1 "$E/archive.sha256")" '{revision:$s,archiveSha256:$h}' >"$DIST/kinmen-build.json"
(cd "$DIST" && find . -type f -print0 | sort -z | xargs -0 sha256sum) >"$E/site.sha256"
