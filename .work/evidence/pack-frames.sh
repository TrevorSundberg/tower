#!/bin/bash
set -euo pipefail
D=$1; E=$D/evidence; r=$E/$2; cd "$(cat "$r/raw-path")"
export PATH="$D/root/usr/bin:$PATH" LD_LIBRARY_PATH="$D/root/usr/lib/x86_64-linux-gnu"
mkdir -p "$E/raw"
sha256sum *.raw > "$r/raw.sha256"
awk '!seen[$1]++' "$r/raw.sha256" > "$r/unique.txt"
while read -r hash file; do
 if [[ ! -f $E/raw/$hash.raw.gz ]]; then gzip -1nc "$file" > "$E/raw/$hash.raw.gz"; fi
 cmp "$file" <(gzip -dc "$E/raw/$hash.raw.gz")
 if [[ $file == HEADLESS-1-* ]]; then w=1280; h=800; else w=1600; h=1000; fi
 { printf 'P7\nWIDTH %s\nHEIGHT %s\nDEPTH 4\nMAXVAL 255\nENDHDR\n' "$w" "$h"; cat "$file"; } | pamchannel -tupletype=RGB 2 1 0 | pamtopng >"$r/${file%.raw}.png"
done < "$r/unique.txt"
for n in 1 2; do
 out=HEADLESS-$n
 awk -v o="$out" '$1=="OBS" && $3==o && $2=="COMMIT"{if($4!=++s)exit 1; if($7=="buffer=1")print $4}' "$r/compositor.log" > "$r/$out.buffer-seqs"
 awk -v o="$out" '$1=="OBS" && $3==o && $2=="PRESENT"{if($6!=1)exit 1;print $4}' "$r/compositor.log" > "$r/$out.present-seqs"
 awk -v o="$out" '$1=="OBS" && $3==o && $2=="CAPTURE"{print $4}' "$r/compositor.log" > "$r/$out.capture-seqs"
 cmp "$r/$out.buffer-seqs" "$r/$out.present-seqs"
 cmp "$r/$out.buffer-seqs" "$r/$out.capture-seqs"
 while read -r seq; do printf -v file '%s-%05u.raw' "$out" "$seq"; test -s "$file"; done < "$r/$out.buffer-seqs"
 test "$(wc -l < "$r/$out.buffer-seqs")" = "$(ls "$out"-*.raw | wc -l)"
done
rg '^OBS (PRESENT|COMMIT|CAPTURE) ' "$r/compositor.log" > "$r/presentation.log"
