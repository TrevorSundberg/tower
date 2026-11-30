#!/usr/bin/env bash
# Run from the repository root after building package_playground_assets.
set -euo pipefail
base=5b009b6eff419df9e383459a91f0f9d86bbf449b
source=97e220176836120ec8cfe65d7c2d0f6c9fa2b475
d=build/triangle/evidence
dist=playground/dist
asset=downloads/tower-perspective-triangle-e0f2fd12-win64.zip
page=downloads/index.html
packager=build/triangle/tools/bin/package_playground_assets
mkdir -p "$dist"
git archive "$base" | tar -xf - -C "$dist"
cp "$dist/deployment-manifest.json" "$d/parent-manifest.json"
(cd "$dist" && jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum -c -) > "$d/parent-checks.log"
mv "$dist/kinmen-build.json" "$d/kinmen-build.json"
"$packager" "$dist" > "$d/parent-packager.log"
jq -e --slurpfile parent "$d/parent-manifest.json" '.assets == $parent[0].assets' "$dist/deployment-manifest.json" >> "$d/parent-packager.log"
for file in "$page" "$asset"; do
  git show "$source:playground/examples/$file" > "$dist/$file"
done
"$packager" "$dist" > "$d/candidate-packager.log"
cp "$dist/deployment-manifest.json" "$d/emitted-assets.json"
cp "$d/kinmen-build.json" "$dist/"
jq --arg asset "$asset" --arg page "$page" --arg base "$base" --arg source "$source" \
   --arg tree "$(git rev-parse "$source^{tree}")" --slurpfile emitted "$d/emitted-assets.json" '
  .assets[$page] = $emitted[0].assets[$page] |
  .assets[$asset] = $emitted[0].assets[$asset] |
  .provenance.downloads[$asset] = {
    baseDeployment:$base, packagingCommit:$source, packagingTree:$tree,
    packageCommit:"e0f2fd1205d5137d2288b6740715d36129d943e9",
    packagePath:"docs/evidence/perspective-window-win64.zip",
    sourceCommit:"043f679295886f8fc350234eea422799186412b5",
    observerSourceCommit:"b0235f876166235ad663948236266c0b8a698ced",
    archiveSha256:.assets[$asset], archiveBytes:1246470,
    executableSha256:"420831ff68b3bab2a4961385655ef459ae28e6d0046ffe8e39f839516aa137b6",
    observerSha256:"ed9c360084efb69073dbb0adba08739889438c0f6514d8918badecb689f15432",
    vertexSpirvSha256:"fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7",
    fragmentSpirvSha256:"42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094",
    nativeRun:46469070948, nativeJob:142025683959, nativeReportArtifact:15401737908,
    nativeReportSha256:"68b366bcdef24f53cd07623a18cd0407c94a6b64b924b787d8b2a8670b31e1a7",
    nativePlatform:"Windows Server 2022 x64", nativeDevice:"SwiftShader Device (Subzero), CPU"
  }' "$d/parent-manifest.json" > "$dist/deployment-manifest.json"
jq -e --arg asset "$asset" --arg page "$page" --slurpfile old "$d/parent-manifest.json" --slurpfile emitted "$d/emitted-assets.json" '
  .assets == $emitted[0].assets and
  .assets[$page] != $old[0].assets[$page] and ($old[0].assets | has($asset) | not) and
  (del(.assets[$asset], .assets[$page], .provenance.downloads[$asset]) == ($old[0] | del(.assets[$page])))' "$dist/deployment-manifest.json" > "$d/inheritance-check.log"
git show "$base:kinmen-build.json" | cmp - "$dist/kinmen-build.json"
(cd "$dist" && jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum -c -) > "$d/candidate-checks.log"
wc -l "$d/parent-checks.log" "$d/candidate-checks.log"
sha256sum "$dist/deployment-manifest.json" "$dist/$page" "$dist/$asset" "$dist/kinmen-build.json" "$packager" bootstrap/linux-x64/towerc
