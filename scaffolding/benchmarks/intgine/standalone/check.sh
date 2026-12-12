#!/usr/bin/env bash
# Native build and process I/O are the host boundary. Run from the repo root.
set -euo pipefail
case_dir=scaffolding/benchmarks/intgine/standalone
compiler=${TOWERC:-bootstrap/linux-x64/towerc}
dotnet=${DOTNET:-dotnet}
out=${1:?Pass a fresh output directory}
suite=${2:---all}
if (( $# > 2 )) || [[ $suite != --all && $suite != --native ]]; then
    echo "Usage: $0 NEW_OUTPUT_DIRECTORY [--native|--all]" >&2
    exit 2
fi
mkdir "$out"
out=$(cd "$out" && pwd)
flags=(--target x86_64-pc-linux-gnu --cc "${CLANG:-clang-19}")
if [[ -n ${TOWER_SYSROOT:-} ]]; then flags+=(--sysroot "$TOWER_SYSROOT"); fi
"$compiler" "$case_dir/math_checks.tower" "${flags[@]}" --emit exe -o "$out/math"
"$compiler" "$case_dir/main.tower" "${flags[@]}" --emit exe -o "$out/scene"
"$compiler" "$case_dir/worker_comparison.tower" "${flags[@]}" --emit exe -o "$out/workers"
"$compiler" "$case_dir/scene_abi.tower" "${flags[@]}" --library --emit object --raw-ir "$out/scene.raw.ll" --optimized-ir "$out/scene.opt.ll" -o "$out/scene.o"
"$compiler" "$case_dir/abi_contract.tower" "${flags[@]}" --emit exe --link "$out/scene.o" -o "$out/abi_contract"
"$out/abi_contract"
"$out/math" > "$out/tower.math"
printf '\021\000\001\020\000\144\000' > "$out/clamped.in"
"$out/scene" < "$out/clamped.in" > "$out/clamped.out"
"$out/workers" < "$out/clamped.in" > "$out/clamped.workers"
cmp "$out/clamped.workers" "$out/clamped.out"
(cd "$out" && sha256sum -c "$OLDPWD/$case_dir/native.sha256")
if [[ $suite == --native ]]; then exit 0; fi

export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
"$dotnet" build "$case_dir/Standalone.csproj" -c Release --artifacts-path "$out/build" -p:UseSharedCompilation=false --disable-build-servers
ref=("$dotnet" "$out/build/bin/Standalone/release/Standalone.dll")
"${LLD:-ld.lld-19}" -shared -z defs -soname libintgine_fixture.so "$out/scene.o" -o "$out/libintgine_fixture.so"
export LD_LIBRARY_PATH="$out${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"${ref[@]}" math > "$out/ref.math"
cmp "$out/tower.math" "$out/ref.math"

check_input() {
    local name=$1
    "${ref[@]}" native-check < "$out/$name.in" > "$out/$name.ref"
    "$out/scene" < "$out/$name.in" > "$out/$name.out"
    cmp "$out/$name.ref" "$out/$name.out"
    "$out/workers" < "$out/$name.in" > "$out/$name.ecs"
    cmp "$out/$name.ref" "$out/$name.ecs"
}
# At 48 bytes per body, 21,845 and 21,846 straddle 1 MiB.
for spec in '1 7 1' '17 33 1' '1025 40 0' '21845 2 0' '21846 2 0' '65535 2 0'; do
    read -r count ticks mode <<< "$spec"
    "${ref[@]}" generate "$count" "$ticks" "$mode" > "$out/$count.in"
    if [[ $count == 65535 ]]; then
        # Address the last valid body with both impulse extremes.
        printf '\376\377\200\177' >> "$out/$count.in"
    fi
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
printf '\021\000\001\020\000\156\000' > "$out/converged.in"
check_input clamped
check_input converged
cmp "$out/clamped.out" "$out/converged.out"
# Correct body 2 in the first ring. Body 16 is a later independent island.
printf '\002\000\177\000' > "$out/positive"
printf '\002\000\201\000' > "$out/negative"
for direction in positive negative; do
    cat "$out/prefix" "$out/$direction" "$out/suffix" > "$out/ring_$direction.in"
    check_input "ring_$direction"
done
row_bytes=$((6 * 8))
frame_bytes=$((17 * row_bytes + 8))
cmp -n "$((16 * frame_bytes))" "$out/ring_positive.out" "$out/ring_negative.out"
if cmp -s "$out/ring_positive.out" "$out/ring_negative.out"; then
    echo "Opposite impulses failed to change the state trace" >&2
    exit 1
fi
for ((tick=16; tick<33; tick++)); do
    offset=$((tick * frame_bytes + 16 * row_bytes))
    cmp -n "$row_bytes" -i "$offset" "$out/ring_positive.out" "$out/ring_negative.out"
done
# Replay this ordered edit list only as input revisions to a retained session.
# Repeating a filename designates the same bytes. Each .out is its clean oracle.
printf '%s\n' 17 17 corrected deleted inserted corrected 17 ring_positive ring_negative \
    ring_positive ring_negative ring_negative clamped converged clamped 17 > "$out/revisions.txt"
(cd "$out" && sha256sum -c "$OLDPWD/$case_dir/expected.sha256")

for count in 1 15 16 17 1025 16385 65535; do
    "${ref[@]}" generate "$count" 128 0 > "$out/workers-$count.in"
    "$out/scene" < "$out/workers-$count.in" > "$out/workers-$count.serial"
    "${ref[@]}" workers-check "$count" > "$out/workers-$count.out"
    cmp "$out/workers-$count.serial" "$out/workers-$count.out"
    "$out/workers" < "$out/workers-$count.in" > "$out/workers-$count.tower"
    cmp "$out/workers-$count.serial" "$out/workers-$count.tower"
done
