#!/bin/bash
set -euo pipefail
D=$PWD/.work; E=$D/evidence
for i in 1 2 3 4 5 6; do
    for arm in public candidate; do
        name=measured-$arm-$i
        if [[ ! -e "$E/$name/raw.sha256" ]]; then
        GAME_ROOT=$D/$arm bash "$E/run.sh" "$D" "$name"
        bash "$E/pack-frames.sh" "$D" "$name"
        fi
        r=$E/$name
        cmp <(jq -Sc 'map(del(.focused))' "$r/before.outputs.json") <(jq -Sc 'map(del(.focused))' "$r/after.outputs.json")
        test "$(cat "$r/sway.status")" = 0; test "$(cat "$r/game.status")" = 0
        for expected in requested_display_id=1 effective_window_mode=3 display_id=1 drawable_width=1600 drawable_height=900 refresh_numerator=60000 refresh_denominator=1000 presented_frames=36; do rg -qx "$expected" "$r/game.log"; done
        jq -e '[..|objects|select(.type?=="output")|.name as $out|..|objects|select(.name?=="Tower Vulkan Window")|[$out,.fullscreen_mode]]==[["HEADLESS-2",1]]' "$r/steady.tree.json"
        if [[ $arm == candidate ]]; then
            # Compare every complete pixel buffer, including decorations. Use only sealed reference hashes.
            awk '$2~/HEADLESS-1-/ && $1!="19cea8d69b93af1129601d84e18e25045910b887fbbf1b90b38a65be7dde55b6" {exit 1}
                 $2~/HEADLESS-2-/ && $1!="83484b8b8fc6072da62dd47e865ac08f7b1a09ce9a9df63f899f66414dc1f475" && $1!="4feb88a88e81fbe17935531d3c0c93a27a7f2f62fa79616aa15b9d801f2074b4" {exit 2}' "$r/raw.sha256"
            rg -q '^4feb88a8' "$r/unique.txt"
        fi
    done
done
