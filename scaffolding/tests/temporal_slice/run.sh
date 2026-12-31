#!/usr/bin/env bash
# Run named corpora on the linked compiler without rebuilding the guest.
set -euo pipefail
if [[ ${1:-} != --compiler || $# -lt 3 ]]; then
    echo 'Usage: run.sh --compiler BUILD CORPUS [CORPUS ...]' >&2
    exit 2
fi
p=$(realpath -e -- "$2")
[[ -x $p/compiler/check ]] || { echo 'Build with --compiler first' >&2; exit 2; }
measure=--check-time
if [[ -f $p/compiler/peak.ll ]]; then measure=--check-peak; fi
cd "$(dirname "$0")/../../.."
for corpus in "${@:3}"; do
    "$p/compiler/check" "$measure" "$corpus" --compiler
done
