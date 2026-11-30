#!/bin/bash
set -eu
w=$(dirname "$(realpath "$ENVFILE")")
cd "$w"
export LP_NUM_THREADS=2
exec timeout -k 3 55 bash -x out/cmd/workspace.sh "$w/fixed/Tower shaders" "$w/out/$1" "$2"
