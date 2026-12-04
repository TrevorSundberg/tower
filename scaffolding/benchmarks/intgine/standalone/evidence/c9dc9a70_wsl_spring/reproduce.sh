#!/usr/bin/env bash
set -euo pipefail
repo=$(realpath "$1")
old_runner=$(realpath "$2")
runner=$(realpath "$3")
export DOTNET
DOTNET=$(realpath "$4")
evidence=$(cd "$(dirname "$0")" && pwd)
d=scaffolding/benchmarks/intgine/standalone
old="$repo/$d/evidence/48cd94a1_windows_temporal"
printf '%s  %s\n' 57f10dc33cd942ead1845d7c81fc10d869798bcb85bf10c42151c6581f1fb0f7 "$old_runner" \
  75ab7f4d19c2b2c7deeaecdeec136037ce44d19489d2dea6058b4097c06d494b "$runner" | sha256sum -c -
mkdir "$5"
cd "$5"
mkdir base candidate
git -C "$repo" archive 193a0623b57db078647266a48aecc7324aee3092 | tar -x -C base
cp -a base/. candidate
(cd candidate; patch -p1 < "$evidence/candidate.patch")
for arm in base candidate; do
  (cd "$arm"; taskset -c 2-5 bash "$d/check.sh" "../$arm-check") > "$arm-check.log" 2>&1
done
mkdir oracle
ln -s ../base-check oracle/check
ln -s ../base-check/build/bin/Standalone/release oracle/app
taskset -c 2-5 bash "$old/reproduce.sh" base oracle "$old_runner" "$DOTNET" frozen
(cd frozen; sha256sum -c "$old/fixtures.sha256")
bash "$evidence/paired.sh" "$runner" "$DOTNET"
bash "$evidence/geometry.sh" "$runner" "$DOTNET"
(cd geometry; sha256sum -c "$evidence/geometry-streams.sha256")
bash "$evidence/verify-effects-and-repeat-native.sh" "$DOTNET"
