#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
d=$PWD/source/playground/dist
new=downloads/6626191d-linux-x64.tar.gz
sha() { sha256sum "$1" | cut -d' ' -f1; }
archive() { tar -C "$1" --exclude=./kinmen-build.json --exclude=./.git "${@:2}" --format=gnu --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX -cf - . | gzip -n -9; }
jq -r '.assets|to_entries[]|.value+"  "+.key' proof/parent-manifest.json > proof/parent-assets.sha256
(cd pages && sha256sum --strict --quiet -c ../proof/parent-assets.sha256)
test "$(archive pages "--exclude=./$new" | sha256sum | cut -d' ' -f1)" = "$(jq -r .archiveSha256 proof/parent-receipt.json)"
tools/bin/package_playground_assets "$d"
test "$(sha "$d/$new")" = 660e6f254df4efa597c2e73d774a27bf2e24b54c2f23ede376fdf6a92c681174
jq -e --slurpfile old proof/parent-manifest.json --arg new "$new" '.assets as $a|$old[0].assets as $p|
 (($a|keys)-($p|keys))==[$new] and (($p|keys)-($a|keys))==[] and ([$p|to_entries[]|select(.value!=$a[.key])|.key]==["compiler/project.json"])' "$d/deployment-manifest.json"
s=$(git -C source rev-parse HEAD)
jq --slurpfile old proof/parent-manifest.json --slurpfile receipt proof/parent-receipt.json --slurpfile prior intake/deployment-manifest.json --slurpfile meta 6626191d/development.json --arg new "$new" --arg s "$s" --arg tree "$(git -C source rev-parse HEAD^{tree})" --arg parents "$(git -C source show -s --format=%P HEAD)" --arg base "$(git -C pages rev-parse 4883fd51)" --arg mh "$(sha proof/parent-manifest.json)" --arg rows "$(sha proof/project-rows.tsv)" --arg tool "$(sha tools/bin/package_playground_assets)" --arg collector "$(sha collect)" --arg seed "$(sha source/bootstrap/linux-x64/towerc)" --arg dep "$(sha proof/native-inputs.sha256)" --arg full "$(sha intake/frozen-source-inputs.sha256)" --arg buildmeta "$(sha 6626191d/development.json)" --arg oldsite "$(git -C pages rev-parse d8b37401)" '
 .assets as $a | $old[0] as $p | $prior[0].provenance as $from |
 .provenance=($p.provenance + {
  sourceCommit:$s,sourceTree:$tree,sourceParents:($parents|split(" ")),buildSourceCommit:$s,projectSourceCommit:$s,
  packagerBuildSourceCommit:$s,packagerSha256:$tool,packagerBootstrapSha256:$seed,
  previousDeployment:{commit:$base,manifestSha256:$mh,provenance:$p.provenance,buildReceipt:$receipt[0]},
  reusedAssets:{deployment:$base,manifestSha256:$mh,assets:($p.assets|with_entries(select(.value==$a[.key])))},
  downloads:($p.provenance.downloads+{($new):($from.downloads[$new]+{
    sourceTree:$from.nativeDriverDelivery.sourceTree,build:$meta[0].build,nativeDependencyLedgerSha256:$dep,sourceLedgerSha256:$full,developmentManifestSha256:$buildmeta,originalDeployment:$oldsite})}),
  boundVertexColorDelivery:($from.boundVertexColorDelivery+{nativeDriverDelivery:$from.nativeDriverDelivery}),
  projectDelivery:($p.provenance.projectDelivery+{baseDeployment:$base,baseProjectSha256:$p.assets["compiler/project.json"],baseSourceCommit:$p.provenance.projectDelivery.sourceCommit,
    sha256:$a["compiler/project.json"],sourceCommit:$s,sourceTree:$tree,updatedSourceRows:["backend/spirv_compute.tower","compiler/units/driver_linux_x64.tower"],sourceBackedRows:832,generatedRows:26,collectorBuildSourceCommit:$s,collectorSha256:$collector,rowLedgerSha256:$rows})
 })' "$d/deployment-manifest.json" > proof/deployment-manifest.json
cp proof/deployment-manifest.json "$d/deployment-manifest.json"
archive "$d" | tee normalized.tar.gz | sha256sum > proof/archive.sha256
jq -n --arg s "$s" --arg digest "$(sha normalized.tar.gz)" '{revision:$s,archiveSha256:$digest}' > "$d/kinmen-build.json"
cp "$d/kinmen-build.json" proof/
(cd "$d"; find . -type f -print0 | sort -z | xargs -0 sha256sum) > proof/site.sha256
for n in compiler/project.json deployment-manifest.json kinmen-build.json; do cp "$d/$n" "pages/$n"; done
diff -qr --exclude=.git pages "$d"
git -C pages add compiler/project.json deployment-manifest.json kinmen-build.json "$new"
git -C pages commit -m 'Combine the editable bound vertex compiler with the variable-read distribution'
git -C pages show -s --format='%H %P %T'
git -C pages bundle create "$PWD/proof/deploy.bundle" refs/heads/gh-pages ^4883fd51
git -C pages bundle verify "$PWD/proof/deploy.bundle"
sha256sum proof/deploy.bundle normalized.tar.gz
