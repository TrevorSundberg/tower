#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
w=$PWD
for transport in native wasm; do
  olddir=intake/native-depfiles
  [[ $transport == native ]] || olddir=intake/closure
  newdir=proof/$transport-depfiles
  diff -u <(cd "$olddir" && ls -1 *.d) <(cd "$newdir" && ls -1 *.d)
  for f in "$olddir"/*.d; do
    n=${f##*/}
    sed -e "s|/tmp/bound-a074/src/|source/|g" -e 's|/tmp/bound-a074/||g' "$f" > old.d
    sed -e "s|$w/||g" -e 's|^../wasm/|closure/|' -e 's|^wasm/|closure/|' "$newdir/$n" > new.d
    diff -u old.d new.d
  done
  cd source && sha256sum -c --strict --quiet "../intake/$transport-inputs.sha256"
  cd ..
  echo "$transport matched $(ls -1 "$olddir"/*.d|wc -l) complete depfiles"
done
cut -d: -f2- native/*.d | tr ' ' '\n' | sed -n "s|^$w/source/||p" | sort -u > native-src.txt
(cd source; xargs -d '\n' sha256sum < ../native-src.txt) > proof/native-inputs.sha256
cmp proof/native-inputs.sha256 intake/native-inputs.sha256
cut -d: -f2- native/*.d | tr ' ' '\n' | sed -n "s|^$w/native/|native/|p" | sort -u | xargs sha256sum > proof/generated-native.sha256
git -C source diff --exit-code 6626191d HEAD -- CMakeLists.txt cmake playground/scripts/build-native.sh bootstrap
cmp native/tower_driver.tower materialized/compiler/units/driver_linux_x64.tower
cut -d: -f2- proof/wasm-depfiles/*.d | tr ' ' '\n' | sed -n "s|^$w/materialized/||p" | sort -u | rg -v '^units/|^threaded_work_host.tower$' | sed 's|^|scaffolding/|' > wasm-src.txt
(cd source; xargs -d '\n' sha256sum < ../wasm-src.txt) > proof/wasm-inputs.sha256
cmp proof/wasm-inputs.sha256 intake/wasm-inputs.sha256
cut -d: -f2- proof/runtime.d | tr ' ' '\n' | sed -n "s|^$w/materialized/||p" | sort -u > runtime-inputs.txt
while read -r f; do
  [[ $f == units/tower_runtime.tower ]] || git -C source show "317f03fa:scaffolding/$f" | cmp - "materialized/$f"
  sha256sum "materialized/$f"
done < runtime-inputs.txt > proof/runtime-inputs.sha256
wc -l proof/{native-inputs,generated-native,wasm-inputs,runtime-inputs}.sha256
