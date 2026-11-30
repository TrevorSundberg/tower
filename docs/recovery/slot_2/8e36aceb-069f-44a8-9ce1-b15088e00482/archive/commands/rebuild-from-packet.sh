#!/bin/bash
# Run from the reconstructed checkout at the exact source revision.
set -euo pipefail
packet=$(cd "$(dirname "$0")/.." && pwd)
: "${W:?set W to a new absolute scratch path}"
mkdir "$W"; mkdir "$W"/{evidence,linux,win,old}
tar -xzf "$packet/inputs/pe-build-files.tar.gz" -C "$W/win"
tar -xzf "$packet/inputs/tower-window-linux-x64.tar.gz" -C "$W/linux"
python3 -m zipfile -e "$packet/tower-live-v-win64.zip" "$W/expected"
(cd "$W/expected/Tower VSync" && sha256sum --quiet -c SHA256SUMS)
d="$W/old/Tower shader demo"; mkdir "$d"
cp "$W/expected/Tower VSync/"{SDL3.dll,SDL3-LICENSE.txt,'Open Shader.cmd'} "$d/"
cp "$packet/inputs/win-assets.sha256" "$d/SHA256SUMS"
bash "$packet/commands/build.sh"
cmp "$W/result/tower_vulkan_window.exe" "$W/expected/Tower VSync/tower_vulkan_window.exe"
cmp "$W/evidence/closure.tsv" "$packet/closure.tsv"
sha256sum "$W/result/tower_vulkan_window.exe"
