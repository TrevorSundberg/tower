#!/usr/bin/env bash
# Preserve the original command line for Jenkins and the packaging adapter.
set -euo pipefail
case_dir=scaffolding/benchmarks/intgine/standalone
compiler=${TOWERC:-bootstrap/linux-x64/towerc}
out=${1:?Pass a fresh output directory}
suite=${2:---all}
if (( $# > 2 )) || [[ $suite != --all && $suite != --linux && $suite != --platforms && $suite != --native && $suite != --package ]]; then
    echo "Usage: $0 NEW_OUTPUT_DIRECTORY [--native|--linux|--platforms|--all|--package]" >&2
    exit 2
fi
driver=$(mktemp -d)
trap 'rm -f -- "$driver/project"; rmdir -- "$driver"' EXIT
"$compiler" "$case_dir/project.tower" --cc "${CLANG:-clang-19}" -o "$driver/project"
TOWERC="$compiler" TOWER_PROJECT_OUTPUT="$out" TOWER_PROJECT_TARGET="${suite#--}" "$driver/project"
