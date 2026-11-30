set -euo pipefail
source .local-check/record/env.sh
out=$r/pixels-x11
file=$out/window.xwd
mapfile -t fields < <(od --endian=big -An -v -tu4 -w4 -N100 "$file" | awk '{print $1}')
[[ ${fields[1]} == 7 && ${fields[2]} == 2 && ${fields[3]} == 24 && ${fields[6]} == 0 && ${fields[7]} == 0 && ${fields[11]} == 32 ]]
[[ ${fields[14]} == 16711680 && ${fields[15]} == 65280 && ${fields[16]} == 255 ]]
width=${fields[4]}; height=${fields[5]}; pitch=${fields[12]}; offset=$((fields[0]+12*fields[19]))
[[ $pitch == $((4*width)) && $(stat -c %s "$file") == $((offset+pitch*height)) ]]
{ printf 'P7\nWIDTH %s\nHEIGHT %s\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n' "$width" "$height"; tail -c "+$((offset+1))" "$file"; } | pamchannel -tupletype=RGB 2 1 0 | pamtopnm >"$out/decoded.ppm"
cmp "$out/decoded.ppm" <(gzip -dc "$d/prior/reference-720x450.ppm.gz")
sha256sum "$out/decoded.ppm"
