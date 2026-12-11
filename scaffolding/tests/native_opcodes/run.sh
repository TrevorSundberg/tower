#!/usr/bin/env bash
# Bootstrap the Linux host entry. Run from any directory with the original CLI.
set -euo pipefail
export TOWERC
TOWERC=$(realpath -e "${1:?towerc}")
export TOWER_OPCODE_OUTPUT
TOWER_OPCODE_OUTPUT=$(realpath -m "${2:?output directory}")
export TOWER_OPCODE_TARGET="${3:-}"
root=$(cd "$(dirname "$0")/../../.." && pwd -P)
cd "$root"
scratch=$(mktemp -d)
trap 'rm -f -- "$scratch/project"; rmdir -- "$scratch"' EXIT
"${TOWER_BOOTSTRAP_COMPILER:-$root/bootstrap/linux-x64/towerc}" scaffolding/tests/native_opcodes/project.tower -o "$scratch/project"
"$scratch/project"
