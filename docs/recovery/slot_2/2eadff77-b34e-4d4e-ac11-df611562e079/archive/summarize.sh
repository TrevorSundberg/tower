#!/bin/bash
set -eu -o pipefail
source .lsan/out/env.sh
bash .lsan/out/normalize.sh
printf 'case\texit\tframes\tbytes\tallocations\twall_s\tuser_s\tsys_s\tmaxRSS_KiB\tvalidated_crops\tunique_validation_ids\n' > "$o/runs.tsv"
for dir in "$o"/*; do
 [[ -f $dir/exit ]] || continue
 read -r elapsed user sys rss exit_time < <(tail -1 "$dir/time")
 read -r bytes count < <(awk '/^SUMMARY: AddressSanitizer: .* leaked in /{print $3,$7;seen=1} END {if (!seen) print "NA","NA"}' "$dir/loader.log")
 frames=$(awk -F= '/^presented_frames=/{print $2}' "$dir/window.log")
 printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${dir##*/}" "$(cat "$dir/exit")" "$frames" "$bytes" "$count" "$elapsed" "$user" "$sys" "$rss" "$(wc -l < "$dir/pixels")" "$(sed -n 's/^\(VUID[-_][^(]*\)(.*/\1/p' "$dir/window.log" | sort -u | paste -sd,)" >> "$o/runs.tsv"
 awk '/ leak of /{if (entry!="") print entry;entry=$0} /^#/{entry=entry" | "$0} END{if(entry!="") print entry}' "$dir/stacks" | sort > "$dir/signatures"
done
: > "$o/repeat-check"
for dir in "$o"/*-2; do
 [[ -d $dir && ${dir##*/} != observed-* ]] || continue
 one=${dir%-2}-1
 cmp "$one/signatures" "$dir/signatures" && echo "${dir##*/} identical complete stack multiset" >> "$o/repeat-check" || echo "${dir##*/} different complete stacks" >> "$o/repeat-check"
done
