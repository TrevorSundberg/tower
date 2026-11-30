#!/bin/bash
set -euo pipefail
source "$ENVFILE"
a="$w/$1/Tower shaders"
while read -r hash path; do
 f=${path#scaffolding/}
 if test -f "$w/src/$path"; then cp "$w/src/$path" "$a/window_source/$f"; fi
done < "$w/prev/provenance/checked-source.git"
bash "$w/prev/commands/build.sh" "$a" "$w/$1-build" "$w/sys"
