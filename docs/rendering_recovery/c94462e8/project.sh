#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
w=$PWD
d=$w/source/playground/dist
mkdir -p "$d" materialized
git -C pages archive 4883fd51 | tar xf - -C "$d"
cp pages/downloads/6626191d-linux-x64.tar.gz "$d/downloads/"
mv "$d/kinmen-build.json" proof/parent-receipt.json
cp "$d/deployment-manifest.json" proof/parent-manifest.json
jq -nce --slurpfile collected collected.jsonl --slurpfile parent pages/compiler/project.json '
 ($collected | INDEX(.path)) as $new | $parent[0] | .entry as $entry |
 if ($new|length)!=($collected|length) then error("duplicate collected path") else
 .files |= ((INDEX(.path) + $new) | [.[$entry]] + (del(.[$entry])|to_entries|sort_by(.key)|map(.value))) end' > "$d/compiler/project.json"
jq -ner --slurpfile a pages/compiler/project.json --slurpfile b "$d/compiler/project.json" '
 $a[0] as $p | $b[0] as $c | ($p.files|INDEX(.path)) as $before |
 [$c.files[] | select(.!=$before[.path]) | .path] as $changes |
 if ($c.files|length)==858 and ($c.files|INDEX(.path)|length)==858 and ($p|del(.files))==($c|del(.files)) and
 ([$p.files[].path]-[$c.files[].path])==[] and $changes==["backend/spirv_compute.tower","compiler/units/driver_linux_x64.tower"] then $changes[] else error("unexpected project delta") end' > proof/updated-rows.txt
jq -j '.files[]|.path,"\u0000",.text,"\u0000"' "$d/compiler/project.json" > rows.nul
while IFS= read -rd '' p && IFS= read -rd '' v; do
 mkdir -p "materialized/$(dirname "$p")"
 printf '%s' "$v" > "materialized/$p"
 k=generated
 if [[ -f source/scaffolding/$p ]]; then cmp "materialized/$p" "source/scaffolding/$p"; k=source; else [[ $p == units/* ]]; fi
 printf '%s\t%s\t%s\n' "$p" "$k" "$(sha256sum "materialized/$p" | cut -d' ' -f1)"
done < rows.nul > proof/project-rows.tsv
awk -F '\t' '$2=="generated"{g++} $2=="source"{s++} END{print s,g; exit !(s==832&&g==26)}' proof/project-rows.tsv
for n in temporal_history temporal_ranges; do cmp "materialized/library/$n.tower" "pages/library/$n.tower"; done
sha256sum collect collected.jsonl "$d/compiler/project.json" proof/project-rows.tsv
