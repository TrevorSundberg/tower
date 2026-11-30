#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
export SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc*.sock)
swaymsg focus output HEADLESS-2
: >"$ev/timing.tsv"
for cores in 2 2-5; do
    export LP_NUM_THREADS=1
    if [[ $cores = 2-5 ]]; then export LP_NUM_THREADS=4; fi
    for round in 0 1 2 3 4 5; do
        order=(base default selected)
        if ((round%2)); then order=(selected default base); fi
        for trial in "${order[@]}"; do
            bin=$d/game; args=()
            if [[ $trial = base ]]; then bin=$d/base; fi
            if [[ $trial = selected ]]; then args=(--display 1); fi
            out="$ev/measure-$cores-$round-$trial.log"
            /usr/bin/time -ao "$ev/timing.tsv" -f "$cores $round $trial %e %U %S %M" taskset -c "$cores" "$bin" --exclusive 800 600 60 1 "${args[@]}" --frames 12 >"$out" 2>&1
            rg -x 'effective_window_mode=3' "$out"
            rg -x 'presented_frames=12' "$out"
            rg -x 'CPU \(software\)' "$out"
            for key_value in swapchain_display=1 swapchain_width=800 swapchain_height=600; do
                test "$(rg "^${key_value%=*}=" "$out" |tail -1)" = "$key_value"
            done
        done
    done
done
