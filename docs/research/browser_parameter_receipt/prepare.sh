#!/usr/bin/env bash
# Run from an empty build directory two levels below the checkout root.
set -euo pipefail
s=$(cd "$(dirname "$0")" && pwd)
root=$(realpath ../..)
rel=$(realpath --relative-to="$root" .)
input=$(realpath "${1:?pass the accepted 3bb9a793 evidence.tar.gz}")
echo "d1cc41fa9793923628e3f0e5de5d4da8ec1f59b964da44e31fc4c25269560581  $input" | sha256sum -c
test ! -e checked-source
mkdir prior
tar xf "$root/docs/evidence/browser_checked_body_3bb9a793.tar.gz" -C prior
prior=$PWD/prior/source
# Reuse the producer's exact Pages, npm, Chromium and system-library setup.
sed '/^node evidence\/replay\/overlay.mjs/,$d' "$prior/setup.sh" | bash -s -- "$prior"
node evidence/replay/overlay.mjs
cp -r evidence/checked-source .
for f in compiler/{semantic_types,semantic_lowering_work,semantic_body_work,semantic_context,semantic_values} backend/lowering; do
    jq -je --arg f "$f.tower" '.files[]|select(.path==$f).text' site/compiler/project.json >"checked-source/$f.tower"
done
apply() { git -C "$root" apply --directory="$rel/$1" "$2"; }
apply checked-source "$prior/patches/body.patch"
apply checked-source "$s/parameter.patch"
cp -r "$prior/minimal" .
cp -r "$prior/transport/fields" evidence/replay/
cp "$s/"*.mjs evidence/replay/
bash "$prior/transport/prepare-browser.sh"
apply overlay-subject "$s/transport.patch"
cp overlay-subject/{llvm-host,locations-host}.mjs
apply overlay-subject "$s/locations.patch"
browser/node_modules/.bin/esbuild overlay-subject/compiler-build-worker.mjs --bundle --format=esm --minify --define:TOWER_OBJECT_HOST='"checked-body-observation"' --outfile=overlay-subject/trial-worker.js
apply evidence/replay/fields "$s/binding.patch"
sed -i 's@gen/temporal/llvm.wasm@gen/checked/llvm.wasm@' evidence/replay/fields/serve.mjs
sed 's/4973/4974/g;s@gen/checked/llvm.wasm@gen/baseline/llvm.wasm@g' evidence/replay/fields/serve.mjs >evidence/replay/fields/baseline-server.mjs
sed 's/4973/4974/g' evidence/replay/fields/run.mjs >evidence/replay/fields/baseline-run.mjs
mkdir -p gen/baseline
tar -xOf "$input" ./generators/body.wasm.gz | gzip -dc >gen/baseline/llvm.wasm
build() { flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$@"; }
build evidence/replay/prepare.mjs
build evidence/replay/prepare-checked.mjs trace compiler-semantics.o compiler-parser-nodes.o backend-wasm.o
sha256sum -c <<'END'
eac2ff26949f4ae2e251b7b2125c77d7c1d1b055273d203857adc819c657f96c  site/compiler/project.json
cf5e4c1e90fea49e0ecc527d520f0f2e0840cd0f749ca9bae3e1f2e161592132  gen/stock/llvm.wasm
49c6691d03146ce5580a78577cc6df7c618e7bb875790ee743bb7e1f9e06fef9  gen/baseline/llvm.wasm
a7c8b9f0896c277512c416ab22e7fec87d3b6298dee9c88c1418a02576c9d756  gen/checked/llvm.wasm
END
