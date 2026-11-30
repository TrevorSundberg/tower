#!/usr/bin/env bash
# After reception from the public GitHub run, compare both ZIPs to GitHub's digests.
set -euxo pipefail
root=$PWD
cd "$(dirname "$0")"
for pair in universal-macos-window:universal-macos-window.zip macos-window-arm64-report:prior-arm64.zip; do
    digest=$(jq -er --arg name "${pair%:*}" '.artifacts[] | select(.name==$name and .workflow_run.id==46290105970 and .workflow_run.head_sha=="0690ca24c49cde7b5c4d7337914a1a231cd2ba9f") | .digest | sub("^sha256:";"")' artifacts.json)
    echo "$digest  ${pair#*:}" | sha256sum -c -
done
mkdir -p transport
unzip -o universal-macos-window.zip -d transport
unzip -p prior-arm64.zip report/apple-tools.log >prior-apple-tools.log
unzip -p prior-arm64.zip report/app.stdout >prior-generated-draw.stdout
cd transport
sha256sum -c archive.sha256
grep -Fx 0690ca24c49cde7b5c4d7337914a1a231cd2ba9f app-source.txt
grep -Fx dcd640ac37b163d1839406129ef1766ec4d32d09 compiler-source.txt
echo 'f32d9067c7a933774af57c9c144527280e04ecc82e0889aa8bf21f8f472d3b33  Tower-Shader-Window-macOS-universal.tar.gz' | sha256sum -c -
tar xzf Tower-Shader-Window-macOS-universal.tar.gz
bin="$PWD/Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow"
llvm-lipo-19 "$bin" -verify_arch x86_64 arm64
llvm-otool-19 -arch arm64 -L "$bin"
sha256sum "$bin"
cd 'Tower Vulkan Window.app/Contents/Resources'
for stage in triangle color_regions_push; do
    git -C "$root" show "0690ca24:scaffolding/examples/shader_fragment/$stage.tower" | cmp - "$stage.tower"
    sha256sum "$stage.tower" "$stage.spv"
done
