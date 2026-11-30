set -euo pipefail
export LC_ALL=C
q=$PWD
d=$q/evidence/dependencies
mkdir -p "$d"
for f in "$q/evidence/production-deps/"*.d; do
  cut -d' ' -f2- "$f" | tr ' ' '\n' | sed -e "s|^$q/source/||" -e "s|^$q/build/|generated/|" | awk -v unit="${f##*/}" 'NF {print unit "\t" $0}'
done > "$d/production.tsv"
cmp "$d/production.tsv" "$q/prior/evidence/production-deps.tsv"
git -C source diff --name-only 50addac9 HEAD | sort > "$d/current-changes"
git -C source diff --name-only 8dc02c4b HEAD | sort > "$d/rendering-changes"
awk 'NR==FNR{p[$0]=1;next}$2 in p' "$d/current-changes" "$d/production.tsv" > "$d/native-affected.tsv"
git -C source show 66a1eb06:deployment-manifest.json | jq '.provenance|{releaseImages,rangeLibraryDelivery,unsignedWideningDelivery}' > "$d/public-images.json"
git -C source show 700feb54:compiler/project.json > "$q/project-before.json"
git -C source show 66a1eb06:compiler/project.json > "$q/project-current.json"
for suffix in before current; do
 jq -c '{units,reactors:(.reactors|map_values(.units)),generated:[.files[]|select(.path|startswith("units/"))]}' "$q/project-$suffix.json" > "$q/units-$suffix.json"
done
cmp "$q/units-before.json" "$q/units-current.json"
for r in tower threads llvm cross; do
  paths="$q/prior/evidence/browser-inputs/$r.inputs"
  comm -12 "$paths" "$d/rendering-changes" > "$d/$r.rendering"
  comm -12 "$paths" "$d/current-changes" > "$d/$r.current"
  while read -r path; do
     for rev in 50addac9 HEAD; do
       git -C source show "$rev:$path" | sed -nE '/^[[:space:]]*import[[:space:]]/p' > "$q/$rev.imports"
     done
     cmp "$q/50addac9.imports" "$q/HEAD.imports"
  done < "$d/$r.current"
  wc -l "$paths" "$d/$r.rendering" "$d/$r.current"
  cat "$d/$r.current"
done
cat "$d/native-affected.tsv"
