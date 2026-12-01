#!/usr/bin/env bash
# From the unpacked evidence packet. All checks consume saved observations.
set -euo pipefail
s=$(cd "$(dirname "$0")" && pwd)
mkdir -p compared
jq -es -L "$s" '
 include "local-trace";
 if map(.step)!=["prime","comment","shift","slot","initializer","bad","recover"] or any(.[];.candidate!=.cold) then error("minimal products") else . end |
 map(select(.step!="bad") | {step,guest:.candidate.guest} + relation) |
 if map(.slot)!=[4,4,4,5,5,5] or map(.offset)!=[16,16,16,20,20,20]
    or .[1].replay!=["5","5"] or .[2].replay!=["5","5"] or .[3].rejected!=["5","6"] or .[4].rejected!=["6","6"]
    or .[4].parameter!="peer" or .[4].guest!=[0,0] or .[3].guest!=[0,11]
    or .[1].allocation==.[0].allocation or .[1].declaration==.[0].declaration
 then error("local slot, owner or initializer control") else . end
' records/local-minimal.jsonl >compared/minimal.json
jq -es --slurpfile clean records/local-minimal.jsonl 'map([.step,.source,.caller,.candidate,.cold])==($clean|map([.step,.source,.caller,.candidate,.cold]))' records/local-bounds.jsonl >/dev/null
jq -es --slurpfile clean records/local-minimal.jsonl 'length==4 and (.[-1] | .step=="slot" and .cold==$clean[3].cold
 and .candidate.object!=.cold.object and .candidate.ir!=.cold.ir and .candidate.guest==[0,0] and .cold.guest==[0,11]
 and any(.trace[];startswith("trial.local_reject ix_queue ")) and any(.trace[];startswith("trial.local_read ix_queue ") and endswith(" peer")))' records/local-mutant.jsonl >/dev/null
test "$(cat records/local-mutant.exit)" = 1
rg -q 'AssertionError.*slot' records/local-mutant.err
jq -es --slurpfile old controls/minimal.jsonl 'length==12 and map([.step,.source,.caller,.candidate,.cold])==($old|map([.step,.source,.caller,.candidate,.cold]))' records/published-fixture.jsonl >/dev/null
for tag in narrow-parameter narrow-checked reproduction; do
    jq -es --slurpfile clean records/local-minimal.jsonl 'map([.step,.source,.caller,.candidate,.cold])==($clean|map([.step,.source,.caller,.candidate,.cold]))' "records/$tag.jsonl" >/dev/null
done
for path in local-products/* products-minimal/* products-readers/*; do
    name=${path##*/}
    if [[ $path == *.gz ]]; then digest=$(gzip -dc "$path" | sha256sum); else digest=$(sha256sum "$path"); fi
    test "${digest%% *}" = "${name%%.*}"
done

cat controls/cold{1,4}.jsonl controls/paramcold4.jsonl >compared/retained-cold.jsonl
cat records/localcold{1,4}.jsonl >compared/fresh-cold.jsonl
for tag in localtrace{1,4} parametertrace{1,4} localcold{1,4} localrecoverytrace; do
    jq -es --slurpfile cold compared/retained-cold.jsonl -f controls/compare.jq "records/$tag.jsonl" >"compared/$tag-retained.json"
done
jq -es 'map(.step)==["full","converge","prime","same","cancel","recover","invalid","repair","binding"]
    and (map(select(.step=="cancel"))[0].targetsAfter==0)' records/localrecoverytrace.jsonl >/dev/null
for width in 1 4; do
    jq -c 'select(.step=="prime" or .step=="commentB" or .step=="shifted")' "records/localtrace$width.jsonl" |
        jq -es --slurpfile cold compared/fresh-cold.jsonl -f controls/compare.jq >"compared/fresh$width.json"
    jq -e 'length==3 and all(.[];.objects==25 and .reactors==3 and .rawIR==2 and .guest=="4\n")' "compared/fresh$width.json" >/dev/null
done
jq -es -L "$s" --slurpfile retained controls/parameter-reads.json '
 include "local-trace";
 map(select(.step=="commentB" or .step=="shifted")|. as $r|.units[]|. as $u|
    relation as $local |
    ($retained[0][]|select(.entry==$u.entry and .step==$r.step and .width==$r.workers)) as $old |
    [.trace[]|select(startswith("trial.count "))|split(" ")[1:]|map(tonumber)] as $counts |
    if $counts!=[$old.phases] or $local.slot!=($old.uncovered[5]|tonumber) or $local.position!=$old.uncovered[7]
       or $local.next!=["5","11"] or $local.parameter!="node"
       or $local.replay!=(if (.entry|endswith("interpreter.tower")) then ["5","5"] else null end)
    then error("reader differs from checked controls") else
       {step:$r.step,width:$r.workers,entry,owner,seq,counts:$counts[0],local:$local} end)
 | if length!=8 then error("missing reader/width") else . end
' records/localtrace{1,4}.jsonl >compared/readers.json
cat records/localtrace4.jsonl records/localrecoverytrace.jsonl >compared/location-inputs.jsonl
jq -es --slurpfile old controls/locations.jsonl --slurpfile editor compared/location-inputs.jsonl '
 if length!=8 then error("incomplete locations") else . end | map(. as $r |
   if .candidate!=.cold or any(.cold.sites[];.position==null)
     or (any($old[];.source==$r.source and .entry==$r.entry and .cold==$r.cold)|not)
     or (any($editor[];.source==$r.source and .inputs[$r.name]==$r.cold.object and any(.units[];.entry==$r.entry and .ir==$r.cold.ir and
          [.trapCalls[]|capture(", i32 (?<n>[0-9]+)\\)$").n|tonumber]==[$r.cold.sites[].absolute]))|not)
   then error("position or product disagreement") else {step,entry,sites:(.cold.sites|length),ir:.cold.ir,object:.cold.object} end)
' records/local-locations.jsonl >compared/locations.json
for tag in localtrace{1,4} parametertrace{1,4}; do
    jq -cs --arg tag "$tag" 'map(select(.step=="commentB" or .step=="shifted")| .stats.timings as $t |
      {tag:$tag,step,workers,wallMs,cpu,peakKiB,links:.actualLinkEntries,
       emissions:([.units[].trace[]|select(startswith("trial.count "))|split(" ")[8]|tonumber]|add),
       overlapMs:([0,(([$t[].end]|min)-([$t[].start]|max))]|max),
       units:[.units[]|{entry,capacity,counts:(.trace|map(select(startswith("trial.count "))|split(" ")[1:]|map(tonumber)))}]})' "records/$tag.jsonl"
done | jq -es 'add | if length==8 and all(.[];[.emissions,.links]==(if .step=="commentB" then [0,0] else [2,3] end))
    then . else error("missing pair or unexpected emission/link count") end' >compared/timings.json
