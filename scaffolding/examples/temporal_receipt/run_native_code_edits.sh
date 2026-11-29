#!/usr/bin/env bash
# Run inside the fixture directory containing the three compiled guest modules.
set -euo pipefail
if [[ $# != 2 ]]; then echo 'Usage: run_native_code_edits.sh TOWERC CLANG' >&2; exit 2; fi
example=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$example/../../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
"$1" "$example/native_code_edits.tower" --jobs 1 --emit object -o "$scratch/controller.o"
"$2" -target x86_64-pc-linux-gnu -Wl,--export-dynamic "$scratch/controller.o" \
    "$root/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll" -ldl -o "$scratch/controller"
"$scratch/controller"
