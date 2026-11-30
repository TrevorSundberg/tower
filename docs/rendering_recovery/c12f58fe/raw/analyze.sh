#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
printf 'run\ttag\tcolor\timage\tdy\tx\ty\tw\th\talphaMin\talphaMax\tpixels\tdifferent\tfirst\tmaxDelta\tcompareExit\n'
for run in "$@"; do
 jq -c 'select(.kind=="capture")' "$run/run.jsonl" >"$work/frames"
 while read -r frame; do
  read -r tag c w h < <(jq -r '[.tag,.color,.canvas[]]|@tsv' <<<"$frame")
  ref="$work/$w-$h-$c"
  word=2643169; if [[ $c == green ]]; then word=5941784; fi
  if [[ ! -f $ref ]]; then ./oracle/cpu "$w" "$h" "$word" > "$ref"; fi
  python3 decode.py "$frame" "$run/$tag-$c" "$work" > "$work/crops"
  while read -r image dy x y cw ch amin amax file; do
   rc=0
   stats=$(./oracle/compare "$ref" "$work/$file") || rc=$?
   if [[ $rc != 0 && $rc != 1 ]]; then echo "invalid inputs: $stats" >&2; exit "$rc"; fi
   printf '%s\t' "$run" "$tag" "$c" "$image" "$dy" "$x" "$y" "$cw" "$ch" "$amin" "$amax"
   printf '%s\t%s\n' "${stats// /$'\t'}" "$rc"
  done < "$work/crops"
 done < "$work/frames"
done
for f in "$work"/*-orange; do n=${f##*/}; w=${n%%-*}; rest=${n#*-}; h=${rest%-orange}; ./oracle/checker "$w" "$h" "$f" "${f%-orange}-green" >&2; done
