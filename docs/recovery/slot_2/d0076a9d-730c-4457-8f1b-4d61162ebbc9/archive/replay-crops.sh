#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
for state in original edited resized; do
    read -r x y w h < <(jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv' "$state.client.json")
    pngtopnm "$state-output.png" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamtopnm | cmp - "$state.ppm"
done
cmp before.png closed.png
bash compare.sh
