#!/usr/bin/env bash
# Package source with its relative import paths for the Playground Open command.
set -euo pipefail
site=$(cd "$(dirname "$0")" && pwd)
sources=$(cd "$site/../../.." && pwd)
out=$(realpath -m "${1:?usage: package.sh OUTPUT.zip}")
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/project/"{.tower,webgpu}
cp "$site"/{main.tower,mix_word.shader.json} "$stage/project/webgpu"
cp "$site/../transforms.tower" "$stage/project/"
cd "$stage/project"
while IFS= read -r module; do
    install -D -m 644 "$sources/$module" ".tower/$module"
done < "$sources/builtin_modules.txt"
cat > .tower/project.json <<'JSON'
{"version":1,"name":"Guarded word transform","runtime":"graphics","active":"webgpu/main.tower","order":["webgpu/main.tower","transforms.tower","webgpu/mix_word.shader.json"]}
JSON
zip -q -D -r "$stage/source.zip" .tower webgpu transforms.tower
mv "$stage/source.zip" "$out"
