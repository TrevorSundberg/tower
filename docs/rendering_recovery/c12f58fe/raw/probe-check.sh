#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
for color in orange green; do
 word=2643169; if [[ $color == green ]]; then word=5941784; fi
 ./oracle/cpu 511 293 "$word" > "$tmp/expected"
 python3 - "$color" "$tmp/snapshot" <<'PY'
import sys
from PIL import Image
color,dest=sys.argv[1:]
base='w-diagnostic2/A-'+color
img=Image.open(base+'.canvas.png')
assert img.size==(511,293) and img.getchannel('A').getextrema()==(255,255)
open(dest,'wb').write(img.convert('RGB').tobytes())
for channel,(x,y) in [('png',(0,0)),('output.png',(160,223))]:
    image=Image.open(base+'.'+channel).convert('RGBA')
    for i,kind in enumerate(('css','2d','webgpu')):
        left=x+32+96*i
        tile=image.crop((left,y+550,left+64,y+614))
        counts=tile.getcolors()
        print(color,channel,kind,counts)
        assert counts==[(4096,(21,25,27,255) if kind=='webgpu' else (20,100,180,255))]
PY
 ./oracle/compare "$tmp/expected" "$tmp/snapshot"
done
