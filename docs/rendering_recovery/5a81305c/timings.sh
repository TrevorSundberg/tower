#!/bin/bash
set -euo pipefail
E=$PWD/.work/evidence
echo 'run primary_commits secondary_commits changed_primary castle_secondary primary_flash_ms first_secondary_castle_ms settled_secondary_ms elapsed_s user_s system_s peak_KiB'
for r in "$E"/measured-*; do
    name=${r##*/}; before=$(cat "$r/launch-ms")
    awk -v launch="$before" -v name="$name" 'NR==FNR {split($2,f,"[-.]"); pixels[f[2],f[3]+0]=$1; next}
    /^OBS PRESENT/ {split($3,f,"-"); id=f[2]; seq=$4; sub("when=","",$7); t=$7+0; h=pixels[id,seq]; n[id]++;
      if(id==1 && h !~ /^19cea8d6/){bad++; flash=t}
      if(id==1 && flash>0 && h ~ /^19cea8d6/){duration+=t-flash;flash=0}
      if(id==2 && h !~ /^83484b8b/){castle++;if(!first)first=t-launch;if(h ~ /^4feb88a8/ && !settled)settled=t-launch}}
    END{printf "%s %d %d %d %d %.3f %.3f %.3f ",name,n[1],n[2],bad,castle,duration,first,settled}' "$r/raw.sha256" "$r/presentation.log"
    cat "$r/time.txt"
done
