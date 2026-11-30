#!/bin/bash
# W contains kit/, evidence/ and private tools/ from prepare.sh.
set -euo pipefail
source "$W/kit/commands/env.sh"
cd "$E/${1:-live}"
t=$(mktemp -d "$W/audit.XXXXXX"); trap 'rm -r -- "$t"' EXIT
gfxrecon-convert window.gfxr --output "$t/all.jsonl"
jq -s -f "$W/kit/commands/base-trace.jq" "$t/all.jsonl" > "$t/retirement"
jq -s -f "$W/kit/commands/identity.jq" "$t/all.jsonl" > "$t/identity"
jq -e '[.generations[]|[.extent.width,.extent.height,.mode]]==[[720,450,"VK_PRESENT_MODE_FIFO_KHR"],[511,293,"VK_PRESENT_MODE_FIFO_KHR"],[511,293,"VK_PRESENT_MODE_IMMEDIATE_KHR"]]' "$t/retirement" >/dev/null
cat "$t/retirement" "$t/identity"
mkdir "$t/modules"
gfxrecon-extract --dir "$t/modules" window.gfxr
diff <(sha256sum "$t/modules/"* | cut -d' ' -f1 | sort) <(sha256sum "$W/run/Tower VSync/"*.spv | cut -d' ' -f1 | sort)
while read -r phase ns bytes; do
    head -c "$bytes" window.gfxr > "$t/cut.gfxr"
    gfxrecon-convert "$t/cut.gfxr" --output "$t/cut.jsonl"
    counts=$(jq -src 'map(.vkFunc?|select(.return=="VK_SUCCESS")) | def count($n): map(select(.name==$n))|length; [count("vkAcquireNextImageKHR"),count("vkQueueSubmit"),count("vkQueuePresentKHR"),count("vkWaitForFences")] | @tsv' "$t/cut.jsonl")
    printf '%s\t%s\t%s\t%s\n' "$phase" "$ns" "$bytes" "$counts" >> "$t/counts"
done < marks
cat "$t/counts"
awk '{
    bytes[$1]=$3; a[$1]=$4; s[$1]=$5; p[$1]=$6; waits[$1]=$7
}
END {
    for(i=1;i<=2;i++){
        pre=i==1?"first":"second"; b=pre".start"; e=pre".end";
        if(!p[b] || bytes[b]!=bytes[e] || a[b]!=s[b] || s[b]!=p[b] || a[e]!=a[b] || s[e]!=s[b] || p[e]!=p[b] || waits[e]!=waits[b]) exit 1
    }
    if(p["restored"]<=p["first.end"] || p["exit"]!=p["second.end"] || waits["exit"]!=waits["second.end"]) exit 1
}' "$t/counts"
test "$(cat exit)" = 0
cmp control.win restored.win
cmp control.prop restored.prop
for phase in first.start first.end second.start second.end; do
    rg -q 'iconic=1 ' "$phase.win"
    rg -q 'window state: Iconic' "$phase.prop"
    rg -q '_NET_WM_STATE_HIDDEN' "$phase.prop"
    rg -q 'IsUnMapped' "$phase.geom"
done
test "$(cut -d' ' -f1-3 ./*.win | sort -u | wc -l)" = 1
rg -q 'iconic=1 ' close.request.win
diff <(rg '^SDL EVENT: SDL_EVENT_(WINDOW_(MINIMIZED|RESTORED|CLOSE_REQUESTED|DESTROYED)|QUIT) ' stderr.log | awk '{print $3}') <(printf 'SDL_EVENT_%s\n' WINDOW_MINIMIZED WINDOW_RESTORED WINDOW_MINIMIZED WINDOW_CLOSE_REQUESTED QUIT WINDOW_DESTROYED)
diff <(awk '/^(Unmap|Map|Destroy)Notify /{print $1}' xevents.log) <(printf '%sNotify\n' Unmap Map Unmap Destroy)
test "$(rg '^SDL EVENT: SDL_EVENT_WINDOW_' stderr.log | sed -n 's/.*windowid=\([0-9]*\).*/\1/p' | sort -u | wc -l)" = 1
for phase in initial resized control restored; do
    read -r w h < <(awk '/Width:|Height:/{print $NF}' "$phase.geom" | paste -sd' ')
    pngtopnm "$phase.png" | pamdepth 255 | pamtopnm > "$t/view.ppm"
    tail -c "$((w*h*3))" "$t/view.ppm" > "$t/view.rgb"
    "$W/kit/oracle/cpu_rgb" "$w" "$h" > "$t/expected.rgb"
    cmp "$t/view.rgb" "$t/expected.rgb"
    sha256sum < "$t/view.rgb"
done
cmp control.png restored.png
echo "Lifecycle, retirement, frame, window and pixel checks passed"
