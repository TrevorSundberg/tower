#!/usr/bin/env bash
# CTest supplies a private build directory. Tower owns the corpus and checks.
set -euo pipefail
runner=("$1" "$2" "$2/tests/temporal_entry_guest.tower")
driver=$3
cc=$4
"${runner[@]}" sources program > sources.tsv
while IFS=$'\t' read -r name source; do
    printf '%s\n' "$source" > "$name.tower"
    args=("$name.tower" --jobs 1 --library --no-optimize)
    "$driver" "${args[@]}" --raw-ir "$name-plain.ll" -o "$name-plain.o"
    "$driver" "${args[@]}" --execution-profile "$2/tests/temporal_frame/execution.profile" \
        --raw-ir "$name-framed.ll" -o "$name-framed.o"
    "$cc" -shared -nostdlib "$name-plain.o" "$name-framed.o" -o "$name.so"
done < sources.tsv
"${runner[@]}" native program
"${runner[@]}" native owner
