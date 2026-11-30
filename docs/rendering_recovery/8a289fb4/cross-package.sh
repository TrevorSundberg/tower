#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/mac-diag
sdk=$d/inputs/sdk
app="$d/inputs/sealed/Tower Vulkan Window.app/Contents"
export TOWERC="$d/compiler/build/native/towerc" PATH="$d/inputs/tools/bin:$d/inputs/tools/usr/bin:$PATH"
sha256sum "$TOWERC" >"$d/receipts/local-compiler.sha256"
scaffolding/examples/macos_window/package.sh "$d/package" "$app/Frameworks/SDL3.framework" "$sdk/macOS" "$d/inputs/libSystem.tbd" "$app/Resources/Notices" >"$d/receipts/package.log" 2>&1
cd "$d/package"
sha256sum Tower-Shader-Window-macOS-universal.tar.gz >"$d/receipts/candidate-archive.sha256"
tar -xzf Tower-Shader-Window-macOS-universal.tar.gz
app="$PWD/Tower Vulkan Window.app/Contents"
(cd "$app/Resources/generated_draw" && sha256sum -c "$d/receipts/fixtures.sha256") >"$d/receipts/candidate-fixtures.log"
exe="$app/MacOS/TowerVulkanWindow"
llvm-lipo-19 "$exe" -verify_arch x86_64 arm64
llvm-lipo-19 -archs "$exe" >"$d/receipts/candidate-architectures.log"
for arch in x86_64 arm64; do
 llvm-otool-19 -arch "$arch" -L "$exe" >"$d/receipts/candidate-$arch.linked"
 llvm-lipo-19 -thin "$arch" "$exe" -output "$d/native/candidate-$arch.exe"
 rcodesign print-signature-info "$d/native/candidate-$arch.exe" >"$d/receipts/candidate-$arch-signature-info.log"
 status=0; rcodesign verify "$d/native/candidate-$arch.exe" >"$d/receipts/candidate-$arch.signature" 2>&1 || status=$?
 echo "$status" >"$d/receipts/candidate-$arch.signature.exit"
done
