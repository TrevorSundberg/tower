#!/usr/bin/env bash
# Run in an empty directory two levels below the checkout root.
set -euo pipefail
s=$(cd "$(dirname "$0")" && pwd)
root=$(realpath ../..)
input=$(realpath "${1:?pass verified 3bb9a793 evidence.tar.gz}")
parameter=$(realpath "${2:?pass verified 76e4c3f3 evidence.tar.gz}")
echo "0f73992ae07d134f053c8c43895a78d82eff36914cb4b08beb21a5839ea41943  $parameter" | sha256sum -c
bash "$root/docs/research/browser_parameter_receipt/prepare.sh" "$input"
mkdir -p gen/parameter
cp gen/checked/llvm.wasm gen/parameter/
tar -xOzf "$parameter" ./generator/llvm.wasm.gz | gzip -dc | cmp - gen/parameter/llvm.wasm
f=compiler/semantic_control.tower
jq -je --arg f "$f" '.files[] | select(.path==$f).text' site/compiler/project.json >"checked-source/$f"
git -C "$root" apply --directory="$(realpath --relative-to="$root" checked-source)" "$s/local.patch"
cp "$s/local-minimal.mjs" evidence/replay/
cp "$s/caller.tower" minimal/
flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 \
    node evidence/replay/prepare-checked.mjs trace compiler-semantics.o compiler-parser-nodes.o backend-wasm.o
echo '11b54ac523b0ffd23575877dbe16cb5010c0687ab1e663e82b0553a359e42c7b  gen/checked/llvm.wasm' | sha256sum -c
