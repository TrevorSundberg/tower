#!/usr/bin/env bash
# Run in a fresh audit directory with source/ at d168a04a, pages/ at 4883fd51,
# intake/ extracted from prior/a0745bf7.tar.gz, and this packet under proof/.
set -euo pipefail
w=$PWD
export PATH=/usr/lib/llvm-19/bin:$PATH
tc=$w/source/bootstrap/linux-x64/towerc
(cd source && TOWER_TOOLS_BUILD="$w/tools" bash playground/scripts/build-bootstrap.sh --tools package_playground_assets)
(cd source && TOWER_NATIVE_BUILD="$w/native" TOWER_BUILD_JOBS=2 bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 -DCMAKE_SKIP_RPATH=ON)
cp -al source/scaffolding collector
cp proof/collect_project.tower collector/
(cd collector && "$tc" collect_project.tower --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" --library --jobs 1 -o ../collect.o &&
 "$tc" --link-executable ../collect.o ../tools/guest-host-library.o -o ../collect)
./collect "$w/source" > collected.jsonl
git -C pages bundle verify "$w/intake/deploy.bundle"
git -C pages fetch "$w/intake/deploy.bundle" refs/heads/gh-pages
name=downloads/6626191d-linux-x64.tar.gz
git -C pages show "d8b37401:$name" > "pages/$name"
bash proof/project.sh
mkdir -p wasm proof/wasm-depfiles proof/native-depfiles
cp native/*.d proof/native-depfiles/
cp intake/threaded_work_host.tower materialized/
(cd materialized
 while read -r entry object; do
   "$tc" "$entry" --target wasm32-unknown-unknown --jobs 1 --library --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" -o "../wasm/$object" --depfile "../proof/wasm-depfiles/$object.d"
 done < ../proof/units.txt
 "$tc" units/tower_runtime.tower --target wasm32-unknown-unknown --jobs 1 --library --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" -o ../wasm/tower_runtime.o --depfile ../proof/runtime.d)
bash proof/compare.sh
