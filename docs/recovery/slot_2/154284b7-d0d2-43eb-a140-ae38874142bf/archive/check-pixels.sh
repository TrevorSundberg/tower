#!/bin/bash
set -euo pipefail
D=$1; E=$D/evidence; r=$E/run2
export PATH="$D/root/usr/bin:$PATH" LD_LIBRARY_PATH="$D/root/usr/lib/x86_64-linux-gnu"
pngtopnm "$r/HEADLESS-1-00006.png" | pamcut 280 175 720 450 > "$D/client.pam"
ppmhist "$D/client.pam" > "$r/primary-client.hist"
rg -q '^ Summary: 2 colors' "$r/primary-client.hist"
rg -q '^ +32 +159 +191\s+125\s+293220' "$r/primary-client.hist"
rg -q '^ +255 +255 +255\s+255\s+30780' "$r/primary-client.hist"
cmp <(ppmcolormask '#ffffff' "$D/client.pam" | pnmtoplainpnm) <(pamscale -nomix -width 189 -height 270 "$E/castle.pbm" | pnmpad -white -left 265 -right 266 -top 90 -bottom 90 | pnmtoplainpnm)
echo 'Primary sequence 6: full client castle mask and RGB palette match.'
for n in 1 2; do cmp <(pngtopnm "$r/HEADLESS-$n-00002.png") <(pngtopnm "$D/prior/run/before.$n.png"); done
cmp <(pngtopnm "$r/HEADLESS-2-00006.png") <(pngtopnm "$D/prior/run/startup.2.png")
echo 'Both desktop baselines and the settled secondary match all decoded control pixels.'
pngtopnm "$r/HEADLESS-2-00005.png" > "$D/early-secondary.ppm"
ppmhist "$D/early-secondary.ppm" > "$r/secondary-first.hist"
cmp <(ppmcolormask '#ffffff' "$D/early-secondary.ppm" | pnmtoplainpnm) <(pamscale -nomix -width 462 -height 594 "$E/castle.pbm" | pnmpad -white -left 568 -right 570 -top 202 -bottom 204 | pnmtoplainpnm)
echo 'Secondary sequence 5 matches the full 800x500 castle mask at 2x output scale.'
