#!/usr/bin/env bash
# Run from the implementation checkout with a verified, complete 510097cc
# extraction in playground/dist and the released-compiler packager built.
set -euo pipefail
w=build/shader-route
e=$w/evidence
d=playground/dist
parent=510097cc6e4c995900a92b10caa3b98828374617
source=bf5eab732c7fb8ea84a07845d0201b22995d6dd5
pack=$w/tools/bin/package_playground_assets
sha() { sha256sum "$1" | cut -d' ' -f1; }
archive_hash() {
  (cd "$d"; tar --exclude='./kinmen-build.json' --format=gnu --mode='u=rwX,go=rX' --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -cf - . | gzip -n -6 | sha256sum | cut -d' ' -f1)
}
test "$(sha "$d/deployment-manifest.json")" = 78506be885de8ceb7e1a849704fa9c1720b417357c835c69c529f9bf0c057cf2
(cd "$d"; jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum --strict -c --quiet)
test "$(archive_hash)" = "$(jq -r .archiveSha256 "$d/kinmen-build.json")"
cp "$d/deployment-manifest.json" "$e/parent-manifest.json"
mv "$d/kinmen-build.json" "$e/parent-receipt.json"
cp playground/{index.html,style.css} "$d/"
"$pack" "$d" scaffolding/examples
jq --slurpfile prev "$e/parent-manifest.json" --slurpfile receipt "$e/parent-receipt.json" \
  --arg parent "$parent" --arg manifest "$(sha "$e/parent-manifest.json")" \
  --arg source "$source" --arg tree "$(git rev-parse "$source^{tree}")" --arg base "$(git rev-parse "$source^")" \
  --arg tool "$(sha "$pack")" --arg compiler "$(sha "$w/released/linux-x64/towerc")" '
  .assets as $a | $prev[0] as $p | .provenance = ($p.provenance + {
    sourceCommit:$source, buildSourceCommit:$source, sourceTree:$tree, sourceParents:[$base],
    previousDeployment:{commit:$parent,manifestSha256:$manifest,buildReceipt:$receipt[0],provenance:$p.provenance},
    packagerSha256:$tool, packagerBootstrapSha256:$compiler, packagerBuildSourceCommit:$source,
    reusedAssets:{deployment:$parent,manifestSha256:$manifest,assets:($a|with_entries(select(.value==$p.assets[.key])))},
    shaderIndirectExample:{sourceCommit:$source,job:"54a8ecfe-6946-4b4b-b50a-082be15ad877",
      entry:"./shader_indirect/?flat",compilerDownload:$p.provenance.webgpuFlatDelivery.compilerDownload,
      pageAssets:($a | with_entries(select(.key=="index.html" or .key=="style.css" or (.key|startswith("shader_indirect/")))))}
  })' "$d/deployment-manifest.json" >"$e/candidate-manifest.json"
cp "$e/candidate-manifest.json" "$d/deployment-manifest.json"
jq -n --arg revision "$source" --arg hash "$(archive_hash)" '{revision:$revision,archiveSha256:$hash}' > "$d/kinmen-build.json"
cp "$d/kinmen-build.json" "$e/candidate-receipt.json"
(cd "$d"; jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum --strict -c) >"$e/candidate-assets.log"
