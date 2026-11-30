#!/usr/bin/env bash
set -euxo pipefail
w=$PWD/build/shader-route; e=$w/evidence; s=$w/sanitize
mkdir -p "$s" "$s/baseline" "$s/checked"
# Exercise the default, checked-in bootstrap entry independently.
TOWER_TOOLS_BUILD="$s/default" bash playground/scripts/build-bootstrap.sh --tools package_playground_assets
"$s/default/bin/package_playground_assets" "$s/baseline" scaffolding/examples
TOWER_TOOLS_BUILD="$s/tool" bash playground/scripts/build-bootstrap.sh --tools instrument_llvm
cc=$w/released/linux-x64/towerc
"$cc" scaffolding/tools/package_playground_assets.tower --library --jobs 1 --emit llvm -o "$s/package.ll"
for name in package guest; do
  input=$s/package.ll; if test "$name" = guest; then input=$w/tools/guest-host-library.ll; fi
  "$s/tool/bin/instrument_llvm" address "$input" "$s/$name-asan.ll"
  clang-19 -O1 -c "$s/$name-asan.ll" -o "$s/$name.o"
done
clang-19 -fsanitize=address "$s/package.o" "$s/guest.o" -ldl -pthread -Wl,-Map="$s/map" -o "$s/pack"
export ASAN_OPTIONS=detect_leaks=1:halt_on_error=1
"$s/pack" "$s/checked" scaffolding/examples
diff -qr "$s/baseline" "$s/checked"
sed -n '/^define .*playground_static_file(/,/^}/p' "$s/package-asan.ll" | rg 'define |__asan_report' >"$e/instrumentation.txt"
cp -al scaffolding/examples "$s/inputs"
rm "$s/inputs/shader_indirect/shaders/flat_fragment.wgsl"
if "$s/pack" "$s/checked" "$s/inputs" >"$e/missing-asset.log" 2>&1; then exit 1; else test "$?" = 1; fi
rg '^shaders/flat_fragment.wgsl$' "$e/missing-asset.log"
cmp "$s/checked/deployment-manifest.json" "$s/baseline/deployment-manifest.json"
mkdir "$s/symlink-refusal" "$s/outside"
ln -s "$s/outside" "$s/symlink-refusal/shader_indirect"
if "$s/pack" "$s/symlink-refusal" scaffolding/examples >"$e/symlink-refusal.log" 2>&1; then exit 1; else test "$?" = 1; fi
rg 'Cannot create example directory' "$e/symlink-refusal.log"
test -z "$(ls -A "$s/outside")"
