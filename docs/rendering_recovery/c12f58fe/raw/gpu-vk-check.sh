#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
for c in orange green; do
 word=2643169; if [[ $c == green ]]; then word=5941784; fi
 oracle/cpu 511 293 "$word" >"$tmp/ref"
 python3 - "$c" "$tmp/actual" <<'PY'
from PIL import Image
import sys
p='gpu-vk-late/A-'+sys.argv[1]
a=Image.open(p+'.png').convert('RGBA')
assert a.size==(1060,677)
a=a.crop((32,175,543,468))
assert a.getchannel('A').getextrema()==(255,255)
open(sys.argv[2],'wb').write(a.convert('RGB').tobytes())
b=Image.open(p+'.output.png').convert('RGB')
assert b.size==(1600,1000) and b.getextrema()==((0,0),(0,0),(0,0))
print(p,'full output black',b.size)
PY
 oracle/compare "$tmp/ref" "$tmp/actual"
done
