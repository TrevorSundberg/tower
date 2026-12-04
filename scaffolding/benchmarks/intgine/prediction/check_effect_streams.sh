#!/usr/bin/env bash
# Run the native effects fixture, keeping both its ordered output and each fd.
set -euo pipefail
guest=$(realpath "${1:?Pass the native effects executable}")
cd "${2:?Pass the fixture output directory}"
printf A > active.in
printf B > retired.in
printf AA > active.ref
printf B > retired.ref
for name in active retired; do
    "$guest" < "$name.in" > "$name.clean" 2>&1
    cmp "$name.ref" "$name.clean"
    "$guest" < "$name.in" > "$name.clean.stdout" 2> "$name.clean.stderr"
    cmp "$name.in" "$name.clean.stderr"
done
cmp active.in active.clean.stdout
cmp /dev/null retired.clean.stdout
