# Rendering manager handoff for 69515bd6

Accept the three source commits ending at a567c0eb7d5d5b28d77b0ef38b14b2ec7cc3f23c.
The implementation is 55ef8ad752ea805ba4aac89cef982a6f48fb5450. The bundle
advertises main and requires published main 4bc80f06088b984ac2f77c403877916cae8b838d.
REPORT.md is the journal entry committed at the tip.

**Use the merged evidence.** The release overlay is merged/site/ (index and
two seven-file scenes). Its SHA-256 list is merged/site.sha256. It was
tested on top of Pages 84f650fa30d0db689c4c0bf69a4c7d5bceddb667.
merged/prior-deployment-manifest.json carries the original releases' source
identities and publication receipts. merged/collector-manifest.json is the
raw Tower output before the manager's provenance and publication steps.
merged/release-delta.json identifies the changed and newly indexed paths.
The live build receipt remains owned by the release publisher.
Root-level site/, browser-perspective/, browser-flat/ and collector-manifest.json
record the earlier experiment on e4e7bcb7 and d5670089. hosted-flat/ is the
separate browser run against the public predecessor. The current review
and publication inputs are under merged/.

**Verify after extraction** with Bash from this directory, setting TOWER_CHECKOUT
to a checkout containing the base commit.

```sh
set -eu
sha256sum --strict --quiet -c MANIFEST.sha256
git -C "$TOWER_CHECKOUT" bundle verify "$PWD/source.bundle"
(cd merged/site && sha256sum --strict -c ../site.sha256)
for stream in full/canvas full/desktop mobile-1.375/canvas mobile-2.625/canvas; do
  dir=merged/perspective/${stream%/*}; surface=${stream#*/}
  cat "$dir/original.$surface.rgba" "$dir/edited.$surface.rgba" > pair.tmp
  cmp pair.tmp merged/inputs/native-perspective.rgba
  merged/inputs/replay pair.tmp unequal
done
rm pair.tmp
cmp merged/perspective/full/readback.rgba merged/inputs/native-perspective.rgba
cmp merged/flat/full/readback.rgba hosted-flat/full/readback.rgba
```

The commands in the sample README reproduce the packaged navigation and
capture runs. merged/commands/ records this worker's host paths, checked-in
bootstrap build, address instrumentation, serial measurements and GPU checks.
The baseline/new profile on the shared editor used Pages 2b4dfd40 before the
desktop downloads were added. Input origin, stage and stream hashes, the
translating compiler download and replay executable are included. The packet
contains no native Vulkan rerun. The original producer packet supplies the
qualified Vulkan result by the receipt in merged/inputs/assignment.json.

The worker's origin is read-only. Reconcile with the current published
main and Pages, preserve other contributors' release receipts, and publish
with the rendering manager's registered atomic publisher. The new hosted link,
the hosted index/assets after that publication and the matching Jenkins build
are the remaining delivery checks.
