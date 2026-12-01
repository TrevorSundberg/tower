#!/usr/bin/env bash
# From an empty build directory two levels below the repository root.
set -euo pipefail
manifest=$(realpath "${1:?pass the assignment input manifest}")
root=$(realpath ../..)
trial=$root/docs/research/browser_scope_lookup
prior=$root/docs/research/browser_comparison_trace
mkdir records
jq -er '.inputs[] | (.receipt.sha256+"  "+.file), (.members[] | .sha256+"  "+.file)' "$manifest" | sha256sum -c
retained=$(jq -er '.inputs[] | select(.producer=="ef0aef8e-7bd5-47cd-bede-10e2699a069e") | .members' "$manifest")
cmp "$prior/comparison.patch" "$(jq -er '.["source/comparison.patch"].file' <<<"$retained")"
cp "$(jq -er '.["records/observed-a.jsonl"].file' <<<"$retained")" records/retained.jsonl
packet=$(jq -er '.inputs[] | select(.producer=="7d1220f4-ef46-5523-b6e5-bdc1701bdbe2") | .file' "$manifest")
bash "$prior/prepare.sh" "$packet"
for file in semantic_support semantic_statements; do
    path=compiler/$file.tower
    jq -je --arg p "$path" '.files[]|select(.path==$p).text' site/compiler/project.json >"checked-source/$path"
done
apply() { git -C "$root" apply --directory="$(realpath --relative-to="$root" .)" "$trial/$1.patch"; }
cp -r checked-source world-source
apply world
cp -r world-source scope-source
cp evidence/replay/comparison.mjs evidence/replay/scope.mjs
apply lookup
cp -r scope-source stale-source
apply stale
for arm in world scope stale; do
    sed -e "s@checked-source/@$arm-source/@g" -e "s@'gen/checked'@'gen/$arm'@g" \
        evidence/replay/prepare-checked.mjs >"evidence/replay/prepare-$arm.mjs"
    flock /tmp/tower-host-timing.lock taskset -c 0-3 node "evidence/replay/prepare-$arm.mjs" trace \
        compiler-parser-nodes.o compiler-semantics.o backend-wasm.o
done
