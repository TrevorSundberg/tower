#!/usr/bin/env bash
# Run from the unpacked assignment packet.
set -euo pipefail
mkdir -p compared
cat controls/cold{1,4}.jsonl records/paramcold4.jsonl > compared/cold.jsonl
for tag in paramtrace1 paramtrace4 bindingtrace basetrace1 basetrace4; do
    jq -es --slurpfile cold compared/cold.jsonl -f controls/compare.jq "records/$tag.jsonl" >"compared/$tag-products.json"
done
jq -es --slurpfile prior controls/temporal-minimal.jsonl '
 length==12 and all(.[];.candidate==.cold)
 and ([.[:3][] | .candidate.object] == [$prior[].object])
 and (map(select(.step=="ordinal" or .step=="type")) | map([.trace[]|select(startswith("trial.checked ops.tower "))|split(" ")[2]])==[["4"],["5"]])
' records/minimal.jsonl >/dev/null
jq -es --slurpfile index controls/body-spans4.json --slurpfile mapped controls/revisedmaptrace.json '
 def named($name): [.trace[]|select(startswith("trial."+$name+" ix_queue "))|split(" ")];
 def phases: [.trace[]|select(startswith("trial.count "))|split(" ")[1:]|map(tonumber)][0];
 map(select(.step=="commentB" or .step=="shifted")|. as $r|.units[]|
     (named("address_parameter")[0]) as $read |
     (named("receipt_lookup")[0]) as $lookup |
     (named("receipt_replay")[0]) as $replay |
     ($index[0][]|select(.step==(if $r.step=="commentB" then "repair" else "shifted" end)).details) as $old |
     if $read==null or $lookup[2:6]!=$read[2:6] or $read[-1]!="node" or $read[5:7]!=["1","1"]
        or $old.lookups[0][7:9]!=$read[7:9]
        or (named("publication")[0][5]|tonumber)!=$old.start
        or (named("body_enter")|length)!=1 or (named("lower_enter")|length)!=1
        or named("uncovered_local_slot")[0][5:7]!=["4","11"]
        or (.entry=="units/compiler_interpreter.tower" and ($replay[2:5]!=$read[2:5] or $replay[5:7]!=["2","0"]))
        or ($r.step=="shifted" and ($mapped[0]|any(.step==$r.step and .source==$r.source and .generator==$r.generator)|not))
     then error("missing successor lookup/slot, phase, or retained span") else
        {step:$r.step,width:$r.workers,entry,owner,seq,slot:$read[5],binding:$read[4],replay:$replay,uncovered:named("uncovered_local_slot")[0],phases:phases} end)
 | if length==8 then . else error("missing reader or width") end
' records/paramtrace{1,4}.jsonl >compared/parameter-reads.json
jq -es 'map(select(.step=="binding")|.units[]|
  if any(.trace[];startswith("trial.address_parameter ix_queue") or startswith("trial.receipt_replay ix_queue"))
    or (any(.trace[];startswith("trial.uncovered_address ix_queue") and endswith(" m"))|not)
  then error("nominal binding admitted or missing actual read") else {entry,raw:.ir} end)
  | if length==2 then . else error("missing nominal case") end' records/bindingtrace.jsonl >compared/nominal-miss.json
jq -es --slurpfile editor records/paramtrace4.jsonl --slurpfile binding records/bindingtrace.jsonl '
 if length!=8 then error("incomplete position oracle") else . end |
 map(. as $u |
     if .candidate!=.cold or any(.candidate.sites[];.position==null)
        or (any(($editor+$binding)[];.source==$u.source and .inputs[$u.name]==$u.cold.object and any(.units[];
          .entry==$u.entry and .ir==$u.cold.ir and (.trapCalls|map(capture(", i32 (?<n>[0-9]+)\\)$").n|tonumber))==[$u.cold.sites[].absolute]))|not)
     then error("trap map or named product differs from editor") else . end) |
 group_by(.entry) | map(. as $rows | (map(select(.step=="prime"))[0].cold.sites) as $start |
 map(. as $r | .cold.sites as $sites |
     if [$sites[].fn]!=[$start[].fn] then error("unaligned trap calls") else
     {step,entry,total:($sites|length),moved:[range($sites|length) as $i |
        select($sites[$i]!=$start[$i])|{ordinal:$i,prior:$start[$i],current:$sites[$i]}]} end))
' records/locations.jsonl > compared/moved.json
for tag in paramtrace1 paramtrace4 basetrace1 basetrace4; do
    jq -cs --arg tag "$tag" 'map(select(.step=="commentB" or .step=="shifted")|
       .stats.timings as $t | {tag:$tag,step,source,workers,wallMs,cpu,peakKiB,
       overlapMs:([0,(([$t[].end]|min)-([$t[].start]|max))]|max), links:.actualLinkEntries,
       units:[.units[]|{entry,capacity,counts:(.trace|map(select(startswith("trial.count "))|split(" ")[1:]|map(tonumber)))}]})' "records/$tag.jsonl"
done | jq -es 'add | if length!=8 then error("missing measured pair") else . end' >compared/timings.json
test "$(cat records/mutant.exit)" = 1
rg -q 'AssertionError.*rebind' records/mutant.err
jq -es --slurpfile good records/minimal.jsonl '
 .[-1] as $fault | ($good[]|select(.step=="rebind")) as $clean |
 $fault.step=="rebind" and $fault.cold==$clean.cold and $fault.candidate.object!=$fault.cold.object
 and $fault.candidate.raw!=$fault.cold.raw and $fault.candidate.guards==$fault.cold.guards
' records/mutant.jsonl >/dev/null
