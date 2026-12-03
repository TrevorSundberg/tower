#!/usr/bin/env bash
# Native build and process I/O are the host boundary. Run from the repo root.
set -euo pipefail
case_dir=scaffolding/benchmarks/intgine/standalone
compiler=${TOWERC:-bootstrap/linux-x64/towerc}
dotnet=${DOTNET:-dotnet}
out=${1:?Pass a fresh output directory}
mkdir "$out"
out=$(cd "$out" && pwd)
flags=(--target x86_64-pc-linux-gnu --cc "${CLANG:-clang-19}")
if [[ -n ${TOWER_SYSROOT:-} ]]; then flags+=(--sysroot "$TOWER_SYSROOT"); fi
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
"$dotnet" build "$case_dir/Standalone.csproj" -c Release --artifacts-path "$out/build" -p:UseSharedCompilation=false --disable-build-servers
ref=("$dotnet" "$out/build/bin/Standalone/release/Standalone.dll")
"$compiler" "$case_dir/math_checks.tower" "${flags[@]}" --emit exe -o "$out/math"
"$compiler" "$case_dir/main.tower" "${flags[@]}" --emit exe -o "$out/scene"
"$compiler" "$case_dir/scene_abi.tower" "${flags[@]}" --library --emit object --raw-ir "$out/scene.raw.ll" --optimized-ir "$out/scene.opt.ll" -o "$out/scene.o"
"${LLD:-ld.lld-19}" -shared -z defs -soname libintgine_fixture.so "$out/scene.o" -o "$out/libintgine_fixture.so"
export LD_LIBRARY_PATH="$out${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$out/math" > "$out/tower.math"
"${ref[@]}" math > "$out/ref.math"
cmp "$out/tower.math" "$out/ref.math"

check_input() {
    local name=$1
    "${ref[@]}" native-check < "$out/$name.in" > "$out/$name.ref"
    "$out/scene" < "$out/$name.in" > "$out/$name.out"
    cmp "$out/$name.ref" "$out/$name.out"
}
for spec in '1 7 1' '17 33 1' '1025 40 0'; do
    read -r count ticks mode <<< "$spec"
    "${ref[@]}" generate "$count" "$ticks" "$mode" > "$out/$count.in"
    check_input "$count"
done
# Revise the middle command in the 17-body history after 16 predicted ticks.
command_offset=$((3 + 16 * 4))
head -c "$command_offset" "$out/17.in" > "$out/prefix"
tail -c "+$((command_offset + 4 + 1))" "$out/17.in" > "$out/suffix"
printf '\020\000\144\000' > "$out/impulse"
cat "$out/prefix" "$out/impulse" "$out/suffix" > "$out/corrected.in"
check_input corrected
cat "$out/prefix" "$out/suffix" > "$out/deleted.in"
check_input deleted
cat "$out/prefix" "$out/impulse" "$out/impulse" "$out/suffix" > "$out/inserted.in"
check_input inserted
# The solitary seventeenth body's first impulse clamps to identical velocity.
printf '\021\000\001\020\000\144\000' > "$out/clamped.in"
printf '\021\000\001\020\000\156\000' > "$out/converged.in"
check_input clamped
check_input converged
cmp "$out/clamped.out" "$out/converged.out"
(cd "$out" && sha256sum -c "$OLDPWD/$case_dir/expected.sha256")
