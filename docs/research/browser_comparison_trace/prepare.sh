#!/usr/bin/env bash
# Run in an empty directory two levels below the repository root.
set -euo pipefail
root=$(realpath ../..)
trial=$root/docs/research/browser_comparison_trace
packet=$(realpath "${1:?pass the verified 7d1220f4 evidence.tar.gz}")
echo "16626af72a4187291d4c4112b13acd6bf9b80146631a83244801b41fcdaecd52  $packet" | sha256sum -c
mkdir site prior evidence gen minimal checked-source
mkdir gen/local
tar -xzf "$root/docs/evidence/browser_checked_body_3bb9a793.tar.gz" -C prior
tar -xzf "$root/docs/evidence/browser_unit_frontend_987377c8.tar.gz" -C evidence
tar -xzf "$packet" --strip-components=3 -C checked-source ./frozen/checked-source
tar -xOzf "$packet" ./generators/local.wasm.gz | gzip -dc >gen/local/llvm.wasm
curl --proto '=https' --proto-redir '=https' -fLsS --retry 2 --max-time 300 \
    https://github.com/TrevorSundberg/tower/releases/download/linker_tower_production_8c51600f/7248db2deddd416c837bc88922ec5b1aafa8665a-site.tar.gz -o pages.tgz
echo "7e923c4b1076747357a49e01dfd4b3d02e27a66a1815ed34d694ccbbdc99b36e  pages.tgz" | sha256sum -c -
tar -xzf pages.tgz --strip-components=1 -C site
cmp evidence/pages-manifest.json site/deployment-manifest.json
(cd site && jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum -c)
sha256sum -c <<'SUMS'
eac2ff26949f4ae2e251b7b2125c77d7c1d1b055273d203857adc819c657f96c  site/compiler/project.json
11b54ac523b0ffd23575877dbe16cb5010c0687ab1e663e82b0553a359e42c7b  gen/local/llvm.wasm
SUMS
for file in foundation_types semantic_expressions semantic_expression_lowering; do
    path=compiler/$file.tower
    jq -je --arg p "$path" '.files[]|select(.path==$p).text' site/compiler/project.json >"checked-source/$path"
done
cp prior/source/minimal/ops.tower minimal/
cp "$root/docs/research/browser_local_receipt/caller.tower" minimal/
cp "$root/docs/research/browser_local_receipt/local-minimal.mjs" evidence/replay/comparison.mjs
git -C "$root" apply --directory="$(realpath --relative-to="$root" .)" "$trial/comparison.patch"
build() { flock /tmp/tower-host-timing.lock taskset -c 0-3 node "$@"; }
build evidence/replay/prepare.mjs
build evidence/replay/prepare-checked.mjs trace compiler-semantics.o compiler-parser-nodes.o backend-wasm.o
sha256sum -c <<'SUMS'
cf5e4c1e90fea49e0ecc527d520f0f2e0840cd0f749ca9bae3e1f2e161592132  gen/stock/llvm.wasm
fe9e481b2b5bdda5c7ffc0280e8c1eb0d4f699f235659ba2f550ccbe0fec353a  gen/checked/llvm.wasm
SUMS
