#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
for c in orange green; do
 word=2643169; if [[ $c == green ]]; then word=5941784; fi
 oracle/cpu 511 293 "$word" > "$tmp/ref"
 cmp "$tmp/ref" "../xprev/inputs/oracles/511x293-$c.cpu.rgb"
 python3 - "../xprev/plain-1/odd-$c.png" "$tmp/crop" <<'PY'
from PIL import Image
import sys
im=Image.open(sys.argv[1])
assert im.size==(1052,673)
crop=im.convert('RGBA').crop((32,175,543,468))
assert crop.getchannel('A').getextrema()==(255,255)
open(sys.argv[2],'wb').write(crop.convert('RGB').tobytes())
PY
 oracle/compare "$tmp/ref" "$tmp/crop"
done
