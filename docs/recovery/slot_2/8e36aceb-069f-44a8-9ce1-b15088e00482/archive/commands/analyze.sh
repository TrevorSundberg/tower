#!/bin/bash
# Commands operate on completed captures and derive measurements offline.
set -euo pipefail
cd -- "$(dirname "$0")/.."
t=$(mktemp -d); trap 'rm -r -- "$t"' EXIT
python3 -m zipfile -e tower-live-v-win64.zip "$t/extract"
P="$t/extract/Tower VSync"
(cd "$P" && sha256sum -c --quiet SHA256SUMS)
for tag in trace key-phases refusal retained/wayland; do
    gfxrecon-convert "$tag/window.gfxr" --output "$t/all.jsonl"
    jq -s -f commands/base-trace.jq "$t/all.jsonl" > "$t/r.json"
    jq -e 'all(.generations[]; .destroyFence < (.views|min) and (.views|max) < .destroyChain)' "$t/r.json" >/dev/null
    jq -c '{generations:[.generations[]|[.chain,.mode,.frames,.extent.width,.extent.height]],total:(.generations|map(.frames)|add)}' "$t/r.json"
    cmp "$tag/retirement.json" "$t/r.json"
    if [[ "$tag" != retained/wayland ]]; then
        jq -sc -f commands/identity.jq "$t/all.jsonl"
        test "$(cat "$tag/exit")" -eq 0
        test "$(tr -d '\r' < "$tag/game.log" | rg -c '^device_uuid=4c27900576da6475d3ee6f88f8a0699a$')" -eq 1
    fi
    modes=$(jq -r '[.generations[].mode]|join(" ")' "$t/r.json")
    F=VK_PRESENT_MODE_FIFO_KHR; I=VK_PRESENT_MODE_IMMEDIATE_KHR
    case "$tag" in
        trace) test "$modes" = "$F $I $F $F $F $F"
               jq -e '[.generations[]|[.extent.width,.extent.height]]==[[720,450],[720,450],[720,450],[511,293],[1440,900],[511,293]]' "$t/r.json" >/dev/null ;;
        key-phases) test "$modes" = "$F $I $F" ;;
        *) test "$modes" = "$F"
           test "$(tr -d '\r' < "$tag/game.log" | rg -cx 'refused_present_mode=0')" = 1
           test "$(tr -d '\r' < "$tag/game.log" | rg -cx 'retained_present_mode=2')" = 1
           jq -se 'map(select(.vkFunc?)) | (map(select(.vkFunc.name=="vkGetPhysicalDeviceSurfacePresentModesKHR" and .vkFunc.args.pPresentModes!=null))) as $lists | if ($lists|length)!=2 then error("expected two enumerations") else . end | {after:([.[]|select(.index>$lists[-1].index and .vkFunc.name=="vkQueuePresentKHR" and .vkFunc.return=="VK_SUCCESS")]|length)} | if .after<=0 then error("no successful presents after refusal query") else . end' "$t/all.jsonl" ;;
    esac
    mkdir "$t/modules"; gfxrecon-extract --dir "$t/modules" "$tag/window.gfxr" > "$t/extract.log"
    (cd "$t/modules" && sha256sum *) | cut -d' ' -f1 | sort > "$t/modules.sha"
    sha256sum "$P/"*.spv | cut -d' ' -f1 | sort | cmp "$t/modules.sha" -
    rm -r "$t/modules"
    case "$tag" in key-phases|refusal)
        previous=0
        while read -r phase bytes ns win; do
            head -c "$bytes" "$tag/window.gfxr" > "$t/prefix.gfxr"
            gfxrecon-convert "$t/prefix.gfxr" --output "$t/checkpoint.jsonl"
            row=$(jq -sc 'map(.vkFunc?|select(.name=="vkQueuePresentKHR" and .return=="VK_SUCCESS"))|group_by(.args.pPresentInfo.pSwapchains)|map({chain:.[0].args.pPresentInfo.pSwapchains[0],frames:length})' "$t/checkpoint.jsonl")
            expected=1
            if [[ "$tag" == key-phases ]]; then
                case "$phase" in held|released) expected=2;; pressed) expected=3;; esac
            fi
            echo "$tag $phase $row"
            jq -en --argjson r "$row" --slurpfile receipt "$t/r.json" --argjson n "$expected" '($r|length)==$n and ($r|map(.chain))==($receipt[0].generations[:$n]|map(.chain))' >/dev/null
            total=$(jq 'map(.frames)|add' <<<"$row"); test "$total" -gt "$previous"; previous=$total
        done < "$tag/marks.txt"
    esac
done
test "$(wc -l < trace/pixels.txt)" -eq 7
while read -r phase x y w h sha; do
    g=trace/$phase.geometry
    test "$x $y $w $h" = "$(awk '/Absolute upper-left [XY]|Width:|Height:/{print $NF}' "$g" | paste -sd' ')"
    pngtopnm "trace/$phase.png" | pamdepth 255 | pamtopnm > "$t/shot.ppm"
    pnmfile "$t/shot.ppm" | rg -q "PPM raw, $w by $h "
    tail -c "$((w*h*3))" "$t/shot.ppm" > "$t/raw"
    test "$(sha256sum < "$t/raw" | cut -d' ' -f1)" = "$sha"
    oracle/cpu_rgb "$w" "$h" > "$t/ref"
    cmp "$t/raw" "$t/ref"
done < trace/pixels.txt
diff <(rg 'Absolute upper-left|Width:|Height:' trace/resized.geometry) <(rg 'Absolute upper-left|Width:|Height:' trace/restored.geometry)
cmp trace/resized.properties trace/restored.properties
test "$(cat healthy/exit)" = 0
test "$(tr -d '\r' < healthy/game.log | sed -n 's/^present_mode=//p' | paste -sd' ')" = '2 0 2'
rg -q 'presented_frames=120' probe/smoke2.log
echo 'All trace, key, bounds, shader and client pixel checks passed.'
