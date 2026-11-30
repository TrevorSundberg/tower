#!/usr/bin/env bash
# Run at source root with TOWERC, SDK, OUT and LLVM 19/SPIRV-Tools/rcodesign on PATH.
set -euo pipefail
example=scaffolding/examples/macos_window
transport=$OUT/transport
mkdir -p "$transport"
/usr/bin/time -o "$OUT/cross-build.time" -f '%e %U %S %M' \
    "$example/package.sh" --bound-vertex "$OUT/package" "$SDK/SDL3.framework" "$SDK/macOS" "$SDK/libSystem.tbd" "$SDK/notices"
cp "$OUT/package/Tower-Bound-Vertex-macOS-universal.tar.gz" "$OUT/package/slices/arm64/runtime.o" "$transport"
"$TOWERC" "$example/bound_vertex_observer.tower" --foundation scaffolding/foundation.tower --library --jobs 1 --emit object \
    --target arm64-apple-macos11 --depfile "$transport/observer.d" -o "$transport/observer.o"
git rev-parse HEAD >"$transport/app-source.txt"
echo bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a >"$transport/compiler-source.txt"
sha256sum "$TOWERC" >"$transport/compiler.sha256"
(cd "$transport" && sha256sum ./*.gz ./*.o ./*.d ./*.txt compiler.sha256 > SHA256SUMS && sha256sum -c SHA256SUMS)
