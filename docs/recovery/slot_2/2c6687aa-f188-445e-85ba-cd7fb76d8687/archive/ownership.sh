#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
bootstrap/linux-x64/towerc "$ev/list_ownership.tower" --library --emit object --target x86_64-linux-gnu --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/list_ownership.o"
symbols=(SDL_GetDisplays SDL_GetFullscreenDisplayModes SDL_free SDL_QuitSubSystem SDL_CreateWindow)
clang-19 "${symbols[@]/#/-Wl,--wrap=}" "$d/list_ownership.o" "$d/after.o" "$d/runtime.o" "$lib/libvulkan.so.1" "$sdl" -latomic -o "$d/ownership"
for trial in pair FAIL_SECOND ZERO_DISPLAYS FAIL_DISPLAYS; do
    log=$ev/ownership-$trial.log
    result=0
    WAYLAND_DISPLAY=modes-pair SDL_VIDEO_DRIVER=wayland env "$trial=1" "$d/ownership" --list-display-modes > "$log" 2>&1 || result=$?
    echo "$result" > "$log.status"
    case $trial in
        pair) expected=0; free_displays=1; free_modes=2 ;;
        FAIL_SECOND) expected=1; free_displays=1; free_modes=1 ;;
        ZERO_DISPLAYS) expected=0; free_displays=1; free_modes=0 ;;
        FAIL_DISPLAYS) expected=1; free_displays=0; free_modes=0 ;;
    esac
    test "$result" = "$expected"
    test "$(awk '/^release modes$/{n++}END{print n+0}' "$log")" = "$free_modes"
    test "$(awk '/^release displays$/{n++}END{print n+0}' "$log")" = "$free_displays"
    rg -x 'video quit with all acquired arrays released' "$log"
done
