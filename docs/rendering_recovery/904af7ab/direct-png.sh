#!/bin/bash
set -euo pipefail
file=$1; width=$2; height=$3
# XWD v7 DirectColor with an identity ramp. Read the observed ZPixmap masks
# and row stride before using Netpbm's channel selection on its BGRX samples.
h=($(od --endian=big -An -v -tu4 -N100 "$file"))
[[ ${h[1]} == 7 && ${h[2]} == 2 && ${h[3]} == 24 && ${h[4]} == "$width" && ${h[5]} == "$height" && ${h[6]} == 0 && ${h[7]} == 0 && ${h[11]} == 32 && ${h[12]} == "$((4*width))" && ${h[13]} == 5 && ${h[14]} == 16711680 && ${h[15]} == 65280 && ${h[16]} == 255 && ${h[19]} == 256 ]]
od --endian=big -An -v -w12 -tu2 -j "${h[0]}" -N 3072 "$file" | awk '{i=NR-1; if ($1 != i || $2 != i*257 || $3 != i*257 || $4 != i*257 || $5 != i*257) exit 1} END {if(NR!=256) exit 1}'
bytes=$((width*height*4))
[[ $(stat -c %s "$file") == $((h[0]+3072+bytes)) ]]
{ printf 'P7\nWIDTH %u\nHEIGHT %u\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n' "$width" "$height"; tail -c "$bytes" "$file"; } | pamchannel -tupletype=RGB 2 1 0 | pnmtopng
