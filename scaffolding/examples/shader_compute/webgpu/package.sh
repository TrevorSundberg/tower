#!/usr/bin/env bash
# Package source with its relative import paths for the Playground Open command.
set -euo pipefail
site=$(cd "$(dirname "$0")" && pwd)
sources=$(cd "$site/../../.." && pwd)
out=$(realpath -m "${1:?usage: package.sh OUTPUT.zip}")
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/project/"{.tower,webgpu}
cp "$site"/{guarded,selected,word_batch}.tower "$stage/project/webgpu"
cp "$site/../transforms.tower" "$stage/project/"
cd "$stage/project"
"${TOWER_BOOTSTRAP_COMPILER:-$sources/../bootstrap/linux-x64/towerc}" "$sources/tools/builtin_modules.tower" --jobs 1 --interpret > "$stage/builtin_modules.txt"
while IFS= read -r module; do
    install -D -m 644 "$sources/$module" ".tower/$module"
done < "$stage/builtin_modules.txt"
cat > .tower/project.json <<'JSON'
{"version":1,"name":"Guarded word transform","runtime":"graphics","active":"webgpu/guarded.tower","order":["webgpu/guarded.tower","transforms.tower","webgpu/selected.tower","webgpu/word_batch.tower"],"shaderPackage":{"profile":"webidl-graphics-imports-v1","imports":[{"source":"webgpu/selected.tower","symbol":"selected_mix","stage":"compute"}]}}
JSON
zip -q -D -r "$stage/source.zip" .tower webgpu transforms.tower
mv "$stage/source.zip" "$out"
