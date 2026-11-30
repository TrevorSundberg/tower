#!/bin/bash
set -euo pipefail
out=build/san
mkdir -p "$out"
export PATH="$(llvm-config-19 --bindir):$PATH"
tc=bootstrap/linux-x64/towerc
args=(--jobs 1 --library --target x86_64-unknown-linux-gnu --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower)
"$tc" scaffolding/tools/instrument_llvm.tower "${args[@]}" -o "$out/tool.o"
clang "$out/tool.o" build/final-tools/guest-host-library.o -lLLVM-19 -latomic -o "$out/instrument"
"$tc" scaffolding/tools/package_playground_assets.tower "${args[@]}" --emit llvm-optimized -o "$out/package.ll"
for mode in address thread; do
  for unit in package runtime; do
    ir="$out/package.ll"
    if test "$unit" = runtime; then ir=build/final-tools/guest-host-library.ll; fi
    "$out/instrument" "$mode" "$ir" "$out/$unit.$mode.ll"
    clang -O1 -c "$out/$unit.$mode.ll" -o "$out/$unit.$mode.o"
  done
  clang -fsanitize="$mode" "$out/package.$mode.o" "$out/runtime.$mode.o" -Wl,-Map,build/evidence/$mode.map -latomic -o "$out/package-$mode"
  mkdir -p "$out/$mode-site"
  ASAN_OPTIONS=detect_leaks=1 "$out/package-$mode" "$out/$mode-site" scaffolding/examples
  diff -qr build/reference-archive "$out/$mode-site/shader_vertex_color"
done
