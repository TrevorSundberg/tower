#!/usr/bin/env bash
set -euo pipefail
d=scaffolding/benchmarks/intgine/standalone
runner=$(realpath "$1")
dotnet=$(realpath "$2")
mkdir geometry
for spec in '9 1' '10 1' '11 1' '12 1' '17 1' '1 8' '1 9' '1 10' '1 11'; do
    read -r bodies ticks <<< "$spec"
    name=geometry/${bodies}_$ticks
    "$dotnet" base-check/build/bin/Standalone/release/Standalone.dll generate "$bodies" "$ticks" 1 > "$name.in"
    "$dotnet" base-check/build/bin/Standalone/release/Standalone.dll < "$name.in" > "$name.out"
    base-check/scene < "$name.in" | cmp - "$name.out"
    candidate-check/scene < "$name.in" | cmp - "$name.out"
    test "$(wc -c < "$name.in")" -eq "$((3 + 4*ticks))"
    test "$(wc -c < "$name.out")" -eq "$(((48*bodies + 8)*ticks))"
    for backend in graph fast; do
        rc=0
        /usr/bin/time -f '%e,%U,%S,%M' -o "$name-$backend.time" taskset -c 2 timeout 90 "$runner" candidate/scaffolding intgine-prediction "$backend" "candidate/$d/main.tower" "$name-$backend.trace" "$name.in" "$name.out" > "$name-$backend.stdout" 2> "$name-$backend.stderr" || rc=$?
        echo "$bodies,$ticks,$backend,$rc" >> geometry/status.csv
    done
done
(cd geometry; sha256sum *.in *.out > streams.sha256)
