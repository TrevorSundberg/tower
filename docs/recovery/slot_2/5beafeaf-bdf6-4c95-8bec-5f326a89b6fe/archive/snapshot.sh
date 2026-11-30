#!/bin/bash
set -euo pipefail
out=$1
label=$2
variant=${3:-}
ts=$(date -u +%Y%m%dT%H%M%S.%NZ)
for name in kinmen-build deployment-manifest; do
  url=https://tower-lang.org/$name.json
  if [[ $variant == fresh ]]; then url+="?check=5beafeaf-$ts"; fi
  curl --fail --silent --show-error --max-time 25 -D "$out/$label-$name.headers" "$url" > "$out/$label-$name.json"
done
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$ts" "$label" "$(jq -r .revision "$out/$label-kinmen-build.json")" "$(jq -r .archiveSha256 "$out/$label-kinmen-build.json")" "$(sha256sum "$out/$label-deployment-manifest.json"|cut -d' ' -f1)" "$(date -u +%FT%T.%NZ)" >> "$out/timeline.tsv"
